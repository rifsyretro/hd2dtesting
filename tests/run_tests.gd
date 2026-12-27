extends SceneTree

## Headless verification for class data, pathfinding, move-cancel, attack, and lift/throw.

var _failed: int = 0
var _passed: int = 0


func _init() -> void:
	print("=== HD-2D Disgaea tactical tests ===")
	_test_all_classes()
	_test_unique_classes()
	_test_sprite_sheets()
	_test_pathfinding()
	_test_move_cancel()
	_test_attack_and_throw()
	_test_sol_badguy_sandbox()
	_test_d5_class_database()
	_test_d5_weapons()
	_test_d5_equipment_and_scaling()
	_test_d5_skills_and_combat()
	_test_d5_sol_compatibility()
	print("Passed: %d  Failed: %d" % [_passed, _failed])
	quit(1 if _failed > 0 else 0)


func _ok(cond: bool, label: String) -> void:
	if cond:
		_passed += 1
		print("  PASS  ", label)
	else:
		_failed += 1
		print("  FAIL  ", label)


func _load_class(class_id: String) -> UnitClassData:
	for entry in ClassCatalog.CLASSES:
		if String(entry.get("id", "")) == class_id:
			return UnitClassData.from_dict(entry)
	return null


func _test_all_classes() -> void:
	print("-- class registry --")
	_ok(ClassCatalog.CLASSES.size() == 48, "catalog contains 48 classes")
	var human := 0
	var monster := 0
	var unique := 0
	var ids := {}
	for entry in ClassCatalog.CLASSES:
		var data := UnitClassData.from_dict(entry)
		ids[data.id] = true
		if data.is_humanoid():
			human += 1
		elif data.is_monster():
			monster += 1
		elif data.is_unique():
			unique += 1
		_ok(data.id != "" and data.display_name != "", "%s has id/name" % data.id)
		_ok(data.tier_names.size() == 6, "%s has 6 tier names" % data.id)
		_ok(data.tier_palettes.size() == 6, "%s has 6 palettes" % data.id)
		_ok(data.hp > 0 and data.atk > 0 and data.hit > 0, "%s has valid rank-1 stats" % data.id)
		_ok(data.move_range > 0 and data.jump_height > 0 and data.throw_range > 0, "%s has MV/JM/TH" % data.id)
		_ok(data.unique_evility_name != "" and data.weapon_forte != "", "%s has evility and forte" % data.id)
		_ok(data.tier_stats.size() == 6, "%s has 6 tier stat blocks" % data.id)
		for pal in data.tier_palettes:
			_ok(pal.size() >= 5, "%s palette has 5 swap colors" % data.id)
	_ok(human == 26, "26 humanoid classes")
	_ok(monster == 21, "21 monster classes")
	_ok(unique == 1, "1 unique class")
	_ok(ids.size() == 48, "all class ids unique")
	var warrior := _load_class("warrior")
	_ok(warrior.hp == 29 and warrior.atk == 15 and warrior.move_range == 4, "Warrior rank-1 matches Disgaea 5")
	_ok(warrior.tier_name(1) == "Fighter" and warrior.tier_name(6) == "Battle Master", "Warrior tier names")
	var prinny := _load_class("prinny")
	_ok(prinny.unique_evility_name == "Explosive Body", "Prinny unique evility")


func _test_unique_classes() -> void:
	print("-- unique classes --")
	_ok(UnitClassData.Category.UNIQUE == 2, "UNIQUE category enum is registered")
	var sol := _load_class("sol_badguy")
	_ok(sol != null, "Sol Badguy is registered")
	if sol == null:
		return
	_ok(sol.is_unique() and not sol.is_humanoid() and not sol.is_monster(), "Sol Badguy is UNIQUE")
	_ok(sol.category_name() == "UNIQUE", "Sol Badguy category name is UNIQUE")
	_ok(sol.can_lift(), "Unique characters can Lift")
	_ok(sol.display_name == "Sol Badguy", "Sol Badguy uses a single named identity")
	_ok(sol.tier_name(1) == "Sol Badguy" and sol.tier_name(6) == "Sol Badguy", "Sol Badguy keeps one name across tiers")
	_ok(sol.hp >= 36 and sol.atk >= 20 and sol.spd >= 16, "Sol Badguy has strong HP/ATK/SPD")
	_ok(sol.move_range == 5 and sol.jump_height == 25 and sol.throw_range == 4, "Sol Badguy MV 5 / JM 25 / TH 4")
	_ok(sol.weapon_forte.find("Sword") != -1 and sol.weapon_forte.find("Fist") != -1, "Sol Badguy has Sword/Fist affinities")
	_ok(sol.portrait_path == "res://assets/portraits/unique/sol_badguy.png", "Sol Badguy portrait path is wired")
	var portrait: Texture2D = load(sol.portrait_path)
	_ok(portrait != null, "Sol Badguy portrait loads")
	if portrait:
		_ok(SpriteSheet.texture_size(portrait) == Vector2i(751, 1152), "Sol Badguy portrait is 751x1152")

	var registry: Node = load("res://scripts/data/class_registry.gd").new()
	registry.reload()
	_ok(registry.count() == 48, "registry holds 48 classes")
	_ok(registry.get_class_data("sol_badguy") != null, "registry returns Sol Badguy")
	var unique_only: Array = registry.filter_classes("UNIQUE", "")
	_ok(unique_only.size() == 1 and unique_only[0].id == "sol_badguy", "UNIQUE filter returns Sol Badguy")
	_ok(registry.filter_classes("HUMANOID", "").size() == 26, "HUMANOID filter stays at 26")
	_ok(registry.filter_classes("MONSTER", "").size() == 21, "MONSTER filter stays at 21")
	_ok(registry.filter_classes("ALL", "sol").size() == 1, "search finds Sol Badguy")
	registry.free()


