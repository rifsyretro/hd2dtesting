class_name CombatRules
extends RefCounted

const TEAM_PLAYER := 0
const TEAM_ENEMY := 1

const CARDINALS: Array[Vector2i] = [
	Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)
]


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
	var hit := int(attacker.get("hit", 10))
	var spd := int(target.get("spd", 10))
	return clampi(70 + (hit - spd) * 3, 35, 99)


static func compute_damage(attacker: Dictionary, target: Dictionary, force_crit: bool = false, rng: RandomNumberGenerator = null) -> Dictionary:
	var magical := uses_magic(String(attacker.get("weapon_forte", "Sword")))
	var offense := int(attacker.get("int_stat" if magical else "atk", 10))
	var defense := int(target.get("res" if magical else "def", 10))
	var raw := offense * 1.35 - defense * 0.55
	var dmg := maxi(1, int(round(raw)))
	var crit_rate := int(attacker.get("critical_rate", 5))
	var crit := force_crit
	if not crit and rng != null:
		crit = rng.randi_range(1, 100) <= crit_rate
	if crit:
		dmg = int(round(float(dmg) * 1.5))
	return {"damage": dmg, "crit": crit, "magical": magical}


static func apply_damage(target: Dictionary, amount: int) -> Dictionary:
	var hp := maxi(0, int(target.get("hp", 0)) - amount)
	target["hp"] = hp
	target["alive"] = hp > 0
	return target


static func can_lift(lifter: Dictionary, target: Dictionary) -> bool:
	if lifter.is_empty() or target.is_empty():
		return false
	if not bool(lifter.get("humanoid", false)):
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
