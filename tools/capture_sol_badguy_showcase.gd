extends SceneTree

## Renders Sol Badguy selected on the tactical grid with his Unique HUD portrait.

const OUT_PATH := "/opt/cursor/artifacts/sol_badguy_arena.png"


func _initialize() -> void:
	_capture()


func _capture() -> void:
	DisplayServer.window_set_size(Vector2i(1600, 900))
	DisplayServer.window_set_title("HD-2D Sol Badguy Showcase")
	var packed: PackedScene = load("res://scenes/TacticalTestArena.tscn")
	var arena: Node = packed.instantiate()
	root.add_child(arena)
	for _i in 16:
		await process_frame

	if arena.has_method("_clear_units"):
		arena._clear_units()
	for _i in 2:
		await process_frame

	var data: UnitClassData = _load_class("sol_badguy")
	if data == null:
		push_error("sol_badguy is not registered")
		quit(1)
		return

	if arena.hud:
		arena.hud.category_filter = "UNIQUE"
		arena.hud.refresh_class_list()
		arena.hud.selected_class_id = "sol_badguy"
		arena.hud.show_class_preview(data, 1)

	var tile := Vector2i(7, 12)
	var unit: Dictionary = arena.battle.spawn_from_class(data, 1, 0, tile)
	if unit.is_empty():
		push_error("Failed to spawn Sol Badguy at %s" % str(tile))
		quit(1)
		return
	arena._create_unit_node(unit)
	arena._select_unit(String(unit["id"]))

	if arena.cam_rig:
		arena.cam_rig.pan = Vector3(7.2, 0.9, 12.2)
		arena.cam_rig.distance = 8.2
		arena.cam_rig.pitch = deg_to_rad(-28.0)
		arena.cam_rig._apply_transform()

	for _i in 24:
		await process_frame
		if arena.cam_rig:
			arena.cam_rig._apply_transform()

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
	print("Saved Sol Badguy screenshot to ", OUT_PATH, " size=", img.get_width(), "x", img.get_height())
	quit(0)


func _load_class(class_id: String) -> UnitClassData:
	for entry in ClassCatalog.CLASSES:
		if String(entry.get("id", "")) == class_id:
			return UnitClassData.from_dict(entry)
	return null
