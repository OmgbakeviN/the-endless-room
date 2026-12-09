extends Node3D
## Reusable door: aim with the current Camera3D, then press E.
## Does not require changes to the player script or Input Map.

signal state_changed(opened: bool)
signal lock_changed(locked_now: bool)

@export var locked: bool = false
@export_range(1.0, 4.0, 0.1) var interaction_distance: float = 2.3
@export_range(0.2, 3.0, 0.1) var animation_duration: float = 0.85
@export_range(-110.0, 110.0, 1.0) var open_angle: float = -95.0

@onready var leaf: AnimatableBody3D = $DoorLeaf
@onready var target: Area3D = $InteractionTarget
@onready var clearance: Area3D = $SwingClearance
@onready var prompt: Label = $Interface/Prompt

var is_open: bool = false
var is_moving: bool = false
var _focused: bool = false
var _opening: bool = false
var _motion: Tween
var _closed_angle: float

func _ready() -> void:
	_closed_angle = leaf.rotation.y
	prompt.hide()

func _physics_process(_delta: float) -> void:
	if is_moving and not _opening and _swing_occupied():
		# Someone stepped into the swinging door: reopen rather than trap them.
		_animate_to(true)
	_focused = Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and _find_focus()
	prompt.visible = _focused
	if not _focused:
		return
	if locked:
		prompt.text = "Porte verrouillée"
	elif is_moving:
		prompt.text = "..."
	elif is_open and _swing_occupied():
		prompt.text = "Éloigne-toi du passage"
	else:
		prompt.text = "[E] Fermer" if is_open else "[E] Ouvrir"

func _find_focus() -> bool:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return false
	var origin := camera.global_position
	var direction := -camera.global_transform.basis.z.normalized()
	var query := PhysicsRayQueryParameters3D.create(origin, origin + direction * interaction_distance)
	query.collide_with_areas = true
	query.collide_with_bodies = true
	var ancestor: Node = camera
	while ancestor != null:
		if ancestor is CollisionObject3D:
			query.exclude = [ancestor.get_rid()]
			break
		ancestor = ancestor.get_parent()
	var result := get_world_3d().direct_space_state.intersect_ray(query)
	if result.is_empty():
		return false
	return result.collider == target or result.collider == leaf

func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if (event.physical_keycode == KEY_E or event.keycode == KEY_E) and _focused:
			interact()
			get_viewport().set_input_as_handled()

func interact() -> bool:
	if locked or is_moving:
		return false
	if is_open and _swing_occupied():
		return false
	_animate_to(not is_open)
	return true

func set_door_locked(value: bool) -> void:
	locked = value
	lock_changed.emit(locked)

func _swing_occupied() -> bool:
	for body in clearance.get_overlapping_bodies():
		if body is CharacterBody3D:
			return true
	return false

func _animate_to(opened: bool) -> void:
	if _motion and _motion.is_valid():
		_motion.kill()
	_opening = opened
	is_moving = true
	var angle := _closed_angle + deg_to_rad(open_angle) if opened else _closed_angle
	_motion = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	_motion.tween_property(leaf, "rotation:y", angle, animation_duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_motion.finished.connect(func():
		is_open = opened
		is_moving = false
		state_changed.emit(is_open)
	)
