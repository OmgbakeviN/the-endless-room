extends RefCounted
## Only persistent changes to reference props count as anomalies.
const CATALOG: Array[String] = ["A01", "A03", "A22", "A30", "A33", "A36",
	"A41", "A42", "A43", "A44", "A45", "A46", "A47", "A48", "A49", "A50",
	"A51", "A52", "A53", "A54", "A55", "A56", "A57", "A58", "A59", "A60", "A61", "A62"]
var state
var current_id: String = ""
var rng := RandomNumberGenerator.new()
var last_random_id := ""

func _init(room_state) -> void:
	state = room_state
	rng.randomize()

func next_round(probability: float = 0.5) -> void:
	var id := ""
	if rng.randf() < clampf(probability, 0.0, 1.0):
		var choices := CATALOG.duplicate()
		choices.erase(last_random_id)
		id = choices[rng.randi_range(0, choices.size() - 1)]
		last_random_id = id
	apply(id)

func apply(id: String) -> void:
	state.restore()
	current_id = ""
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