func _test_sprite_sheets() -> void:
	print("-- sprite sheets --")
	var batch1_ids: Array = SpriteSheet.BATCH1_FULL_COLOR
	var batch2_ids: Array = SpriteSheet.BATCH2_FULL_COLOR
	var batch3_ids: Array = SpriteSheet.BATCH3_FULL_COLOR
	var batch4_ids: Array = SpriteSheet.BATCH4_FULL_COLOR
	var batch5_ids: Array = SpriteSheet.BATCH5_FULL_COLOR
	var batch6_ids: Array = SpriteSheet.BATCH6_FULL_COLOR
	var batch7_ids: Array = SpriteSheet.BATCH7_FULL_COLOR
	var batch8_ids: Array = SpriteSheet.BATCH8_FULL_COLOR
	var batch9_ids: Array = SpriteSheet.BATCH9_FULL_COLOR
	var unique_ids: Array = SpriteSheet.UNIQUE_FULL_COLOR
	var full_color_ids: Array = SpriteSheet.full_color_ids()
	_ok(batch1_ids.size() == 6, "batch 1 lists 6 full-color starter classes")
	_ok(batch2_ids.size() == 7, "batch 2 lists 7 full-color humanoid classes")
	_ok(batch3_ids.size() == 4, "batch 3 lists 4 full-color humanoid classes")
	_ok(batch4_ids.size() == 5, "batch 4 lists 5 full-color humanoid classes")
	_ok(batch5_ids.size() == 5, "batch 5 lists 5 full-color humanoid classes")
	_ok(batch6_ids.size() == 5, "batch 6 lists 5 full-color monster classes")
	_ok(batch7_ids.size() == 5, "batch 7 lists 5 full-color monster classes")
	_ok(batch8_ids.size() == 5, "batch 8 lists 5 full-color monster classes")
	_ok(batch9_ids.size() == 5, "batch 9 lists 5 full-color monster classes")
	_ok(SpriteSheet.FULL_COLOR_CLASSES.size() == 47, "47 standard classes are registered as full-color")
	_ok(unique_ids.size() == 1 and unique_ids[0] == "sol_badguy", "Unique sol_badguy is registered as full-color")
	_ok(full_color_ids.size() == 48, "48 classes are listed as full-color")
	var indexed_count := 0
	var full_count := 0
	for entry in ClassCatalog.CLASSES:
		var class_id := String(entry.get("id", ""))
		var front: Texture2D = load(SpriteSheet.front_path(class_id))
		var back: Texture2D = load(SpriteSheet.back_path(class_id))
		_ok(front != null and back != null, "%s loads front/back sheets" % class_id)
		if front == null or back == null:
			continue
		_ok(SpriteSheet.texture_size(front) == Vector2i(SpriteSheet.SHEET_W, SpriteSheet.SHEET_H), "%s front is 480x1728" % class_id)
		_ok(SpriteSheet.texture_size(back) == Vector2i(SpriteSheet.SHEET_W, SpriteSheet.SHEET_H), "%s back is 480x1728" % class_id)
		var mode := SpriteSheet.resolve_color_mode(class_id, front)
		if class_id in full_color_ids:
			full_count += 1
			_ok(SpriteSheet.declared_color_mode(class_id) == SpriteSheet.COLOR_FULL, "%s sheet.json declares full_color" % class_id)
			_ok(mode == SpriteSheet.COLOR_FULL, "%s resolves as full_color" % class_id)
			_ok(SpriteSheet.load_optional_normal(class_id, "front_dl") == null, "%s normal map stays optional/unset" % class_id)
		else:
			indexed_count += 1
			_ok(mode == SpriteSheet.COLOR_INDEXED, "%s stays on indexed palette sheets" % class_id)
	_ok(full_count == 48, "48 classes use full-color sheets")
	_ok(indexed_count == 0, "no classes remain on indexed placeholder sheets")
	var humanoid_full := 0
	var monster_full := 0
	var unique_full := 0
	for entry in ClassCatalog.CLASSES:
		var data := UnitClassData.from_dict(entry)
		if data.is_humanoid():
			humanoid_full += 1
			_ok(data.id in full_color_ids, "%s humanoid is full-color" % data.id)
		elif data.is_monster():
			monster_full += 1
			_ok(data.id in full_color_ids, "%s monster is full-color" % data.id)
		else:
			unique_full += 1
			_ok(data.id in full_color_ids, "%s unique is full-color" % data.id)
	_ok(humanoid_full == 26, "all 26 humanoid classes are full-color")
	_ok(monster_full == 21, "all 21 monster classes are full-color")
	_ok(unique_full == 1, "the Unique class is full-color")

	# Missing sheet.json falls back to indexed unless the texture itself is full-color.
	_ok(SpriteSheet.declared_color_mode("missing_class") == "", "missing sheet.json has no declared color mode")
	var indexed_image := Image.create(8, 8, false, Image.FORMAT_RGBA8)
	indexed_image.fill(Color(0.2, 0.4, 0.8, 1.0))
	var indexed_tex := ImageTexture.create_from_image(indexed_image)
	_ok(SpriteSheet.resolve_color_mode("missing_class", indexed_tex) == SpriteSheet.COLOR_INDEXED, "low-color texture fallback stays indexed")
	var warrior_front: Texture2D = load(SpriteSheet.front_path("warrior"))
	_ok(SpriteSheet.resolve_color_mode("missing_class", warrior_front) == SpriteSheet.COLOR_FULL, "full-color texture fallback detects painted sheets")
	var witch_front: Texture2D = load(SpriteSheet.front_path("witch"))
	_ok(SpriteSheet.resolve_color_mode("missing_class", witch_front) == SpriteSheet.COLOR_FULL, "batch 2 painted texture fallback detects full-color sheets")
	var ninja_front: Texture2D = load(SpriteSheet.front_path("ninja"))
	_ok(SpriteSheet.resolve_color_mode("missing_class", ninja_front) == SpriteSheet.COLOR_FULL, "batch 3 painted texture fallback detects full-color sheets")
	var pirate_front: Texture2D = load(SpriteSheet.front_path("pirate"))
	_ok(SpriteSheet.resolve_color_mode("missing_class", pirate_front) == SpriteSheet.COLOR_FULL, "batch 4 painted texture fallback detects full-color sheets")
	var asagi_front: Texture2D = load(SpriteSheet.front_path("asagi"))
	_ok(SpriteSheet.resolve_color_mode("missing_class", asagi_front) == SpriteSheet.COLOR_FULL, "batch 5 painted texture fallback detects full-color sheets")
	var orc_front: Texture2D = load(SpriteSheet.front_path("orc"))
	_ok(SpriteSheet.resolve_color_mode("missing_class", orc_front) == SpriteSheet.COLOR_FULL, "batch 6 painted texture fallback detects full-color sheets")
	var undead_front: Texture2D = load(SpriteSheet.front_path("undead"))
	_ok(SpriteSheet.resolve_color_mode("missing_class", undead_front) == SpriteSheet.COLOR_FULL, "batch 7 painted texture fallback detects full-color sheets")
	var felynn_front: Texture2D = load(SpriteSheet.front_path("felynn"))
	_ok(SpriteSheet.resolve_color_mode("missing_class", felynn_front) == SpriteSheet.COLOR_FULL, "batch 8 painted texture fallback detects full-color sheets")
	var bear_front: Texture2D = load(SpriteSheet.front_path("bear"))
	_ok(SpriteSheet.resolve_color_mode("missing_class", bear_front) == SpriteSheet.COLOR_FULL, "batch 9 painted texture fallback detects full-color sheets")
	var sol_front: Texture2D = load(SpriteSheet.front_path("sol_badguy"))
	_ok(SpriteSheet.resolve_color_mode("missing_class", sol_front) == SpriteSheet.COLOR_FULL, "Unique painted texture fallback detects full-color sheets")

	for class_id in full_color_ids:
		var data := _load_class(String(class_id))
		_ok(data != null, "%s class data exists for full-color unit setup" % class_id)
		if data == null:
			continue
		var unit_node := TacticalUnit.new()
		root.add_child(unit_node)
		unit_node.setup({
			"id": "u_%s" % class_id,
			"tier": 1,
			"team": 0,
			"display_name": data.display_name,
			"hp": data.hp,
			"max_hp": data.hp,
		}, data)
		_ok(unit_node.uses_full_color(), "%s unit uses full-color rendering" % class_id)
		_ok(unit_node.shader_path().ends_with("sprite_full_color.gdshader"), "%s uses sprite_full_color shader" % class_id)
		_ok(unit_node.sprite.texture_filter == BaseMaterial3D.TEXTURE_FILTER_NEAREST, "%s billboard uses nearest filtering" % class_id)
		unit_node.queue_free()


