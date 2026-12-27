class_name CombatRules
extends RefCounted

const TEAM_PLAYER := 0
const TEAM_ENEMY := 1

const CARDINALS: Array[Vector2i] = [
	Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)
]

const AILMENT_FROM_EFFECT := {
	"PSN": "poison",
	"SLP": "sleep",
	"PRZ": "paralysis",
	"AMN": "deprave",
	"CHM": "charm",
}


static func uses_magic(weapon_forte: String) -> bool:
	return weapon_forte in ["Staff", "Monster Magical"]


static func attack_range_for(data: UnitClassData) -> int:
	return maxi(1, data.attack_range)


static func can_attack(attacker: Dictionary, target: Dictionary) -> bool:
	if attacker.is_empty() or target.is_empty():
		return false
	if int(attacker.get("team", 0)) == int(target.get("team", 1)):
		return false
	if int(attacker.get("hp", 0)) <= 0 or int(target.get("hp", 0)) <= 0:
		return false
	var dist := Pathfinder.manhattan(attacker["pos"], target["pos"])
	var rng := int(attacker.get("attack_range", 1))
	return dist >= 1 and dist <= rng


static func hit_chance(attacker: Dictionary, target: Dictionary) -> int:
	var hit := Equipment.buffed_stat(attacker, "hit")
	var spd := Equipment.buffed_stat(target, "spd")
	return clampi(70 + (hit - spd) * 3, 35, 99)


static func compute_damage(attacker: Dictionary, target: Dictionary, force_crit: bool = false, rng: RandomNumberGenerator = null) -> Dictionary:
	var weapon_type := String(attacker.get("weapon_type", ""))
	if weapon_type == "":
		weapon_type = "staff" if uses_magic(String(attacker.get("weapon_forte", "Sword"))) else "sword"
	var magical := weapon_type == "monster_mag"
	var offense := Equipment.offense_stat(attacker, weapon_type, magical)
	var defense := Equipment.buffed_stat(target, "res" if magical else "def")
	var raw := float(offense) * 1.35 - float(defense) * 0.55
	var dmg := maxi(1, int(round(raw)))
	dmg = apply_resist(dmg, target, "none", weapon_type, magical)
	var crit_rate := int(attacker.get("critical_rate", 5))
	var crit := force_crit
	if not crit and rng != null:
		crit = rng.randi_range(1, 100) <= crit_rate
	if crit:
		dmg = int(round(float(dmg) * 1.5))
	return {"damage": dmg, "crit": crit, "magical": magical, "weapon_type": weapon_type}


static func compute_skill_damage(
	attacker: Dictionary,
	target: Dictionary,
	skill: SkillData,
	force_crit: bool = false,
	rng: RandomNumberGenerator = null
) -> Dictionary:
	var magical := skill.stat_scaling in ["int", "res"] or skill.element != "none" or skill.is_spell()
	if skill.stat_scaling == "weapon_stat" and String(attacker.get("weapon_type", "")) not in ["staff", "monster_mag"]:
		magical = skill.element != "none"
	var offense := Equipment.skill_offense(attacker, skill)
	var defense := Equipment.buffed_stat(target, "res" if magical else "def")
	var power := maxi(1, skill.power_percent)
	var raw := float(offense) * float(power) / 100.0 * 1.15 - float(defense) * 0.45
	var dmg := maxi(1, int(round(raw)))
	var weapon_type := String(attacker.get("weapon_type", ""))
	dmg = apply_resist(dmg, target, skill.element, weapon_type, magical)
	var crit_rate := int(attacker.get("critical_rate", 5))
	var crit := force_crit
	if not crit and rng != null:
		crit = rng.randi_range(1, 100) <= crit_rate
	if crit:
		dmg = int(round(float(dmg) * 1.5))
	return {"damage": dmg, "crit": crit, "magical": magical}


static func compute_heal(caster: Dictionary, skill: SkillData) -> int:
	var res := Equipment.buffed_stat(caster, "res")
	var power := skill.power_percent if skill.power_percent > 0 else 100
	return maxi(1, int(round(float(res) * float(power) / 100.0)))


static func apply_resist(damage: int, target: Dictionary, element: String, weapon_type: String, magical: bool) -> int:
	var mult := 1.0
	if element != "" and element != "none":
		var eres: Dictionary = target.get("elemental_resist", {})
		mult *= 1.0 - float(eres.get(element, 0)) / 100.0
	if not magical:
		var wres: Dictionary = target.get("weapon_resist", {})
		var key := weapon_type
		if weapon_type in ["monster_phys", "monster_mag"]:
			key = "monster"
		mult *= 1.0 - float(wres.get(key, 0)) / 100.0
	return maxi(1, int(round(float(damage) * maxf(0.05, mult))))


static func apply_damage(target: Dictionary, amount: int) -> Dictionary:
	var hp := maxi(0, int(target.get("hp", 0)) - amount)
	target["hp"] = hp
	target["alive"] = hp > 0
	if hp > 0:
		_wake_if_slept(target)
	return target


