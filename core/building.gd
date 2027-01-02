class_name Building
extends RefCounted
## Lo que el jugador ha construido: qué zonas de la parcela tiene y dónde está cada mueble.
## Se cambia entre jornadas. Room calcula con esto por dónde se puede andar.

## Los muebles se colocan de medio en medio metro.
const SNAP := 0.5
## Lado del hueco que ocupa un asiento.
const SEAT := 0.7
## Lo que queda libre detrás de un asiento para que se pueda pasar.
const SEAT_BACK := 1.0
## Lo que se intenta dejar libre delante de un puesto al colocarlo solo.
const STATION_FRONT := 1.0

var rules: GameRules
## Los datos de su local: ver GameRules.sites.
var site: Dictionary
## ids de las zonas compradas.
var areas: Array[String] = []
var items: Array[PlacedItem] = []
## Lo pagado por mejoras de muebles que se han retirado al cargar una partida anterior.
var removed_value: float = 0.0


## level dice en cuál de los locales está.
func _init(new_rules: GameRules, level := 1) -> void:
	rules = new_rules
	site = rules.sites[rules.site_index(level)]
	areas.assign(site["start_areas"])
	for data: Dictionary in site["items"]:
		_place_from_rules(data)
	_place_area_items()


## Suma una zona, con lo que traiga puesto.
func add_area(id: String) -> void:
	areas.append(id)
	for data: Dictionary in area(id).get("items", []):
		_place_from_rules(data)


func _place_from_rules(data: Dictionary) -> void:
	items.append(PlacedItem.new(data["kind"], GameRules.point(data["position"]), int(data.get("turn", 0))))


## El primer puesto donde se prepara algo, o null si aún no se tiene.
func station_of(product: String) -> PlacedItem:
	var all := stations_of(product)
	return null if all.is_empty() else all[0]


func stations_of(product: String) -> Array[PlacedItem]:
	return items.filter(func(i: PlacedItem) -> bool: return i.kind == rules.product(product)["station"])


## True si cabe otro de esos en las reglas: hay su zona y no se ha llegado a "most".
func can_have_more(kind: String) -> bool:
	var data := rules.kind(kind)
	var owned := items.filter(func(i: PlacedItem) -> bool: return i.kind == kind).size()
	# De nada sirve mejorar las comidas sin cocina.
	if data.has("improves") and not can_do(data["improves"]):
		return false
	return (not data.has("area") or areas.has(data["area"])) and owned < int(data.get("most", 1000))


## True si ese trabajo se puede hacer: servir pide tener algún puesto suyo.
func can_do(job: String) -> bool:
	var products := rules.products_of(job)
	return products.is_empty() or products.any(func(p: String) -> bool: return station_of(p) != null)


## Lo que cuesta una zona. Las que no traen su precio cuestan más cuantas más se tengan. INF si no existe.
func area_cost(id: String) -> float:
	var owned := areas.filter(func(a: String) -> bool:
		return not site["start_areas"].has(a) and not area(a).has("cost")).size()
	return INF if area(id).is_empty() else _area_cost_after(id, owned)


func _area_cost_after(id: String, owned: int) -> float:
	var list: Array = site["land_costs"]
	return float(area(id).get("cost", list[mini(owned, list.size() - 1)]))


## Lo gastado en una partida guardada cuyo local ya no vale, para devolverlo.
func refund(saved_areas: Variant, saved_items: Variant) -> float:
	var total := 0.0
	var lands: int = 0
	var kinds := items.map(func(i: PlacedItem) -> String: return i.kind)
	for id: Variant in saved_areas if saved_areas is Array else []:
		if not areas.has(str(id)) and not area(str(id)).is_empty():
			total += _area_cost_after(str(id), lands)
			lands += 0 if area(str(id)).has("cost") else 1
			# Lo que traía la zona no se pagó aparte.
			for data: Dictionary in area(str(id)).get("items", []):
				kinds.append(data["kind"])
	for data: Variant in saved_items if saved_items is Array else []:
		var kind := str(data.get("kind")) if data is Dictionary else ""
		if kinds.has(kind):
			kinds.erase(kind)
		else:
			total += rules.kind(kind).get("cost", 0.0)
		total += _upgrades_cost(kind, data.get("level") if data is Dictionary else null)
	return total


## Lo que ha costado un mueble, con sus mejoras.
func paid(item: PlacedItem) -> float:
	return float(rules.kind(item.kind).get("cost", 0.0)) + _upgrades_cost(item.kind, float(item.level))


