extends RefCounted
## Captures the reference state without duplicating the whole scene.
var objects: Dictionary = {}
var baseline: Array[Dictionary] = []

func capture(room: Node3D) -> void:
	objects.clear()
	baseline.clear()
	for node in room.get_tree().get_nodes_in_group("endless_reference"):
		if room.is_ancestor_of(node):
			objects[str(node.name)] = node
			_capture_tree(node)

func _capture_tree(node: Node) -> void:
	var state: Dictionary = {"node": node}
	if node is Node3D:
		state["transform"] = node.transform
		state["visible"] = node.visible
	if node is MeshInstance3D:
		state["material"] = node.material_override
	if node is CollisionObject3D:
		state["layer"] = node.collision_layer
		state["mask"] = node.collision_mask
	baseline.append(state)
	for child in node.get_children():
		_capture_tree(child)

func object(id: String) -> Node3D:
	return objects.get(id) as Node3D

func restore() -> void:
	for state in baseline:
		var node = state.node
		if not is_instance_valid(node): continue
		if state.has("transform"):
			node.transform = state.transform
			node.visible = state.visible
		if state.has("material"):
			node.material_override = state.material
		if state.has("layer"):
			node.collision_layer = state.layer
			node.collision_mask = state.mask

func disappear(node: Node3D) -> void:
	node.hide()
	_disable_collision(node)

func _disable_collision(node: Node) -> void:
	if node is CollisionObject3D:
		node.collision_layer = 0
		node.collision_mask = 0
	for child in node.get_children():
		_disable_collision(child)

func recolor(node: Node3D, color: Color) -> void:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.9
	_recolor_tree(node, material)

func _recolor_tree(node: Node, material: Material) -> void:
	if node is MeshInstance3D:
		node.material_override = material
	for child in node.get_children():
		_recolor_tree(child, material)
