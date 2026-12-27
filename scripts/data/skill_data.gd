class_name SkillData
extends Resource

@export var id: String = ""
@export var display_name: String = ""
@export var category: String = ""
@export var subcategory: String = ""
@export var weapon_type: String = ""
@export var class_id: String = ""
@export var mastery_required: int = 0
@export var learn_method: String = ""
@export var learn_level: int = 0
@export var sp_cost: int = 0
@export var power_grade: String = ""
@export var power_percent: int = 0
@export var stat_scaling: String = "none"
@export var element: String = "none"
@export var skill_range: int = 1
@export var range_type: String = "fixed"
@export var height_up: int = 12
@export var height_down: int = 12
@export var aoe_shape: String = "single"
@export var aoe_tiles: Array = []
@export var target_type: String = "enemy"
@export var effects: PackedStringArray = PackedStringArray()
@export var description: String = ""


func is_damaging() -> bool:
	return power_percent > 0 and stat_scaling != "none" and not restores_hp()


func restores_hp() -> bool:
	return "restore_hp" in effects


func cures_ailments() -> bool:
	return "cure_ailments" in effects


func is_spell() -> bool:
	return category == "magic" or range_type == "variable_spell"


static func from_dict(data: Dictionary) -> SkillData:
	var s := SkillData.new()
	s.id = String(data.get("id", ""))
	s.display_name = String(data.get("name", ""))
	s.category = String(data.get("category", ""))
	s.subcategory = String(data.get("subcategory", ""))
	var wt: Variant = data.get("weapon_type", "")
	s.weapon_type = "" if wt == null else String(wt)
	var cid: Variant = data.get("class_id", "")
	s.class_id = "" if cid == null else String(cid)
	s.mastery_required = JsonLoader.as_int(data.get("mastery_required", 0), 0)
	var method: Variant = data.get("learn_method", "")
	s.learn_method = "" if method == null else String(method)
	s.learn_level = JsonLoader.as_int(data.get("learn_level", 0), 0)
	s.sp_cost = JsonLoader.as_int(data.get("sp_cost", 0), 0)
	var grade: Variant = data.get("power_grade", "")
	s.power_grade = "" if grade == null else String(grade)
	s.power_percent = JsonLoader.as_int(data.get("power_percent", 0), 0)
	var scaling: Variant = data.get("stat_scaling", "none")
	s.stat_scaling = "none" if scaling == null else String(scaling)
	var elem: Variant = data.get("element", "none")
	s.element = "none" if elem == null else String(elem)
	s.skill_range = JsonLoader.as_int(data.get("range", 1), 1)
	s.range_type = String(data.get("range_type", "fixed"))
	s.height_up = JsonLoader.as_int(data.get("height_up", 99), 99)
	s.height_down = JsonLoader.as_int(data.get("height_down", 99), 99)
	s.aoe_shape = String(data.get("aoe_shape", "single"))
	s.aoe_tiles = []
	for tile in JsonLoader.as_array(data.get("aoe_tiles", [])):
		if typeof(tile) == TYPE_ARRAY and tile.size() >= 2:
			s.aoe_tiles.append(Vector2i(JsonLoader.as_int(tile[0]), JsonLoader.as_int(tile[1])))
		elif typeof(tile) == TYPE_VECTOR2I:
			s.aoe_tiles.append(tile)
	s.target_type = String(data.get("target_type", "enemy"))
	s.effects = PackedStringArray(data.get("effects", []))
	s.description = String(data.get("description", ""))
	return s
