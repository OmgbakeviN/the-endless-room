extends Node3D
## Independent horror event scheduler. Never reads current anomaly or score.
## No collisions, damage, forced camera control or changes to door logic.
const Figure = preload("res://scripts/level_01/horror_figure.gd")
const VISITORS = ["V01","V02","V03","V04","V05","V06","V07","V08","V09","V10"]
const PRESENCES = ["E01","E02","E03","E04","E05","E06","E07","E08","E09","E10","E11","E12","E13","E14","E15"]
const SCREAMERS = ["S01","S02","S03","S04","S05","S06","S07","S08","S09","S10","S11","S12","S13","S14","S15"]
const AUDIO = {
	"breath":preload("res://assets/audio/level_01/horror_breath.wav"),
	"whisper":preload("res://assets/audio/level_01/horror_whisper.wav"),
	"cry":preload("res://assets/audio/level_01/horror_cry.wav"),
	"hum":preload("res://assets/audio/level_01/horror_hum.wav"),
	"drag":preload("res://assets/audio/level_01/horror_drag.wav"),
	"knock":preload("res://assets/audio/level_01/horror_knock.wav"),
	"sting":preload("res://assets/audio/level_01/horror_sting.wav"),
	"glass":preload("res://assets/audio/level_01/horror_glass.wav"),
	"rattle":preload("res://assets/audio/level_01/horror_door_rattle.wav"),
	"phone":preload("res://assets/audio/level_01/horror_phone.wav"),
	"gramophone":preload("res://assets/audio/level_01/horror_gramophone.wav"),
	"laugh":preload("res://assets/audio/level_01/horror_laugh.wav"),
	"step":preload("res://assets/audio/level_01/step_wood_2.wav"),
}
var level: Node3D
var room: Node3D
var rng := RandomNumberGenerator.new()
var enabled := true
var active_id := ""
var elapsed := 0.0
var duration := 0.0
var cooldown := 11.0
var scare_cooldown := 22.0
var last_id := ""
var actor: Node3D
var emitter: AudioStreamPlayer3D
var ambience_states: Array[Dictionary] = []
var light_states: Array[Dictionary] = []
var overlays: Array[Dictionary] = []
var active_round := false
var sound_at := 0.0
var triggered := false
var prior_yaw := 0.0
var samples: Array[Dictionary] = []
var sample_clock := 0.0
var route_start := Vector3.ZERO
var route_end := Vector3.ZERO
var events_seen: Array[String] = []
var reduced_intensity := false

func configure(owner_level: Node3D, active: bool) -> void:
	level=owner_level
	room=level.get_node("EndlessRoom")
	enabled=active
	rng.randomize()
	emitter=AudioStreamPlayer3D.new()
	emitter.name="PresenceAudio"
	emitter.bus="EndlessRoomFoley"
	emitter.unit_size=2.8
	emitter.max_distance=14
	add_child(emitter)
	level.player.footstep.connect(_on_player_step)

func begin_round(active: bool) -> void:
	clear_event()
	active_round=active
	cooldown=rng.randf_range(8.0,17.0)
	samples.clear()
	sample_clock=0.0
	prior_yaw=level.player.rotation.y

func _position(local: Vector3) -> Vector3:
	return room.to_global(local)

func _play(key: String, where: Vector3, db: float) -> void:
	if not level.gameplay_audio.enabled: return
	emitter.stop()
	emitter.stream=AUDIO[key]
	emitter.global_position=where
	emitter.volume_db=db+level.gameplay_audio.gain_db-(5.0 if reduced_intensity else 0.0)
	emitter.pitch_scale=rng.randf_range(.95,1.03)
	emitter.play()

func _spawn(id: String, where: Vector3, yaw := 0.0) -> void:
	actor=Figure.new()
	actor.name="Manifestation"
	add_child(actor)
	actor.build(id)
	actor.global_position=where
	actor.rotation.y=yaw

func _look_actor() -> void:
	if not is_instance_valid(actor): return
	var target: Vector3=level.player.global_position
	target.y=actor.global_position.y
	if actor.global_position.distance_to(target)>.05: actor.look_at(target,Vector3.UP)

func _in_room() -> bool:
	var p:=room.to_local(level.player.global_position)
	return absf(p.x)<6.7 and p.z>-5.3 and p.z<5.25

func _seen(where: Vector3) -> bool:
	var cam: Camera3D=level.player.camera
	if cam.is_position_behind(where) or not cam.is_position_in_frustum(where): return false
	var query:=PhysicsRayQueryParameters3D.create(cam.global_position,where)
	query.exclude=[level.player.get_rid()]
	var hit:=room.get_world_3d().direct_space_state.intersect_ray(query)
	return hit.is_empty() or hit.position.distance_to(where)<.32