## Se vende lo que está en la tienda. Si no se acaba de comprar, tiene que quedar una mesa y uno de cada puesto.
func can_sell(item: PlacedItem, is_new := false) -> bool:
	if not rules.kind(item.kind).has("cost"):
		return false
	if is_new:
		return true
	if is_workplace(item):
		return items.any(func(i: PlacedItem) -> bool: return i != item and i.kind == item.kind)
	return seats(item).is_empty() or is_noble(item) or seat_count() > seats(item).size()


## Lo que costó llevar un puesto hasta ese nivel.
func _upgrades_cost(kind: String, level: Variant) -> float:
	var total := 0.0
	if level is float:
		for step: Dictionary in rules.kind(kind).get("levels", []).slice(1, maxi(int(level), 1)):
			total += step["cost"]
	return total


## Las casillas de las zonas compradas.
func cells() -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	for id in areas:
		result.append_array(area_cells(area(id)))
	return result


## Cuál de los locales es, desde 1.
func site_number() -> int:
	return rules.sites.find(site) + 1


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
	for item: Dictionary in site["areas"]:
		if item["id"] == id:
			return item
	return {}


## Lo que ocupa una zona, en metros.
func area_rect(id: String) -> Rect2:
	var cell: float = site["cell"]
	return Rect2(GameRules.point(area(id).get("position")) * cell, GameRules.point(area(id).get("size")) * cell)


## Las zonas que se pueden comprar: enteras y pegadas a lo que ya se tiene. Ampliar una habitación pide tenerla,
## y "needs" es otra que hace falta antes, para no dejar huecos ni salas sin entrada.
func available_areas() -> Array[String]:
	var owned := cells()
	var result: Array[String] = []
	for data: Dictionary in site["areas"]:
		if areas.has(data["id"]) or not areas.has(data.get("part_of", areas[0])) or not areas.has(data.get("needs", areas[0])):
			continue
		for cell in area_cells(data):
			if Room.SIDES.any(func(side: Vector2i) -> bool: return owned.has(cell + side)):
				result.append(data["id"])
				break
	return result


## Lo que vale aquí un producto, sin contar la calidad: hay zonas donde se cobra más.
func base_price(product: String) -> float:
	return float(rules.product(product)["price"]) * float(site.get("prices", 1.0))


## Los sitios de pie donde se pide lo de un puesto con mostrador: {"position", "look"}.
func counter_spots(item: PlacedItem) -> Array[Dictionary]:
	return _spots(item, "counter_spots")


## Donde se espera si el mostrador está ocupado. El primero es el siguiente en pedir.
func queue_spots(item: PlacedItem) -> Array[Dictionary]:
	return _spots(item, "queue")


## True si es como una alfombra: se pisa y puede tener muebles encima.
func is_flat(item: PlacedItem) -> bool:
	return rules.kind(item.kind).get("flat", false)


## True si un mueble no estorba a los que piden ni a la cola.
func leaves_queue_free(item: PlacedItem) -> bool:
	if is_flat(item):
		return true
	for other in items:
		for place in counter_spots(other) + queue_spots(other):
			for block in blocks(item):
				if block.grow(Room.BODY).has_point(place["position"]):
					return false
	return true


## True si se puede pasar por detrás de sus asientos, y no quita el paso a los de otros. Las paredes no cuentan.
func leaves_seats_free(item: PlacedItem) -> bool:
	return items.all(func(other: PlacedItem) -> bool:
		return other == item or (_is_behind_free(item, other) and _is_behind_free(other, item)))


func _is_behind_free(item: PlacedItem, other: PlacedItem) -> bool:
	if is_flat(other):
		return true
	for seat in seats(item):
		var side := Vector2.ONE * SEAT
		var back := Rect2(seat["position"] - side / 2.0, side)
		back = back.expand(back.get_center() - seat["look"] * (SEAT / 2.0 + SEAT_BACK)).grow(-0.01)
		if blocks(other).any(func(b: Rect2) -> bool: return b.intersects(back)):
			return false
	return true


## Los niveles de un puesto o de una mesa. Vacío si no se mejora.
func levels(item: PlacedItem) -> Array:
	return rules.kind(item.kind).get("levels", [])


## Los datos de su nivel de ahora: {"quality", "speed", "servings"} o, en una mesa, {"decor"}.
func level_data(item: PlacedItem) -> Dictionary:
	var list := levels(item)
	return {} if list.is_empty() else list[item.level - 1]


