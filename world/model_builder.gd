class_name ModelBuilder
## Convierte lo que dice la skin en nodos 3D.


## Junta las piezas de un modelo. Si la skin no lo trae, una caja: se puede jugar igual.
static func build(skin: GameSkin, id: String, box := Vector3(0.4, 0.4, 0.4)) -> Node3D:
	var parts := skin.model(id)
	if not parts.is_empty():
		return build_parts(parts)
	var root := Node3D.new()
	var mesh := MeshInstance3D.new()
	mesh.mesh = BoxMesh.new()
	mesh.mesh.size = box
	mesh.position.y = box.y / 2.0
	root.add_child(mesh)
	return root


static func build_parts(parts: Array[Dictionary]) -> Node3D:
	var root := Node3D.new()
	for part in parts:
		var node: Node3D = part["scene"].instantiate()
		# El modelo puede traer su propio giro: se coloca su padre, no él.
		var holder := Node3D.new()
		holder.position = part["position"]
		holder.rotation_degrees.y = part["turn"]
		holder.scale = Vector3.ONE * part["scale"]
		for name: String in part["node_turns"]:
			var piece := node.find_child(name, true, false) as Node3D
			if piece != null:
				piece.rotation_degrees.y = part["node_turns"][name]
		holder.add_child(node)
		root.add_child(holder)
	return root


## Punto del motor (visto desde arriba) -> punto en 3D.
static func to_3d(point: Vector2, height: float = 0.0) -> Vector3:
	return Vector3(point.x, height, point.y)


## Giro de alguien que mira hacia ahí.
static func angle(look: Vector2) -> float:
	return atan2(look.x, look.y)
