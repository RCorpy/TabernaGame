class_name Room
extends RefCounted
## El local visto desde arriba: qué casillas de la parcela ocupa y por dónde se puede andar.
## Las paredes salen solas en los bordes.
## La calle pasa por delante de la parcela, en el lado de la y más grande.

const GRID := 0.5
## Lo que ocupa una persona, del centro al borde.
const BODY := 0.4
## Lo que se separan dos personas paradas, para que no se vea una dentro de otra.
const APART := 0.9
const SIDES: Array[Vector2i] = [Vector2i.LEFT, Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN]
## Distancia de la parcela al centro de la calle.
const STREET := 2.0

## Lado de una casilla y las que ocupa la parcela.
var cell_size: float
var plot: Rect2i
var cells: Array[Vector2i] = []
## Casilla de la puerta. Se entra por su lado de abajo.
var door_cell: Vector2i
## Muebles, asientos y paredes.
var obstacles: Array[Rect2] = []

## Las casillas que van separadas de la sala con paredes, y los lados por los que las llevan. Después, las de empleados.
var _walled: Dictionary[Vector2i, Array] = {}
var _staff: Array[Vector2i] = []
var _grid := AStarGrid2D.new()


func _init(building: Building) -> void:
	cell_size = building.site["cell"]
	plot = Rect2i(Vector2i(GameRules.point(building.site.get("plot_from"))), Vector2i(GameRules.point(building.site["plot"])))
	door_cell = Vector2i(GameRules.point(building.site["door"]))
	cells = building.cells()
	_staff = building.staff_cells()
	for id in building.areas:
		var area := building.area(id)
		# "walled" es por todos los lados; "walls", solo por esos.
		var sides: Array = SIDES if area.get("walled", false) else area.get("walls", []).map(func(s: Array) -> Vector2i: return Vector2i(GameRules.point(s)))
		for cell in Building.area_cells(area):
			_walled[cell] = sides
	for item in building.items:
		if not building.is_flat(item):
			obstacles.append_array(building.blocks(item))
	for wall in walls():
		obstacles.append(wall_area(wall))
	var steps := roundi(cell_size / GRID)
	_grid.region = Rect2i(plot.position * steps, plot.size * steps + Vector2i.ONE)
	_grid.cell_size = Vector2(GRID, GRID)
	_grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_grid.update()
	for x in range(_grid.region.position.x, _grid.region.end.x):
		for y in range(_grid.region.position.y, _grid.region.end.y):
			_grid.set_point_solid(Vector2i(x, y), not is_free(Vector2(x, y) * GRID))


## Las paredes: los bordes del local y los de sus habitaciones. {"cell", "side", "door", "low"}.
## "low": taparía una sala vista desde la cámara, así que se dibuja baja.
func walls() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for cell in cells:
		for side in SIDES:
			if not cells.has(cell + side):
				result.append({
					"cell": cell,
					"side": side,
					"door": cell == door_cell and side == Vector2i.DOWN,
					"low": side in [Vector2i.RIGHT, Vector2i.DOWN] or cells.has(cell + Vector2i(-1, -1)),
				})
			elif _walled.get(cell, []).has(side) and not _staff.has(cell + side):
				result.append({"cell": cell, "side": side, "door": false, "low": true})
	return result


## Los postes que rematan las paredes: {"point", "out", "low"}. Van donde se juntan dos en esquina, donde una alta pasa a baja
## y donde una acaba sin más. En la puerta no: trae los suyos.
func posts() -> Array[Dictionary]:
	var ends: Dictionary[Vector2, Array] = {}
	for wall in walls():
		var along := Vector2(wall["side"]).orthogonal() * cell_size / 2.0
		for point: Vector2 in [wall_center(wall) - along, wall_center(wall) + along]:
			ends.get_or_add(point.snapped(Vector2.ONE * GRID), []).append(wall)
	var result: Array[Dictionary] = []
	for point in ends:
		var met := ends[point]
		if met.any(func(w: Dictionary) -> bool: return w["door"]) or _goes_on(met):
			continue
		var out := Vector2i.ZERO
		for side in SIDES:
			if met.any(func(w: Dictionary) -> bool: return w["side"] == side):
				out += side
		result.append({"point": point, "out": out, "low": met.all(func(w: Dictionary) -> bool: return w["low"])})
	return result


## True si ahí una pared sigue recta. Un muro bajo que llega a una alta no la corta.
func _goes_on(met: Array) -> bool:
	for a: Dictionary in met:
		for b: Dictionary in met:
			if a["cell"] != b["cell"] and a["side"] == b["side"] and a["low"] == b["low"] and (not a["low"] or met.size() == 2):
				return true
	return false


## El centro de un borde.
func wall_center(wall: Dictionary) -> Vector2:
	return cell_center(wall["cell"]) + Vector2(wall["side"]) * cell_size / 2.0


## La línea que no se puede cruzar.
func wall_area(wall: Dictionary) -> Rect2:
	var side := Vector2(wall["side"])
	var size := Vector2(absf(side.y), absf(side.x)) * cell_size
	return Rect2(wall_center(wall) - size / 2.0, size)


