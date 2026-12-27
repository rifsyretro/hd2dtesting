extends SceneTree

## Captures the sandbox with D5 stats, weapon inspector, Skill menu, and AoE highlights.

const OUT_PATH := "/opt/cursor/artifacts/d5_stats_weapons_skills_arena.png"


func _initialize() -> void:
	_capture()


func _capture() -> void:
	DisplayServer.window_set_size(Vector2i(1600, 900))
	DisplayServer.window_set_title("HD-2D D5 Stats Weapons Skills")
	var packed: PackedScene = load("res://scenes/TacticalTestArena.tscn")
	var arena: Node = packed.instantiate()
	root.add_child(arena)
	for _i in 20:
		await process_frame

	var warrior_id := ""
	for id in arena.battle.units.keys():
		var unit: Dictionary = arena.battle.units[id]
		if String(unit.get("class_id", "")) == "warrior" and int(unit.get("team", -1)) == 0:
			warrior_id = String(id)
			break
	if warrior_id == "":
		push_error("Warrior was not spawned")
		quit(1)
		return

	arena.battle.equip_weapon(warrior_id, "sword_r01_replica_sword")
	arena._select_unit(warrior_id)
	arena._begin_skill_menu()
	arena.preview_skill_targeting("wpn_sword_blade_rush", Vector2i(1, 13))
	if arena.hud:
		arena.hud.show_unit_card(arena.battle.get_unit(warrior_id))
		arena.hud.show_skill_picker(arena.battle.get_unit(warrior_id), arena.battle.available_skills(warrior_id))
		arena.hud.set_combat_log(arena.battle.combat_log)
		arena.hud.set_status("Blade Rush: cyan cast tiles, orange AoE footprint.")

	if arena.cam_rig:
		arena.cam_rig.pan = Vector3(2.0, 0.2, 11.6)
		arena.cam_rig.distance = 11.2
		arena.cam_rig.pitch = deg_to_rad(-34.0)
		arena.cam_rig._apply_transform()

	for _i in 28:
		await process_frame
		if arena.cam_rig:
			arena.cam_rig._apply_transform()
		arena._show_skill_highlights(Vector2i(1, 13))

	var img: Image = root.get_viewport().get_texture().get_image()
	if img == null:
		push_error("Viewport capture failed")
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute("/opt/cursor/artifacts")
	var err := img.save_png(OUT_PATH)
	if err != OK:
		push_error("Failed to save screenshot: %s" % err)
		quit(1)
		return
	print("Saved D5 arena screenshot to ", OUT_PATH, " size=", img.get_width(), "x", img.get_height())
	quit(0)
