extends Node3D
## Original low-poly figure, visual only. Front is local -Z.
var head: Node3D
var torso: Node3D
var arms: Array[Node3D] = []
var legs: Array[Node3D] = []
var kind := ""
var base_height := 1.0

func _mat(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.92
	return m

func _part(parent: Node3D, pos: Vector3, size: Vector3, color: Color, oval := false) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	if oval:
		var ball := SphereMesh.new()
		ball.radial_segments = 9
		ball.rings = 5
		mesh.mesh = ball
	else:
		var box := BoxMesh.new()
		box.size = Vector3.ONE
		mesh.mesh = box
	mesh.material_override = _mat(color)
	mesh.position = pos
	mesh.scale = size
	parent.add_child(mesh)
	return mesh

func _joint(parent: Node3D, at: Vector3) -> Node3D:
	var n := Node3D.new()
	n.position = at
	parent.add_child(n)
	return n

func build(id: String) -> void:
	kind = id
	var cloth := Color(0.075, 0.07, 0.082)
	var skin := Color(0.62, 0.57, 0.49)
	if id in ["V02","V04"]: cloth = Color(0.52,0.49,0.41)
	if id in ["V03","V06","V10","V07"]: skin = Color(0.25,0.23,0.21)
	torso = _joint(self, Vector3(0,1.04,0))
	_part(torso, Vector3(0,0.18,0), Vector3(.40,.58,.24), cloth, true)
	_part(torso, Vector3(0,-.16,0), Vector3(.34,.25,.23), cloth)
	head = _joint(torso,Vector3(0,.54,0))
	_part(head, Vector3(0,.12,0), Vector3(.30,.39,.28), skin,true)
	_part(head, Vector3(0,-.07,0), Vector3(.12,.13,.12),skin)
	if id in ["V02","V04"]:
		_part(head, Vector3(0,.19,.075),Vector3(.32,.35,.22), Color(.09,.07,.05),true)
		var skirt := CylinderMesh.new()
		skirt.top_radius=.18
		skirt.bottom_radius=.32
		skirt.height=.72
		skirt.radial_segments=7
		var dress := MeshInstance3D.new()
		dress.mesh=skirt
		dress.position=Vector3(0,-.41,0)
		dress.material_override=_mat(cloth)
		torso.add_child(dress)
	if id not in ["V01","V07","V10"]:
		for side in [-1,1]:
			_part(head,Vector3(side*.062,.15,-.132),Vector3(.052,.036,.025),Color(.035,.024,.023),true)
		_part(head,Vector3(0,.09,-.137),Vector3(.055,.047,.025),skin,true)
		_part(head,Vector3(0,.035,-.132),Vector3(.15 if id=="V09" else .075,.025,.027),Color(.08,.025,.022),true)
	if id == "V01":
		_part(torso,Vector3(0,.27,-.123),Vector3(.13,.35,.025),Color(.36,.34,.29))
		_part(torso,Vector3(0,.24,-.14),Vector3(.045,.26,.02),Color(.12,.07,.045))
	for side in [-1,1]:
		var arm := _joint(torso,Vector3(side*.25,.34,0))
		_part(arm,Vector3(0,-.23,0),Vector3(.13,.44,.14),cloth,true)
		_part(arm,Vector3(0,-.48,0),Vector3(.10,.16,.11),skin,true)
		arms.append(arm)
		var leg := _joint(self,Vector3(side*.11,.86,0))
		_part(leg,Vector3(0,-.36,0),Vector3(.16,.72,.17),cloth)
		_part(leg,Vector3(0,-.76,-.06),Vector3(.17,.18,.28),Color(.05,.04,.04))
		legs.append(leg)
	if id == "V03":
		scale=Vector3(1.05,1.50,1.05)
		for arm in arms: arm.scale.y=1.4
	if id == "V04": scale=Vector3(.62,.62,.62)
	if id == "V10": scale=Vector3(.8,1.34,.8)
	if id == "V01" or id=="V04":
		torso.position.y=.65
		for leg in legs:
			leg.position.y=.5
			leg.rotation.x=-PI/2
			leg.scale.y=.69
		for arm in arms: arm.rotation.x=-.65
	if id == "V06":
		rotation.x=-PI/2
		position.y=.27
		for arm in arms: arm.rotation.x=-1.8

func face_target(target: Vector3, delta: float) -> void:
	var local := to_local(target)
	var desired := clampf(atan2(-local.x,-local.z),-1.1,1.1)
	head.rotation.y=lerp_angle(head.rotation.y,desired,minf(1,delta*1.8))

func animate(elapsed: float, delta: float, target: Vector3, observed: bool) -> void:
	if kind not in ["V02","V06"]: face_target(target,delta)
	if kind == "V03": torso.rotation.x=sin(elapsed*.75)*.085
	if kind == "V02":
		torso.rotation.z=sin(elapsed*1.6)*.025
		head.rotation.x=.3 if observed else -.12
	if kind == "V04": head.rotation.x=lerpf(head.rotation.x,0.0 if observed else .35,delta*2)
	if kind == "V06":
		for i in range(2):
			arms[i].rotation.x=-1.6+sin(elapsed*5+i*PI)*.45
			legs[i].rotation.x=sin(elapsed*5+i*PI)*.30
	if kind == "V08":
		arms[1].rotation.x=lerpf(arms[1].rotation.x, -.2 if observed else -1.2+sin(elapsed*6)*.65, delta*6)
	if kind == "V09": head.rotation.z=sin(elapsed*.8)*.08

func make_hand() -> void:
	for child in get_children(): child.hide()
	var skin:=Color(.49,.45,.36)
	_part(self,Vector3(0,.08,0),Vector3(.12,.25,.12),skin,true)
	_part(self,Vector3(0,.24,-.06),Vector3(.22,.20,.12),skin,true)
	for i in range(4):
		var finger:=_part(self,Vector3(-.09+i*.06,.42,-.08),Vector3(.042,.24,.05),skin,true)
		finger.rotation.z=(1.5-i)*.18
	_part(self,Vector3(.13,.23,-.10),Vector3(.07,.14,.06),skin,true).rotation.z=-.55
