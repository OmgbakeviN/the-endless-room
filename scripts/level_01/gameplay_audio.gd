extends Node3D
## Phase 1: ordinary, persistent diegetic audio. Never reads the anomaly ID.
## Future horror directors can use their own independent spatial sound players.
const MASTER := "EndlessRoom"
const FOLEY := "EndlessRoomFoley"
const AMBIENCE := "EndlessRoomAmbience"
const FEEDBACK := "EndlessRoomFeedback"
const SOUNDS := {
	"clock_longcase": preload("res://assets/audio/level_01/clock_longcase.wav"),
	"clock_mantel": preload("res://assets/audio/level_01/clock_mantel.wav"),
	"counter_complete": preload("res://assets/audio/level_01/counter_complete.wav"),
	"counter_reset": preload("res://assets/audio/level_01/counter_reset.wav"),
	"counter_up": preload("res://assets/audio/level_01/counter_up.wav"),
	"door_close": preload("res://assets/audio/level_01/door_close.wav"),
	"door_latch": preload("res://assets/audio/level_01/door_latch.wav"),
	"door_open": preload("res://assets/audio/level_01/door_open.wav"),
	"electric_hum": preload("res://assets/audio/level_01/electric_hum.wav"),
	"paper_note": preload("res://assets/audio/level_01/paper_note.wav"),
	"rain_window": preload("res://assets/audio/level_01/rain_window.wav"),
	"room_tone": preload("res://assets/audio/level_01/room_tone.wav"),
	"step_corridor_1": preload("res://assets/audio/level_01/step_corridor_1.wav"),
	"step_corridor_2": preload("res://assets/audio/level_01/step_corridor_2.wav"),
	"step_corridor_3": preload("res://assets/audio/level_01/step_corridor_3.wav"),
	"step_corridor_4": preload("res://assets/audio/level_01/step_corridor_4.wav"),
	"step_rug_1": preload("res://assets/audio/level_01/step_rug_1.wav"),
	"step_rug_2": preload("res://assets/audio/level_01/step_rug_2.wav"),
	"step_rug_3": preload("res://assets/audio/level_01/step_rug_3.wav"),
	"step_rug_4": preload("res://assets/audio/level_01/step_rug_4.wav"),
	"step_wood_1": preload("res://assets/audio/level_01/step_wood_1.wav"),
	"step_wood_2": preload("res://assets/audio/level_01/step_wood_2.wav"),
	"step_wood_3": preload("res://assets/audio/level_01/step_wood_3.wav"),
	"step_wood_4": preload("res://assets/audio/level_01/step_wood_4.wav"),
	"wind_exterior": preload("res://assets/audio/level_01/wind_exterior.wav"),
	"wood_creak_1": preload("res://assets/audio/level_01/wood_creak_1.wav"),
	"wood_creak_2": preload("res://assets/audio/level_01/wood_creak_2.wav"),
	"wood_creak_3": preload("res://assets/audio/level_01/wood_creak_3.wav"),
}
const RUG_HALF := Vector2(2.4, 1.95)
var enabled := true
var gain_db := 0.0
var level: Node3D
var rng := RandomNumberGenerator.new()
var ambience_sources: Array[AudioStreamPlayer3D] = []
var ambience_levels: Array[float] = []
var step_sources: Array[AudioStreamPlayer3D] = []
var door_sources: Dictionary = {}
var feedback: AudioStreamPlayer3D
var note: AudioStreamPlayer
var creak: AudioStreamPlayer3D
var creak_timer := 0.0
var next_step_index := 0
var last_step_variant := -1
var last_step_surface := ""
var last_feedback := ""
var reset_timer := 0.0
var ambient_duck := 0.0
var steps_played := 0
var creaks_played := 0

