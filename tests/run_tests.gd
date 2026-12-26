extends SceneTree

## Headless verification for class data, pathfinding, move-cancel, attack, and lift/throw.

var _failed: int = 0
var _passed: int = 0


func _init() -> void:
	print("=== HD-2D Disgaea tactical tests ===")
	_test_all_classes()
	_test_pathfinding()
	_test_move_cancel()
	_test_attack_and_throw()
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
	_ok(ClassCatalog.CLASSES.size() == 47, "catalog contains 47 generic classes")
	var human := 0
	var monster := 0
	var ids := {}
	for entry in ClassCatalog.CLASSES:
		var data := UnitClassData.from_dict(entry)
		ids[data.id] = true
		if data.is_humanoid():
			human += 1
		else:
			monster += 1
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
	_ok(ids.size() == 47, "all class ids unique")
	var warrior := _load_class("warrior")
	_ok(warrior.hp == 29 and warrior.atk == 15 and warrior.move_range == 4, "Warrior rank-1 matches Disgaea 5")
	_ok(warrior.tier_name(1) == "Fighter" and warrior.tier_name(6) == "Battle Master", "Warrior tier names")
	var prinny := _load_class("prinny")
	_ok(prinny.unique_evility_name == "Explosive Body", "Prinny unique evility")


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
