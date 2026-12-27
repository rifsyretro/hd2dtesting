class_name BattleState
extends RefCounted

## Headless-friendly tactical state used by the arena and unit tests.

const TEAM_PLAYER := 0
const TEAM_ENEMY := 1

var width: int = 16
var height: int = 16
var elevations: Dictionary = {}
var units: Dictionary = {} ## id -> Dictionary
var next_id: int = 1
var phase: int = TEAM_PLAYER
var selected_id: String = ""
var mode: String = "idle" ## idle, move, attack, lift, throw, skill
var combat_log: Array[String] = []
var pending_skill_id: String = ""


func setup_flat(w: int = 16, h: int = 16) -> void:
	width = w
	height = h
	elevations.clear()
	for y in h:
		for x in w:
			elevations[Vector2i(x, y)] = 0
	units.clear()
	next_id = 1
	phase = TEAM_PLAYER
	selected_id = ""
	mode = "idle"
	combat_log.clear()
	pending_skill_id = ""
	WeaponDatabase.ensure_loaded()
	SkillDatabase.ensure_loaded()


func set_elevation(pos: Vector2i, value: int) -> void:
	elevations[pos] = value


func occupants() -> Dictionary:
	var occ: Dictionary = {}
	for id in units.keys():
		var u: Dictionary = units[id]
		if int(u.get("hp", 0)) <= 0:
			continue
		if String(u.get("lifted_by", "")) != "":
			continue
		occ[u["pos"]] = {"id": id, "team": int(u["team"])}
	return occ


func unit_at(pos: Vector2i) -> Dictionary:
	for id in units.keys():
		var u: Dictionary = units[id]
		if int(u.get("hp", 0)) <= 0:
			continue
		if String(u.get("lifted_by", "")) != "":
			continue
		if u["pos"] == pos:
			return u
	return {}


func spawn_from_class(data: UnitClassData, tier: int, team: int, pos: Vector2i) -> Dictionary:
	if data == null:
		return {}
	if not Pathfinder.in_bounds(pos, width, height):
		return {}
	if not unit_at(pos).is_empty():
		return {}
	WeaponDatabase.ensure_loaded()
	SkillDatabase.ensure_loaded()
	var stats := data.stats_for_tier(tier)
	var combat := data.combat_for_tier(tier)
	var id := "u%d" % next_id
	next_id += 1
	var unit := {
		"id": id,
		"class_id": data.id,
		"display_name": data.display_name,
		"tier": clampi(tier, 1, 6),
		"tier_name": data.tier_name(tier),
		"category": data.category_name(),
		"humanoid": data.can_lift(),
		"can_lift": data.can_lift(),
		"portrait_path": data.portrait_path,
		"team": team,
		"pos": pos,
		"pre_move_pos": pos,
		"hp": int(stats.get("hp", data.hp)),
		"max_hp": int(stats.get("hp", data.hp)),
		"sp": int(stats.get("sp", data.sp)),
		"max_sp": int(stats.get("sp", data.sp)),
		"atk": int(stats.get("atk", data.atk)),
		"def": int(stats.get("def", data.def)),
		"int_stat": int(stats.get("int_stat", data.int_stat)),
		"res": int(stats.get("res", data.res)),
		"hit": int(stats.get("hit", data.hit)),
		"spd": int(stats.get("spd", data.spd)),
		"move_range": int(combat.get("mv", data.move_range)),
		"jump_height": int(combat.get("jm", data.jump_height)),
		"throw_range": int(combat.get("th", data.throw_range)),
		"counter_count": int(combat.get("counter", data.counter_count)),
		"critical_rate": int(stats.get("critical_rate", data.critical_rate)),
		"attack_range": int(combat.get("range", data.attack_range)),
		"weapon_forte": data.weapon_forte,
		"evility_name": data.unique_evility_name,
		"evility_desc": data.unique_evility_desc,
		"flying": data.flying,
		"has_moved": false,
		"has_acted": false,
		"lifted_id": "",
		"lifted_by": "",
		"alive": true,
		"buffs": {},
		"buff_turns": 0,
		"ailments": [],
		"equipped_weapon_id": "",
	}
	units[id] = unit
	var starter := WeaponDatabase.starter_weapon_id(data)
	if starter != "":
		equip_weapon(id, starter, false)
	return get_unit(id)


func get_unit(id: String) -> Dictionary:
	return units.get(id, {})


func class_data_for(unit: Dictionary) -> UnitClassData:
	var class_id := String(unit.get("class_id", ""))
	for entry in ClassCatalog.CLASSES:
		if String(entry.get("id", "")) == class_id:
			return UnitClassData.from_dict(entry)
	return null