func configure(owner_level: Node3D, active: bool, gain: float) -> void:
	level = owner_level
	enabled = active
	gain_db = gain
	rng.randomize()
	_ensure_buses()
	var room := level.get_node("EndlessRoom") as Node3D
	# All sources are owned by this director, not captured observation objects.
	# Their locations are anchored to architecture, even if a prop is anomalous.
	_add_ambience("RainPane1", "rain_window", room.to_global(Vector3(6.84, 1.95, -2.9)), -18.0, 4.0, 12.0, 0.0)
	_add_ambience("RainPane2", "rain_window", room.to_global(Vector3(6.84, 1.95, 1.15)), -21.0, 4.0, 12.0, 6.3)
	_add_ambience("ExteriorWind", "wind_exterior", room.to_global(Vector3(6.65, 2.2, -1.0)), -25.0, 5.0, 15.0, 2.4)
	_add_ambience("MantelTick", "clock_mantel", room.to_global(Vector3(0, 1.46, -5.18)), -17.0, 1.5, 9.0, 0.0)
	_add_ambience("LongcaseTick", "clock_longcase", room.to_global(Vector3(5.39, 1.73, 5.03)), -15.0, 1.8, 9.0, 0.46)
	_add_ambience("ElectricalHum", "electric_hum", room.to_global(Vector3(-6.63, 1.1, 2.75)), -28.0, 2.0, 8.0, 0.0)
	_add_ambience("RoomTone", "room_tone", room.to_global(Vector3(0, 2.5, 0)), -29.0, 9.0, 22.0, 0.0)
	for i in range(3):
		step_sources.append(_spatial("Step%d" % i, FOLEY, 1.8, 8.0))
	creak = _spatial("TimberCreak", FOLEY, 2.5, 11.0)
	creak_timer = rng.randf_range(16.0, 30.0)
	for door in [level.anomaly_door, level.normal_door]:
		var emitter := _spatial("DoorAudio", FOLEY, 2.3, 12.0)
		emitter.global_position = door.to_global(Vector3(0, 1, 0))
		door_sources[door] = emitter
		door.motion_started.connect(_door_started.bind(door))
		door.motion_finished.connect(_door_finished.bind(door))
		door.motion_reset.connect(_door_reset.bind(door))
	feedback = _spatial("MechanicalCounter", FEEDBACK, 6.0, 18.0)
	feedback.global_position = level.counter.global_position
	note = AudioStreamPlayer.new()
	note.name = "NotePaper"
	note.bus = FOLEY
	add_child(note)
	level.player.footstep.connect(_on_footstep)
	level.round_resolved.connect(_on_round_resolved)

func _ensure_buses() -> void:
	# Do not overwrite pre-existing project buses or their user settings.
	_ensure_bus(MASTER, "Master")
	_ensure_bus(AMBIENCE, MASTER)
	_ensure_bus(FEEDBACK, MASTER)
	if AudioServer.get_bus_index(FOLEY) == -1:
		var idx := _ensure_bus(FOLEY, MASTER)
		var reverb := AudioEffectReverb.new()
		reverb.room_size = 0.35
		reverb.damping = 0.65
		reverb.dry = 0.92
		reverb.wet = 0.14
		AudioServer.add_bus_effect(idx, reverb)

func _ensure_bus(bus_name: String, target: String) -> int:
	var index := AudioServer.get_bus_index(bus_name)
	if index != -1:
		return index
	AudioServer.add_bus()
	index = AudioServer.bus_count - 1
	AudioServer.set_bus_name(index, bus_name)
	AudioServer.set_bus_send(index, target)
	return index

func _spatial(node_name: String, bus_name: String, size: float, distance: float) -> AudioStreamPlayer3D:
	var p := AudioStreamPlayer3D.new()
	p.name = node_name
	p.bus = bus_name
	p.unit_size = size
	p.max_distance = distance
	p.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
	p.max_polyphony = 1
	add_child(p, true)
	return p

func _loop_stream(key: String) -> AudioStreamWAV:
	var stream := (SOUNDS[key] as AudioStreamWAV).duplicate() as AudioStreamWAV
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_begin = 0
	# Source assets are mono signed 16-bit PCM.
	stream.loop_end = int(stream.get_length() * stream.mix_rate)
	return stream

func _add_ambience(label: String, key: String, position: Vector3, db: float, size: float, distance: float, offset: float) -> void:
	var p := _spatial(label, AMBIENCE, size, distance)
	p.global_position = position
	p.stream = _loop_stream(key)
	p.volume_db = db + gain_db
	ambience_sources.append(p)
	ambience_levels.append(db)
	if enabled:
		p.play(offset)