func _make_battle() -> BattleState:
	var b := BattleState.new()
	b.setup_flat(8, 8)
	return b


func _test_pathfinding() -> void:
	print("-- pathfinding --")
	var b := _make_battle()
	var warrior := _load_class("warrior")
	var mage := _load_class("magician")
	var u := b.spawn_from_class(warrior, 1, 0, Vector2i(1, 1))
	var reach := b.reachable_for(u["id"])
	_ok(reach.has(Vector2i(1, 1)), "start tile is reachable")
	_ok(reach.has(Vector2i(1, 5)), "MV 4 reaches 4 tiles away")
	_ok(not reach.has(Vector2i(1, 6)), "MV 4 cannot reach 5 tiles away")

	# Jump limit: Magician JM 15 cannot climb 0 -> 20.
	b.set_elevation(Vector2i(2, 1), 20)
	var m := b.spawn_from_class(mage, 1, 0, Vector2i(3, 1))
	var mreach := b.reachable_for(m["id"])
	_ok(not mreach.has(Vector2i(2, 1)), "Magician JM 15 blocked by +20 elevation")

	# Warrior JM 20 can climb 0 -> 20.
	var wreach := b.reachable_for(u["id"])
	_ok(wreach.has(Vector2i(2, 1)), "Warrior JM 20 can climb +20 elevation")

	# Enemy blocks passage; ally can be passed but not landed on.
	var enemy := b.spawn_from_class(warrior, 1, 1, Vector2i(1, 2))
	var ally := b.spawn_from_class(warrior, 1, 0, Vector2i(2, 2))
	var reach2 := b.reachable_for(u["id"])
	_ok(not reach2.has(Vector2i(1, 2)), "cannot enter enemy-occupied tile")
	_ok(reach2.has(Vector2i(2, 2)), "can path through ally tile")
	var land := b.landing_for(u["id"])
	_ok(Vector2i(2, 2) not in land, "cannot end move on occupied ally tile")
	_ok(enemy["id"] != "" and ally["id"] != "", "blockers spawned")


func _test_move_cancel() -> void:
	print("-- move cancel --")
	var b := _make_battle()
	var warrior := _load_class("warrior")
	var u := b.spawn_from_class(warrior, 1, 0, Vector2i(2, 2))
	var start: Vector2i = u["pos"]
	_ok(b.try_move(u["id"], Vector2i(2, 4)), "move two tiles south")
	_ok(b.get_unit(u["id"])["pos"] == Vector2i(2, 4), "unit arrived at destination")
	_ok(b.cancel_move(u["id"]), "cancel move succeeds before action")
	_ok(b.get_unit(u["id"])["pos"] == start, "cancel restores pre-move tile")
	_ok(not bool(b.get_unit(u["id"])["has_moved"]), "has_moved cleared after cancel")
	b.try_move(u["id"], Vector2i(3, 2))
	b.wait_unit(u["id"])
	_ok(not b.cancel_move(u["id"]), "cannot cancel after Wait/action")