## Lo que cuesta el nivel siguiente. INF si no hay más.
func upgrade_cost(item: PlacedItem) -> float:
	var list := levels(item)
	return list[item.level]["cost"] if item.level < list.size() else INF


## El nivel del local que pide la siguiente mejora.
func upgrade_level(item: PlacedItem) -> int:
	var list := levels(item)
	return int(list[item.level].get("level", 1)) if item.level < list.size() else 1


## Lo decorado que está para lo que se espera en ese nivel, de 0 a 1. Se puede repetir el mismo adorno: cada uno suma lo suyo.
## more son puntos de más, para saber cómo quedaría.
func decoration(level: int, more := 0.0) -> float:
	var total := more
	for item in items:
		total += float(rules.kind(item.kind).get("decor", 0.0)) + float(level_data(item).get("decor", 0.0))
	return clampf(total / float(rules.levels[level - 1].get("decor", 1.0)), 0.0, 1.0)


## Lo que suben la calidad de un trabajo los adornos de cocina. Como la decoración, cada nivel espera más.
func improvement(job: String, level: int) -> float:
	var total := 0.0
	for item in items:
		var data := rules.kind(item.kind)
		if data.get("improves", "") == job:
			total += float(data["improve"])
	return rules.improvement * clampf(total / float(rules.levels[level - 1].get("improve", 1.0)), 0.0, 1.0)


## La calidad de lo que sale de un puesto: la de su nivel y la de los adornos. Falta la habilidad de quien prepara.
## Puede pasar de 1: ver Opinion.price.
func quality(station: PlacedItem, level: int) -> float:
	return float(level_data(station)["quality"]) + improvement(rules.job_of_station(station.kind), level)


## True si en ese puesto quedan raciones de ayer, o va a empezar el día lleno.
func has_servings(station: PlacedItem) -> bool:
	if station.servings_left < 0:
		return rules.kind(station.kind).get("batch", {}).get("starts_full", false)
	return station.servings_left > 0


## Los muebles de la despensa.
func storages() -> Array[PlacedItem]:
	return items.filter(func(i: PlacedItem) -> bool: return rules.kind(i.kind).has("storage"))


## Las unidades de cada cosa que caben en la despensa.
func storage() -> int:
	var total := 0
	for item in storages():
		total += int(rules.kind(item.kind)["storage"])
	return total


## True si no se puede mover.
func is_fixed(item: PlacedItem) -> bool:
	return rules.kind(item.kind).get("fixed", false)


## True si es un puesto: un sitio donde se manda a alguien a trabajar.
func is_workplace(item: PlacedItem) -> bool:
	return rules.is_station(item.kind)


## Desde dónde se usa un puesto. Algunos, como los de un mostrador, solo por un lado ("access").
func work_area(item: PlacedItem) -> Rect2:
	var data := rules.kind(item.kind)
	if data.has("access"):
		return Rect2(item.to_room(GameRules.point(data["access"])), Vector2.ZERO)
	return body(item)


## Hacia dónde mira un mueble, o cero si da igual: lo fijo no se gira, y en una mesa ya lo dicen los asientos.
func front(item: PlacedItem) -> Vector2:
	if is_fixed(item) or is_flat(item) or not seats(item).is_empty():
		return Vector2.ZERO
	return (item.to_room(Vector2.DOWN) - item.position).round()


## Hacia dónde mira quien lo usa desde ahí: a lo que tiene delante, no al centro de un puesto largo.
func look_from(from: Vector2, item: PlacedItem) -> Vector2:
	var area := body(item)
	var half := minf(area.size.x, area.size.y) / 2.0
	return from.direction_to(from.clamp(area.position + Vector2.ONE * half, area.end - Vector2.ONE * half))


## El hueco del mueble, sin contar los asientos.
func body(item: PlacedItem) -> Rect2:
	var size := GameRules.point(rules.kind(item.kind)["size"])
	if item.turn % 2 == 1:
		size = Vector2(size.y, size.x)
	return Rect2(item.position - size / 2.0, size)


## Los asientos para cualquiera.
func seat_count() -> int:
	var total := 0
	for item in items:
		if not is_noble(item):
			total += seats(item).size()
	return total


## True si sus asientos son solo para nobles, o para el jugador.
func is_noble(item: PlacedItem) -> bool:
	return rules.kind(item.kind).get("noble", false)


## Los asientos de un mueble, ya girados: {"position", "look"}.
func seats(item: PlacedItem) -> Array[Dictionary]:
	return _spots(item, "spots")


