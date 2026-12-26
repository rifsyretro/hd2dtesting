class_name TacticalCamera
extends Node3D

signal yaw_changed(steps: int)

var yaw_steps: int = 0
var yaw_target: float = deg_to_rad(45.0)
var pitch: float = deg_to_rad(-38.0)
var distance: float = 22.0
var pan: Vector3 = Vector3(0.4, 0.0, 1.2)
var rotating: bool = false

var camera: Camera3D


func _ready() -> void:
	camera = get_node_or_null("Camera3D")
	if camera == null:
		camera = Camera3D.new()
		camera.name = "Camera3D"
		add_child(camera)
	camera.current = true
	camera.fov = 38.0
	var attrs := CameraAttributesPractical.new()
	attrs.dof_blur_far_enabled = true
	attrs.dof_blur_far_distance = 22.0
	attrs.dof_blur_far_transition = 8.0
	attrs.dof_blur_amount = 0.08
	camera.attributes = attrs
	_apply_transform()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			distance = clampf(distance - 1.1, 8.0, 28.0)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			distance = clampf(distance + 1.1, 8.0, 28.0)


func _process(delta: float) -> void:
	var pan_speed := 8.0 * delta * (distance / 16.0)
	var input_dir := Vector3.ZERO
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		input_dir.z -= 1.0
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		input_dir.z += 1.0
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		input_dir.x -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		input_dir.x += 1.0
	if input_dir != Vector3.ZERO:
		var yaw := float(yaw_steps) * PI * 0.5
		var rotated := Vector3(
			input_dir.x * cos(yaw) - input_dir.z * sin(yaw),
			0.0,
			input_dir.x * sin(yaw) + input_dir.z * cos(yaw)
		)
		pan += rotated.normalized() * pan_speed
		pan.x = clampf(pan.x, -8.0, 8.0)
		pan.z = clampf(pan.z, -8.0, 8.0)

	var current_yaw := yaw_target
	# Smooth rotate toward target yaw.
	var desired := deg_to_rad(45.0) + float(yaw_steps) * PI * 0.5
	yaw_target = lerp_angle(yaw_target, desired, 1.0 - exp(-10.0 * delta))
	_apply_transform()


func rotate_steps(dir: int) -> void:
	yaw_steps = posmod(yaw_steps + dir, 4)
	yaw_changed.emit(yaw_steps)


func _apply_transform() -> void:
	var offset := Vector3(
		cos(pitch) * sin(yaw_target),
		-sin(pitch),
		cos(pitch) * cos(yaw_target)
	) * distance
	global_position = pan
	camera.position = offset
	camera.look_at(pan + Vector3(0, 0.6, 0), Vector3.UP)
