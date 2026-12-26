extends SceneTree
var failures := 0
func _initialize(): call_deferred("run")
func check(ok: bool, title: String):
	if ok: print("PASS ", title)
	else:
		printerr("FAIL ", title)
		failures += 1

func meshes(node: Node) -> Array[MeshInstance3D]:
	var result: Array[MeshInstance3D] = []
	for mesh in node.find_children("*","MeshInstance3D",true,false):
		if mesh.is_visible_in_tree(): result.append(mesh)
	return result

func run():
	var level = load("res://scenes/levels/level_01/level_01_greybox.tscn").instantiate()
	# Audio has a dedicated test; keep unrelated regression tests silent.
	level.gameplay_audio_enabled = false
	root.add_child(level)
	await physics_frame
	level.player.controls_enabled = false
	var state = level.room_state
	var a = level.anomalies
	var keys = ["Fireplace","GrandPainting","Candle1","Candle2","FramedPhoto","Statuette","MantelClock","Bookcase","Globe","Doll","WoodBox","AlarmClock","Gramophone"]
	for row in range(1,3):
		for i in range(1,9): keys.append("Book_%d_%02d" % [row,i])
	check(state.objects.size() == 63, "reference count unchanged")
	for key in keys:
		var obj = state.object(key)
		var model = obj.get_node_or_null("Model")
		check(model != null and not meshes(model).is_empty(), key + " visible model")
		var old_visible := false
		for mesh in meshes(obj):
			if mesh.name in ["Volume","DarkOpening"] or (mesh.name == "Mesh" and mesh.get_parent() is StaticBody3D): old_visible = true
		check(not old_visible, key + " old proxies hidden")
	var flame: Node3D = state.object("Candle1").get_node("Flame")
	check(not flame.is_visible_in_tree(), "reference candle unlit")
	a.apply("A43")
	check(flame.is_visible_in_tree() and flame.get_node("Light").is_visible_in_tree(), "lit candle and light visible")
	a.apply("")
	check(not flame.is_visible_in_tree() and not flame.get_node("Light").is_visible_in_tree(), "flame and light reset")
	for entry in [["A41","GrandPainting",Vector3.UP],["A45","MantelClock",Vector3.FORWARD],["A49","Doll",Vector3.FORWARD]]:
		var obj: Node3D = state.object(entry[1])
		var baseline: Vector3 = obj.global_basis * entry[2]
		a.apply(entry[0])
		check((obj.global_basis * entry[2]).dot(baseline) < -.99, entry[0] + " rotation applied")
		a.apply("")
		check((obj.global_basis * entry[2]).dot(baseline) > .99, entry[0] + " rotation reset")
	for entry in [["A42",["FramedPhoto"]],["A44",["Candle2"]],["A46",["Book_1_03","Book_1_04","Book_1_05"]],["A50",["Gramophone"]]]:
		a.apply(entry[0])
		for key in entry[1]: check(meshes(state.object(key)).is_empty(), entry[0] + " " + key + " hidden")
		a.apply("")
		for key in entry[1]: check(not meshes(state.object(key)).is_empty(), entry[0] + " " + key + " restored")
	for entry in [["A47","Book_2_03",Vector3(.24,0,0)],["A48","Globe",Vector3(.60,.35,0)]]:
		var obj: Node3D = state.object(entry[1])
		var position0: Vector3 = obj.position
		a.apply(entry[0])
		check(obj.position.is_equal_approx(position0 + entry[2]), entry[0] + " movement applied")
		a.apply("")
		check(obj.position.is_equal_approx(position0), entry[0] + " movement reset")
	var seen := {}
	var previous := ""
	var no_repeat := true
	var previous_stage := 0
	a.rng.seed = 981
	for i in range(500):
		a.next_round(1.0)
		seen[a.current_id] = true
		no_repeat = no_repeat and (a.current_id != previous or (a.current_id in a.Persistent.IDS and a.stage == previous_stage + 1))
		previous_stage = a.stage
		previous = a.current_id
	check(seen.size() == a.CATALOG.size() + a.Persistent.IDS.size(), "all classic and persistent anomalies available via random draw")
	check(no_repeat, "repeat IDs only when persistent chain advances")
	a.apply("")
	check(not a.has_anomaly(), "normal reset")
	await physics_frame
	# Static collision is retained in the large furniture.
	for key in ["Fireplace","Bookcase"]:
		var collision_nodes = state.object(key).find_children("*","StaticBody3D",true,false)
		check(not collision_nodes.is_empty(), key + " collision retained")
	quit(1 if failures else 0)
