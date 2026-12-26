extends RefCounted
## Only persistent changes to reference props count as anomalies.
const CATALOG: Array[String] = ["A01", "A03", "A22", "A30", "A33", "A36",
	"A41", "A42", "A43", "A44", "A45", "A46", "A47", "A48", "A49", "A50",
	"A51", "A52", "A53", "A54", "A55", "A56", "A57", "A58", "A59", "A60", "A61", "A62"]
const Persistent = preload("res://scripts/level_01/persistent_anomalies.gd")
var surveillance: SubViewport
var stage := 0
var history: Array[Dictionary] = []
var state
var current_id: String = ""
var rng := RandomNumberGenerator.new()
var last_random_id := ""

func _init(room_state) -> void:
	state = room_state
	rng.randomize()

func next_round(probability: float = 0.5) -> void:
	if probability > 0.0 and current_id in Persistent.IDS and stage < 3:
		apply(current_id, stage + 1)
		return
	var id := ""
	if rng.randf() < clampf(probability, 0.0, 1.0):
		var choices := CATALOG.duplicate()
		if rng.randf() < 0.36: choices.assign(Persistent.IDS)
		choices.erase(last_random_id)
		id = choices[rng.randi_range(0, choices.size() - 1)]
		last_random_id = id
	apply(id)

func record(choice: bool, correct: bool) -> void:
	history.append({"id": current_id, "stage": stage, "choice": choice, "correct": correct})
	if history.size() > 128: history.pop_front()

func apply(id: String, evolution: int = 1) -> void:
	if is_instance_valid(surveillance):
		surveillance.queue_free()
		surveillance = null
	state.restore()
	current_id = ""
	stage = 0
	if id in Persistent.IDS:
		stage = clampi(evolution, 1, 3)
		Persistent.apply(state, id, stage)
		if id == "P02" and stage == 3: _surveillance_screen()
		current_id = id
		return
	match id:
		"A01":
			state.disappear(state.object("Remote"))
		"A03":
			state.disappear(state.object("ArmchairLeft"))
		"A22":
			state.recolor(state.object("Telephone"), Color(0.92, 0.035, 0.025))
		"A30":
			state.recolor(state.object("Cushion02"), Color(0.16, 0.54, 0.72))
		"A33":
			state.object("ArmchairRight").rotate_y(PI)
		"A36":
			state.object("Vase").position.y += 0.65
		"A41":
			state.object("GrandPainting").rotate_z(PI)
		"A42":
			state.disappear(state.object("FramedPhoto"))
		"A43":
			state.object("Candle1").get_node("Flame").show()
		"A44":
			state.disappear(state.object("Candle2"))
		"A45":
			state.object("MantelClock").rotate_y(PI)
		"A46":
			for name in ["Book_1_03", "Book_1_04", "Book_1_05"]:
				state.disappear(state.object(name))
		"A47":
			state.object("Book_2_03").position.x += 0.24
		"A48":
			var globe = state.object("Globe")
			globe.position += Vector3(0.60, 0.35, 0)
		"A49":
			state.object("Doll").rotate_y(PI)
		"A50":
			state.disappear(state.object("Gramophone"))
		"A51":
			state.object("Television").get_node("TVStatic").show()
		"A52":
			state.object("Television").get_node("TVVisitor").show()
		"A53":
			state.object("TableLamp").get_node("WarmLight").hide()
			state.recolor(state.object("TableLamp"), Color(0.09, 0.07, 0.055))
		"A54":
			state.disappear(state.object("Plant"))
		"A55":
			state.object("Calendar").get_node("CalendarNovember").show()
		"A56":
			state.disappear(state.object("Painting1"))
		"A57":
			state.object("Painting2").rotate_z(PI)
		"A58":
			state.object("Curtain1A").position.z += 0.60
			state.object("Curtain1B").position.z -= 0.60
		"A59":
			state.object("Mirror").get_node("MirrorShadow").show()
		"A60":
			state.object("GrandfatherClock").rotate_y(PI)
		"A61":
			state.object("FamilyPhoto").rotate_z(PI)
		"A62":
			state.disappear(state.object("WallSconce2"))
		_:
			return
	current_id = id

func has_anomaly() -> bool:
	return not current_id.is_empty()

func _surveillance_screen() -> void:
	var tv: Node3D = state.object("Television")
	var overlay: MeshInstance3D = tv.get_node("TVVisitor")
	surveillance = SubViewport.new()
	surveillance.size = Vector2i(256, 144)
	surveillance.render_target_update_mode = SubViewport.UPDATE_ONCE
	surveillance.world_3d = tv.get_world_3d()
	tv.add_child(surveillance)
	var cam := Camera3D.new()
	surveillance.add_child(cam)
	cam.global_position = Vector3(5.4, 2.95, 4.7)
	cam.look_at(Vector3(0, 0.9, -0.6), Vector3.UP)
	cam.fov = 74.0
	cam.current = true
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_texture = surveillance.get_texture()
	material.albedo_color = Color(.72,.77,.64)
	overlay.material_override = material