func cell_center(cell: Vector2i) -> Vector2:
	return (Vector2(cell) + Vector2(0.5, 0.5)) * cell_size


## Lo que ocupa la parcela, en metros.
func plot_area() -> Rect2:
	return Rect2(Vector2(plot.position) * cell_size, Vector2(plot.size) * cell_size)


## El centro de todo el local.
func center() -> Vector2:
	var area := Rect2(cell_center(cells[0]), Vector2.ZERO)
	for cell in cells:
		area = area.expand(cell_center(cell))
	return area.get_center()


## El primer punto de dentro al cruzar la puerta.
func entrance() -> Vector2:
	return cell_center(door_cell) + Vector2(0, cell_size / 2.0 - 2.0 * GRID)


## Un punto de la calle, a esa distancia de la puerta hacia un lado u otro.
func street(offset: float) -> Vector2:
	return Vector2(cell_center(door_cell).x + offset, plot.end.y * cell_size + STREET)


func is_inside(point: Vector2) -> bool:
	return cells.has(Vector2i((point / cell_size).floor()))


func is_free(point: Vector2) -> bool:
	return is_inside(point) and obstacles.all(func(o: Rect2) -> bool:
		return not o.grow(BODY - 0.01).has_point(point))


## El camino andando, sin el punto de salida. Vacío si no se puede llegar.
func path(from: Vector2, to: Vector2) -> PackedVector2Array:
	var start := _grid_point(from)
	var end := _grid_point(to)
	if _grid.is_point_solid(end):
		return []
	# Entre dos puntos de la cuadrícula se puede estar libre y tener el más cercano ocupado.
	var was_solid := _grid.is_point_solid(start)
	_grid.set_point_solid(start, false)
	var points := _grid.get_point_path(start, end)
	_grid.set_point_solid(start, was_solid)
	return _straighten(from, points)


## El camino más corto hasta un punto desde el que se alcanza ese hueco. Vacío si no se puede.
## "taken" son sitios con alguien: se evitan, si queda otro.
func path_to_reach(from: Vector2, area: Rect2, reach: float, taken: Array[Vector2] = []) -> PackedVector2Array:
	var points := Array(_points_near(area, reach))
	var free := points.filter(func(p: Vector2) -> bool:
		return taken.all(func(t: Vector2) -> bool: return t.distance_to(p) >= APART))
	return _shortest(from, points if free.is_empty() else free)


func _shortest(from: Vector2, points: Array) -> PackedVector2Array:
	var best: PackedVector2Array = []
	var best_length := INF
	for point: Vector2 in points:
		var option := path(from, point)
		var distance_there := length(from, option)
		if not option.is_empty() and distance_there < best_length:
			best = option
			best_length = distance_there
	return best


func can_reach(from: Vector2, area: Rect2, reach: float) -> bool:
	for point in _points_near(area, reach):
		if not _grid.get_id_path(_grid_point(from), _grid_point(point)).is_empty():
			return true
	return false


## Los puntos libres desde los que se alcanza un hueco.
func _points_near(area: Rect2, reach: float) -> PackedVector2Array:
	var result: PackedVector2Array = []
	var near := Rect2i(((area.position - Vector2.ONE * reach) / GRID).floor(), Vector2i.ZERO)
	near.end = Vector2i(((area.end + Vector2.ONE * reach) / GRID).ceil()) + Vector2i.ONE
	for x in range(near.position.x, near.end.x):
		for y in range(near.position.y, near.end.y):
			var point := Vector2(x, y) * GRID
			if distance(point, area) < reach and is_free(point) and not _grid.is_point_solid(_grid_point(point)):
				result.append(point)
	return result


## Quita los puntos de en medio cuando se puede ir en línea recta: se anda más natural.
func _straighten(from: Vector2, points: PackedVector2Array) -> PackedVector2Array:
	var result: PackedVector2Array = []
	var current := from
	var i := 0
	while i < points.size():
		var last := i
		for j in range(points.size() - 1, i, -1):
			if _is_clear(current, points[j]):
				last = j
				break
		current = points[last]
		result.append(current)
		i = last + 1
	return result


## True si se puede ir en línea recta. Las paredes también son obstáculos: no hay que mirar si se sale.
func _is_clear(from: Vector2, to: Vector2) -> bool:
	for obstacle in obstacles:
		var area := obstacle.grow(BODY - 0.01)
		# Godot solo sabe cortar una línea con cajas en 3D: se le da una caja con altura.
		var box := AABB(Vector3(area.position.x, -1, area.position.y), Vector3(area.size.x, 2, area.size.y))
		if box.intersects_segment(Vector3(from.x, 0, from.y), Vector3(to.x, 0, to.y)):
			return false
	return true


## Los metros de un camino.
static func length(from: Vector2, points: PackedVector2Array) -> float:
	var total := 0.0
	for point in points:
		total += from.distance_to(point)
		from = point
	return total


## Distancia de un punto al borde de un hueco. 0 si está dentro.
static func distance(point: Vector2, area: Rect2) -> float:
	return point.distance_to(point.clamp(area.position, area.end))


func _grid_point(point: Vector2) -> Vector2i:
	return Vector2i((point / GRID).round()).clamp(_grid.region.position, _grid.region.end - Vector2i.ONE)
