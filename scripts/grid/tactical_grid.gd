class_name TacticalGrid
extends Node3D

const WIDTH := 16
const HEIGHT := 16
const TILE := 1.0
const ELEV_SCALE := 0.045

var elevations: Dictionary = {}
var tile_nodes: Dictionary = {}
var highlight_nodes: Dictionary = {}
var geo_info: Dictionary = {}
var base_panel: Vector2i = Vector2i(1, 14)

var _mat_ground: StandardMaterial3D
var _mat_step: StandardMaterial3D
var _mat_platform: StandardMaterial3D
var _mat_high: StandardMaterial3D
var _mat_peak: StandardMaterial3D
var _mat_base: StandardMaterial3D
var _mat_geo_red: StandardMaterial3D
var _mat_geo_blue: StandardMaterial3D
var _mat_move: StandardMaterial3D
var _mat_path: StandardMaterial3D
var _mat_attack: StandardMaterial3D
var _mat_throw: StandardMaterial3D
var _mat_hover: StandardMaterial3D
var _mat_skill: StandardMaterial3D
var _mat_aoe: StandardMaterial3D


func _ready() -> void:
	_make_materials()
	_build_heightmap()
	_build_tiles()


func _make_materials() -> void:
	_mat_ground = _mat(Color(0.42, 0.55, 0.32), 0.85)
	_mat_step = _mat(Color(0.50, 0.52, 0.38), 0.8)
	_mat_platform = _mat(Color(0.55, 0.48, 0.36), 0.75)
	_mat_high = _mat(Color(0.48, 0.42, 0.50), 0.7)
	_mat_peak = _mat(Color(0.62, 0.58, 0.70), 0.65)
	_mat_base = _mat(Color(0.25, 0.55, 0.85), 0.45)
	_mat_geo_red = _mat(Color(0.85, 0.28, 0.28), 0.4)
	_mat_geo_blue = _mat(Color(0.28, 0.45, 0.90), 0.4)
	_mat_move = _overlay(Color(0.25, 0.55, 1.0, 0.45))
	_mat_path = _overlay(Color(1.0, 0.85, 0.25, 0.7))
	_mat_attack = _overlay(Color(1.0, 0.25, 0.25, 0.5))
	_mat_throw = _overlay(Color(0.85, 0.4, 1.0, 0.5))
	_mat_hover = _overlay(Color(1.0, 1.0, 1.0, 0.35))
	_mat_skill = _overlay(Color(0.35, 0.85, 0.95, 0.5))
	_mat_aoe = _overlay(Color(1.0, 0.42, 0.08, 0.82))