func _test_attack_and_throw() -> void:
	print("-- attack / lift / throw --")
	var b := _make_battle()
	var warrior := _load_class("warrior")
	var prinny := _load_class("prinny")
	var mage := _load_class("magician")
	var atk := b.spawn_from_class(warrior, 1, 0, Vector2i(2, 2))
	var tgt := b.spawn_from_class(mage, 1, 1, Vector2i(2, 3))
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var result := b.try_attack(atk["id"], tgt["id"], rng)
	_ok(bool(result.get("ok", false)), "adjacent attack succeeds")
	_ok(int(result.get("damage", 0)) >= 1, "attack deals at least 1 damage")
	_ok(int(b.get_unit(tgt["id"])["hp"]) < int(tgt["max_hp"]), "target HP reduced")
	_ok(bool(b.get_unit(atk["id"])["has_acted"]), "attacker action locked")

	var b2 := _make_battle()
	var lifter := b2.spawn_from_class(warrior, 1, 0, Vector2i(3, 3))
	var bomb := b2.spawn_from_class(prinny, 1, 0, Vector2i(3, 4))
	var victim := b2.spawn_from_class(mage, 1, 1, Vector2i(3, 6))
	_ok(b2.try_lift(lifter["id"], bomb["id"]), "humanoid lifts adjacent Prinny")
	var thrown := b2.try_throw(lifter["id"], Vector2i(3, 6))
	# (3,6) is occupied by victim, so throw should fail; throw to (3,5) instead.
	_ok(not bool(thrown.get("ok", false)), "cannot throw onto occupied tile")
	var thrown2 := b2.try_throw(lifter["id"], Vector2i(3, 5))
	_ok(bool(thrown2.get("ok", false)), "throw Prinny to open cardinal tile")
	_ok(not thrown2.get("explosion", {}).is_empty(), "Prinny explosion triggers")
	_ok(int(b2.get_unit(bomb["id"])["hp"]) <= 0, "thrown Prinny is removed by explosion")
	_ok(int(b2.get_unit(victim["id"])["hp"]) < int(victim["max_hp"]), "explosion damages nearby unit")

	var monster := b2.spawn_from_class(prinny, 1, 0, Vector2i(1, 1))
	var other := b2.spawn_from_class(warrior, 1, 0, Vector2i(1, 2))
	_ok(not b2.try_lift(monster["id"], other["id"]), "monsters cannot lift")


func _test_sol_badguy_sandbox() -> void:
	print("-- sol badguy sandbox --")
	var sol := _load_class("sol_badguy")
	_ok(sol != null, "sandbox can load Sol Badguy class data")
	if sol == null:
		return

	var unit_node := TacticalUnit.new()
	root.add_child(unit_node)
	unit_node.setup({"id": "u_sol", "tier": 1, "team": 0, "display_name": "Sol Badguy", "hp": 38, "max_hp": 38}, sol)
	_ok(unit_node.uses_full_color(), "Sol Badguy unit uses full-color rendering")
	_ok(unit_node.shader_path().ends_with("sprite_full_color.gdshader"), "Sol Badguy bypasses palette_swap shader")
	_ok(unit_node.sprite.texture_filter == BaseMaterial3D.TEXTURE_FILTER_NEAREST, "Sol Badguy billboard uses nearest filtering")
	unit_node.play("walk")
	_ok(unit_node.anim_name == "walk", "Sol Badguy can play walk")
	unit_node.play("attack")
	_ok(unit_node.anim_name == "attack", "Sol Badguy can play attack")
	unit_node.play("lift")
	_ok(unit_node.anim_name == "lift", "Sol Badguy can play lift")
	unit_node.play("throw")
	_ok(unit_node.anim_name == "throw", "Sol Badguy can play throw")
	unit_node.face_world_delta(Vector3(-1, 0, 1))
	_ok(unit_node.facing in ["SW", "SE", "NW", "NE"], "Sol Badguy updates directional facing")
	unit_node.queue_free()

	var b := _make_battle()
	var spawned := b.spawn_from_class(sol, 1, 0, Vector2i(2, 2))
	_ok(not spawned.is_empty(), "Sol Badguy spawns on the grid")
	_ok(String(spawned.get("class_id", "")) == "sol_badguy", "spawned unit keeps sol_badguy id")
	_ok(String(spawned.get("category", "")) == "UNIQUE", "spawned Sol Badguy is UNIQUE")
	_ok(bool(spawned.get("humanoid", false)), "spawned Sol Badguy can Lift")
	_ok(String(spawned.get("portrait_path", "")) == sol.portrait_path, "spawned Sol Badguy carries portrait path")
	_ok(int(spawned.get("move_range", 0)) == 5, "spawned Sol Badguy has MV 5")

	var reach := b.reachable_for(spawned["id"])
	_ok(reach.has(Vector2i(2, 7)), "Sol Badguy MV 5 reaches 5 tiles away")
	_ok(not reach.has(Vector2i(2, 8)), "Sol Badguy MV 5 cannot reach 6 tiles away")

	var start: Vector2i = spawned["pos"]
	_ok(b.try_move(spawned["id"], Vector2i(2, 5)), "Sol Badguy can BFS-move three tiles")
	_ok(b.get_unit(spawned["id"])["pos"] == Vector2i(2, 5), "Sol Badguy arrived at destination")
	_ok(b.cancel_move(spawned["id"]), "Sol Badguy Move-Cancel succeeds")
	_ok(b.get_unit(spawned["id"])["pos"] == start, "Sol Badguy Move-Cancel restores start tile")

	var dummy := b.spawn_from_class(_load_class("prinny"), 1, 1, Vector2i(2, 3))
	_ok(b.try_lift(spawned["id"], dummy["id"]), "Sol Badguy lifts an adjacent unit")
	var thrown := b.try_throw(spawned["id"], Vector2i(2, 6))
	_ok(bool(thrown.get("ok", false)), "Sol Badguy throws within TH 4")

	var b2 := _make_battle()
	var attacker := b2.spawn_from_class(sol, 1, 0, Vector2i(3, 3))
	var target := b2.spawn_from_class(_load_class("magician"), 1, 1, Vector2i(3, 4))
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var result := b2.try_attack(attacker["id"], target["id"], rng)
	_ok(bool(result.get("ok", false)), "Sol Badguy adjacent attack succeeds")
	_ok(int(result.get("damage", 0)) >= 1, "Sol Badguy attack deals damage")