func _near(obj: String, dist: float) -> bool:
	return level.player.global_position.distance_to(level.room_state.object(obj).global_position)<dist

func _safe_forward(distance: float) -> Vector3:
	var cam: Camera3D=level.player.camera
	var f := -cam.global_transform.basis.z
	f.y=0
	f=f.normalized()
	var start: Vector3=cam.global_position
	var q:=PhysicsRayQueryParameters3D.create(start,start+f*distance)
	q.exclude=[level.player.get_rid()]
	var hit:=room.get_world_3d().direct_space_state.intersect_ray(q)
	if not hit.is_empty(): distance=maxf(.45,start.distance_to(hit.position)-.18)
	return start+f*distance

func _set_lights(factor: float) -> void:
	for light in room.find_children("*","Light3D",true,false):
		light_states.append({"node":light,"energy":light.light_energy})
		light.light_energy*=factor

func _overlay(obj: String, child: String, visible: bool = true) -> void:
	var n=level.room_state.object(obj).get_node(child)
	overlays.append({"node":n,"visible":n.visible,"material":n.material_override})
	n.visible=visible
	if visible: n.material_override=null

func clear_event() -> void:
	if is_instance_valid(actor):
		actor.hide()
		actor.queue_free()
	actor=null
	if is_instance_valid(emitter): emitter.stop()
	for state in ambience_states:
		if is_instance_valid(state.node): state.node.stream_paused=state.paused
	ambience_states.clear()
	for state in overlays:
		if is_instance_valid(state.node):
			state.node.visible=state.visible
			state.node.material_override=state.material
	overlays.clear()
	for state in light_states:
		if is_instance_valid(state.node): state.node.light_energy=state.energy
	light_states.clear()
	active_id=""
	elapsed=0.0
	triggered=false

func _exit_tree() -> void:
	clear_event()

func _on_player_step(_where: Vector3) -> void:
	if active_id=="E04": sound_at=minf(sound_at,elapsed+.65)

func eligible(id: String) -> bool:
	if id=="S02" or id=="V05": return _near("Window1",4.3) or _near("Window2",4.3)
	if id=="S04": return _near("Television",3.0) and _seen(level.room_state.object("Television").global_position)
	if id=="S05": return _near("CoffeeTable",2.6)
	if id=="S07": return _near("Mirror",3.3) and _seen(level.room_state.object("Mirror").global_position)
	if id=="S10": return _near("ArmchairRight",2.7)
	if id in ["S08","S14","V09"]: return level.player.global_position.z>3.0 and absf(level.player.global_position.x)>1.5
	if id=="S03": return absf(wrapf(level.player.rotation.y-prior_yaw,-PI,PI))>.12
	if id=="S12": return _near("Sofa",3.6)
	return true

