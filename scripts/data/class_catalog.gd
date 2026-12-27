class_name ClassCatalog
extends RefCounted

## Data-driven registry of the playable roster: 47 Disgaea 5 Complete generic
## classes plus Unique named characters. Generic combat data is loaded from
## res://data/d5/classes_d5.json.

const DATA_PATH := "res://data/d5/classes_d5.json"

static var CLASSES: Array[Dictionary] = _build_classes()


static func _build_classes() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var parsed: Variant = JsonLoader.load_json(DATA_PATH)
	if typeof(parsed) == TYPE_DICTIONARY:
		for entry in JsonLoader.as_array(parsed.get("classes", [])):
			if typeof(entry) == TYPE_DICTIONARY:
				out.append(_from_d5(entry))
	out.append(_sol_badguy())
	return out


static func _from_d5(src: Dictionary) -> Dictionary:
	var class_id := String(src.get("class_id", ""))
	var category := String(src.get("category", "humanoid")).to_upper()
	var combat := JsonLoader.as_dict(src.get("combat", {}))
	var base := JsonLoader.as_dict(src.get("base_stats", {}))
	var apt := JsonLoader.as_dict(src.get("aptitudes", {}))
	var evility := JsonLoader.as_dict(src.get("unique_evility", {}))
	var progression := JsonLoader.as_array(src.get("tier_progression", []))
	var tier_names: Array = src.get("tiers", [])
	var tier_stats: Array = []
	var tier_aptitudes: Array = []
	var tier_combat: Array = []
	var tier_mastery: Array = []
	var tier_mastery_growth: Array = []
	for i in 6:
		var block: Dictionary = {}
		if i < progression.size() and typeof(progression[i]) == TYPE_DICTIONARY:
			block = progression[i]
		var stats := JsonLoader.as_dict(block.get("base_stats", base))
		var combat_i := JsonLoader.as_dict(block.get("combat", combat))
		tier_stats.append({
			"hp": int(stats.get("hp", 1)),
			"sp": int(stats.get("sp", 1)),
			"atk": int(stats.get("atk", 1)),
			"def": int(stats.get("def", 1)),
			"int_stat": int(stats.get("int", 1)),
			"res": int(stats.get("res", 1)),
			"hit": int(stats.get("hit", 1)),
			"spd": int(stats.get("spd", 1)),
			"critical_rate": int(combat_i.get("crt", combat.get("crt", 5))),
		})
		tier_aptitudes.append(JsonLoader.as_dict(block.get("aptitudes", apt)))
		tier_combat.append(combat_i)
		tier_mastery.append(JsonLoader.as_dict(block.get("weapon_mastery", src.get("weapon_mastery", {}))))
		tier_mastery_growth.append(JsonLoader.as_dict(block.get("weapon_mastery_growth", src.get("weapon_mastery_growth", {}))))
		if i < tier_names.size() and block.has("name"):
			tier_names[i] = block.get("name")
	var magichange: Variant = src.get("magichange_weapon", "")
	var mastery := JsonLoader.as_dict(src.get("weapon_mastery", {}))
	return {
		"id": class_id,
		"display_name": String(src.get("name", class_id)),
		"category": category,
		"role_summary": String(ClassVisuals.ROLE_SUMMARIES.get(class_id, "")),
		"tier_names": tier_names,
		"tier_palettes": ClassVisuals.TIER_PALETTES.get(class_id, []),
		"hp": int(base.get("hp", 1)),
		"sp": int(base.get("sp", 1)),
		"atk": int(base.get("atk", 1)),
		"def": int(base.get("def", 1)),
		"int_stat": int(base.get("int", 1)),
		"res": int(base.get("res", 1)),
		"hit": int(base.get("hit", 1)),
		"spd": int(base.get("spd", 1)),
		"move_range": int(combat.get("mv", 4)),
		"jump_height": int(combat.get("jm", 20)),
		"throw_range": int(combat.get("th", 4)),
		"counter_count": int(combat.get("counter", 1)),
		"critical_rate": int(combat.get("crt", 5)),
		"attack_range": int(combat.get("range", 1)),
		"weapon_forte": _forte_from_mastery(mastery, category),
		"unique_evility_name": String(evility.get("name", "")),
		"unique_evility_desc": String(evility.get("description", "")),
		"flying": bool(src.get("flying", false)),
		"can_lift": bool(src.get("can_lift", category != "MONSTER")),
		"magichange_weapon": "" if magichange == null else String(magichange),
		"aptitudes": apt,
		"weapon_mastery": mastery,
		"weapon_mastery_growth": JsonLoader.as_dict(src.get("weapon_mastery_growth", {})),
		"elemental_resist": JsonLoader.as_dict(src.get("elemental_resist", {})),
		"weapon_resist": JsonLoader.as_dict(src.get("weapon_resist", {})),
		"common_evilities": JsonLoader.as_array(src.get("common_evilities", [])),
		"unique_skill_ids": JsonLoader.as_array(src.get("unique_skill_ids", [])),
		"learned_spell_ids": JsonLoader.as_array(src.get("learned_spell_ids", [])),
		"tier_stats": tier_stats,
		"tier_aptitudes": tier_aptitudes,
		"tier_combat": tier_combat,
		"tier_mastery": tier_mastery,
		"tier_mastery_growth": tier_mastery_growth,
	}


