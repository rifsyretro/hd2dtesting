class_name SkillDatabase
extends RefCounted

## Loads all 234 Disgaea 5 weapon, magic, and class unique skills.

const DATA_PATH := "res://data/d5/skills_d5.json"

static var _loaded: bool = false
static var _by_id: Dictionary = {}
static var _all: Array[SkillData] = []
static var _weapon_skills: Dictionary = {}
static var _class_skills: Dictionary = {}


static func ensure_loaded() -> void:
	if _loaded and not _all.is_empty():
		return
	reload()


static func reload() -> void:
	_by_id.clear()
	_all.clear()
	_weapon_skills.clear()
	_class_skills.clear()
	var parsed: Variant = JsonLoader.load_json(DATA_PATH)
	if typeof(parsed) != TYPE_DICTIONARY:
		_loaded = true
		return
	for entry in JsonLoader.as_array(parsed.get("skills", [])):
		if typeof(entry) != TYPE_DICTIONARY:
			continue
		var skill := SkillData.from_dict(entry)
		if skill == null or skill.id == "":
			continue
		_by_id[skill.id] = skill
		_all.append(skill)
		if skill.category == "weapon" and skill.weapon_type != "":
			if not _weapon_skills.has(skill.weapon_type):
				_weapon_skills[skill.weapon_type] = []
			_weapon_skills[skill.weapon_type].append(skill)
		if skill.class_id != "":
			if not _class_skills.has(skill.class_id):
				_class_skills[skill.class_id] = []
			_class_skills[skill.class_id].append(skill)
	_loaded = true


static func all_skills() -> Array[SkillData]:
	ensure_loaded()
	return _all


static func count() -> int:
	return all_skills().size()


static func get_skill(skill_id: String) -> SkillData:
	ensure_loaded()
	return _by_id.get(skill_id, null)


static func weapon_skills(weapon_type: String) -> Array:
	ensure_loaded()
	return _weapon_skills.get(weapon_type, [])


static func skills_for_unit(unit: Dictionary, data: UnitClassData) -> Array[SkillData]:
	ensure_loaded()
	var out: Array[SkillData] = []
	var seen := {}
	var weapon_type := String(unit.get("weapon_type", ""))
	if weapon_type == "":
		var weapon := WeaponDatabase.get_weapon(String(unit.get("equipped_weapon_id", "")))
		if weapon:
			weapon_type = weapon.weapon_type
	for skill in weapon_skills(weapon_type):
		if seen.has(skill.id):
			continue
		seen[skill.id] = true
		out.append(skill)
	if data:
		for skill_id in data.unique_skill_ids:
			var skill := get_skill(String(skill_id))
			if skill and not seen.has(skill.id):
				seen[skill.id] = true
				out.append(skill)
		for spell_id in data.learned_spell_ids:
			var spell := get_skill(String(spell_id))
			if spell and not seen.has(spell.id):
				seen[spell.id] = true
				out.append(spell)
	return out


static func count_by_category(category: String) -> int:
	var n := 0
	for skill in all_skills():
		if skill.category == category:
			n += 1
	return n
