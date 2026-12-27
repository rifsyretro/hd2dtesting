class_name TacticalUnit
extends Node3D

const CELL_W := 120
const CELL_H := 192
const ANIM_ROWS := {
	"stand": 0,
	"idle": 1,
	"walk": 2,
	"dash": 3,
	"jump": 4,
	"damage": 5,
	"attack": 6,
	"lift": 7,
	"throw": 8,
}
const ANIM_FRAMES := {
	"stand": 1, "idle": 4, "walk": 4, "dash": 4, "jump": 4,
	"damage": 2, "attack": 4, "lift": 2, "throw": 4,
}

var unit_id: String = ""
var class_id: String = ""
var equipped_weapon_id: String = ""
var facing: String = "SW"
var anim_name: String = "idle"
var anim_frame: int = 0
var anim_time: float = 0.0
var camera_yaw_steps: int = 0
var color_mode: String = SpriteSheet.COLOR_INDEXED
var tier: int = 1

var sprite: Sprite3D
var shadow: MeshInstance3D
var weapon_marker: Marker3D
var select_ring: MeshInstance3D
var hp_label: Label3D

var _front: Texture2D
var _back: Texture2D
var _front_n: Texture2D
var _back_n: Texture2D
var _mat: ShaderMaterial
var _use_front: bool = true
var _sheet_meta: Dictionary = {}


func setup(unit: Dictionary, data: UnitClassData) -> void:
	unit_id = String(unit["id"])
	class_id = data.id
	equipped_weapon_id = String(unit.get("equipped_weapon_id", ""))
	tier = int(unit.get("tier", 1))
	_front = load(SpriteSheet.front_path(class_id))
	_back = load(SpriteSheet.back_path(class_id))
	_sheet_meta = SpriteSheet.load_meta(class_id)
	color_mode = SpriteSheet.resolve_color_mode(class_id, _front)
	_front_n = SpriteSheet.load_optional_normal(class_id, "front_dl", _sheet_meta)
	_back_n = SpriteSheet.load_optional_normal(class_id, "back_ul", _sheet_meta)

	sprite = Sprite3D.new()
	sprite.texture = _front
	sprite.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	sprite.pixel_size = 0.013
	sprite.centered = true
	sprite.offset = Vector2(0, 96)
	sprite.shaded = false
	sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	sprite.region_enabled = true
	sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	add_child(sprite)

	_mat = ShaderMaterial.new()
	if color_mode == SpriteSheet.COLOR_FULL:
		_mat.shader = load("res://shaders/sprite_full_color.gdshader")
	else:
		_mat.shader = load("res://shaders/palette_swap.gdshader")
	_apply_tier_look(data, tier, int(unit["team"]))
	_mat.set_shader_parameter("albedo_tex", _front)
	_apply_normal_map()
	sprite.material_override = _mat

	shadow = MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.32
	cyl.bottom_radius = 0.32
	cyl.height = 0.02
	cyl.radial_segments = 16
	shadow.mesh = cyl
	var sm := StandardMaterial3D.new()
	sm.albedo_color = Color(0, 0, 0, 0.38)
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	shadow.material_override = sm
	shadow.position = Vector3(0, 0.02, 0)
	shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(shadow)

	weapon_marker = Marker3D.new()
	weapon_marker.name = "WeaponMarker"
	weapon_marker.position = Vector3(0.28, 0.85, 0.05)
	add_child(weapon_marker)

	select_ring = MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.34
	torus.outer_radius = 0.42
	select_ring.mesh = torus
	var rm := StandardMaterial3D.new()
	rm.albedo_color = Color(1.0, 0.9, 0.3, 0.9)
	rm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	select_ring.material_override = rm
	select_ring.visible = false
	select_ring.position = Vector3(0, 0.04, 0)
	add_child(select_ring)

	hp_label = Label3D.new()
	hp_label.font_size = 32
	hp_label.pixel_size = 0.009
	hp_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	hp_label.position = Vector3(0, 2.15, 0)
	hp_label.modulate = Color(1, 1, 1)
	add_child(hp_label)
	refresh_label(unit)
	play("idle")
	_apply_region()


func uses_full_color() -> bool:
	return color_mode == SpriteSheet.COLOR_FULL


func shader_path() -> String:
	if _mat == null or _mat.shader == null:
		return ""
	return String(_mat.shader.resource_path)


