class_name WeaponDatabase
extends RefCounted

## Loads all 9 Disgaea 5 weapon categories and 378 weapon items.

const DATA_PATH := "res://data/d5/weapons_d5.json"
const HUMANOID_TYPES: Array[String] = ["fist", "sword", "spear", "bow", "gun", "axe", "staff"]
const MONSTER_TYPES: Array[String] = ["monster_phys", "monster_mag"]
const ALL_TYPES: Array[String] = ["fist", "sword", "spear", "bow", "gun", "axe", "staff", "monster_phys", "monster_mag"]
const MASTERY_RANK := {"S": 8, "A": 7, "B": 6, "C": 5, "D": 4, "E": 3, "F": 2, "G": 1}

static var _loaded: bool = false
static var _types: Dictionary = {}
static var _by_id: Dictionary = {}
static var _all: Array[WeaponData] = []
static var _by_type: Dictionary = {}


static func ensure_loaded() -> void:
	if _loaded and not _all.is_empty():
		return
	reload()


static func reload() -> void:
	_types.clear()
	_by_id.clear()
	_all.clear()
	_by_type.clear()
	var parsed: Variant = JsonLoader.load_json(DATA_PATH)
	if typeof(parsed) != TYPE_DICTIONARY:
		_loaded = true
		return
	var root: Dictionary = parsed
	_types = JsonLoader.as_dict(root.get("weapon_types", {}))
	for type_id in ALL_TYPES:
		_by_type[type_id] = []
	for entry in JsonLoader.as_array(root.get("weapons", [])):
		if typeof(entry) != TYPE_DICTIONARY:
			continue
		var weapon := WeaponData.from_dict(entry)
		_by_id[weapon.id] = weapon
		_all.append(weapon)
		if not _by_type.has(weapon.weapon_type):
			_by_type[weapon.weapon_type] = []
		_by_type[weapon.weapon_type].append(weapon)
	_loaded = true


static func all_weapons() -> Array[WeaponData]:
	ensure_loaded()
	return _all


static func count() -> int:
	return all_weapons().size()


static func get_weapon(weapon_id: String) -> WeaponData:
	ensure_loaded()
	return _by_id.get(weapon_id, null)


static func type_info(weapon_type: String) -> Dictionary:
	ensure_loaded()
	return JsonLoader.as_dict(_types.get(weapon_type, {}))


static func weapons_of_type(weapon_type: String) -> Array:
	ensure_loaded()
	return _by_type.get(weapon_type, [])


static func rank1(weapon_type: String) -> WeaponData:
	for weapon in weapons_of_type(weapon_type):
		if weapon.rank == 1:
			return weapon
	return null


static func compatible_types(data: UnitClassData) -> Array[String]:
	if data == null:
		return HUMANOID_TYPES.duplicate()
	if data.is_monster():
		return MONSTER_TYPES.duplicate()
	if data.is_unique() and data.id == "sol_badguy":
		return ["sword", "fist"]
	return HUMANOID_TYPES.duplicate()


static func can_equip(data: UnitClassData, weapon: WeaponData) -> bool:
	if data == null or weapon == null:
		return false
	return weapon.weapon_type in compatible_types(data)


static func starter_type_for_class(data: UnitClassData) -> String:
	if data == null:
		return "sword"
	if data.is_unique() and data.id == "sol_badguy":
		return "sword"
	var types := compatible_types(data)
	var mastery := data.weapon_mastery
	var growth := data.weapon_mastery_growth
	var best_type := types[0] if types.size() > 0 else "sword"
	var best_rank := -1
	var best_growth := -1
	for weapon_type in types:
		var letter := String(mastery.get(weapon_type, "E"))
		var rank: int = int(MASTERY_RANK.get(letter, 0))
		var grow: int = int(growth.get(weapon_type, 0))
		if rank > best_rank or (rank == best_rank and grow > best_growth):
			best_rank = rank
			best_growth = grow
			best_type = weapon_type
	return best_type


static func starter_weapon_id(data: UnitClassData) -> String:
	var weapon := rank1(starter_type_for_class(data))
	return weapon.id if weapon else ""


static func filter_weapons(weapon_type: String, rank: int, query: String = "") -> Array[WeaponData]:
	var q := query.strip_edges().to_lower()
	var out: Array[WeaponData] = []
	for weapon in all_weapons():
		if weapon_type != "" and weapon_type != "ALL" and weapon.weapon_type != weapon_type:
			continue
		if rank > 0 and weapon.rank != rank:
			continue
		if q != "" and weapon.display_name.to_lower().find(q) == -1 and weapon.id.find(q) == -1:
			continue
		out.append(weapon)
	return out