static func apply_heal(target: Dictionary, amount: int) -> Dictionary:
	var hp := mini(int(target.get("max_hp", 1)), int(target.get("hp", 0)) + amount)
	target["hp"] = hp
	target["alive"] = hp > 0
	return target


static func parse_stat_mod(effect: String) -> Dictionary:
	var text := effect.strip_edges()
	var upper := text.to_upper()
	var stat_map := {
		"ATK": "atk", "DEF": "def", "INT": "int_stat", "RES": "res", "HIT": "hit", "SPD": "spd"
	}
	for label in stat_map.keys():
		if upper.begins_with(label + " ") or upper.begins_with("DEBUFF " + label):
			var pct := _extract_percent(text)
			if text.find("-") != -1:
				pct = -absi(pct)
			elif text.find("+") != -1:
				pct = absi(pct)
			return {"stat": stat_map[label], "percent": pct}
	return {}


static func parse_ailment(effect: String) -> Dictionary:
	var upper := effect.strip_edges().to_upper()
	for code in AILMENT_FROM_EFFECT.keys():
		if upper.begins_with(code):
			return {"ailment": AILMENT_FROM_EFFECT[code], "chance": _extract_percent(effect)}
	return {}


static func apply_buff(target: Dictionary, stat: String, percent: int, turns: int = 3) -> Dictionary:
	var buffs: Dictionary = target.get("buffs", {})
	buffs[stat] = int(buffs.get(stat, 0)) + percent
	target["buffs"] = buffs
	target["buff_turns"] = maxi(int(target.get("buff_turns", 0)), turns)
	return target


static func apply_ailment(target: Dictionary, ailment: String) -> Dictionary:
	var ailments: Array = target.get("ailments", [])
	if ailment != "" and ailment not in ailments:
		ailments.append(ailment)
	target["ailments"] = ailments
	return target


static func cure_ailments(target: Dictionary) -> Dictionary:
	target["ailments"] = []
	return target


static func tick_status(unit: Dictionary) -> Dictionary:
	var turns := int(unit.get("buff_turns", 0))
	if turns > 0:
		turns -= 1
		unit["buff_turns"] = turns
		if turns <= 0:
			unit["buffs"] = {}
	var ailments: Array = unit.get("ailments", [])
	if "poison" in ailments and int(unit.get("hp", 0)) > 0:
		var tick := maxi(1, int(int(unit.get("max_hp", 1)) * 0.1))
		unit = apply_damage(unit, tick)
		unit["poison_tick"] = tick
	return unit


static func can_lift(lifter: Dictionary, target: Dictionary) -> bool:
	if lifter.is_empty() or target.is_empty():
		return false
	if not bool(lifter.get("can_lift", lifter.get("humanoid", false))):
		return false
	if bool(lifter.get("has_acted", false)):
		return false
	if lifter.get("lifted_id", "") != "":
		return false
	if Pathfinder.manhattan(lifter["pos"], target["pos"]) != 1:
		return false
	if int(target.get("hp", 0)) <= 0:
		return false
	return true


static func throw_tiles(origin: Vector2i, throw_range: int, width: int, height: int, occupants: Dictionary) -> Array[Vector2i]:
	var tiles: Array[Vector2i] = []
	for dir in CARDINALS:
		for dist in range(1, throw_range + 1):
			var pos: Vector2i = origin + dir * dist
			if not Pathfinder.in_bounds(pos, width, height):
				break
			if occupants.has(pos):
				break
			tiles.append(pos)
	return tiles


static func explosion_tiles(center: Vector2i, radius: int, width: int, height: int) -> Array[Vector2i]:
	var tiles: Array[Vector2i] = []
	for y in range(center.y - radius, center.y + radius + 1):
		for x in range(center.x - radius, center.x + radius + 1):
			var pos := Vector2i(x, y)
			if not Pathfinder.in_bounds(pos, width, height):
				continue
			if Pathfinder.manhattan(center, pos) <= radius:
				tiles.append(pos)
	return tiles


static func prinny_explosion_damage(prinny: Dictionary) -> int:
	return maxi(1, int(int(prinny.get("hp", 1)) * 0.5))


static func push_destination(origin: Vector2i, direction: Vector2i, distance: int, width: int, height: int, occupants: Dictionary, mover_id: String) -> Vector2i:
	var pos := origin
	for _i in distance:
		var nxt: Vector2i = pos + direction
		if not Pathfinder.in_bounds(nxt, width, height):
			break
		if occupants.has(nxt) and String(occupants[nxt].get("id", "")) != mover_id:
			break
		pos = nxt
	return pos


static func _extract_percent(text: String) -> int:
	var digits := ""
	for i in text.length():
		var ch := text[i]
		if ch >= "0" and ch <= "9":
			digits += ch
		elif digits != "":
			break
	return int(digits) if digits != "" else 0


static func _wake_if_slept(target: Dictionary) -> void:
	var ailments: Array = target.get("ailments", [])
	if "sleep" in ailments:
		ailments.erase("sleep")
		target["ailments"] = ailments
