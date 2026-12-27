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
@export var can_lift_units: bool = true
@export var magichange_weapon: String = ""
@export var aptitudes: Dictionary = {}
@export var weapon_mastery: Dictionary = {}
@export var weapon_mastery_growth: Dictionary = {}
@export var elemental_resist: Dictionary = {}
@export var weapon_resist: Dictionary = {}
@export var common_evilities: Array = []
@export var unique_skill_ids: PackedStringArray = PackedStringArray()
@export var learned_spell_ids: PackedStringArray = PackedStringArray()
@export var tier_aptitudes: Array = []
@export var tier_combat: Array = []
@export var tier_mastery: Array = []
@export var tier_mastery_growth: Array = []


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
	return can_lift_units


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


func aptitudes_for_tier(tier: int) -> Dictionary:
	var idx := clampi(tier, 1, 6) - 1
	if idx < tier_aptitudes.size() and typeof(tier_aptitudes[idx]) == TYPE_DICTIONARY:
		return tier_aptitudes[idx]
	if not aptitudes.is_empty():
		return aptitudes
	return {
		"hp": 100, "sp": 100, "atk": 100, "def": 100,
		"int": 100, "res": 100, "hit": 100, "spd": 100,
	}


func combat_for_tier(tier: int) -> Dictionary:
	var idx := clampi(tier, 1, 6) - 1
	if idx < tier_combat.size() and typeof(tier_combat[idx]) == TYPE_DICTIONARY:
		return tier_combat[idx]
	return {
		"mv": move_range, "jm": jump_height, "th": throw_range,
		"counter": counter_count, "crt": critical_rate, "range": attack_range,
	}


func mastery_for_tier(tier: int) -> Dictionary:
	var idx := clampi(tier, 1, 6) - 1
	if idx < tier_mastery.size() and typeof(tier_mastery[idx]) == TYPE_DICTIONARY:
		return tier_mastery[idx]
	return weapon_mastery


func mastery_growth_for_tier(tier: int) -> Dictionary:
	var idx := clampi(tier, 1, 6) - 1
	if idx < tier_mastery_growth.size() and typeof(tier_mastery_growth[idx]) == TYPE_DICTIONARY:
		return tier_mastery_growth[idx]
	return weapon_mastery_growth


func highest_weapon_type() -> String:
	return WeaponDatabase.starter_type_for_class(self)


static func category_from_string(value: String) -> Category:
	match value.strip_edges().to_upper():
		"MONSTER":
			return Category.MONSTER
		"UNIQUE":
			return Category.UNIQUE
		_:
			return Category.HUMANOID


static func from_dict(data: Dictionary) -> UnitClassData:
	var out := UnitClassData.new()
	out.id = String(data.get("id", data.get("class_id", "")))
	out.display_name = String(data.get("display_name", data.get("name", "")))
	out.category = category_from_string(String(data.get("category", "HUMANOID")))
	out.role_summary = String(data.get("role_summary", ""))
	out.tier_names = PackedStringArray(data.get("tier_names", data.get("tiers", [])))
	out.tier_palettes = data.get("tier_palettes", [])
	out.hp = int(data.get("hp", 1))
	out.sp = int(data.get("sp", 1))
	out.atk = int(data.get("atk", 1))
	out.def = int(data.get("def", 1))
	out.int_stat = int(data.get("int_stat", data.get("int", 1)))
	out.res = int(data.get("res", 1))
	out.hit = int(data.get("hit", 1))
	out.spd = int(data.get("spd", 1))
	out.move_range = int(data.get("move_range", 4))
	out.jump_height = int(data.get("jump_height", 20))
	out.throw_range = int(data.get("throw_range", 4))
	out.counter_count = int(data.get("counter_count", 1))
	out.critical_rate = int(data.get("critical_rate", 5))
	out.attack_range = int(data.get("attack_range", 1))
	out.weapon_forte = String(data.get("weapon_forte", "Sword"))
	out.unique_evility_name = String(data.get("unique_evility_name", ""))
	out.unique_evility_desc = String(data.get("unique_evility_desc", ""))
	out.flying = bool(data.get("flying", false))
	out.portrait_path = String(data.get("portrait_path", ""))
	out.tier_stats = data.get("tier_stats", [])
	if data.has("can_lift"):
		out.can_lift_units = bool(data.get("can_lift"))
	else:
		out.can_lift_units = out.category != Category.MONSTER
	var magichange: Variant = data.get("magichange_weapon", "")
	out.magichange_weapon = "" if magichange == null else String(magichange)
	out.aptitudes = JsonLoader.as_dict(data.get("aptitudes", {}))
	out.weapon_mastery = JsonLoader.as_dict(data.get("weapon_mastery", {}))
	out.weapon_mastery_growth = JsonLoader.as_dict(data.get("weapon_mastery_growth", {}))
	out.elemental_resist = JsonLoader.as_dict(data.get("elemental_resist", {}))
	out.weapon_resist = JsonLoader.as_dict(data.get("weapon_resist", {}))
	out.common_evilities = JsonLoader.as_array(data.get("common_evilities", []))
	out.unique_skill_ids = PackedStringArray(data.get("unique_skill_ids", []))
	out.learned_spell_ids = PackedStringArray(data.get("learned_spell_ids", []))
	out.tier_aptitudes = data.get("tier_aptitudes", [])
	out.tier_combat = data.get("tier_combat", [])
	out.tier_mastery = data.get("tier_mastery", [])
	out.tier_mastery_growth = data.get("tier_mastery_growth", [])
	return out
