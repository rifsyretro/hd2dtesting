class_name UnitClassData
extends Resource

enum Category { HUMANOID, MONSTER, UNIQUE }

@export var id: String = ""
@export var display_name: String = ""
@export var category: Category = Category.HUMANOID
@export var role_summary: String = ""
@export var tier_names: PackedStringArray = PackedStringArray()
@export var tier_palettes: Array = []
@export var hp: int = 1
@export var sp: int = 1
@export var atk: int = 1
@export var def: int = 1
@export var int_stat: int = 1
@export var res: int = 1
@export var hit: int = 1
@export var spd: int = 1
@export var move_range: int = 4
@export var jump_height: int = 20
@export var throw_range: int = 4
@export var counter_count: int = 1
@export var critical_rate: int = 5
@export var attack_range: int = 1
@export var weapon_forte: String = "Sword"
@export var unique_evility_name: String = ""
@export var unique_evility_desc: String = ""
@export var flying: bool = false
@export var portrait_path: String = ""
@export var tier_stats: Array = []


func category_name() -> String:
	match category:
		Category.MONSTER:
			return "MONSTER"
		Category.UNIQUE:
			return "UNIQUE"
		_:
			return "HUMANOID"


func is_humanoid() -> bool:
	return category == Category.HUMANOID


func is_unique() -> bool:
	return category == Category.UNIQUE


func is_monster() -> bool:
	return category == Category.MONSTER


func can_lift() -> bool:
	return category != Category.MONSTER


func has_portrait() -> bool:
	return portrait_path.strip_edges() != ""


func tier_name(tier: int) -> String:
	var idx := clampi(tier, 1, 6) - 1
	if idx < tier_names.size():
		return String(tier_names[idx])
	return display_name


func palette_for_tier(tier: int) -> Array:
	var idx := clampi(tier, 1, 6) - 1
	if idx < tier_palettes.size():
		return tier_palettes[idx]
	return ["#3d6fd6", "#d4a24a", "#c43c4a", "#4a3020", "#f0c8a0"]


func stats_for_tier(tier: int) -> Dictionary:
	var idx := clampi(tier, 1, 6) - 1
	if idx < tier_stats.size() and typeof(tier_stats[idx]) == TYPE_DICTIONARY:
		return tier_stats[idx]
	return {
		"hp": hp, "sp": sp, "atk": atk, "def": def,
		"int_stat": int_stat, "res": res, "hit": hit, "spd": spd,
		"critical_rate": critical_rate,
	}


static func category_from_string(value: String) -> Category:
	match value.strip_edges().to_upper():
		"MONSTER":
			return Category.MONSTER
		"UNIQUE":
			return Category.UNIQUE
		_:
			return Category.HUMANOID


static func from_dict(data: Dictionary) -> UnitClassData:
	var res := UnitClassData.new()
	res.id = String(data.get("id", ""))
	res.display_name = String(data.get("display_name", ""))
	res.category = category_from_string(String(data.get("category", "HUMANOID")))
	res.role_summary = String(data.get("role_summary", ""))
	res.tier_names = PackedStringArray(data.get("tier_names", []))
	res.tier_palettes = data.get("tier_palettes", [])
	res.hp = int(data.get("hp", 1))
	res.sp = int(data.get("sp", 1))
	res.atk = int(data.get("atk", 1))
	res.def = int(data.get("def", 1))
	res.int_stat = int(data.get("int_stat", 1))
	res.res = int(data.get("res", 1))
	res.hit = int(data.get("hit", 1))
	res.spd = int(data.get("spd", 1))
	res.move_range = int(data.get("move_range", 4))
	res.jump_height = int(data.get("jump_height", 20))
	res.throw_range = int(data.get("throw_range", 4))
	res.counter_count = int(data.get("counter_count", 1))
	res.critical_rate = int(data.get("critical_rate", 5))
	res.attack_range = int(data.get("attack_range", 1))
	res.weapon_forte = String(data.get("weapon_forte", "Sword"))
	res.unique_evility_name = String(data.get("unique_evility_name", ""))
	res.unique_evility_desc = String(data.get("unique_evility_desc", ""))
	res.flying = bool(data.get("flying", false))
	res.portrait_path = String(data.get("portrait_path", ""))
	res.tier_stats = data.get("tier_stats", [])
	return res
