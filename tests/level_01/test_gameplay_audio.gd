extends SceneTree
var failed := false
func _initialize(): call_deferred("run")
func check(ok: bool, label: String):
	if ok: print("PASS ",label)
	else:
		printerr("FAIL ",label)
		failed = true

func run():
	var level = load("res://scenes/levels/level_01/level_01_greybox.tscn").instantiate()
	root.add_child(level)
	await physics_frame
	await process_frame
	var a = level.gameplay_audio
	var p = level.player
	check(a.SOUNDS.size() == 28, "28 PCM sound resources")
	for key in a.SOUNDS:
		var sound: AudioStreamWAV = a.SOUNDS[key]
		check(sound != null and sound.get_length() > 0.08 and sound.mix_rate == 22050, key + " imported with valid duration")
	check(a.ambience_sources.size() == 7, "seven fixed spatial emitters")
	for source in a.ambience_sources:
		check(source.stream.loop_mode == AudioStreamWAV.LOOP_FORWARD and source.stream.loop_end > 0, source.name + " seamless loop enabled")
		check(source.bus == a.AMBIENCE and source.max_distance > 0, source.name + " spatial bus and distance")
	check(AudioServer.get_bus_index(a.MASTER) >= 0, "independent level audio bus")
	var foley_bus = AudioServer.get_bus_index(a.FOLEY)
	check(AudioServer.get_bus_effect(foley_bus,0) is AudioEffectReverb, "light room reverb configured")
	check(a.surface_at(Vector3(0,.02,1)) == "rug", "rug surface classified")
	check(a.surface_at(Vector3(4,.02,2)) == "wood", "parquet surface classified")
	check(a.surface_at(Vector3(3.5,.02,7)) == "corridor", "corridor surface classified")
	p.controls_enabled = true
	p.step_distance = 0.0
	p.position = Vector3(4,.03,1)
	var before: int = a.steps_played
	p._accumulate_footsteps(0.0,true)
	check(a.steps_played == before, "stationary player has no step")
	p._accumulate_footsteps(.3,true)
	check(a.steps_played == before, "partial stride silent")
	p._accumulate_footsteps(.39,true)
	check(a.steps_played == before+1 and a.last_step_surface == "wood", "actual stride triggers parquet sound")
	var last: int = a.last_step_variant
	p._accumulate_footsteps(.68,true)
	check(a.steps_played == before+2 and a.last_step_variant != last, "variation avoids identical consecutive steps")
	p.position = Vector3(0,.03,1)
	p._accumulate_footsteps(.68,true)
	check(a.last_step_surface == "rug", "step plays rug effect")
	p.position = Vector3(3.5,.03,7)
	p._accumulate_footsteps(.68,true)
	check(a.last_step_surface == "corridor", "step plays corridor effect")
	before = a.steps_played
	p._accumulate_footsteps(.7,false)
	check(a.steps_played == before, "airborne movement does not trigger step")
	p.controls_enabled = false
	p._accumulate_footsteps(.7,true)
	check(a.steps_played == before, "disabled controls silent")
	p.step_distance = .5
	p.teleport_to(level.room_spawn)
	check(is_zero_approx(p.step_distance), "teleport resets stride")
	var door = level.anomaly_door
	var emitter = a.door_sources[door]
	check(door.interact(p), "physical door starts")
	check(emitter.stream == a.SOUNDS["door_open"], "opening plays local creak")
	await create_timer(.8).timeout
	check(emitter.stream == a.SOUNDS["door_latch"], "end animation triggers latch")
	door.reset_closed()
	check(not emitter.playing, "door reset stops previous sound")
	level._open_note()
	check(a.note.stream == a.SOUNDS["paper_note"], "reading note plays paper")
	level._close_note()
	level.round_resolved.emit("started",0)
	check(a.last_feedback == "started" and not a.feedback.playing, "memory passage has no scoring sound")
	level.round_resolved.emit("correct",1)
	check(a.feedback.stream == a.SOUNDS["counter_up"], "correct result sounds mechanical")
	level.round_resolved.emit("incorrect",0)
	check(a.reset_timer > 0 and a.ambient_duck < 0, "incorrect result causes short quiet")
	a._process(.5)
	check(a.feedback.stream == a.SOUNDS["counter_reset"], "reset sound after quiet")
	a._process(1.0)
	check(is_zero_approx(a.ambient_duck), "ambience returns")
	level.round_resolved.emit("completed",8)
	check(a.feedback.stream == a.SOUNDS["counter_complete"], "8/8 has distinct chime")
	level.anomalies.apply("A01")
	check(a.ambience_sources.size() == 7 and is_zero_approx(a.ambient_duck), "anomalies do not alter normal audio")
	level.anomalies.apply("")
	a.creak_timer = 0
	var old_creaks: int = a.creaks_played
	a._process(.1)
	check(a.creaks_played == old_creaks+1 and a.creak_timer >= 20.0, "ordinary timber creaks scheduled independently")
	a.set_audio_enabled(false)
	for source in a.ambience_sources:
		check(not source.playing, source.name + " stops on mute")
	before = a.steps_played
	a._on_footstep(Vector3.ZERO)
	check(a.steps_played == before, "muted footsteps ignored")
	a.set_audio_enabled(true)
	check(a.enabled, "audio can be restored")
	a.set_audio_enabled(false)
	await create_timer(.15).timeout
	level.queue_free()
	await process_frame
	quit(1 if failed else 0)