func _mat(color: Color, rough: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = rough
	m.metallic = 0.05
	return m


func _overlay(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.no_depth_test = false
	return m


func _build_heightmap() -> void:
	for z in HEIGHT:
		for x in WIDTH:
			elevations[Vector2i(x, z)] = 0

	# Steps / ramp climbing toward the central platform.
	for i in 4:
		elevations[Vector2i(4 + i, 12)] = 4 * (i + 1)
		elevations[Vector2i(4 + i, 11)] = 4 * (i + 1)

	# Elevated plaza.
	for z in range(7, 11):
		for x in range(7, 11):
			elevations[Vector2i(x, z)] = 16

	# High ledge that Magician JM 15 cannot reach from the plaza in one hop? 28-16=12, JM15 can.
	# Peak at 40 requires Rabbit/Kunoichi/Winged Warrior from the ledge (40-28=12) or fly.
	for z in range(3, 6):
		for x in range(12, 15):
			elevations[Vector2i(x, z)] = 28
	elevations[Vector2i(14, 2)] = 40
	elevations[Vector2i(13, 2)] = 40

	# Isolated high block to test JM limits from flat ground (JM 20 cannot hop 0->28).
	elevations[Vector2i(2, 3)] = 28
	elevations[Vector2i(3, 3)] = 20

	# Geo panels
	for z in range(8, 11):
		for x in range(2, 5):
			if elevations[Vector2i(x, z)] == 0:
				geo_info[Vector2i(x, z)] = {"color": "red", "effect": "ATK +50%"}
	for z in range(12, 15):
		for x in range(11, 14):
			geo_info[Vector2i(x, z)] = {"color": "blue", "effect": "EXP +50%"}


func _build_tiles() -> void:
	for z in HEIGHT:
		for x in WIDTH:
			var pos := Vector2i(x, z)
			var elev: int = int(elevations[pos])
			var body := StaticBody3D.new()
			body.name = "Tile_%d_%d" % [x, z]
			body.position = grid_to_world(pos)
			body.set_meta("grid_pos", pos)

			var mesh := MeshInstance3D.new()
			var box := BoxMesh.new()
			var h := 0.18 + float(elev) * ELEV_SCALE
			box.size = Vector3(0.96, h, 0.96)
			mesh.mesh = box
			mesh.position = Vector3(0, h * 0.5, 0)
			mesh.material_override = _material_for(pos, elev)
			mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			body.add_child(mesh)

			var col := CollisionShape3D.new()
			var shape := BoxShape3D.new()
			shape.size = Vector3(0.96, h, 0.96)
			col.shape = shape
			col.position = Vector3(0, h * 0.5, 0)
			body.add_child(col)

			var overlay := MeshInstance3D.new()
			var plane := BoxMesh.new()
			plane.size = Vector3(0.9, 0.04, 0.9)
			overlay.mesh = plane
			overlay.position = Vector3(0, h + 0.03, 0)
			overlay.visible = false
			body.add_child(overlay)

			add_child(body)
			tile_nodes[pos] = body
			highlight_nodes[pos] = overlay

	_spawn_geo_markers()
	_spawn_base_label()


func _material_for(pos: Vector2i, elev: int) -> StandardMaterial3D:
	if pos == base_panel:
		return _mat_base
	if geo_info.has(pos):
		return _mat_geo_red if geo_info[pos]["color"] == "red" else _mat_geo_blue
	if elev >= 40:
		return _mat_peak
	if elev >= 28:
		return _mat_high
	if elev >= 16:
		return _mat_platform
	if elev > 0:
		return _mat_step
	return _mat_ground


func _spawn_geo_markers() -> void:
	var placed := {}
	for pos in geo_info.keys():
		var color: String = geo_info[pos]["color"]
		if placed.has(color):
			continue
		placed[color] = true
		var marker := MeshInstance3D.new()
		var prism := PrismMesh.new()
		prism.size = Vector3(0.35, 0.55, 0.35)
		marker.mesh = prism
		marker.material_override = _mat_geo_red if color == "red" else _mat_geo_blue
		marker.position = grid_to_world(pos) + Vector3(0, tile_top(pos) + 0.4, 0)
		marker.name = "GeoSymbol_%s" % color
		add_child(marker)

		var label := Label3D.new()
		label.text = "GEO %s\n%s" % [color.to_upper(), geo_info[pos]["effect"]]
		label.font_size = 28
		label.pixel_size = 0.008
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.modulate = Color(1, 0.95, 0.8)
		label.position = marker.position + Vector3(0, 0.45, 0)
		add_child(label)


func _spawn_base_label() -> void:
	var label := Label3D.new()
	label.text = "BASE PANEL"
	label.font_size = 32
	label.pixel_size = 0.008
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.modulate = Color(0.7, 0.9, 1.0)
	label.position = grid_to_world(base_panel) + Vector3(0, tile_top(base_panel) + 0.55, 0)
	add_child(label)


func grid_to_world(pos: Vector2i) -> Vector3:
	var ox := -float(WIDTH) * 0.5 + 0.5
	var oz := -float(HEIGHT) * 0.5 + 0.5
	return Vector3(ox + float(pos.x) * TILE, 0.0, oz + float(pos.y) * TILE)


func tile_top(pos: Vector2i) -> float:
	var elev: int = int(elevations.get(pos, 0))
	return 0.18 + float(elev) * ELEV_SCALE


func world_stand(pos: Vector2i) -> Vector3:
	return grid_to_world(pos) + Vector3(0, tile_top(pos), 0)


func elevation_at(pos: Vector2i) -> int:
	return int(elevations.get(pos, 0))


func clear_highlights() -> void:
	for pos in highlight_nodes.keys():
		highlight_nodes[pos].visible = false


func highlight(tiles: Array, kind: String) -> void:
	var mat := _mat_move
	match kind:
		"path":
			mat = _mat_path
		"attack":
			mat = _mat_attack
		"throw":
			mat = _mat_throw
		"hover":
			mat = _mat_hover
		"skill":
			mat = _mat_skill
		"aoe":
			mat = _mat_aoe
		_:
			mat = _mat_move
	for t in tiles:
		var pos: Vector2i = t
		if highlight_nodes.has(pos):
			highlight_nodes[pos].material_override = mat
			highlight_nodes[pos].visible = true


func pick_tile(camera: Camera3D, screen_pos: Vector2) -> Vector2i:
	var from := camera.project_ray_origin(screen_pos)
	var dir := camera.project_ray_normal(screen_pos)
	var space := get_world_3d().direct_space_state
	var query := PhysicsRayQueryParameters3D.create(from, from + dir * 200.0)
	var hit := space.intersect_ray(query)
	if hit.is_empty():
		return Vector2i(-1, -1)
	var collider = hit.get("collider")
	if collider and collider.has_meta("grid_pos"):
		return collider.get_meta("grid_pos")
	return Vector2i(-1, -1)