func _apply_tier_look(data: UnitClassData, unit_tier: int, team: int) -> void:
	tier = unit_tier
	if color_mode == SpriteSheet.COLOR_FULL:
		_mat.set_shader_parameter("tier", clampi(unit_tier, 1, 6))
	else:
		var pal: Array = data.palette_for_tier(unit_tier)
		_mat.set_shader_parameter("pal_primary", Color(String(pal[0])))
		_mat.set_shader_parameter("pal_secondary", Color(String(pal[1])))
		_mat.set_shader_parameter("pal_accent", Color(String(pal[2])))
		_mat.set_shader_parameter("pal_hair", Color(String(pal[3])))
		_mat.set_shader_parameter("pal_skin", Color(String(pal[4])))
	if team == 1:
		_mat.set_shader_parameter("team_tint", Color(1.0, 0.82, 0.82))
	else:
		_mat.set_shader_parameter("team_tint", Color(1, 1, 1))


func _apply_normal_map() -> void:
	if _mat == null:
		return
	var ntex: Texture2D = _front_n if _use_front else _back_n
	if ntex:
		_mat.set_shader_parameter("normal_texture", ntex)
		_mat.set_shader_parameter("use_normal_map", true)
	else:
		_mat.set_shader_parameter("use_normal_map", false)


func refresh_label(unit: Dictionary) -> void:
	equipped_weapon_id = String(unit.get("equipped_weapon_id", equipped_weapon_id))
	hp_label.text = "%s  %d/%d" % [unit.get("display_name", "?"), int(unit.get("hp", 0)), int(unit.get("max_hp", 0))]
	if int(unit.get("team", 0)) == 1:
		hp_label.modulate = Color(1.0, 0.7, 0.7)
	else:
		hp_label.modulate = Color(0.75, 0.9, 1.0)


func set_selected(on: bool) -> void:
	select_ring.visible = on


func set_camera_yaw_steps(steps: int) -> void:
	camera_yaw_steps = posmod(steps, 4)
	_apply_facing()


func face_world_delta(delta: Vector3) -> void:
	if delta.length() < 0.01:
		return
	# Rotate world delta into camera space so Q/E 90° turns keep isometric facing correct.
	var yaw := float(camera_yaw_steps) * PI * 0.5
	var rx := delta.x * cos(yaw) - delta.z * sin(yaw)
	var rz := delta.x * sin(yaw) + delta.z * cos(yaw)
	# Default camera looks from +X+Z, so screen-down is roughly +X+Z.
	if absf(rx) > absf(rz):
		facing = "SE" if rx > 0.0 else "NW"
	else:
		facing = "SW" if rz > 0.0 else "NE"
	# After mapping, convert camera-relative axes back to isometric names.
	# Camera-relative: +rx is screen-right-ish after yaw compensation.
	if absf(rx) >= absf(rz):
		facing = "SE" if rx >= 0.0 else "NW"
	else:
		facing = "SW" if rz >= 0.0 else "NE"
	_apply_facing()


func play(name: String) -> void:
	if not ANIM_ROWS.has(name):
		name = "idle"
	anim_name = name
	anim_frame = 0
	anim_time = 0.0
	_apply_region()


func flash_damage() -> void:
	if _mat:
		_mat.set_shader_parameter("flash", 1.0)
	play("damage")


func _process(delta: float) -> void:
	anim_time += delta
	var fps := 8.0 if anim_name in ["idle", "stand"] else 10.0
	var frames: int = int(ANIM_FRAMES.get(anim_name, 1))
	var next := int(anim_time * fps) % frames
	if next != anim_frame:
		anim_frame = next
		_apply_region()
	if _mat and anim_name != "damage":
		_mat.set_shader_parameter("flash", 0.0)
	elif _mat and anim_time > 0.18:
		_mat.set_shader_parameter("flash", 0.0)


func _apply_facing() -> void:
	# 2 drawn dirs + flip_h cover SE/SW/NW/NE.
	match facing:
		"SW":
			_use_front = true
			sprite.flip_h = false
		"SE":
			_use_front = true
			sprite.flip_h = true
		"NW":
			_use_front = false
			sprite.flip_h = false
		"NE":
			_use_front = false
			sprite.flip_h = true
		_:
			_use_front = true
			sprite.flip_h = false
	sprite.texture = _front if _use_front else _back
	if _mat:
		_mat.set_shader_parameter("albedo_tex", sprite.texture)
		_apply_normal_map()
	_apply_region()


func _apply_region() -> void:
	if sprite == null:
		return
	var row: int = int(ANIM_ROWS.get(anim_name, 1))
	sprite.region_rect = Rect2(anim_frame * CELL_W, row * CELL_H, CELL_W, CELL_H)