func equip_weapon(unit_id: String, weapon_id: String, log_change: bool = true) -> bool:
	var unit := get_unit(unit_id)
	if unit.is_empty():
		return false
	var data := class_data_for(unit)
	var weapon := WeaponDatabase.get_weapon(weapon_id)
	if data == null or weapon == null:
		return false
	if not WeaponDatabase.can_equip(data, weapon):
		return false
	unit = Equipment.apply_to_unit(unit, data, weapon)
	units[unit_id] = unit
	if log_change:
		log_event("%s equipped %s (R%d %s)." % [unit.get("display_name", unit_id), weapon.display_name, weapon.rank, weapon.weapon_type])
	return true


func available_skills(unit_id: String) -> Array[SkillData]:
	var unit := get_unit(unit_id)
	if unit.is_empty():
		return []
	return SkillDatabase.skills_for_unit(unit, class_data_for(unit))


func select(id: String) -> bool:
	if not units.has(id):
		return false
	selected_id = id
	return true


func reachable_for(id: String) -> Dictionary:
	var u := get_unit(id)
	if u.is_empty():
		return {}
	return Pathfinder.reachable(
		width, height, elevations, occupants(),
		u["pos"], int(u["move_range"]), int(u["jump_height"]),
		bool(u["flying"]), int(u["team"])
	)


func landing_for(id: String) -> Array[Vector2i]:
	var u := get_unit(id)
	var reach := reachable_for(id)
	return Pathfinder.landing_tiles(reach, occupants(), u.get("pos", Vector2i.ZERO))


func path_to(id: String, goal: Vector2i) -> Array[Vector2i]:
	var u := get_unit(id)
	var reach := reachable_for(id)
	return Pathfinder.reconstruct(reach, u.get("pos", Vector2i.ZERO), goal)


func try_move(id: String, goal: Vector2i) -> bool:
	var u := get_unit(id)
	if u.is_empty() or bool(u.get("has_acted", false)):
		return false
	if int(u.get("team", -1)) != phase:
		return false
	var land := landing_for(id)
	if goal not in land:
		return false
	if not bool(u.get("has_moved", false)):
		u["pre_move_pos"] = u["pos"]
	u["pos"] = goal
	u["has_moved"] = true
	units[id] = u
	return true


func cancel_move(id: String) -> bool:
	var u := get_unit(id)
	if u.is_empty():
		return false
	if bool(u.get("has_acted", false)):
		return false
	if not bool(u.get("has_moved", false)):
		return false
	var dest: Vector2i = u["pre_move_pos"]
	var blocker := unit_at(dest)
	if not blocker.is_empty() and String(blocker.get("id", "")) != id:
		return false
	u["pos"] = dest
	u["has_moved"] = false
	units[id] = u
	return true


func try_attack(attacker_id: String, target_id: String, rng: RandomNumberGenerator = null) -> Dictionary:
	var atk := get_unit(attacker_id)
	var tgt := get_unit(target_id)
	if atk.is_empty() or tgt.is_empty():
		return {"ok": false, "reason": "missing"}
	if bool(atk.get("has_acted", false)):
		return {"ok": false, "reason": "acted"}
	if not CombatRules.can_attack(atk, tgt):
		return {"ok": false, "reason": "range"}
	var result := CombatRules.compute_damage(atk, tgt, false, rng)
	tgt = CombatRules.apply_damage(tgt, int(result["damage"]))
	units[target_id] = tgt
	atk["has_acted"] = true
	atk["has_moved"] = true
	units[attacker_id] = atk
	result["ok"] = true
	result["target_hp"] = tgt["hp"]
	result["defeated"] = int(tgt["hp"]) <= 0
	log_event("%s attacks %s for %d%s." % [
		atk.get("display_name", attacker_id), tgt.get("display_name", target_id),
		int(result["damage"]), " CRIT" if result["crit"] else ""
	])
	return result


func skill_cast_tiles(unit_id: String, skill_id: String) -> Array[Vector2i]:
	var unit := get_unit(unit_id)
	var skill := SkillDatabase.get_skill(skill_id)
	return SkillTargeting.cast_tiles(width, height, elevations, unit, skill)


func skill_aoe_tiles(unit_id: String, skill_id: String, target: Vector2i) -> Array[Vector2i]:
	var unit := get_unit(unit_id)
	var skill := SkillDatabase.get_skill(skill_id)
	return SkillTargeting.aoe_tiles(width, height, unit, skill, target)


