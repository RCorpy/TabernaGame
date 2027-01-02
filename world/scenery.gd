class_name Scenery
extends Node3D
## El paisaje de alrededor del local: la calle y lo que crece o se levanta fuera. Solo adorno, y siempre igual en cada local.
## Lo dice "scenery", en skin.json. Cada grupo reparte sus modelos al azar donde no tapen el local ni la calle.
## Los repetidos se dibujan de una vez (MultiMesh): cientos de matas cuestan como unas pocas.

const GROUND := -0.3
const STREET_HEIGHT := -0.24
## Lo que ocupa la calle a cada lado de su centro, y lo que sigue más allá de la parcela.
const STREET_SIDE := 2.1
const STREET_BEYOND := 40.0
const TRIES := 12
## Hasta dónde tapa algo, por cada metro de alto: la cámara mira inclinada hacia la esquina de la x y la y pequeñas.
const HIDES := 1.05

var _skin: GameSkin
var _room: Room
var _plot: Rect2
var _street := 0.0
## modelo -> dónde va cada copia.
var _places: Dictionary[String, Array] = {}
var _used: Array[Vector3] = []
## modelo -> su alto y sus mallas, para no montarlo cada vez que se pregunta.
var _heights: Dictionary[String, float] = {}
var _meshes: Dictionary[String, Array] = {}


func _init(skin: GameSkin, room: Room, site: int) -> void:
	_skin = skin
	_room = room
	_plot = room.plot_area()
	_street = room.street(0.0).y
	for part in skin.decor():
		if part["outside"] and (part["site"] == 0 or part["site"] == site):
			_used.append(Vector3(part["position"].x, part["position"].z, part["clear"]))
	var rng := RandomNumberGenerator.new()
	rng.seed = site
	for group in skin.scenery():
		if int(group.get("site", site)) == site:
			_scatter(group, rng)
	for id in _places:
		_draw(id, _places[id])


## Una calle hecha de trozos iguales. False si la skin no trae el suyo.
func add_street(id: String, length: float) -> bool:
	if _skin.model(id).is_empty():
		return false
	var copies: Array = []
	var x := _plot.position.x - STREET_BEYOND
	while x < _plot.end.x + STREET_BEYOND:
		copies.append(Transform3D(Basis.IDENTITY, Vector3(x, STREET_HEIGHT, _street)))
		x += length
	_draw(id, copies, false)
	return true


func _scatter(group: Dictionary, rng: RandomNumberGenerator) -> void:
	var models: Array = group["models"]
	var gap := float(group.get("gap", 1.0))
	var sizes: Array = group.get("scale", [1, 1])
	var is_plot: bool = group.get("plot", false)
	var area := _plot.grow(-0.6) if is_plot else _plot.grow(float(group.get("to", 20)))
	var near := _plot.grow(float(group.get("from", 1)))
	for i in int(group["count"]):
		var id: String = models[i % models.size()]
		var size := rng.randf_range(sizes[0], sizes[1])
		var turn := rng.randf() * TAU
		for attempt in TRIES:
			var at := Vector2(rng.randf_range(area.position.x, area.end.x), rng.randf_range(area.position.y, area.end.y))
			if not is_plot and (near.has_point(at) or absf(at.y - _street) < STREET_SIDE + gap / 2.0 or _hides(at, _height(id) * size)):
				continue
			if _used.any(func(u: Vector3) -> bool: return Vector2(u.x, u.y).distance_to(at) < maxf(u.z, gap)):
				continue
			if not group.get("flat", false):
				_used.append(Vector3(at.x, at.y, gap))
			# Lo de la parcela desaparece al comprar su zona; lo demás se queda donde estaba.
			if not _touches_room(at, minf(gap, 1.0) * size):
				_places.get_or_add(id, []).append(Transform3D(Basis(Vector3.UP, turn).scaled(Vector3.ONE * size), ModelBuilder.to_3d(at, GROUND + float(group.get("height", 0.0)))))
			break


func _touches_room(at: Vector2, radius: float) -> bool:
	return _room.is_inside(at) or [Vector2.ONE, -Vector2.ONE, Vector2(1, -1), Vector2(-1, 1)].any(func(way: Vector2) -> bool: return _room.is_inside(at + way * radius))


## True si algo así de alto, puesto ahí, taparía parte del local o de la calle.
func _hides(at: Vector2, height: float) -> bool:
	var back := 0.0
	while back <= height * HIDES:
		var behind := at - Vector2.ONE * back
		if _plot.has_point(behind) or absf(behind.y - _street) < STREET_SIDE:
			return true
		back += 0.5
	return false


func _height(id: String) -> float:
	if _heights.has(id):
		return _heights[id]
	var top := 0.0
	for part in _pieces(id):
		top = maxf(top, (part["place"] * (part["mesh"] as Mesh).get_aabb()).end.y)
	_heights[id] = top
	return top


## Las mallas de un modelo y dónde va cada una.
func _pieces(id: String) -> Array:
	if _meshes.has(id):
		return _meshes[id]
	var result: Array[Dictionary] = []
	var model := ModelBuilder.build(_skin, id)
	for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		var place := mesh.transform
		var parent := mesh.get_parent() as Node3D
		while parent != null:
			place = parent.transform * place
			parent = parent.get_parent() as Node3D
		result.append({"mesh": mesh.mesh, "place": place})
	model.free()
	_meshes[id] = result
	return result


func _draw(id: String, copies: Array, has_shadow := true) -> void:
	for piece in _pieces(id):
		var many := MultiMesh.new()
		many.transform_format = MultiMesh.TRANSFORM_3D
		many.mesh = piece["mesh"]
		many.instance_count = copies.size()
		for i in copies.size():
			many.set_instance_transform(i, copies[i] * piece["place"])
		var node := MultiMeshInstance3D.new()
		node.multimesh = many
		if not has_shadow or (piece["mesh"] as Mesh).get_aabb().size.y < 0.5:
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)
