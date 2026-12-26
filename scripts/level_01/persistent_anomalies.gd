extends RefCounted
## Three visible stages, replayed from the original snapshot every round.
const IDS = ["P01","P02","P03","P04","P05","P06","P07","P08","P09","P10"]
const PORTRAITS = [preload("res://assets/textures/horror/portrait_1.png"), preload("res://assets/textures/horror/portrait_2.png"), preload("res://assets/textures/horror/portrait_3.png")]
const CLOCKS = [preload("res://assets/textures/horror/clock_1.png"), preload("res://assets/textures/horror/clock_2.png"), preload("res://assets/textures/horror/clock_3.png")]

static func artwork(node: Node3D, material_name: String, texture: Texture2D) -> void:
	for mesh in node.find_children("*", "MeshInstance3D", true, false):
		if mesh.mesh == null: continue
		var mat = mesh.mesh.surface_get_material(0)
		if mat != null and mat.resource_name.contains(material_name):
			var copy = mat.duplicate()
			copy.albedo_texture = texture
			mesh.material_override = copy

static func apply(state, id: String, stage: int) -> void:
	var s := clampi(stage, 1, 3)
	match id:
		"P01":
			artwork(state.object("FamilyPhoto"), "wall_family_photo image", PORTRAITS[s-1])
		"P02":
			var tv = state.object("Television")
			tv.get_node("TVStatic").visible = s == 1
			tv.get_node("TVVisitor").visible = s >= 2
			if s == 3:
				state.recolor(tv.get_node("Model"), Color(0.26,0.08,0.06))
		"P03":
			var chair = state.object("ArmchairRight")
			chair.position.z += 0.48 * s
			chair.rotate_y(s * 0.20)
		"P04":
			artwork(state.object("GrandfatherClock"), "Clock face", CLOCKS[s-1])
		"P05":
			state.object("Vase").position.y += 0.28 * s
		"P06":
			state.object("Doll").rotate_y(s * PI / 3)
			if s == 3: state.object("Doll").position.y += 0.30
		"P07":
			state.object("GrandPainting").rotate_z(s * PI / 3)
		"P08":
			state.recolor(state.object("Cushion02"), [Color(0.24,0.41,0.50),Color(0.46,0.10,0.12),Color(0.08,0.08,0.09)][s-1])
			if s >= 2: state.disappear(state.object("Cushion03"))
			if s == 3: state.disappear(state.object("Cushion04"))
		"P09":
			state.object("Curtain1A").position.z += 0.22 * s
			state.object("Curtain1B").position.z -= 0.22 * s
		"P10":
			for i in range(s):
				state.disappear(state.object(["Book_1_03","Book_1_04","Book_1_05"][i]))
