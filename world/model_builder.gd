class_name ModelBuilder
## Convierte lo que dice la skin en nodos 3D.

const TABLE_HEIGHT := 1.0


## Junta las piezas de un modelo. level es lo mejorado que está, si es un puesto. Si la skin no lo trae, una caja: se puede jugar igual.
static func build(skin: GameSkin, id: String, box := Vector3(0.4, 0.4, 0.4), units: Dictionary = {}, level := 1) -> Node3D:
	var parts := skin.model(id)
	if not parts.is_empty():
		return build_parts(parts.filter(_is_part_visible.bind(units, level)))
	var root := Node3D.new()
	var mesh := MeshInstance3D.new()
	mesh.mesh = BoxMesh.new()
	mesh.mesh.size = box
	mesh.position.y = box.y / 2.0
	root.add_child(mesh)
	return root


## Las piezas con "supply" son lo que hay en la despensa: se ven con "from" unidades o más, y antes de llegar a "until".
## Sin saber cuántas hay, está llena. Las que tienen "levels" solo salen en esos niveles del puesto.
static func _is_part_visible(part: Dictionary, units: Dictionary, level: int) -> bool:
	if not part["levels"].is_empty() and not part["levels"].has(level):
		return false
	if part["supply"].is_empty():
		return true
	var amount: float = units.get(part["supply"], INF)
	return amount >= part["from"] and (part["until"] == 0 or amount < part["until"])


## Un mueble de las reglas y sus asientos, sin girar y alrededor del centro. La skin puede traer un asiento solo para él: "seat_1_spot".
static func build_item(skin: GameSkin, data: Dictionary, units: Dictionary = {}, level := 1) -> Node3D:
	var size := GameRules.point(data["size"])
	var root := build(skin, data["id"], Vector3(size.x, TABLE_HEIGHT, size.y), units, level)
	for seat: Dictionary in data.get("spots", []):
		var own := str(data["id"]) + "_spot"
		var node := build(skin, "spot" if skin.model(own).is_empty() else own, Vector3(0.6, 0.5, 0.6), {}, level)
		node.position = to_3d(GameRules.point(seat["position"]))
		node.rotation.y = angle(GameRules.point(seat["look"]))
		root.add_child(node)
	return root


static func build_parts(parts: Array[Dictionary]) -> Node3D:
	var root := Node3D.new()
	for part in parts:
		var node: Node3D = part["scene"].instantiate()
		# El modelo puede traer su propio giro: se coloca su padre, no él.
		var holder := Node3D.new()
		holder.position = part["position"]
		holder.rotation_degrees = Vector3(part["tilt"], part["turn"], 0)
		holder.scale = Vector3.ONE * part["scale"]
		for name: String in part["node_turns"]:
			var piece := node.find_child(name, true, false) as Node3D
			if piece != null:
				piece.rotation_degrees.y = part["node_turns"][name]
		holder.add_child(node)
		root.add_child(holder)
	return root


## El sol y el fondo de una escena.
static func add_light(root: Node3D, skin: GameSkin) -> void:
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55, 20, 0)
	sun.light_energy = 0.75
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 60.0
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	root.add_child(sun)
	var environment := WorldEnvironment.new()
	environment.environment = Environment.new()
	environment.environment.background_mode = Environment.BG_COLOR
	environment.environment.background_color = skin.color("background")
	environment.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.environment.ambient_light_color = Color("fff0dc")
	environment.environment.ambient_light_energy = 0.45
	root.add_child(environment)


## Punto del motor (visto desde arriba) -> punto en 3D.
static func to_3d(point: Vector2, height: float = 0.0) -> Vector3:
	return Vector3(point.x, height, point.y)


## Giro de alguien que mira hacia ahí.
static func angle(look: Vector2) -> float:
	return atan2(look.x, look.y)


## Un charco: un círculo grande y unas gotas alrededor, distintas en cada mancha.
static func build_stain(skin: GameSkin, variant: int) -> Node3D:
	var root := Node3D.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = variant
	var material := StandardMaterial3D.new()
	material.albedo_color = skin.color("stain")
	for i in 6:
		var drop := MeshInstance3D.new()
		var disc := CylinderMesh.new()
		var radius := 0.42 if i == 0 else rng.randf_range(0.1, 0.26)
		disc.top_radius = radius
		disc.bottom_radius = radius
		disc.height = 0.02
		disc.radial_segments = 14
		disc.rings = 0
		drop.mesh = disc
		drop.material_override = material
		drop.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if i > 0:
			drop.position = Vector3(rng.randf_range(0.35, 0.65), 0, 0).rotated(Vector3.UP, rng.randf() * TAU)
		root.add_child(drop)
	return root
