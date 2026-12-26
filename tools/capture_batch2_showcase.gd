extends SceneTree

## Renders the 7 batch-2 full-color classes on the tactical grid and saves a screenshot.

const OUT_PATH := "/opt/cursor/artifacts/batch2_sprites_arena.png"
const SHOWCASE := [
	["witch", Vector2i(4, 13)],
	["martial_artist", Vector2i(5, 13)],
	["fight_mistress", Vector2i(6, 13)],
	["clergy", Vector2i(7, 13)],
	["thief", Vector2i(8, 13)],
	["maid", Vector2i(9, 13)],
	["gunner", Vector2i(10, 13)],
]


func _initialize() -> void:
	_capture()


func _capture() -> void:
	DisplayServer.window_set_size(Vector2i(1920, 1080))
	DisplayServer.window_set_title("HD-2D Batch 2 Sprite Showcase")
	var packed: PackedScene = load("res://scenes/TacticalTestArena.tscn")
	var arena: Node = packed.instantiate()
	root.add_child(arena)
	for _i in 12:
		await process_frame

	if arena.has_method("_clear_units"):
		arena._clear_units()
	for _i in 2:
		await process_frame

	var spawned: Array = []
	for spec in SHOWCASE:
		var class_id := String(spec[0])
		var tile: Vector2i = spec[1]
		var data: UnitClassData = _load_class(class_id)
		var unit: Dictionary = arena.battle.spawn_from_class(data, 1, 0, tile)
		if unit.is_empty():
			push_error("Failed to spawn %s at %s" % [class_id, str(tile)])
			quit(1)
			return
		arena._create_unit_node(unit)
		var node: TacticalUnit = arena.unit_nodes[unit["id"]]
		if node.hp_label:
			node.hp_label.visible = false
		if not node.uses_full_color():
			push_error("%s did not resolve as full_color" % class_id)
			quit(1)
			return
		spawned.append(unit)

	if arena.hud:
		arena.hud.visible = false
	if arena.grid:
		for child in arena.grid.get_children():
			if child is Label3D:
				child.visible = false
	if arena.cam_rig:
		arena.cam_rig.pan = Vector3(7.0, 1.15, 13.05)
		arena.cam_rig.distance = 6.15
		arena.cam_rig.pitch = deg_to_rad(-22.0)
		arena.cam_rig._apply_transform()

	for _i in 20:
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
	print("Saved showcase screenshot to ", OUT_PATH, " size=", img.get_width(), "x", img.get_height(), " units=", spawned.size())
	quit(0)


func _load_class(class_id: String) -> UnitClassData:
	for entry in ClassCatalog.CLASSES:
		if String(entry.get("id", "")) == class_id:
			return UnitClassData.from_dict(entry)
	return null
