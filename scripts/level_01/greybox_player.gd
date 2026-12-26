extends CharacterBody3D
## Standalone first-person controller for the greybox only.
@export var walk_speed: float = 3.5
@export var mouse_sensitivity: float = 0.0025
@onready var camera: Camera3D = $Camera3D
var controls_enabled: bool = true
signal footstep(world_position: Vector3)
const STEP_DISTANCE := 0.68
var step_distance := 0.0

func _accumulate_footsteps(distance: float, grounded: bool) -> void:
	if not grounded or not controls_enabled:
		step_distance = 0.0
		return
	if distance <= 0.001:
		return
	step_distance += distance
	if step_distance >= STEP_DISTANCE:
		step_distance = fmod(step_distance, STEP_DISTANCE)
		footstep.emit(global_position)

func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
			get_viewport().set_input_as_handled()
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if event is InputEventMouseMotion and controls_enabled and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		rotate_y(-event.relative.x * mouse_sensitivity)
		camera.rotation.x = clampf(camera.rotation.x - event.relative.y * mouse_sensitivity, -1.45, 1.45)

func _pressed(a: Key, b: Key) -> bool:
	return Input.is_key_pressed(a) or Input.is_key_pressed(b)

func _physics_process(delta: float) -> void:
	if not controls_enabled:
		velocity = Vector3.ZERO
		step_distance = 0.0
		return
	var direction := Vector3.ZERO
	if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		if _pressed(KEY_W, KEY_Z) or Input.is_key_pressed(KEY_UP): direction.z -= 1.0
		if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN): direction.z += 1.0
		if _pressed(KEY_A, KEY_Q) or Input.is_key_pressed(KEY_LEFT): direction.x -= 1.0
		if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT): direction.x += 1.0
	direction = (global_transform.basis * direction.normalized())
	velocity.x = direction.x * walk_speed
	velocity.z = direction.z * walk_speed
	if not is_on_floor():
		velocity.y -= 9.8 * delta
	else:
		velocity.y = 0.0
	var before := global_position
	move_and_slide()
	var movement := global_position - before
	_accumulate_footsteps(Vector2(movement.x, movement.z).length(), is_on_floor())

func teleport_to(marker: Marker3D) -> void:
	step_distance = 0.0
	global_transform = marker.global_transform
	camera.rotation = Vector3.ZERO
	velocity = Vector3.ZERO
	if has_method("reset_physics_interpolation"):
		call("reset_physics_interpolation")
