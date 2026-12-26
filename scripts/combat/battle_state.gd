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
var mode: String = "idle" ## idle, move, attack, lift, throw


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
	if not Pathfinder.in_bounds(pos, width, height):
		return {}
	if not unit_at(pos).is_empty():
		return {}
	var stats := data.stats_for_tier(tier)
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
		"move_range": data.move_range,
		"jump_height": data.jump_height,
		"throw_range": data.throw_range,
		"counter_count": data.counter_count,
		"critical_rate": int(stats.get("critical_rate", data.critical_rate)),
		"attack_range": data.attack_range,
		"weapon_forte": data.weapon_forte,
		"evility_name": data.unique_evility_name,
		"evility_desc": data.unique_evility_desc,
		"flying": data.flying,
		"has_moved": false,
		"has_acted": false,
		"lifted_id": "",
		"lifted_by": "",
		"alive": true,
	}
	units[id] = unit
	return unit


func get_unit(id: String) -> Dictionary:
	return units.get(id, {})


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
	return result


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
		if int(u.get("team", -1)) == phase:
			u["has_moved"] = false
			u["has_acted"] = false
			u["pre_move_pos"] = u["pos"]
			units[id] = u
	selected_id = ""
	mode = "idle"


func clear_units() -> void:
	units.clear()
	selected_id = ""
	mode = "idle"
	next_id = 1
