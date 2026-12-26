extends Node3D
## Actual hinged door with a physical passage trigger behind the leaf.
signal crossed(body: Node3D)
signal motion_started(opening: bool)
signal motion_finished(opened: bool)
signal motion_reset
@onready var leaf: AnimatableBody3D = $Leaf
@onready var crossing: Area3D = $Crossing
@onready var interaction_target: Area3D = $InteractionTarget
var is_open := false
var moving := false
var motion: Tween

func _ready() -> void:
	crossing.body_entered.connect(_on_body_entered)

func interact(player: Node3D) -> bool:
	if moving:
		return false
	# Avoid closing onto the player while they are at the threshold.
	if is_open and to_local(player.global_position).z > -0.65:
		return false
	is_open = not is_open
	moving = true
	var angle := -PI / 2.0 if is_open else 0.0
	motion = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	motion.tween_property(leaf, "rotation:y", angle, 0.65).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	motion.finished.connect(func():
		moving = false
		motion_finished.emit(is_open)
	)
	motion_started.emit(is_open)
	return true

func reset_closed() -> void:
	if motion and motion.is_valid():
		motion.kill()
	leaf.rotation.y = 0.0
	is_open = false
	moving = false
	motion_reset.emit()

func _on_body_entered(body: Node3D) -> void:
	if is_open and body is CharacterBody3D:
		crossed.emit(body)