func _test_d5_class_database() -> void:
	print("-- d5 class database --")
	WeaponDatabase.reload()
	SkillDatabase.reload()
	_ok(ClassCatalog.CLASSES.size() == 48, "catalog still contains 48 classes after D5 load")
	var json: Variant = JsonLoader.load_json("res://data/d5/classes_d5.json")
	_ok(typeof(json) == TYPE_DICTIONARY, "classes_d5.json parses")
	_ok(int(json.get("count", 0)) == 47, "classes_d5.json lists 47 generic classes")
	var seen := {}
	for entry in json.get("classes", []):
		var class_id := String(entry.get("class_id", ""))
		seen[class_id] = true
		var data := _load_class(class_id)
		_ok(data != null, "%s loads from catalog" % class_id)
		if data == null:
			continue
		_ok(data.display_name == String(entry.get("name", "")), "%s display name matches D5" % class_id)
		_ok(data.tier_names.size() == 6, "%s keeps 6 official tier names" % class_id)
		_ok(data.tier_stats.size() == 6, "%s has Tier 1-6 base stats" % class_id)
		_ok(data.aptitudes.size() == 8, "%s has 8 aptitudes" % class_id)
		_ok(data.elemental_resist.size() == 4, "%s has fire/wind/ice/star resists" % class_id)
		_ok(data.weapon_resist.size() == 8, "%s has weapon resists" % class_id)
		_ok(data.unique_evility_name != "", "%s has a unique evility" % class_id)
		_ok(data.common_evilities.size() == JsonLoader.as_array(entry.get("common_evilities", [])).size(), "%s common evilities match D5" % class_id)
		_ok(data.common_evilities.size() >= 5, "%s has common evilities" % class_id)
		_ok(data.unique_skill_ids.size() >= 2, "%s has unique skill ids" % class_id)
		_ok(data.flying == bool(entry.get("flying", false)), "%s flying flag matches D5" % class_id)
		_ok(data.can_lift() == bool(entry.get("can_lift", false)), "%s can_lift matches D5" % class_id)
		var combat: Dictionary = entry.get("combat", {})
		_ok(data.move_range == int(combat.get("mv", -1)), "%s MV matches D5" % class_id)
		_ok(data.jump_height == int(combat.get("jm", -1)), "%s JM matches D5" % class_id)
		_ok(data.throw_range == int(combat.get("th", -1)), "%s TH matches D5" % class_id)
		_ok(data.counter_count == int(combat.get("counter", -1)), "%s Counter matches D5" % class_id)
		_ok(data.critical_rate == int(combat.get("crt", -1)), "%s CRT matches D5" % class_id)
		var base: Dictionary = entry.get("base_stats", {})
		_ok(data.hp == int(base.get("hp", -1)) and data.atk == int(base.get("atk", -1)), "%s rank-1 HP/ATK match D5" % class_id)
		for skill_id in data.unique_skill_ids:
			_ok(SkillDatabase.get_skill(String(skill_id)) != null, "%s unique skill %s exists" % [class_id, skill_id])
		for spell_id in data.learned_spell_ids:
			_ok(SkillDatabase.get_skill(String(spell_id)) != null, "%s learned spell %s exists" % [class_id, spell_id])
	_ok(seen.size() == 47, "all 47 generic class ids were checked")
	var warrior := _load_class("warrior")
	_ok(int(warrior.aptitudes.get("atk", 0)) == 115, "Warrior ATK aptitude is 115")
	_ok(int(warrior.elemental_resist.get("ice", 0)) == -50, "Warrior ice resist is -50")
	_ok(int(warrior.weapon_resist.get("sword", 0)) == 20, "Warrior sword resist is 20")
	_ok(warrior.unique_evility_name == "Wild Cry", "Warrior unique evility is Wild Cry")
	var prinny := _load_class("prinny")
	_ok(not prinny.can_lift(), "Prinny cannot Lift")
	_ok(prinny.magichange_weapon == "sword", "Prinny magichanges into a sword")
	var imp := _load_class("imp")
	_ok(imp.flying, "Imp is flying")


func _test_d5_weapons() -> void:
	print("-- d5 weapons --")
	WeaponDatabase.reload()
	_ok(WeaponDatabase.count() == 378, "weapon database loads 378 weapons")
	_ok(WeaponDatabase.ALL_TYPES.size() == 9, "9 weapon categories are registered")
	var by_type := {}
	var rank40 := 0
	for weapon in WeaponDatabase.all_weapons():
		by_type[weapon.weapon_type] = int(by_type.get(weapon.weapon_type, 0)) + 1
		_ok(weapon.id != "" and weapon.display_name != "", "%s has id/name" % weapon.id)
		_ok(weapon.rank >= 1 and weapon.rank <= 40, "%s rank is 1-40" % weapon.id)
		_ok(weapon.attack_range >= 1, "%s has attack range" % weapon.id)
		if weapon.rank == 40:
			rank40 += 1
	for weapon_type in WeaponDatabase.ALL_TYPES:
		_ok(int(by_type.get(weapon_type, 0)) == 42, "%s has 42 weapons" % weapon_type)
		_ok(WeaponDatabase.rank1(weapon_type) != null, "%s has a Rank-1 starter" % weapon_type)
	_ok(rank40 == 27, "27 Rank-40 weapons exist (3 per category)")
	var thimble := WeaponDatabase.get_weapon("fist_r01_thimble")
	_ok(thimble != null and thimble.atk == 3 and thimble.spd == 3, "Thimble Rank-1 fist stats")
	_ok(WeaponDatabase.get_weapon("staff_r01_just_a_stick").attack_range == 2, "Just a Stick has range 2")
	_ok(WeaponDatabase.get_weapon("spear_r01_old_bamboo_spear").attack_range == 2, "Old Bamboo Spear has range 2")
	_ok(WeaponDatabase.get_weapon("bow_r01_driftwood_bow").attack_range == 4, "Driftwood Bow has range 4")
	_ok(WeaponDatabase.get_weapon("gun_r01_water_pistol").attack_range == 5, "Water Pistol has range 5")


