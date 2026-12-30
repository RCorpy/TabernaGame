class_name Building
extends RefCounted
## Lo que el jugador ha construido: qué zonas de la parcela tiene y dónde está cada mueble.
## Se cambia entre jornadas. Room calcula con esto por dónde se puede andar.

const BIN := "bin"
## Los muebles se colocan de medio en medio metro.
const SNAP := 0.5
## Lado del hueco que ocupa un asiento.
const SEAT := 0.7

var rules: GameRules
## ids de las zonas compradas.
var areas: Array[String] = []
var items: Array[PlacedItem] = []


func _init(new_rules: GameRules) -> void:
	rules = new_rules
	areas.assign(rules.room["start_areas"])
	for data: Dictionary in rules.room["items"]:
		items.append(PlacedItem.new(data["kind"], GameRules.point(data["position"]), int(data.get("turn", 0))))


## Lo gastado en una partida guardada cuyo local ya no vale, para devolverlo.
func refund(saved_areas: Variant, saved_items: Variant) -> float:
	var total := 0.0
	for id: Variant in saved_areas if saved_areas is Array else []:
		if not areas.has(str(id)):
			total += area(str(id)).get("cost", 0.0)
	var kinds := items.map(func(i: PlacedItem) -> String: return i.kind)
	for data: Variant in saved_items if saved_items is Array else []:
		var kind := str(data.get("kind")) if data is Dictionary else ""
		if kinds.has(kind):
			kinds.erase(kind)
		else:
			total += rules.kind(kind).get("cost", 0.0)
	return total


## Las casillas de las zonas compradas.
func cells() -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	for id in areas:
		result.append_array(area_cells(area(id)))
	return result


func staff_cells() -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	for id in areas:
		if area(id).get("staff", false):
			result.append_array(area_cells(area(id)))
	return result


static func area_cells(data: Dictionary) -> Array[Vector2i]:
	var at := Vector2i(GameRules.point(data["position"]))
	var size := Vector2i(GameRules.point(data["size"]))
	var result: Array[Vector2i] = []
	for x in size.x:
		for y in size.y:
			result.append(at + Vector2i(x, y))
	return result


func area(id: String) -> Dictionary:
	for item: Dictionary in rules.room["areas"]:
		if item["id"] == id:
			return item
	return {}


## Lo que ocupa una zona, en metros.
func area_rect(id: String) -> Rect2:
	var cell: float = rules.room["cell"]
	return Rect2(GameRules.point(area(id).get("position")) * cell, GameRules.point(area(id).get("size")) * cell)


## Las zonas que se pueden comprar: enteras y pegadas a lo que ya se tiene.
func available_areas() -> Array[String]:
	var owned := cells()
	var result: Array[String] = []
	for data: Dictionary in rules.room["areas"]:
		if areas.has(data["id"]):
			continue
		for cell in area_cells(data):
			if Room.SIDES.any(func(side: Vector2i) -> bool: return owned.has(cell + side)):
				result.append(data["id"])
				break
	return result


## Los sitios de pie donde se pide en un mostrador: {"position", "look"}.
func counter_spots(item: PlacedItem) -> Array[Dictionary]:
	return _spots(item, "counter_spots")


## True si no se puede mover.
func is_fixed(item: PlacedItem) -> bool:
	return rules.kind(item.kind).get("fixed", false)


## True si es un sitio donde se manda a alguien a trabajar: un puesto o la papelera.
func is_workplace(item: PlacedItem) -> bool:
	return item.kind == BIN or rules.stations.any(func(s: Dictionary) -> bool: return s["id"] == item.kind)


## Desde dónde se usa un puesto. Algunos, como los de un mostrador, solo por un lado ("access").
func work_area(item: PlacedItem) -> Rect2:
	var data := rules.kind(item.kind)
	if data.has("access"):
		return Rect2(item.to_room(GameRules.point(data["access"])), Vector2.ZERO)
	return body(item)