func try_skill(caster_id: String, skill_id: String, target_pos: Vector2i, rng: RandomNumberGenerator = null) -> Dictionary:
	var caster := get_unit(caster_id)
	var skill := SkillDatabase.get_skill(skill_id)
	if caster.is_empty() or skill == null:
		return {"ok": false, "reason": "missing"}
	if bool(caster.get("has_acted", false)):
		return {"ok": false, "reason": "acted"}
	if int(caster.get("sp", 0)) < skill.sp_cost:
		return {"ok": false, "reason": "sp"}
	var allowed := false
	for owned in available_skills(caster_id):
		if owned.id == skill_id:
			allowed = true
			break
	if not allowed:
		return {"ok": false, "reason": "unknown_skill"}
	var casts := skill_cast_tiles(caster_id, skill_id)
	if target_pos not in casts:
		return {"ok": false, "reason": "range"}
	caster["sp"] = int(caster.get("sp", 0)) - skill.sp_cost
	units[caster_id] = caster
	var aoe := skill_aoe_tiles(caster_id, skill_id, target_pos)
	var hits: Array = []
	var log_bits: Array[String] = []
	for pos in aoe:
		var victim := unit_at(pos)
		if victim.is_empty():
			continue
		if not _skill_affects(caster, victim, skill):
			continue
		var hit := _resolve_skill_on(caster_id, String(victim["id"]), skill, rng)
		hits.append(hit)
		log_bits.append(String(hit.get("summary", "")))
		caster = get_unit(caster_id)
	_apply_positional(caster_id, skill, target_pos, aoe)
	caster = get_unit(caster_id)
	caster["has_acted"] = true
	caster["has_moved"] = true
	units[caster_id] = caster
	var summary := "%s used %s" % [caster.get("display_name", caster_id), skill.display_name]
	if log_bits.size() > 0:
		summary += ": " + "; ".join(log_bits)
	else:
		summary += "."
	log_event(summary)
	return {
		"ok": true,
		"skill_id": skill_id,
		"sp_cost": skill.sp_cost,
		"aoe": aoe,
		"hits": hits,
		"summary": summary,
		"caster_sp": caster["sp"],
	}


func try_lift(lifter_id: String, target_id: String) -> bool:
	var lifter := get_unit(lifter_id)
	var target := get_unit(target_id)
	if not CombatRules.can_lift(lifter, target):
		return false
	lifter["lifted_id"] = target_id
	target["lifted_by"] = lifter_id
	units[lifter_id] = lifter
	units[target_id] = target
	mode = "throw"
	return true


func try_throw(lifter_id: String, dest: Vector2i) -> Dictionary:
	var lifter := get_unit(lifter_id)
	if lifter.is_empty() or String(lifter.get("lifted_id", "")) == "":
		return {"ok": false, "reason": "not_lifting"}
	var tiles := CombatRules.throw_tiles(lifter["pos"], int(lifter["throw_range"]), width, height, occupants())
	if dest not in tiles:
		return {"ok": false, "reason": "range"}
	var thrown_id := String(lifter["lifted_id"])
	var thrown := get_unit(thrown_id)
	thrown["pos"] = dest
	thrown["lifted_by"] = ""
	lifter["lifted_id"] = ""
	lifter["has_acted"] = true
	lifter["has_moved"] = true
	units[thrown_id] = thrown
	units[lifter_id] = lifter
	mode = "idle"
	var explosion := {}
	if String(thrown.get("class_id", "")) == "prinny":
		explosion = _explode_prinny(thrown_id)
	return {"ok": true, "thrown_id": thrown_id, "dest": dest, "explosion": explosion}


func _explode_prinny(prinny_id: String) -> Dictionary:
	var prinny := get_unit(prinny_id)
	var dmg := CombatRules.prinny_explosion_damage(prinny)
	var tiles := CombatRules.explosion_tiles(prinny["pos"], 2, width, height)
	var hits: Array = []
	for pos in tiles:
		var victim := unit_at(pos)
		if victim.is_empty():
			continue
		if String(victim["id"]) == prinny_id:
			continue
		victim = CombatRules.apply_damage(victim, dmg)
		units[victim["id"]] = victim
		hits.append({"id": victim["id"], "damage": dmg, "hp": victim["hp"]})
	prinny["hp"] = 0
	prinny["alive"] = false
	units[prinny_id] = prinny
	return {"damage": dmg, "tiles": tiles, "hits": hits}


func wait_unit(id: String) -> void:
	var u := get_unit(id)
	if u.is_empty():
		return
	u["has_acted"] = true
	u["has_moved"] = true
	units[id] = u