func surface_at(world_position: Vector3) -> String:
	var room := level.get_node("EndlessRoom") as Node3D
	var p := room.to_local(world_position)
	if p.z > 5.5:
		return "corridor"
	var rug := level.room_state.object("Rug") as Node3D
	var relative := rug.to_local(world_position)
	if absf(relative.x) <= RUG_HALF.x and absf(relative.z) <= RUG_HALF.y:
		return "rug"
	return "wood"

func _on_footstep(world_position: Vector3) -> void:
	if not enabled: return
	var surface := surface_at(world_position)
	var variant := rng.randi_range(1, 4)
	if surface == last_step_surface and variant == last_step_variant:
		variant = (variant % 4) + 1
	last_step_surface = surface
	last_step_variant = variant
	var p := step_sources[next_step_index]
	next_step_index = (next_step_index + 1) % step_sources.size()
	p.global_position = world_position + Vector3(0, 0.06, 0)
	_play(p, "step_%s_%d" % [surface, variant], -10.0 if surface != "rug" else -12.0, rng.randf_range(0.97, 1.04))
	steps_played += 1

func _play(p: AudioStreamPlayer3D, key: String, db: float, pitch := 1.0) -> void:
	if not enabled: return
	p.stop()
	p.stream = SOUNDS[key]
	p.volume_db = db + gain_db
	p.pitch_scale = pitch
	p.play()

func _door_started(opening: bool, door: Node3D) -> void:
	_play(door_sources[door], "door_open" if opening else "door_close", -12.0)

func _door_finished(opened: bool, door: Node3D) -> void:
	_play(door_sources[door], "door_latch", -18.0 if opened else -15.0)

func _door_reset(door: Node3D) -> void:
	door_sources[door].stop()

func play_note() -> void:
	if not enabled: return
	note.stop()
	note.stream = SOUNDS["paper_note"]
	note.volume_db = -14.0 + gain_db
	note.pitch_scale = rng.randf_range(0.96, 1.04)
	note.play()

func _on_round_resolved(result: String, _progress: int) -> void:
	if not enabled: return
	# Resolved choices only. No sound tells the player which door is correct beforehand.
	for p in step_sources: p.stop()
	feedback.stop()
	reset_timer = 0.0
	ambient_duck = 0.0
	last_feedback = result
	match result:
		"correct":
			_play(feedback, "counter_up", -7.0)
		"incorrect":
			reset_timer = 0.42
			ambient_duck = -12.0
		"completed":
			_play(feedback, "counter_complete", -8.0)

func reset_audio() -> void:
	reset_timer = 0.0
	ambient_duck = 0.0
	last_feedback = ""
	last_step_surface = ""
	last_step_variant = -1
	for p in step_sources: p.stop()
	for p in door_sources.values(): p.stop()
	if is_instance_valid(feedback): feedback.stop()
	if is_instance_valid(note): note.stop()
	if is_instance_valid(creak): creak.stop()
	for i in range(ambience_sources.size()):
		ambience_sources[i].volume_db = ambience_levels[i] + gain_db

func set_audio_enabled(active: bool) -> void:
	if enabled == active: return
	enabled = active
	reset_audio()
	for p in ambience_sources:
		if active: p.play()
		else: p.stop()

func _process(delta: float) -> void:
	if not enabled or level == null: return
	if reset_timer > 0.0:
		reset_timer -= delta
		if reset_timer <= 0.0:
			_play(feedback, "counter_reset", -6.5)
	else:
		ambient_duck = move_toward(ambient_duck, 0.0, delta * 18.0)
	for i in range(ambience_sources.size()):
		ambience_sources[i].volume_db = ambience_levels[i] + gain_db + ambient_duck
	# Normal timber settling, independent of round outcome and anomaly selection.
	creak_timer -= delta
	if creak_timer <= 0.0:
		creak_timer = rng.randf_range(20.0, 42.0)
		var room := level.get_node("EndlessRoom") as Node3D
		creak.global_position = room.to_global(Vector3(rng.randf_range(-5.7, 5.7), 0.1, rng.randf_range(-4.3, 4.3)))
		_play(creak, "wood_creak_%d" % rng.randi_range(1, 3), -25.0, rng.randf_range(0.94, 1.06))
		creaks_played += 1

func _exit_tree() -> void:
	# Stop streams explicitly when leaving this level.
	for child in get_children():
		if child is AudioStreamPlayer3D or child is AudioStreamPlayer:
			child.stop()
