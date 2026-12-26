extends SceneTree
var failed := false
var level
var player
func _initialize(): call_deferred("run")
func check(ok: bool, label: String) -> void:
	if ok: print("PASS ", label)
	else:
		printerr("FAIL ", label)
		failed = true

func ray(from: Vector3, to: Vector3) -> Dictionary:
	var q := PhysicsRayQueryParameters3D.create(from, to, 1)
	q.exclude = [player.get_rid()]
	return root.world_3d.direct_space_state.intersect_ray(q)

func submit(choice: bool) -> void:
	level.busy = true
	player.controls_enabled = false
	await level._transition("ANOMALIE" if choice else "AUCUNE ANOMALIE")
	await physics_frame

func run() -> void:
	level = load("res://scenes/levels/level_01/level_01_greybox.tscn").instantiate()
	# Audio has a dedicated test; keep unrelated regression tests silent.
	level.gameplay_audio_enabled = false
	root.add_child(level)
	player = level.player
	await physics_frame
	await physics_frame
	player.controls_enabled = false
	var state = level.room_state
	var a = level.anomalies
	var loop = level.loop
	check(state.objects.size() == 63, "all original observation nodes captured")
	check(loop.phase == 0 and loop.progress == 0 and not a.has_anomaly(), "initial memory phase no anomaly")
	var pole = ray(Vector3(5.05,.85,-.75),Vector3(6.05,.85,-.75))
	check(pole.get("collider") == state.object("FloorLamp").get_node("Pole"), "floor lamp pole actual physics collision")
	var shade = ray(Vector3(5.05,1.60,-.75),Vector3(6.05,1.60,-.75))
	check(shade.get("collider") == state.object("FloorLamp").get_node("Shade"), "floor lamp shade actual physics collision")
	var lamp = ray(Vector3(-6.15,1.13,2.75),Vector3(-6.90,1.13,2.75))
	check(lamp.get("collider") == state.object("TableLamp").get_node("Volume"), "table lamp actual physics collision")
	# Note can actually be targeted and shown, never permanent.
	player.position = Vector3(-.51,.03,.8)
	player.rotation = Vector3.ZERO
	player.camera.look_at(level.get_node("EndlessRoom/Zone01_Salon/RulesNote").global_position)
	await physics_frame
	check(level._find_target() == level.get_node("EndlessRoom/Zone01_Salon/RulesNote"), "rules note ray interaction")
	level._open_note()
	check(level.note_ui.visible and not player.controls_enabled and not level.crosshair.visible, "note only opens when read")
	level._close_note()
	check(not level.note_ui.visible and player.controls_enabled, "note closes and restores controls")
	player.teleport_to(level.room_spawn)
	player.controls_enabled = false
	var chair = state.object("ArmchairLeft")
	var center: Vector3 = chair.global_position
	var chair_start := center + Vector3(-.75,.4,0)
	var chair_end := center + Vector3(.75,.4,0)
	check(not ray(chair_start,chair_end).is_empty(), "chair baseline collision")
	a.apply("A03")
	await physics_frame
	await physics_frame
	check(not chair.visible and ray(chair_start,chair_end).is_empty(), "removed chair has no invisible collision")
	a.apply("")
	await physics_frame
	await physics_frame
	check(chair.visible and not ray(chair_start,chair_end).is_empty(), "restored chair collision")
	var remote = state.object("Remote")
	a.apply("A01")
	check(not remote.visible, "A01 remote missing")
	a.apply("")
	check(remote.visible, "remote restored")
	var phone_mesh: MeshInstance3D = state.object("Telephone").get_node("Volume")
	a.apply("A22")
	check(phone_mesh.material_override != null and phone_mesh.material_override.albedo_color.r > .8, "A22 phone becomes red")
	a.apply("")
	check(phone_mesh.material_override == null, "telephone baseline material restored")
	var cushion_mesh: MeshInstance3D = state.object("Cushion02").get_node("Volume")
	a.apply("A30")
	check(cushion_mesh.material_override != null, "A30 cushion recolored")
	a.apply("")
	check(cushion_mesh.material_override == null, "cushion baseline material restored")
	var right = state.object("ArmchairRight")
	var angle: float = right.rotation.y
	a.apply("A33")
	check(absf(absf(wrapf(right.rotation.y - angle,-PI,PI)) - PI) < .01, "A33 chair turned")
	a.apply("")
	check(absf(right.rotation.y - angle) < .01, "chair rotation restored")
	var vase = state.object("Vase")
	var initial_y: float = vase.position.y
	a.apply("A36")
	check(absf(vase.position.y - initial_y - .65) < .01, "A36 floating vase")
	a.apply("")
	check(absf(vase.position.y - initial_y) < .01, "vase reset")
	# Probability is used only in active rounds. Verify 0 and 1 and general randomness.
	a.rng.seed = 1234
	a.next_round(0.0)
	check(not a.has_anomaly(), "zero probability always normal")
	a.next_round(1.0)
	check(a.has_anomaly(), "one probability always anomaly")
	var normal_count := 0
	var changed_count := 0
	for i in range(80):
		a.next_round(.5)
		if a.has_anomaly(): changed_count += 1
		else: normal_count += 1
	check(normal_count > 15 and changed_count > 15, "default RNG can generate both kinds of round")
	level.reset_level()
	loop.probability = 0.5
	await submit(true)
	check(loop.phase == 0 and loop.progress == 0 and not a.has_anomaly(), "reference anomaly door leaves memory state unchanged")
	await submit(false)
	check(loop.phase == 1 and loop.progress == 0 and level.counter.text == "0 / 8", "normal door starts first scored round, no free point")
	a.apply("A01")
	await submit(true)
	check(loop.progress == 1 and level.counter.text == "1 / 8", "correct anomaly choice scores point")
	a.apply("")
	await submit(false)
	check(loop.progress == 2 and level.counter.text == "2 / 8", "correct normal choice scores point")
	a.apply("A03")
	await submit(false)
	check(loop.phase == 0 and loop.progress == 0 and chair.visible and not a.has_anomaly(), "incorrect choice restores baseline and resets streak")
	await submit(false)
	for i in range(8):
		var changed := i % 2 == 0
		a.apply("A36" if changed else "")
		await submit(changed)
		check(loop.progress == i+1 and level.counter.text == "%d / 8" % (i+1), "streak %d / 8" % (i+1))
	check(loop.phase == 2 and not a.has_anomaly(), "completion restores original room")
	check(level.sign_a.text == "TERMINÉ" and level.sign_b.text == "TERMINÉ", "decision signs disabled at completion")
	check(loop.submit(true) == "ignored" and loop.progress == 8, "completed level cannot be scored further")
	level.reset_level()
	check(loop.phase == 0 and level.sign_a.text == "ANOMALIE" and level.sign_b.text == "AUCUNE ANOMALIE" and level.counter.text == "0 / 8", "reset returns to baseline playable state")
	quit(1 if failed else 0)
