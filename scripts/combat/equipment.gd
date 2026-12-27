class_name Equipment
extends RefCounted

## Disgaea 5 equipment math: aptitude scaling, weapon bonuses, and attack stats.

const STAT_KEYS: Array[String] = ["hp", "sp", "atk", "def", "int", "res", "hit", "spd"]


static func aptitude_bonus(weapon_stat: int, aptitude: int) -> int:
	return int(floor(float(weapon_stat) * float(aptitude) / 100.0))


static func apply_to_unit(unit: Dictionary, data: UnitClassData, weapon: WeaponData) -> Dictionary:
	if unit.is_empty() or data == null:
		return unit
	var tier := int(unit.get("tier", 1))
	var base := data.stats_for_tier(tier)
	var apt := data.aptitudes_for_tier(tier)
	var combat := data.combat_for_tier(tier)
	var wstats := weapon.stat_block() if weapon else {
		"hp": 0, "sp": 0, "atk": 0, "def": 0, "int": 0, "res": 0, "hit": 0, "spd": 0
	}
	var old_max_hp := int(unit.get("max_hp", base.get("hp", data.hp)))
	var old_max_sp := int(unit.get("max_sp", base.get("sp", data.sp)))
	var hp := int(base.get("hp", data.hp)) + aptitude_bonus(int(wstats.get("hp", 0)), int(apt.get("hp", 100)))
	var sp := int(base.get("sp", data.sp)) + aptitude_bonus(int(wstats.get("sp", 0)), int(apt.get("sp", 100)))
	unit["base_hp"] = int(base.get("hp", data.hp))
	unit["base_sp"] = int(base.get("sp", data.sp))
	unit["base_atk"] = int(base.get("atk", data.atk))
	unit["base_def"] = int(base.get("def", data.def))
	unit["base_int"] = int(base.get("int_stat", data.int_stat))
	unit["base_res"] = int(base.get("res", data.res))
	unit["base_hit"] = int(base.get("hit", data.hit))
	unit["base_spd"] = int(base.get("spd", data.spd))
	unit["aptitudes"] = apt.duplicate()
	unit["max_hp"] = maxi(1, hp)
	unit["max_sp"] = maxi(0, sp)
	unit["atk"] = int(base.get("atk", data.atk)) + aptitude_bonus(int(wstats.get("atk", 0)), int(apt.get("atk", 100)))
	unit["def"] = int(base.get("def", data.def)) + aptitude_bonus(int(wstats.get("def", 0)), int(apt.get("def", 100)))
	unit["int_stat"] = int(base.get("int_stat", data.int_stat)) + aptitude_bonus(int(wstats.get("int", 0)), int(apt.get("int", 100)))
	unit["res"] = int(base.get("res", data.res)) + aptitude_bonus(int(wstats.get("res", 0)), int(apt.get("res", 100)))
	unit["hit"] = int(base.get("hit", data.hit)) + aptitude_bonus(int(wstats.get("hit", 0)), int(apt.get("hit", 100)))
	unit["spd"] = int(base.get("spd", data.spd)) + aptitude_bonus(int(wstats.get("spd", 0)), int(apt.get("spd", 100)))
	unit["move_range"] = int(combat.get("mv", data.move_range)) + (weapon.mv if weapon else 0)
	unit["jump_height"] = int(combat.get("jm", data.jump_height)) + (weapon.jm if weapon else 0)
	unit["throw_range"] = int(combat.get("th", data.throw_range))
	unit["counter_count"] = int(combat.get("counter", data.counter_count))
	unit["critical_rate"] = int(base.get("critical_rate", data.critical_rate)) + (weapon.crt if weapon else 0)
	unit["class_range"] = int(combat.get("range", data.attack_range))
	unit["attack_range"] = attack_range_for(data, weapon, int(unit["class_range"]))
	unit["equipped_weapon_id"] = weapon.id if weapon else ""
	unit["weapon_type"] = weapon.weapon_type if weapon else ""
	unit["weapon_name"] = weapon.display_name if weapon else "Unarmed"
	unit["weapon_rank"] = weapon.rank if weapon else 0
	unit["spell_range_bonus"] = spell_range_bonus(weapon)
	if not unit.has("hp") or int(unit.get("hp", 0)) <= 0:
		unit["hp"] = unit["max_hp"]
	else:
		var delta_hp := int(unit["max_hp"]) - old_max_hp
		unit["hp"] = clampi(int(unit.get("hp", unit["max_hp"])) + delta_hp, 1 if int(unit.get("alive", true)) else 0, int(unit["max_hp"]))
		if int(unit.get("hp", 0)) <= 0 and bool(unit.get("alive", true)):
			unit["hp"] = 1
	if not unit.has("sp"):
		unit["sp"] = unit["max_sp"]
	else:
		var delta_sp := int(unit["max_sp"]) - old_max_sp
		unit["sp"] = clampi(int(unit.get("sp", unit["max_sp"])) + delta_sp, 0, int(unit["max_sp"]))
	unit["elemental_resist"] = data.elemental_resist.duplicate()
	unit["weapon_resist"] = data.weapon_resist.duplicate()
	unit["weapon_mastery"] = data.mastery_for_tier(tier).duplicate()
	unit["weapon_mastery_growth"] = data.mastery_growth_for_tier(tier).duplicate()
	unit["common_evilities"] = data.common_evilities.duplicate()
	unit["unique_skill_ids"] = Array(data.unique_skill_ids)
	unit["learned_spell_ids"] = Array(data.learned_spell_ids)
	unit["magichange_weapon"] = data.magichange_weapon
	unit["can_lift"] = data.can_lift()
	_apply_buffs_preview(unit)
	return unit


