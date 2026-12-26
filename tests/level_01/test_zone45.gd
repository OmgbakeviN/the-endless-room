extends SceneTree
var failed := false
func _initialize(): call_deferred("run")
func check(ok: bool, label: String):
	if ok: print("PASS ",label)
	else:
		printerr("FAIL ",label)
		failed = true

func visible_meshes(node: Node) -> Array[MeshInstance3D]:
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
	check(state.objects.size() == 63, "all independent objects preserved")
	for key in ["TVCabinet","Television","Telephone","TableLamp","Plant","Calendar","Painting1","Painting2","Painting3","Mirror","Window1","Window2","Curtain1A","Curtain1B","Curtain2A","Curtain2B","GrandfatherClock","WallSconce1","WallSconce2","FamilyPhoto"]:
		var obj = state.object(key)
		var model = obj.get_node_or_null("Model")
		check(model != null and not visible_meshes(model).is_empty(), key + " detailed model visible")
		check(visible_meshes(obj).size() == visible_meshes(model).size(), key + " no greybox surface visible")
	for entry in [["A51","Television","TVStatic"],["A52","Television","TVVisitor"],["A55","Calendar","CalendarNovember"],["A59","Mirror","MirrorShadow"]]:
		var overlay: MeshInstance3D = state.object(entry[1]).get_node(entry[2])
		check(not overlay.is_visible_in_tree(), entry[0] + " overlay hidden normally")
		a.apply(entry[0])
		check(overlay.is_visible_in_tree(), entry[0] + " overlay visible")
		check(overlay.mesh.material.albedo_texture != null, entry[0] + " overlay texture imported")
		a.apply("")
		check(not overlay.is_visible_in_tree(), entry[0] + " overlay restored")
	a.apply("A51")
	a.apply("A52")
	check(not state.object("Television").get_node("TVStatic").visible and state.object("Television").get_node("TVVisitor").visible, "TV anomalies mutually exclusive")
	a.apply("")
	var lamp = state.object("TableLamp")
	var light = lamp.get_node("WarmLight")
	var lamp_meshes = visible_meshes(lamp.get_node("Model"))
	check(light.visible, "table lamp light normally on")
	a.apply("A53")
	check(not light.visible and lamp_meshes[0].material_override != null, "lamp darkened")
	a.apply("")
	check(light.visible and lamp_meshes[0].material_override == null, "lamp light and material restored")
	for entry in [["A54","Plant"],["A56","Painting1"],["A62","WallSconce2"]]:
		var obj = state.object(entry[1])
		a.apply(entry[0])
		check(visible_meshes(obj).is_empty(), entry[0] + " actual model gone")
		if entry[1] == "Plant":
			check(obj.get_node("Volume").collision_layer == 0, "hidden plant has no collision")
		a.apply("")
		check(not visible_meshes(obj).is_empty(), entry[0] + " actual model restored")
		if entry[1] == "Plant":
			check(obj.get_node("Volume").collision_layer != 0, "restored plant collision")
	for entry in [["A57","Painting2",Vector3.UP],["A60","GrandfatherClock",Vector3.FORWARD],["A61","FamilyPhoto",Vector3.UP]]:
		var obj: Node3D = state.object(entry[1])
		var baseline: Vector3 = obj.global_basis * entry[2]
		a.apply(entry[0])
		check((obj.global_basis * entry[2]).dot(baseline) < -.99, entry[0] + " rotation applied")
		a.apply("")
		check((obj.global_basis * entry[2]).dot(baseline) > .99, entry[0] + " rotation restored")
	var left = state.object("Curtain1A")
	var right = state.object("Curtain1B")
	var lpos: Vector3 = left.position
	var rpos: Vector3 = right.position
	a.apply("A58")
	check(is_equal_approx(left.position.z, lpos.z+.60) and is_equal_approx(right.position.z,rpos.z-.60), "curtains moved together")
	a.apply("")
	check(left.position.is_equal_approx(lpos) and right.position.is_equal_approx(rpos), "curtains restored")
	check(a.CATALOG.size() == 28, "28 unique anomalies")
	check(state.object("TVCabinet").get_node("Volume").collision_layer != 0, "cabinet collision retained")
	check(state.object("GrandfatherClock").get_node("Case").collision_layer != 0, "clock collision retained")
	quit(1 if failed else 0)
