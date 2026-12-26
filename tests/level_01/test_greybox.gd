extends SceneTree
var failed: bool = false
var level
var player

func _initialize():
	call_deferred("run")

func check(ok: bool, msg: String) -> void:
	if ok: print("PASS ", msg)
	else:
		printerr("FAIL ", msg)
		failed = true

func move_to_xz(x: float, z: float, stop_at: int = -1) -> bool:
	for i in range(150):
		if stop_at >= 0 and (level.passage_count >= stop_at or level.busy):
			return true
		var delta := Vector3(x - player.position.x, 0, z - player.position.z)
		if delta.length() < 0.035:
			return true
		var collision = player.move_and_collide(delta.limit_length(0.16))
		if collision != null:
			printerr("Collision toward ", x, ", ", z, " at ", player.position, " with ", collision.get_collider().name)
			return false
		await physics_frame
	return false

func run() -> void:
	level = load("res://scenes/levels/level_01/level_01_greybox.tscn").instantiate()
	# Audio has a dedicated test; keep unrelated regression tests silent.
	level.gameplay_audio_enabled = false
	root.add_child(level)
	player = level.player
	await physics_frame
	await physics_frame
	player.controls_enabled = false
	check(get_nodes_in_group("endless_reference").size() == 63, "63 independent reference objects retained")
	check(level.get_node("EndlessRoom/Architecture/Floor/Mesh").mesh.size.is_equal_approx(Vector3(14.4,.2,11.4)), "expanded room floor")
	check(absf(level.get_node("EndlessRoom/Architecture/WestWall").position.x + 7.1) < .01 and absf(level.get_node("EndlessRoom/Architecture/NorthWall").position.z + 5.6) < .01, "14 x 11m room dimensions")
	check(level.get_node("WorldEnvironment").environment.ambient_light_energy < 0.3, "ambient light reduced")
	check(not level.has_node("Interface/HUD/Info") and not level.has_node("Interface/HUD/Fade"), "no debug text or black fade")
	check(await move_to_xz(-2.1,4.7), "spawn to side of sofa")
	check(await move_to_xz(-2.1,.84), "side of sofa clear")
	check(await move_to_xz(-1.5,.84), "behind coffee table clear")
	check(await move_to_xz(-1.5,-3.6), "passage between chair and table")
	check(await move_to_xz(0,-4.1), "access to fireplace")
	player.teleport_to(level.room_spawn)
	await physics_frame
	await physics_frame
	for sign_value in [-1,1]:
		var direction: float = float(sign_value)
		var door = level.anomaly_door if sign_value == -1 else level.normal_door
		var before: int = level.passage_count
		player.controls_enabled = false
		check(await move_to_xz(3.5 * direction,4.7), "reach exit approach")
		check(await move_to_xz(3.5 * direction,8.9), "pass first doorway and straight corridor")
		check(await move_to_xz(5.15 * direction,8.9), "round bend and approach real door")
		player.rotation.y = -direction * PI / 2.0
		await physics_frame
		check(level._find_door() == door, "camera ray targets terminal door")
		# Attempt to walk through a closed door; physical leaf must stop motion.
		var impact = player.move_and_collide(Vector3(direction * 1.5,0,0))
		check(impact != null and impact.get_collider() == door.leaf, "closed door blocks passage")
		check(level.passage_count == before, "touching door never teleports")
		check(await move_to_xz(5.1 * direction,8.9), "step back from closed door")
		check(door.interact(player), "open door interaction")
		await create_timer(.85).timeout
		check(door.is_open and not door.moving and absf(door.leaf.rotation.y + PI/2.0) < .02, "door opens with animation")
		check(level.passage_count == before, "opening alone never teleports")
		check(door.interact(player), "door can be closed again")
		await create_timer(.85).timeout
		check(not door.is_open and absf(door.leaf.rotation.y) < .02, "door closes")
		check(door.interact(player), "door reopens")
		await create_timer(.85).timeout
		check(await move_to_xz(7.20 * direction,8.9,before+1), "walk physically through open door")
		await create_timer(.25).timeout
		check(not level.busy and level.passage_count == before+1, "return after crossing only")
		check(player.position.distance_to(Vector3(0,.03,8.0)) < .15, "return in central hallway")
		check(not door.is_open, "door reset ready for next loop")
		check(absf(player.rotation.y) < .01, "consistent return orientation")
		check(level.last_exit == ("ANOMALIE" if sign_value == -1 else "AUCUNE ANOMALIE"), "correct exit identity retained")
		player.controls_enabled = false
		check(await move_to_xz(0,4.7), "central entrance leads to original room")
	check(level.counter.text == "0 / 8" and level.loop.phase == 1, "memory-room passages do not count as success; normal exit starts play")
	player.controls_enabled = true
	await physics_frame
	await physics_frame
	check(player.position.y >= -.1, "solid floor")
	quit(1 if failed else 0)