func _spots(item: PlacedItem, list: String) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	# Un local puede traer los suyos: una barra más larga tiene más huecos.
	var own: Dictionary = site.get("spots", {}).get(item.kind, {})
	for spot: Dictionary in own.get(list, rules.kind(item.kind).get(list, [])):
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
## turns son los giros que se prueban, por orden. Sin ellos, los que dejan de frente a la cámara un puesto, o a quien se siente en un trono.
func place_new(kind: String, near: Vector2, turns: Array = []) -> PlacedItem:
	if turns.is_empty():
		turns = [0, 3] if rules.is_station(kind) or rules.kind(kind).get("noble", false) else [0, 1]
	var points: PackedVector2Array = []
	for id in areas:
		var rect := area_rect(id)
		for x in range(int(rect.position.x), int(rect.end.x) + 1):
			for y in range(int(rect.position.y), int(rect.end.y) + 1):
				points.append(Vector2(x, y))
	# Un sitio ya pensado, de medio en medio metro, se prueba tal cual.
	if near == near.snapped(Vector2.ONE * SNAP):
		points.append(near)
	var sorted := Array(points)
	sorted.sort_custom(func(a: Vector2, b: Vector2) -> bool:
		return a.distance_squared_to(near) < b.distance_squared_to(near))
	# Un puesto busca primero un hueco con paso por delante. Si no lo hay, cualquiera.
	for is_roomy: bool in [true, false] if rules.is_station(kind) else [false]:
		for point: Vector2 in sorted:
			for turn: int in turns:
				var item := PlacedItem.new(kind, point, turn)
				if not fits(item) or not leaves_seats_free(item) or (is_roomy and not _leaves_fronts_free(item)):
					continue
				items.append(item)
				if is_usable():
					return item
				items.erase(item)
	return null


## True si queda paso delante de un puesto y no se lo quita a los demás.
func _leaves_fronts_free(item: PlacedItem) -> bool:
	return items.all(func(other: PlacedItem) -> bool:
		return not _front_area(item).intersects(body(other)) and not _front_area(other).intersects(body(item)))


func _front_area(item: PlacedItem) -> Rect2:
	var area := body(item)
	if is_workplace(item):
		area.position += front(item) * STATION_FRONT
	return area.grow(-0.01)


## Lee lo guardado. False si no es válido: entonces no hay que usar este objeto.
func restore(saved_areas: Variant, saved_items: Variant) -> bool:
	if not saved_areas is Array or not saved_items is Array:
		return false
	for id: Variant in saved_areas:
		if not id is String or area(id).is_empty():
			return false
		if not areas.has(id):
			areas.append(id)
	items.clear()
	for data: Variant in saved_items:
		if not data is Dictionary:
			return false
		if rules.kind(str(data.get("kind"))).is_empty():
			# De cuando había un mueble que ya no existe.
			continue
		if not areas.has(rules.kind(data["kind"]).get("area", areas[0])):
			# De antes de que este puesto tuviera su propia zona.
			removed_value += _upgrades_cost(data["kind"], data.get("level"))
			continue
		var turn: Variant = data.get("turn")
		var item := PlacedItem.new(data["kind"], GameRules.point(data.get("position")), int(turn) if turn is float else 0)
		var level: Variant = data.get("level")
		if level is float:
			item.level = clampi(int(level), 1, maxi(levels(item).size(), 1))
		var servings: Variant = data.get("left")
		if servings is float:
			item.servings_left = maxi(int(servings), -1)
		items.append(item)
	_place_fixed()
	_make_room()
	_place_area_items()
	_place_fixed()
	# Si el local ha cambiado de forma, no hay nada que apartar: se ve antes de buscar sitios, que es lento.
	if not items.all(func(i: PlacedItem) -> bool: return fits(i) or _is_in_the_way(i)):
		return false
	_clear_queue()
	return seat_count() > 0 and items.all(fits) and is_usable(false)


## Lo que trae una zona tiene que estar, y dentro de ella.
func _place_area_items() -> void:
	for id in areas:
		for data: Dictionary in area(id).get("items", []):
			var found := items.filter(func(i: PlacedItem) -> bool: return i.kind == data["kind"])
			if found.is_empty():
				_place_from_rules(data)
			elif not fits(found[0]):
				found[0].position = GameRules.point(data["position"])
				found[0].turn = int(data.get("turn", 0))