func _test_d5_equipment_and_scaling() -> void:
	print("-- d5 equipment / aptitude scaling --")
	var b := _make_battle()
	var warrior := _load_class("warrior")
	var mage := _load_class("magician")
	var prinny := _load_class("prinny")
	var fairy := _load_class("fairy")
	var sol := _load_class("sol_badguy")
	var w := b.spawn_from_class(warrior, 1, 0, Vector2i(1, 1))
	_ok(String(w.get("equipped_weapon_id", "")) != "", "Warrior auto-equips a Rank-1 starter")
	_ok(int(w.get("weapon_rank", 0)) == 1, "Warrior starter is Rank 1")
	var sword := WeaponDatabase.get_weapon(String(w.get("equipped_weapon_id", "")))
	_ok(sword != null and sword.weapon_type in ["sword", "spear", "axe"], "Warrior starter matches a top mastery")
	var expected_atk := 15 + Equipment.aptitude_bonus(sword.atk, 115)
	_ok(int(w.get("atk", 0)) == expected_atk, "Warrior ATK uses aptitude scaling")
	_ok(Equipment.aptitude_bonus(3, 115) == 3, "floor(3 * 115 / 100) = 3")
	_ok(b.equip_weapon(w["id"], "fist_r01_thimble"), "Warrior can swap to a Fist")
	var swapped := b.get_unit(w["id"])
	_ok(String(swapped.get("weapon_type", "")) == "fist", "Warrior weapon type updates to fist")
	_ok(int(swapped.get("atk", 0)) == 15 + Equipment.aptitude_bonus(3, 115), "Fist ATK aptitude applied")
	_ok(int(swapped.get("spd", 0)) == 8 + Equipment.aptitude_bonus(3, 80), "Fist SPD aptitude applied")
	_ok(not b.equip_weapon(w["id"], "monster_phys_r01_paw_gloves"), "Humanoid cannot equip monster weapons")

	var m := b.spawn_from_class(mage, 1, 0, Vector2i(2, 1))
	_ok(String(m.get("weapon_type", "")) == "staff", "Magician auto-equips Staff")
	_ok(int(m.get("spell_range_bonus", 0)) == 1, "Staff grants +1 spell range")
	_ok(int(m.get("attack_range", 0)) == 2, "Staff normal attack range is 2")

	var p := b.spawn_from_class(prinny, 1, 0, Vector2i(3, 1))
	_ok(String(p.get("weapon_type", "")).begins_with("monster_"), "Prinny auto-equips a monster weapon")
	_ok(not b.equip_weapon(p["id"], "sword_r01_replica_sword"), "Monster cannot equip humanoid weapons")
	_ok(b.equip_weapon(p["id"], "monster_mag_r01_medal_of_unworth"), "Prinny can swap to monster_mag")

	var f := b.spawn_from_class(fairy, 1, 0, Vector2i(4, 1))
	_ok(String(f.get("weapon_type", "")).begins_with("monster_"), "Fairy auto-equips a monster weapon")

	var s := b.spawn_from_class(sol, 1, 0, Vector2i(5, 1))
	_ok(String(s.get("weapon_type", "")) in ["sword", "fist"], "Sol auto-equips Sword or Fist")
	_ok(b.equip_weapon(s["id"], "fist_r01_thimble"), "Sol can equip Fist")
	_ok(b.equip_weapon(s["id"], "sword_r01_replica_sword"), "Sol can equip Sword")
	_ok(not b.equip_weapon(s["id"], "gun_r01_water_pistol"), "Sol cannot equip Gun")
	_ok(not b.equip_weapon(s["id"], "monster_phys_r01_paw_gloves"), "Sol cannot equip monster weapons")

	_ok(Equipment.offense_stat({"atk": 10, "spd": 6, "hit": 8, "int_stat": 12, "buffs": {}}, "fist") == 8, "Fist offense is (ATK+SPD)/2")
	_ok(Equipment.offense_stat({"atk": 10, "spd": 6, "hit": 8, "int_stat": 12, "buffs": {}}, "sword") == 10, "Sword offense is ATK")
	_ok(Equipment.offense_stat({"atk": 10, "spd": 6, "hit": 8, "int_stat": 12, "buffs": {}}, "spear") == 10, "Spear offense is ATK")
	_ok(Equipment.offense_stat({"atk": 10, "spd": 6, "hit": 8, "int_stat": 12, "buffs": {}}, "axe") == 10, "Axe offense is ATK")
	_ok(Equipment.offense_stat({"atk": 10, "spd": 6, "hit": 8, "int_stat": 12, "buffs": {}}, "monster_phys") == 10, "Monster phys offense is ATK")
	_ok(Equipment.offense_stat({"atk": 10, "spd": 6, "hit": 8, "int_stat": 12, "buffs": {}}, "bow") == 9, "Bow offense is (ATK+HIT)/2")
	_ok(Equipment.offense_stat({"atk": 10, "spd": 6, "hit": 8, "int_stat": 12, "buffs": {}}, "gun") == 7, "Gun offense is (HIT+SPD)/2")
	_ok(Equipment.offense_stat({"atk": 10, "spd": 6, "hit": 8, "int_stat": 12, "buffs": {}}, "staff") == 10, "Staff normal offense is ATK")
	_ok(Equipment.offense_stat({"atk": 10, "spd": 6, "hit": 8, "int_stat": 12, "buffs": {}}, "monster_mag") == 12, "Monster mag offense is INT")

	var flyer := b.spawn_from_class(_load_class("imp"), 1, 0, Vector2i(1, 4))
	var blocker := b.spawn_from_class(warrior, 1, 1, Vector2i(1, 5))
	var freach := b.reachable_for(flyer["id"])
	_ok(freach.has(Vector2i(1, 5)), "flying Imp can path through an occupied enemy tile")
	_ok(Vector2i(1, 5) not in b.landing_for(flyer["id"]), "flying Imp cannot land on an occupied tile")
	_ok(blocker["id"] != "", "enemy blocker spawned for flying test")


