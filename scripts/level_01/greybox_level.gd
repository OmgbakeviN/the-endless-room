extends Node3D
## Level 01: playable observation loop. Scene and physics remain independent of rules.
const RoomState = preload("res://scripts/level_01/room_state_manager.gd")
const Anomalies = preload("res://scripts/level_01/anomaly_manager.gd")
const LoopRules = preload("res://scripts/level_01/loop_manager.gd")
@export_range(0.0, 1.0, 0.05) var anomaly_probability: float = 0.5
@onready var player = $Player
@onready var room_spawn: Marker3D = $EndlessRoom/Spawn
@onready var return_spawn: Marker3D = $TransitionCorridors/ReturnSpawn
@onready var prompt: Label = $Interface/HUD/Prompt
@onready var note_ui: ColorRect = $Interface/HUD/ReadNote
@onready var note_label: Label = $Interface/HUD/ReadNote/NoteText
@onready var crosshair: Label = $Interface/HUD/Crosshair
@onready var anomaly_door = $TransitionCorridors/AnomalyCorridor/LoopDoor
@onready var normal_door = $TransitionCorridors/NormalCorridor/LoopDoor
@onready var counter: Label3D = $EndlessRoom/Zone06_Progress/Counter
@onready var sign_a: Label3D = $EndlessRoom/Architecture/AnomalyDoor/Title
@onready var sign_b: Label3D = $EndlessRoom/Architecture/NormalDoor/Title

var room_state = RoomState.new()
var anomalies
var loop
var passage_count: int = 0
var busy: bool = false
var last_exit: String = ""
var last_result: String = ""
var focused_door: Node3D
var focused_note: bool = false
signal passage_tested(choice: String)
signal round_resolved(result: String, progress: int)
signal level_completed

func _ready() -> void:
	room_state.capture($EndlessRoom)
	anomalies = Anomalies.new(room_state)
	loop = LoopRules.new(anomalies)
	loop.probability = anomaly_probability
	loop.reset()
	anomaly_door.crossed.connect(_on_exit.bind("ANOMALIE"))
	normal_door.crossed.connect(_on_exit.bind("AUCUNE ANOMALIE"))
	prompt.hide()
	note_ui.hide()
	_update_counter()

func _physics_process(_delta: float) -> void:
	focused_door = null
	focused_note = false
	prompt.hide()
	if busy or note_ui.visible or Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		return
	var hit := _find_target()
	if hit == null: return
	if hit.is_in_group("endless_rules_note"):
		focused_note = true
		prompt.text = "[E] Lire la note"
	else:
		focused_door = hit
		if loop.phase == LoopRules.Phase.COMPLETE:
			prompt.text = "Terminé"
		elif focused_door.moving:
			prompt.text = "..."
		else:
			prompt.text = "[E] Fermer" if focused_door.is_open else "[E] Ouvrir"
	prompt.show()

func _find_target() -> Node3D:
	var cam: Camera3D = player.camera
	var start := cam.global_position
	var query := PhysicsRayQueryParameters3D.create(start, start - cam.global_transform.basis.z * 2.15)
	query.exclude = [player.get_rid()]
	query.collide_with_areas = true
	query.collide_with_bodies = true
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty(): return null
	var candidate: Node = hit.collider
	while candidate != null:
		if candidate.is_in_group("greybox_loop_door") or candidate.is_in_group("endless_rules_note"):
			return candidate as Node3D
		candidate = candidate.get_parent()
	return null

func _find_door() -> Node3D:
	var target := _find_target()
	return target if target != null and target.is_in_group("greybox_loop_door") else null

func _on_exit(body: Node3D, choice: String) -> void:
	if body != player or busy or loop.phase == LoopRules.Phase.COMPLETE:
		return
	busy = true
	player.controls_enabled = false
	call_deferred("_transition", choice)

func _transition(choice: String) -> void:
	# Only called after crossing a real open terminal door, outside the room.
	last_result = loop.submit(choice == "ANOMALIE")
	player.teleport_to(return_spawn)
	anomaly_door.reset_closed()
	normal_door.reset_closed()
	passage_count += 1
	last_exit = choice
	prompt.hide()
	focused_door = null
	_update_counter()
	passage_tested.emit(choice)
	round_resolved.emit(last_result, loop.progress)
	if last_result == "completed": level_completed.emit()
	await get_tree().physics_frame
	player.controls_enabled = true
	busy = false

func _update_counter() -> void:
	counter.text = "%d / %d" % [loop.progress, LoopRules.TARGET]
	var complete: bool = loop.phase == LoopRules.Phase.COMPLETE
	sign_a.text = "TERMINÉ" if complete else "ANOMALIE"
	sign_b.text = "TERMINÉ" if complete else "AUCUNE ANOMALIE"

func _open_note() -> void:
	if loop.phase == LoopRules.Phase.COMPLETE:
		note_label.text = "ÉPREUVE RÉUSSIE.\n\n8 / 8 — TERMINÉ\n\n[E] Fermer"
	else:
		note_label.text = "OBSERVE. SOUVIENS-TOI.\n\nLa salle originale est ton point de référence.\nSi un objet change, emprunte ANOMALIE.\nSi rien ne change, emprunte AUCUNE ANOMALIE.\nIgnore les apparitions et les événements temporaires.\n\nLa première traversée normale commence l'épreuve.\nHuit bonnes décisions consécutives pour sortir.\nUne erreur te ramène à la salle originale.\n\n[E] Fermer"
	note_ui.show()
	crosshair.hide()
	prompt.hide()
	player.controls_enabled = false

func _close_note() -> void:
	note_ui.hide()
	crosshair.show()
	player.controls_enabled = true

func _input(event: InputEvent) -> void:
	if note_ui != null and note_ui.visible and event is InputEventKey and event.pressed and not event.echo:
		if event.keycode in [KEY_E, KEY_ESCAPE] or event.physical_keycode == KEY_E:
			_close_note()
		get_viewport().set_input_as_handled()

func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and not busy and not note_ui.visible:
		if (event.keycode == KEY_E or event.physical_keycode == KEY_E) and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			if focused_note:
				_open_note()
				get_viewport().set_input_as_handled()
			elif focused_door != null and loop.phase != LoopRules.Phase.COMPLETE:
				focused_door.interact(player)
				get_viewport().set_input_as_handled()
		elif event.keycode == KEY_R:
			reset_level()

func reset_level() -> void:
	loop.reset()
	player.teleport_to(room_spawn)
	anomaly_door.reset_closed()
	normal_door.reset_closed()
	passage_count = 0
	last_exit = ""
	last_result = ""
	_update_counter()

func _process(_delta: float) -> void:
	if not busy and player.position.y < -2.0:
		player.teleport_to(room_spawn)
