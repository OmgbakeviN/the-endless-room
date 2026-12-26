extends SceneTree

var failures := 0
func _initialize(): call_deferred("run")
func check(ok: bool, title: String) -> void:
	if ok: print("PASS ",title)
	else:
		printerr("FAIL ",title)
		failures += 1

func visible_meshes(node: Node) -> Array[MeshInstance3D]:
	var result: Array[MeshInstance3D] = []
	for mesh in node.find_children("*","MeshInstance3D",true,false):
		if mesh.is_visible_in_tree(): result.append(mesh)
	return result

func run() -> void:
	var level = load("res://scenes/levels/level_01/level_01_greybox.tscn").instantiate()
	# Audio has a dedicated test; keep unrelated regression tests silent.
	level.gameplay_audio_enabled = false
	root.add_child(level)
	await physics_frame
	level.player.controls_enabled = false
	var state = level.room_state
	var a = level.anomalies
	check(state.objects.size() == 63, "reference objects preserved")
	for key in ["Rug","Sofa","ArmchairLeft","ArmchairRight","CoffeeTable","Vase","Cup","Newspaper","Remote","FloorLamp","Cushion01","Cushion02","Cushion03","Cushion04","Telephone"]:
		var obj = state.object(key)
		var model = obj.get_node_or_null("Model")
		check(model != null and not visible_meshes(model).is_empty(), key + ": imported model actually visible")
		check(visible_meshes(obj).size() == visible_meshes(model).size(), key + ": no visible greybox mesh over model")
	for anomaly in [["A01","Remote"],["A03","ArmchairLeft"]]:
		var model = state.object(anomaly[1]).get_node("Model")
		a.apply(anomaly[0])
		check(visible_meshes(model).is_empty(), anomaly[0] + " actual model hidden")
		a.apply("")
		check(not visible_meshes(model).is_empty(), anomaly[0] + " actual model restored")
	for anomaly in [["A22","Telephone"],["A30","Cushion02"]]:
		var model = state.object(anomaly[1]).get_node("Model")
		var meshes = visible_meshes(model)
		var baseline: Array = []
		for m in meshes: baseline.append(m.material_override)
		a.apply(anomaly[0])
		var all_changed := true
		for m in meshes:
			all_changed = all_changed and m.material_override != null
		check(all_changed, anomaly[0] + " actual model recolored")
		a.apply("")
		var all_restored := true
		for i in range(meshes.size()):
			all_restored = all_restored and meshes[i].material_override == baseline[i]
		check(all_restored, anomaly[0] + " actual model materials restored")
	var right = state.object("ArmchairRight").get_node("Model")
	var initial: Vector3 = right.global_basis.z
	a.apply("A33")
	check(right.global_basis.z.dot(initial) < -.99, "actual armchair turned")
	a.apply("")
	check(right.global_basis.z.dot(initial) > .99, "actual armchair restored")
	var vase = state.object("Vase").get_node("Model")
	var y: float = vase.global_position.y
	a.apply("A36")
	check(absf(vase.global_position.y-y-.65) < .01, "actual vase floats")
	a.apply("")
	check(absf(vase.global_position.y-y) < .01, "actual vase restored")
	quit(0 if failures == 0 else 1)