## El hueco del mueble, sin contar los asientos.
func body(item: PlacedItem) -> Rect2:
	var size := GameRules.point(rules.kind(item.kind)["size"])
	if item.turn % 2 == 1:
		size = Vector2(size.y, size.x)
	return Rect2(item.position - size / 2.0, size)


## Los asientos de un mueble, ya girados: {"position", "look"}.
func seats(item: PlacedItem) -> Array[Dictionary]:
	return _spots(item, "spots")


func _spots(item: PlacedItem, list: String) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for spot: Dictionary in rules.kind(item.kind).get(list, []):
		result.append({
			"position": item.to_room(GameRules.point(spot["position"])),
			"look": item.turned(GameRules.point(spot["look"])),
		})
	return result


## Todo lo que ocupa: el mueble y sus asientos.
func blocks(item: PlacedItem) -> Array[Rect2]:
	var result: Array[Rect2] = [body(item)]
	for seat in seats(item):
		result.append(Rect2(seat["position"] - Vector2.ONE * SEAT / 2.0, Vector2.ONE * SEAT))
	return result


## Añade un mueble en el sitio libre más cercano a ese punto. null si no cabe en ninguno.
func place_new(kind: String, near: Vector2) -> PlacedItem:
	var points: PackedVector2Array = []
	for id in areas:
		var rect := area_rect(id)
		for x in range(int(rect.position.x), int(rect.end.x) + 1):
			for y in range(int(rect.position.y), int(rect.end.y) + 1):
				points.append(Vector2(x, y))
	var sorted := Array(points)
	sorted.sort_custom(func(a: Vector2, b: Vector2) -> bool:
		return a.distance_squared_to(near) < b.distance_squared_to(near))
	for point: Vector2 in sorted:
		for turn in 2:
			var item := PlacedItem.new(kind, point, turn)
			if not fits(item):
				continue
			items.append(item)
			if is_usable():
				return item
			items.erase(item)
	return null


## Lee lo guardado. False si no es válido: entonces no hay que usar este objeto.
func restore(saved_areas: Variant, saved_items: Variant) -> bool:
	if not saved_areas is Array or not saved_items is Array:
		return false
	for id: Variant in saved_areas:
		if not id is String or area(id).is_empty():
			return false
		if not areas.has(id):
			areas.append(id)
	var needed := items.map(func(i: PlacedItem) -> String: return i.kind)
	items.clear()
	for data: Variant in saved_items:
		if not data is Dictionary or rules.kind(str(data.get("kind"))).is_empty():
			return false
		var turn: Variant = data.get("turn")
		items.append(PlacedItem.new(data["kind"], GameRules.point(data.get("position")), int(turn) if turn is float else 0))
		needed.erase(data["kind"])
	return needed.is_empty() and items.all(fits) and is_usable()


## True si está en su zona y no pisa a otro mueble. Lo de empleados, solo en zonas de empleados.
func fits(item: PlacedItem) -> bool:
	if is_fixed(item):
		return true
	var owned: Array[Vector2i] = []
	for id in areas:
		if area(id).get("staff", false) == rules.kind(item.kind).get("staff", false):
			owned.append_array(area_cells(area(id)))
	var cell: float = rules.room["cell"]
	for block in blocks(item):
		var inner := block.grow(-0.01)
		for x in [inner.position.x, inner.get_center().x, inner.end.x]:
			for y in [inner.position.y, inner.get_center().y, inner.end.y]:
				if not owned.has(Vector2i((Vector2(x, y) / cell).floor())):
					return false
		for other in items:
			if other != item and blocks(other).any(func(b: Rect2) -> bool: return b.intersects(inner)):
				return false
	return true


## True si desde la puerta se llega a todos los puestos y asientos.
func is_usable() -> bool:
	var room := Room.new(self)
	var entrance := room.entrance()
	if not room.is_free(entrance):
		return false
	for item in items:
		if is_workplace(item) and not room.can_reach(entrance, work_area(item), Day.STATION_REACH):
			return false
		for seat in seats(item) + counter_spots(item):
			if not room.can_reach(entrance, Rect2(seat["position"], Vector2.ZERO), Day.SIT_REACH):
				return false
	return true