func end_phase() -> void:
	phase = TEAM_ENEMY if phase == TEAM_PLAYER else TEAM_PLAYER
	for id in units.keys():
		var u: Dictionary = units[id]
		if int(u.get("hp", 0)) <= 0:
			continue
		u = CombatRules.tick_status(u)
		if int(u.get("team", -1)) == phase:
			u["has_moved"] = false
			u["has_acted"] = false
			u["pre_move_pos"] = u["pos"]
			if "paralysis" in u.get("ailments", []) or "sleep" in u.get("ailments", []):
				u["has_acted"] = true
				u["has_moved"] = true
		units[id] = u
	selected_id = ""
	mode = "idle"
	pending_skill_id = ""


func clear_units() -> void:
	units.clear()
	selected_id = ""
	mode = "idle"
	next_id = 1
	pending_skill_id = ""


func log_event(text: String) -> void:
	combat_log.append(text)
	if combat_log.size() > 40:
		combat_log.pop_front()


func _skill_affects(caster: Dictionary, target: Dictionary, skill: SkillData) -> bool:
	var same_team := int(caster.get("team", 0)) == int(target.get("team", 1))
	match skill.target_type:
		"enemy":
			return not same_team
		"ally":
			return same_team
		"self":
			return String(target.get("id", "")) == String(caster.get("id", ""))
		_:
			return true


func _resolve_skill_on(caster_id: String, target_id: String, skill: SkillData, rng: RandomNumberGenerator) -> Dictionary:
	var caster := get_unit(caster_id)
	var target := get_unit(target_id)
	var hit := {"id": target_id, "name": target.get("display_name", target_id)}
	var bits: Array[String] = []
	if skill.restores_hp():
		var heal := CombatRules.compute_heal(caster, skill)
		target = CombatRules.apply_heal(target, heal)
		hit["heal"] = heal
		bits.append("%s +%d HP" % [target.get("display_name", target_id), heal])
	elif skill.is_damaging() or skill.power_percent > 0:
		var dmg := CombatRules.compute_skill_damage(caster, target, skill, false, rng)
		target = CombatRules.apply_damage(target, int(dmg["damage"]))
		hit["damage"] = dmg["damage"]
		hit["crit"] = dmg["crit"]
		hit["hp"] = target["hp"]
		bits.append("%s %d dmg%s" % [target.get("display_name", target_id), int(dmg["damage"]), " CRIT" if dmg["crit"] else ""])
	if skill.cures_ailments():
		target = CombatRules.cure_ailments(target)
		hit["cured"] = true
		bits.append("%s cured" % target.get("display_name", target_id))
	for effect in skill.effects:
		var mod := CombatRules.parse_stat_mod(String(effect))
		if not mod.is_empty():
			target = CombatRules.apply_buff(target, String(mod["stat"]), int(mod["percent"]))
			bits.append("%s %s %+d%%" % [target.get("display_name", target_id), mod["stat"], int(mod["percent"])])
			continue
		var ail := CombatRules.parse_ailment(String(effect))
		if not ail.is_empty():
			var chance := int(ail.get("chance", 100))
			var applied := rng == null or rng.randi_range(1, 100) <= chance
			if applied:
				target = CombatRules.apply_ailment(target, String(ail["ailment"]))
				bits.append("%s %s" % [target.get("display_name", target_id), ail["ailment"]])
			else:
				bits.append("%s resisted %s" % [target.get("display_name", target_id), ail["ailment"]])
	units[target_id] = target
	hit["summary"] = ", ".join(bits) if bits.size() > 0 else String(target.get("display_name", target_id))
	hit["hp"] = target.get("hp", 0)
	hit["defeated"] = int(target.get("hp", 0)) <= 0
	return hit


func _apply_positional(caster_id: String, skill: SkillData, target_pos: Vector2i, aoe: Array[Vector2i]) -> void:
	var caster := get_unit(caster_id)
	if caster.is_empty():
		return
	var facing := SkillTargeting.facing_dir(caster["pos"], target_pos)
	for effect in skill.effects:
		var text := String(effect)
		if text.begins_with("push_"):
			var dist := int(text.substr(5))
			for pos in aoe:
				var victim := unit_at(pos)
				if victim.is_empty() or String(victim["id"]) == caster_id:
					continue
				var dest := CombatRules.push_destination(victim["pos"], facing, dist, width, height, occupants(), String(victim["id"]))
				victim["pos"] = dest
				units[victim["id"]] = victim
		elif text == "move_target_behind_user":
			var victim := unit_at(target_pos)
			if victim.is_empty():
				continue
			var behind: Vector2i = caster["pos"] - facing
			if Pathfinder.in_bounds(behind, width, height) and unit_at(behind).is_empty():
				victim["pos"] = behind
				units[victim["id"]] = victim
		elif text == "warp_to_panel":
			if unit_at(target_pos).is_empty() or target_pos == caster["pos"]:
				caster["pos"] = target_pos
				units[caster_id] = caster
		elif text == "requires_free_panel_behind":
			pass