static func _forte_from_mastery(mastery: Dictionary, category: String) -> String:
	if category == "MONSTER":
		var phys := String(mastery.get("monster_phys", "E"))
		var mag := String(mastery.get("monster_mag", "E"))
		var phys_r: int = int(WeaponDatabase.MASTERY_RANK.get(phys, 0))
		var mag_r: int = int(WeaponDatabase.MASTERY_RANK.get(mag, 0))
		return "Monster Magical" if mag_r > phys_r else "Monster Physical"
	var labels := {
		"fist": "Fist", "sword": "Sword", "spear": "Spear", "bow": "Bow",
		"gun": "Gun", "axe": "Axe", "staff": "Staff",
	}
	var best := "Sword"
	var best_rank := -1
	for key in ["sword", "spear", "axe", "fist", "bow", "gun", "staff"]:
		var rank: int = int(WeaponDatabase.MASTERY_RANK.get(String(mastery.get(key, "E")), 0))
		if rank > best_rank:
			best_rank = rank
			best = String(labels.get(key, "Sword"))
	return best


static func _sol_badguy() -> Dictionary:
	return {
		"id": "sol_badguy",
		"display_name": "Sol Badguy",
		"category": "UNIQUE",
		"role_summary": "Named Unique brawler with heavy HP, ATK, and SPD. Sword and fist specialist.",
		"tier_names": ["Sol Badguy", "Sol Badguy", "Sol Badguy", "Sol Badguy", "Sol Badguy", "Sol Badguy"],
		"tier_palettes": ClassVisuals.TIER_PALETTES.get("sol_badguy", []),
		"hp": 38, "sp": 12, "atk": 22, "def": 16,
		"int_stat": 10, "res": 12, "hit": 16, "spd": 18,
		"move_range": 5, "jump_height": 25, "throw_range": 4,
		"counter_count": 3, "critical_rate": 8,
		"attack_range": 1, "weapon_range_base": 1,
		"weapon_forte": "Sword / Fist",
		"unique_evility_name": "Flame of Corruption",
		"unique_evility_desc": "Increase ATK by 20% while HP is at or below 50%.",
		"flying": false,
		"can_lift": true,
		"magichange_weapon": "",
		"portrait_path": "res://assets/portraits/unique/sol_badguy.png",
		"aptitudes": {"hp": 120, "sp": 90, "atk": 125, "def": 110, "int": 80, "res": 90, "hit": 110, "spd": 120},
		"weapon_mastery": {"fist": "A", "sword": "A", "spear": "D", "bow": "E", "gun": "E", "axe": "C", "staff": "E", "armor": "C"},
		"weapon_mastery_growth": {"fist": 18, "sword": 20, "spear": 6, "bow": 3, "gun": 3, "axe": 10, "staff": 2, "armor": 10},
		"elemental_resist": {"fire": 25, "wind": 0, "ice": -25, "star": 0},
		"weapon_resist": {"fist": 10, "sword": 15, "spear": 0, "bow": 0, "gun": -10, "axe": 5, "staff": -20, "monster": 10},
		"common_evilities": [],
		"unique_skill_ids": [],
		"learned_spell_ids": [],
		"tier_stats": [
			{"hp": 38, "sp": 12, "atk": 22, "def": 16, "int_stat": 10, "res": 12, "hit": 16, "spd": 18, "critical_rate": 8},
			{"hp": 41, "sp": 13, "atk": 24, "def": 17, "int_stat": 11, "res": 13, "hit": 17, "spd": 19, "critical_rate": 8},
			{"hp": 44, "sp": 14, "atk": 26, "def": 18, "int_stat": 12, "res": 14, "hit": 18, "spd": 20, "critical_rate": 9},
			{"hp": 47, "sp": 15, "atk": 28, "def": 19, "int_stat": 13, "res": 15, "hit": 19, "spd": 21, "critical_rate": 9},
			{"hp": 50, "sp": 16, "atk": 30, "def": 20, "int_stat": 14, "res": 16, "hit": 20, "spd": 22, "critical_rate": 10},
			{"hp": 53, "sp": 17, "atk": 32, "def": 21, "int_stat": 15, "res": 17, "hit": 21, "spd": 23, "critical_rate": 10},
		],
		"tier_aptitudes": [
			{"hp": 120, "sp": 90, "atk": 125, "def": 110, "int": 80, "res": 90, "hit": 110, "spd": 120},
			{"hp": 122, "sp": 90, "atk": 128, "def": 112, "int": 82, "res": 92, "hit": 112, "spd": 122},
			{"hp": 124, "sp": 92, "atk": 130, "def": 114, "int": 84, "res": 94, "hit": 114, "spd": 124},
			{"hp": 126, "sp": 94, "atk": 132, "def": 116, "int": 86, "res": 96, "hit": 116, "spd": 126},
			{"hp": 128, "sp": 96, "atk": 135, "def": 118, "int": 88, "res": 98, "hit": 118, "spd": 128},
			{"hp": 130, "sp": 98, "atk": 140, "def": 120, "int": 90, "res": 100, "hit": 120, "spd": 130},
		],
	}