static func attack_range_for(data: UnitClassData, weapon: WeaponData, class_range: int) -> int:
	var weapon_range := weapon.attack_range if weapon else 1
	if data and data.is_monster():
		return maxi(1, maxi(class_range, weapon_range))
	return maxi(1, weapon_range)


static func spell_range_bonus(weapon: WeaponData) -> int:
	if weapon == null:
		return 0
	if weapon.weapon_type in ["staff", "monster_mag"]:
		return 1
	return 0


static func offense_stat(unit: Dictionary, weapon_type: String, magical: bool = false) -> int:
	var atk := buffed_stat(unit, "atk")
	var hit := buffed_stat(unit, "hit")
	var spd := buffed_stat(unit, "spd")
	var intel := buffed_stat(unit, "int_stat")
	if magical:
		return intel
	match weapon_type:
		"fist":
			return int(floor(float(atk + spd) / 2.0))
		"bow":
			return int(floor(float(atk + hit) / 2.0))
		"gun":
			return int(floor(float(hit + spd) / 2.0))
		"monster_mag":
			return intel
		"staff":
			return atk
		_:
			return atk


static func skill_offense(unit: Dictionary, skill: SkillData) -> int:
	var scaling := skill.stat_scaling
	match scaling:
		"atk":
			return buffed_stat(unit, "atk")
		"int":
			return buffed_stat(unit, "int_stat")
		"res":
			return buffed_stat(unit, "res")
		"def":
			return buffed_stat(unit, "def")
		"atk_spd":
			return int(floor(float(buffed_stat(unit, "atk") + buffed_stat(unit, "spd")) / 2.0))
		"atk_hit":
			return int(floor(float(buffed_stat(unit, "atk") + buffed_stat(unit, "hit")) / 2.0))
		"hit_spd":
			return int(floor(float(buffed_stat(unit, "hit") + buffed_stat(unit, "spd")) / 2.0))
		"weapon_stat":
			var magical := skill.element != "none" or skill.is_spell()
			return offense_stat(unit, String(unit.get("weapon_type", "sword")), magical and String(unit.get("weapon_type", "")) in ["staff", "monster_mag"])
		_:
			return buffed_stat(unit, "atk")


static func buffed_stat(unit: Dictionary, key: String) -> int:
	var base := int(unit.get(key, 0))
	var buffs: Dictionary = unit.get("buffs", {})
	var pct := int(buffs.get(key, 0))
	if key == "int_stat":
		pct = int(buffs.get("int_stat", buffs.get("int", 0)))
	return maxi(0, int(floor(float(base) * float(100 + pct) / 100.0)))


static func _apply_buffs_preview(unit: Dictionary) -> void:
	if not unit.has("buffs"):
		unit["buffs"] = {}
	if not unit.has("buff_turns"):
		unit["buff_turns"] = 0
	if not unit.has("ailments"):
		unit["ailments"] = []