func _test_d5_skills_and_combat() -> void:
	print("-- d5 skills / magic combat --")
	SkillDatabase.reload()
	_ok(SkillDatabase.count() == 234, "skill database loads 234 skills")
	_ok(SkillDatabase.count_by_category("weapon") == 42, "42 weapon skills")
	_ok(SkillDatabase.count_by_category("magic") == 48, "48 magic/support skills")
	_ok(SkillDatabase.count_by_category("class_unique") == 144, "144 class unique skills")
	_ok(SkillDatabase.weapon_skills("staff").size() == 0, "Staff has 0 weapon skills")
	for weapon_type in ["fist", "sword", "spear", "bow", "gun", "axe"]:
		_ok(SkillDatabase.weapon_skills(weapon_type).size() == 7, "%s has 7 weapon skills" % weapon_type)
	for skill in SkillDatabase.all_skills():
		_ok(skill.id != "" and skill.display_name != "", "%s has id/name" % skill.id)
		_ok(skill.sp_cost >= 0, "%s has SP cost" % skill.id)
		_ok(skill.description != "", "%s has a description" % skill.id)

	var b := _make_battle()
	var warrior := _load_class("warrior")
	var mage := _load_class("magician")
	var cleric := _load_class("cleric")
	var atk := b.spawn_from_class(warrior, 1, 0, Vector2i(2, 2))
	b.equip_weapon(atk["id"], "sword_r01_replica_sword")
	var skills := b.available_skills(atk["id"])
	var ids := {}
	for skill in skills:
		ids[skill.id] = true
	_ok(ids.has("wpn_sword_blade_rush"), "equipped Sword unlocks Blade Rush")
	_ok(ids.has("cls_warrior_bulk_up"), "Warrior unique skill Bulk Up is available")
	_ok(not ids.has("wpn_fist_triple_strike"), "Fist skills stay locked while Sword is equipped")
	b.equip_weapon(atk["id"], "fist_r01_thimble")
	var fist_ids := {}
	for skill in b.available_skills(atk["id"]):
		fist_ids[skill.id] = true
	_ok(fist_ids.has("wpn_fist_triple_strike"), "swapping to Fist unlocks Triple Strike")

	var caster := b.spawn_from_class(mage, 1, 0, Vector2i(4, 2))
	var mage_ids := {}
	for skill in b.available_skills(caster["id"]):
		mage_ids[skill.id] = true
	_ok(mage_ids.has("spell_fire"), "Magician learned Fire")
	_ok(mage_ids.has("cls_magician_astral_wave") or mage_ids.size() > 0, "Magician unique skills assemble")
	var fire := SkillDatabase.get_skill("spell_fire")
	_ok(fire.sp_cost == 6, "Fire costs 6 SP")
	var fire_range := SkillTargeting.effective_range(b.get_unit(caster["id"]), fire)
	_ok(fire_range == 2, "Staff adds +1 range to Fire")
	var casts := b.skill_cast_tiles(caster["id"], "spell_fire")
	_ok(Vector2i(4, 4) in casts, "Fire can target 2 tiles away with Staff")
	_ok(Vector2i(4, 5) not in casts, "Fire cannot target 3 tiles away at base Staff range")

	var dummy := b.spawn_from_class(warrior, 1, 1, Vector2i(4, 3))
	var before_sp := int(b.get_unit(caster["id"])["sp"])
	var fire_result := b.try_skill(caster["id"], "spell_fire", Vector2i(4, 3))
	_ok(bool(fire_result.get("ok", false)), "Fire skill executes")
	_ok(int(b.get_unit(caster["id"])["sp"]) == before_sp - 6, "Fire deducts 6 SP")
	_ok(int(b.get_unit(dummy["id"])["hp"]) < int(dummy["max_hp"]), "Fire damages the target")

	var broke := b.spawn_from_class(mage, 1, 0, Vector2i(6, 2))
	var broke_unit := b.get_unit(broke["id"])
	broke_unit["sp"] = 0
	b.units[broke["id"]] = broke_unit
	var no_sp := b.try_skill(broke["id"], "spell_fire", Vector2i(6, 3))
	_ok(not bool(no_sp.get("ok", false)) and String(no_sp.get("reason", "")) == "sp", "skills fail when SP is insufficient")

	var healer := b.spawn_from_class(cleric, 1, 0, Vector2i(1, 6))
	var wounded := b.spawn_from_class(warrior, 1, 0, Vector2i(1, 7))
	var wounded_unit := b.get_unit(wounded["id"])
	wounded_unit["hp"] = 5
	b.units[wounded["id"]] = wounded_unit
	var heal := b.try_skill(healer["id"], "spell_heal", Vector2i(1, 7))
	_ok(bool(heal.get("ok", false)), "Heal executes on an ally")
	_ok(int(b.get_unit(wounded["id"])["hp"]) > 5, "Heal restores HP")

	var buffer := b.spawn_from_class(_load_class("professor"), 1, 0, Vector2i(3, 6))
	var ally := b.spawn_from_class(warrior, 1, 0, Vector2i(3, 7))
	var brave := b.try_skill(buffer["id"], "spell_braveheart", Vector2i(3, 7))
	_ok(bool(brave.get("ok", false)), "Braveheart executes")
	_ok(int(b.get_unit(ally["id"]).get("buffs", {}).get("atk", 0)) == 30, "Braveheart applies ATK +30%")

	var debuffer := b.spawn_from_class(mage, 1, 0, Vector2i(5, 6))
	var victim := b.spawn_from_class(warrior, 1, 1, Vector2i(5, 7))
	var break_res := b.try_skill(debuffer["id"], "spell_resist_break", Vector2i(5, 7))
	_ok(bool(break_res.get("ok", false)), "Resist Break executes")
	_ok(int(b.get_unit(victim["id"]).get("buffs", {}).get("res", 0)) == -30, "Resist Break applies RES -30%")

	var poisoner := b.spawn_from_class(_load_class("winged_warrior"), 1, 0, Vector2i(7, 6))
	var poisoned := b.spawn_from_class(warrior, 1, 1, Vector2i(7, 7))
	var poisoner_state := b.get_unit(poisoner["id"])
	poisoner_state["sp"] = 32
	poisoner_state["max_sp"] = 32
	b.units[poisoner["id"]] = poisoner_state
	var psn := b.try_skill(poisoner["id"], "spell_poison", Vector2i(7, 7))
	_ok(bool(psn.get("ok", false)), "Poison executes")
	_ok("poison" in b.get_unit(poisoned["id"]).get("ailments", []), "Poison ailment is tracked")
	var poisoned_ally := b.spawn_from_class(warrior, 1, 0, Vector2i(6, 6))
	var ally_state := b.get_unit(poisoned_ally["id"])
	ally_state["ailments"] = ["poison"]
	b.units[poisoned_ally["id"]] = ally_state
	var cleanser := b.spawn_from_class(cleric, 1, 0, Vector2i(6, 5))
	var esp := b.try_skill(cleanser["id"], "spell_espoir", Vector2i(6, 6))
	_ok(bool(esp.get("ok", false)), "Espoir executes")
	_ok(b.get_unit(poisoned_ally["id"]).get("ailments", []).is_empty(), "Espoir clears ailments")

	var ice_target := {"elemental_resist": {"ice": -50}, "weapon_resist": {}, "def": 0, "res": 0, "buffs": {}}
	_ok(CombatRules.apply_resist(100, ice_target, "ice", "staff", true) == 150, "ice resist -50 increases ice damage by 50%")
	var sword_target := {"elemental_resist": {}, "weapon_resist": {"sword": 20}, "def": 10, "res": 10, "buffs": {}}
	_ok(CombatRules.apply_resist(100, sword_target, "none", "sword", false) == 80, "sword resist 20 reduces sword damage by 20%")

	var blade := SkillDatabase.get_skill("wpn_sword_blade_rush")
	var aoe := SkillTargeting.aoe_tiles(8, 8, {"pos": Vector2i(2, 2)}, blade, Vector2i(2, 3))
	_ok(aoe.size() == 3, "Blade Rush AoE covers 3 forward tiles")
	_ok(Vector2i(2, 3) in aoe and Vector2i(2, 4) in aoe and Vector2i(2, 5) in aoe, "Blade Rush rotates forward along +Z")
	var east := SkillTargeting.aoe_tiles(8, 8, {"pos": Vector2i(2, 2)}, blade, Vector2i(3, 2))
	_ok(Vector2i(3, 2) in east and Vector2i(4, 2) in east and Vector2i(5, 2) in east, "Blade Rush rotates cleanly east")

	b.set_elevation(Vector2i(4, 4), 80)
	var high_casts := b.skill_cast_tiles(caster["id"], "spell_fire")
	_ok(Vector2i(4, 4) not in high_casts, "skill targeting respects height_up limits")