func start_event(id: String) -> bool:
	if not enabled or not active_round or not active_id.is_empty() or not _in_room(): return false
	if not id in VISITORS and not id in PRESENCES and not id in SCREAMERS: return false
	active_id=id
	last_id=id
	events_seen.append(id)
	if events_seen.size()>128: events_seen.pop_front()
	elapsed=0
	sound_at=0
	triggered=false
	var p: Vector3=level.player.global_position
	var forward:=_safe_forward(1.9)
	var back: Vector3=p+level.player.global_transform.basis.z*1.6
	back.y=1.5
	duration=18.0 if id in VISITORS else 5.0
	match id:
		"V01":
			_spawn(id,_position(Vector3(-3.008,.48,-.35)),-PI/2)
		"V02":
			_spawn(id,_position(Vector3(5.4,0,-4.6)),0)
			_play("cry",actor.global_position+Vector3.UP*1.4,-15)
		"V03":
			_spawn(id,_position(Vector3(-5.5,0,-4.6)),PI)
		"V04":
			_spawn(id,_position(Vector3(1.9,.20,-2.0)),PI)
			_play("hum",actor.global_position+Vector3.UP*.8,-16)
		"V05":
			var window := "Window1" if _near("Window1",4.3) else "Window2"
			_spawn(id,level.room_state.object(window).global_position+Vector3(-.19,-1.16,0),PI/2)
			duration=10
		"V06":
			route_start=_position(Vector3(-4.5,.27,-2.2))
			route_end=_position(Vector3(-4.5,.27,2.7))
			_spawn(id,route_start,PI)
			duration=11
			_play("drag",route_start,-16)
		"V07":
			_spawn(id,_position(Vector3(4.6,0,2.6)))
		"V08":
			_spawn(id,_position(Vector3(4.9,0,-4.8)),0)
			_play("knock",actor.global_position+Vector3.UP,-17)
		"V09":
			_spawn(id,_position(Vector3(3.2,0,4.65)),PI)
		"V10":
			_spawn(id,_position(Vector3(-4.7,3.25,-2.2)),PI)
			actor.rotation.z=PI
		"E01":
			_play("breath",back,-17)
			_set_lights(.32 if not reduced_intensity else .66)
			duration=3.4
		"E02": _play("knock",_position(Vector3(0,1.2,5.35)),-14)
		"E03": _play("breath",back,-13)
		"E04":
			route_start=_position(Vector3(-4.6,.08,3.6))
			route_end=_position(Vector3(4.4,.08,3.6))
			duration=6
		"E05": _play("phone",_position(Vector3(-6.15,1.1,1.35)),-18)
		"E06":
			duration=6.1
			_play("gramophone",level.room_state.object("Gramophone").global_position,-17)
		"E07": _play("cry",_position(Vector3(6.3,1.6,-.9)),-14)
		"E08":
			_spawn("V07",_position(Vector3(5.8,0,-2.2)),PI)
			duration=2.0
		"E09": _play("laugh",back,-15)
		"E10":
			for source in level.gameplay_audio.ambience_sources:
				ambience_states.append({"node":source,"paused":source.stream_paused})
				source.stream_paused=true
			duration=3.5
		"E11":
			_set_lights(.6)
			duration=3.5
		"E12": _play("whisper",back,-12)
		"E13":
			duration=2.4
			route_start=back+level.player.global_transform.basis.z*3.0
			route_end=back
			route_start.y=.08
			route_end.y=.08
		"E14":
			_overlay("Television","TVStatic",false)
			_overlay("Television","TVVisitor")
			duration=4.5
		"E15":
			_play("whisper",back,-15)
			duration=5.5
		_:
			duration=.85
			scare_cooldown=rng.randf_range(38.0,65.0)
			var spawn_at:=forward-Vector3.UP*1.48
			var sound_position:=forward
			match id:
				"S02":
					sound_position=level.room_state.object("Window1" if _near("Window1",4.3) else "Window2").global_position
					spawn_at=sound_position+Vector3(-.22,-1.4,0)
				"S04":
					sound_position=level.room_state.object("Television").global_position
					_overlay("Television","TVStatic",false)
					_overlay("Television","TVVisitor")
				"S05": spawn_at=level.room_state.object("CoffeeTable").global_position+Vector3(0,0,-.52)
				"S06": spawn_at=forward+Vector3.UP*.75
				"S07":
					sound_position=level.room_state.object("Mirror").global_position
					_overlay("Mirror","MirrorShadow")
				"S08": pass
				"S09": _set_lights(.25 if not reduced_intensity else .65)
				"S10": spawn_at=level.room_state.object("ArmchairRight").global_position+Vector3(.65,0,0)
				"S11": spawn_at=forward+Vector3.UP*.4
				"S12": spawn_at=forward-Vector3.UP*1.45
				"S13": spawn_at=forward-Vector3.UP*1.45+level.player.global_basis.x*1.1
				"S14": spawn_at=_position(Vector3(3.5 if p.x>0 else -3.5,0,5.05))
				"S15": pass
			if id not in ["S04","S07","S08","S15"]:
				_spawn("V09" if id=="S01" else "V03",spawn_at)
				actor.scale=Vector3(.91,.91,.91)
				if id=="S01":
					actor.global_position=_safe_forward(1.05)-Vector3.UP*1.64
					actor.head.scale=Vector3(1.45,1.45,1.45)
				if id=="S05": actor.make_hand()
				if id=="S09": actor.hide()
				_look_actor()
			_play("glass" if id=="S02" else ("rattle" if id=="S08" else "sting"),back if id in ["S08","S15"] else sound_position,-10 if not reduced_intensity else -15)
	return true

