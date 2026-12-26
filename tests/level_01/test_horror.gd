extends SceneTree
var failed := false
var level
var count := 0
func _initialize(): call_deferred("run")
func check(ok: bool, label: String) -> void:
	count+=1
	if ok: print("PASS ",label)
	else:
		printerr("FAIL ",label)
		failed=true
func snapshot() -> Array:
	var result=[]
	for state in level.room_state.baseline:
		var n=state.node
		if n is Node3D: result.append([n.transform,n.visible])
		if n is MeshInstance3D: result.append(n.material_override)
		if n is CollisionObject3D: result.append([n.collision_layer,n.collision_mask])
	for l in level.get_node("EndlessRoom").find_children("*","Light3D",true,false):
		result.append(l.light_energy)
	return result
func run():
	level=load("res://scenes/levels/level_01/level_01_greybox.tscn").instantiate()
	level.gameplay_audio_enabled=false
	root.add_child(level)
	await physics_frame
	var h=level.horror
	var a=level.anomalies
	var loop=level.loop
	level.player.controls_enabled=false
	var original=snapshot()
	check(not h.start_event("V01"),"initial memory is safe")
	for id in a.Persistent.IDS:
		var previous=original
		for stage in range(1,4):
			a.apply(id,stage)
			var now=snapshot()
			check(a.has_anomaly() and a.stage==stage and now!=previous,id+" stage "+str(stage)+" observable")
			previous=now
		a.apply("")
		await process_frame
		check(snapshot()==original,id+" restores baseline")
	a.apply("P05")
	a.next_round(.5)
	check(a.current_id=="P05" and a.stage==2,"persistent anomaly evolves across round")
	a.next_round(.5)
	check(a.stage==3,"persistent anomaly reaches stage 3")
	a.next_round(0)
	check(not a.has_anomaly(),"forced normal resets chain")
	loop.submit(false)
	h.begin_round(true)
	level.player.position=Vector3(0,.03,3.8)
	a.apply("")
	for id in h.VISITORS+h.PRESENCES+h.SCREAMERS:
		check(h.start_event(id),id+" starts in normal room")
		h.elapsed=.5
		h._update_event(.016)
		check(not a.has_anomaly(),id+" is not a scored anomaly")
		if is_instance_valid(h.actor):
			check(h.actor.find_children("*","CollisionObject3D",true,false).is_empty(),id+" nonblocking actor")
		h.clear_event()
		check(snapshot()==original and h.active_id=="",id+" restores exact room")
		await process_frame
	a.apply("P02",3)
	var changed=snapshot()
	for id in ["S04","E01","S09","S07"]:
		h.start_event(id)
		h.clear_event()
		check(snapshot()==changed,id+" preserves active persistent anomaly")
	a.apply("P03",1)
	loop.submit(true)
	check(loop.progress==1 and a.stage==2 and a.history[-1].id=="P03","history records resolved stage and correct streak")
	h.start_event("V03")
	level.horror.clear_event()
	loop.submit(false)
	h.begin_round(false)
	check(loop.phase==0 and loop.progress==0 and snapshot()==original and not h.start_event("S01"),"incorrect answer clears anomaly and horror")
	level.reset_level()
	check(a.history.is_empty() and not h.active_round,"manual reset clears history and disables horror")
	print("CHECKS ",count)
	quit(1 if failed else 0)