## Lo fijo va siempre donde digan las reglas de ahora, no donde estaba al guardar. Si falta algo, se pone.
func _place_fixed() -> void:
	var places: Array = site["items"].duplicate()
	for id in areas:
		places.append_array(area(id).get("items", []))
	for item in items.filter(is_fixed):
		for data: Dictionary in places:
			if data["kind"] == item.kind:
				item.position = GameRules.point(data["position"])
				item.turn = int(data.get("turn", 0))
				places.erase(data)
				break
	for data: Dictionary in places:
		if rules.kind(data["kind"]).get("fixed", false):
			_place_from_rules(data)


## True si está donde ahora hay algo fijo o se hace cola.
func _is_in_the_way(item: PlacedItem) -> bool:
	if is_fixed(item) or is_flat(item):
		return false
	return not leaves_queue_free(item) or items.any(func(other: PlacedItem) -> bool:
		return is_fixed(other) and blocks(item).any(func(b: Rect2) -> bool: return b.grow(-0.01).intersects(body(other))))


## Un puesto puede ocupar ahora más que al guardar. Lo de empleados que ya no cabe se lleva al hueco más cercano, los puestos primero.
## Si falta sitio, se quitan adornos de cocina y se devuelve lo que costaron.
func _make_room() -> void:
	var loose := items.filter(func(i: PlacedItem) -> bool: return rules.kind(i.kind).get("staff", false) and not fits(i))
	for item: PlacedItem in loose:
		items.erase(item)
	for item: PlacedItem in loose.filter(is_workplace) + loose.filter(func(i: PlacedItem) -> bool: return not is_workplace(i)):
		var moved := _place_again(item)
		while moved == null and is_workplace(item):
			var spare := items.filter(func(i: PlacedItem) -> bool: return rules.kind(i.kind).has("improves"))
			if spare.is_empty():
				break
			removed_value += paid(spare[0])
			items.erase(spare[0])
			moved = _place_again(item)
		if moved == null and is_workplace(item):
			# Sin él no se puede jugar: la partida no vale así.
			items.append(item)
		elif moved == null:
			removed_value += paid(item)


## Lo pone cerca de donde estaba, mirando hacia el mismo lado si se puede. null si no cabe.
func _place_again(item: PlacedItem) -> PlacedItem:
	var moved := place_new(item.kind, item.position, [item.turn])
	if moved == null:
		moved = place_new(item.kind, item.position)
	if moved != null:
		moved.level = item.level
		moved.servings_left = item.servings_left
	return moved


## Aparta los muebles de una partida anterior que ahora estorben.
func _clear_queue() -> void:
	for item: PlacedItem in items.duplicate():
		if not _is_in_the_way(item):
			continue
		items.erase(item)
		var moved := place_new(item.kind, item.position)
		if moved == null:
			items.append(item)
		else:
			moved.level = item.level


## True si está en su zona y no pisa a otro mueble. Lo de empleados, solo en zonas de empleados,
## y lo que tenga "area", solo en esa y en sus ampliaciones.
func fits(item: PlacedItem) -> bool:
	if is_fixed(item):
		return true
	var owned: Array[Vector2i] = []
	var data := rules.kind(item.kind)
	for id in areas:
		if area(id).get("staff", false) == data.get("staff", false) and data.get("area", id) in [id, area(id).get("part_of", id)]:
			owned.append_array(area_cells(area(id)))
	var cell: float = site["cell"]
	for block in blocks(item):
		var inner := block.grow(-0.01)
		for x in [inner.position.x, inner.get_center().x, inner.end.x]:
			for y in [inner.position.y, inner.get_center().y, inner.end.y]:
				if not owned.has(Vector2i((Vector2(x, y) / cell).floor())):
					return false
		for other in items:
			if other != item and is_flat(other) == is_flat(item) and blocks(other).any(func(b: Rect2) -> bool: return b.intersects(inner)):
				return false
	return true


## True si desde la puerta se llega a todos los puestos y asientos, y a la despensa. Una partida de antes puede tenerla tapada.
func is_usable(with_storage := true) -> bool:
	var room := Room.new(self)
	var entrance := room.entrance()
	if not room.is_free(entrance):
		return false
	if with_storage and not storages().is_empty() and not storages().any(func(i: PlacedItem) -> bool: return room.can_reach(entrance, body(i), Day.STATION_REACH)):
		return false
	for item in items:
		if not is_fixed(item) and not leaves_queue_free(item):
			return false
		if is_workplace(item) and not room.can_reach(entrance, work_area(item), Day.STATION_REACH):
			return false
		for seat in seats(item) + counter_spots(item) + queue_spots(item):
			if not room.can_reach(entrance, Rect2(seat["position"], Vector2.ZERO), Day.SIT_REACH):
				return false
	return true