func _process(delta: float) -> void:
	if level==null or not enabled or not active_round: return
	if level.busy or level.note_ui.visible or not level.player.controls_enabled or Input.mouse_mode!=Input.MOUSE_MODE_CAPTURED: return
	if not _in_room():
		if not active_id.is_empty(): clear_event()
		return
	scare_cooldown=maxf(0,scare_cooldown-delta)
	sample_clock+=delta
	if sample_clock>.18:
		sample_clock=0
		samples.append({"position":level.player.global_position,"yaw":level.player.rotation.y})
		if samples.size()>18: samples.pop_front()
	if active_id.is_empty():
		cooldown-=delta
		if cooldown<=0:
			var choices: Array=VISITORS+PRESENCES
			if scare_cooldown<=0 and rng.randf()<.27: choices=SCREAMERS.duplicate()
			choices=choices.filter(func(id):return id!=last_id and eligible(id))
			if not choices.is_empty(): start_event(choices[rng.randi_range(0,choices.size()-1)])
			cooldown=rng.randf_range(12,25)
		prior_yaw=level.player.rotation.y
		return
	elapsed+=delta
	_update_event(delta)
	if elapsed>=duration:
		clear_event()
		cooldown=rng.randf_range(10,22)
	prior_yaw=level.player.rotation.y

func _update_event(delta: float) -> void:
	var p: Vector3=level.player.global_position
	if is_instance_valid(actor):
		var observed:=_seen(actor.global_position+Vector3.UP*1.2)
		actor.animate(elapsed,delta,p,observed)
		var distance: float=actor.global_position.distance_to(p)
		match active_id:
			"V01","V09":
				if active_id=="V09" and distance<2.6 and distance>1.2 and scare_cooldown<=0 and not triggered and rng.randf()<.22:
					active_id="S12"
					events_seen.append(active_id)
					duration=.85
					elapsed=0.0
					scare_cooldown=50
					_play("sting",actor.global_position+Vector3.UP,-11)
					return
				if distance<2.4 and not triggered:
					triggered=true
					_play("whisper",actor.global_position+Vector3.UP*1.3,-12)
			"V02":
				if not observed and elapsed>5 and not triggered:
					triggered=true
					actor.global_position=_position(Vector3(5.0,0,-2.7))
				if elapsed>sound_at:
					sound_at=elapsed+4.5
					_play("cry",actor.global_position+Vector3.UP*1.3,-17)
			"V04":
				if distance<2.1: emitter.stop()
				elif not emitter.playing: _play("hum",actor.global_position+Vector3.UP*.8,-17)
			"V05":
				if distance<2.0 and not triggered:
					triggered=true
					actor.hide()
					sound_at=elapsed+1.1
					actor.global_position.z=1.15 if actor.global_position.z<0 else -2.9
				if triggered and elapsed>=sound_at: actor.show()
			"V06":
				actor.global_position=route_start.lerp(route_end,clampf(elapsed/duration,0,1))
				if not emitter.playing: _play("drag",actor.global_position,-17)
			"V07":
				if samples.size()>=15:
					var old: Dictionary=samples[0]
					if p.distance_to(old.position)>1.25:
						actor.global_position=actor.global_position.move_toward(old.position,delta*4)
						actor.rotation.y=old.yaw
						for i in range(2):
							actor.legs[i].rotation.x=sin(elapsed*8+i*PI)*.32
							actor.arms[i].rotation.x=-sin(elapsed*8+i*PI)*.25
			"V08":
				if observed: emitter.stop()
				elif not emitter.playing: _play("knock",actor.global_position+Vector3.UP,-18)
			"S05": actor.global_position.y+=delta*.45
			"S06": actor.global_position.y-=delta*2.5
			"S12":
				if actor.global_position.distance_to(p)>0.85: actor.global_position=actor.global_position.move_toward(p,delta*2.4)
			"S13": actor.global_position-=level.player.global_basis.x*delta*3.5
			"E08":
				actor.global_position.x-=delta*.7
				if observed and elapsed>.4: duration=elapsed
			"S09":
				actor.visible=elapsed>.35
				if elapsed>.35:
					for state in light_states: state.node.light_energy=state.energy
	if active_id=="E05" and elapsed>2.7 and not triggered:
		triggered=true
		_play("whisper",_position(Vector3(-6.15,1.1,1.35)),-17)
	if active_id=="E11":
		for state in light_states:
			state.node.light_energy=state.energy*(.75+.18*sin(elapsed*3.4)+.06*sin(elapsed*7.8))
	if active_id=="E15" and elapsed>2.8 and not triggered:
		triggered=true
		_play("whisper",p-level.player.global_basis.x*2+Vector3.UP*1.5,-15)
	if active_id in ["E04","E13"] and elapsed>=sound_at:
		sound_at=elapsed+(.30 if active_id=="E13" else .65)
		_play("step",route_start.lerp(route_end,clampf(elapsed/duration,0,1)),-11)