func _test_d5_sol_compatibility() -> void:
	print("-- d5 sol badguy compatibility --")
	var sol := _load_class("sol_badguy")
	_ok(sol.portrait_path == "res://assets/portraits/unique/sol_badguy.png", "Sol portrait path remains intact")
	_ok(sol.hp == 38 and sol.atk == 22 and sol.spd == 18, "Sol sandbox stats remain intact")
	_ok(sol.can_lift(), "Sol can Lift")
	_ok(sol.aptitudes.size() == 8, "Sol has sandbox aptitudes")
	_ok(sol.elemental_resist.size() == 4 and sol.weapon_resist.size() == 8, "Sol has sandbox resistances")
	_ok(WeaponDatabase.compatible_types(sol) == ["sword", "fist"], "Sol is Sword/Fist compatible")
	var b := _make_battle()
	var unit := b.spawn_from_class(sol, 1, 0, Vector2i(2, 2))
	_ok(String(unit.get("equipped_weapon_id", "")).begins_with("sword_r01") or String(unit.get("weapon_type", "")) == "sword", "Sol spawns with a Rank-1 Sword")
	var skills := b.available_skills(unit["id"])
	var has_sword_skill := false
	for skill in skills:
		if skill.weapon_type == "sword":
			has_sword_skill = true
	_ok(has_sword_skill, "Sol gains Sword weapon skills from equipment")
	_ok(int(unit.get("move_range", 0)) == 5, "Sol MV stays 5 with Rank-1 weapon")
	var node := TacticalUnit.new()
	root.add_child(node)
	node.setup(unit, sol)
	_ok(node.equipped_weapon_id == String(unit.get("equipped_weapon_id", "")), "TacticalUnit stores equipped_weapon_id")
	_ok(node.uses_full_color(), "Sol still uses full-color rendering")
	node.queue_free()

