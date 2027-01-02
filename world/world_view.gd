class_name WorldView
extends Node3D
## Dibuja la jornada en 3D. Solo mira lo que pasa en Day y en Building: no decide nada.

const TABLE_HEIGHT := ModelBuilder.TABLE_HEIGHT
## Lo que se aleja del cliente su plato, hacia la mesa.
const PLATE_DISTANCE := 1.0
const ORDER_SCALE := 1.7
const ORDER_WIDTH := 0.9
const ORDER_HEIGHT := 3.1
## Un puesto es mucho más grande que un plato: así cabe en el círculo.
const REFILL_SCALE := 0.32
const STOCK_HEIGHT := 2.2
## Lo que se añade al id de un puesto para su modelo cuando está vacío. Es opcional.
const EMPTY := "_empty"
## Inclinación y giro de la cámara, y metros que enseña de arriba abajo.
## A lo ancho, cada pantalla enseña lo que le quepa.
const CAMERA_ANGLES := Vector3(-35, 45, 0)
const CAMERA_FOV := 22.0
const CAMERA_HEIGHT := 17.0
const CLOSEST := 8.0
## Con la que se empieza: algo más cerca que la normal.
const START_HEIGHT := 13.0
## Lo que se aleja, por cada metro de ancho y fondo de la parcela.
const FARTHEST := 0.585
## Lo cerca que hay que tocar de algo para elegirlo, en metros.
const PICK_STATION := 1.3
const PICK_TABLE := 1.9
## Lo que se encoge el sitio de tocar un mueble si hay una alfombra debajo del dedo.
const PICK_ON_RUG := 0.6
const PICK_CRATE := 1.0
const PICK_PERSON := 0.9
## Se mueve: hay que poder tocarlo sin apuntar mucho.
const PICK_GUEST := 1.4
## Cuando no se acierta en nada: cuánto crecen esos sitios y lo mínimo que miden, desde su centro, en la pantalla.
const PICK_LOOSE := 1.5
const PICK_FINGER := 64.0
## Por cuánto se multiplica la distancia a lo que sirve de algo con lo que se lleva en las manos.
const PICK_USEFUL := 0.6
const MARK_TIME := 0.5
## Lo más deprisa que se mueve el dibujo del jugador. Andando va más despacio.
const SEAT_SPEED := 12.0
## La flecha que dice cuál es el frente de un mueble: un palo y una punta, en triángulos. Lo que se separa de él y su altura.
const ARROW: Array[Vector2] = [
	Vector2(-0.22, 0), Vector2(0.22, 0), Vector2(0.22, 0.6),
	Vector2(-0.22, 0), Vector2(0.22, 0.6), Vector2(-0.22, 0.6),
	Vector2(-0.6, 0.6), Vector2(0.6, 0.6), Vector2(0, 1.3),
]
const ARROW_GAP := 0.35
const ARROW_HEIGHT := 0.12
## Por encima del suelo y de las alfombras.
const STAIN_HEIGHT := 0.115
## Separación entre las zonas de la parcela.
const AREA_GAP := 0.3
const GROUND_SIZE := 200.0
## Lo que sobresale una pared hacia fuera de su borde. Con menos de medio grosor, las esquinas cierran.
const WALL_OUT := 0.25

var camera := Camera3D.new()

var _skin: GameSkin
var _building: Building
var _room: Room
var _height := START_HEIGHT
var _items: Dictionary[PlacedItem, Node3D] = {}
## Los puestos que ahora se ven vacíos.
var _empty_items: Array[PlacedItem] = []
## Lo que se ve en la despensa. Vacío si es infinita.
var _units: Dictionary = {}
## La caja del encargo, si hoy hay.
var _crate: Node3D
var _highlight: Node3D
## Todo lo que se rehace al ampliar.
var _room_root: Node3D
## Lo que se prepara, sobre la cabeza del jugador, y qué es.
var _making: Node3D
var _making_id := ""
## Punto del suelo que mira la cámara.
var _looking_at: Vector2
var _day: Day
var _player: CharacterView
var _customers: Dictionary[Customer, CharacterView] = {}
var _orders: Dictionary[Customer, Node3D] = {}
## Lo que hay en la mesa de cada sitio y qué es, para cambiarlo solo cuando toca.
var _plates: Dictionary[Spot, Node3D] = {}
var _plate_ids: Dictionary[Spot, String] = {}
var _workers: Dictionary[Worker, CharacterView] = {}
var _stains: Dictionary[Stain, Node3D] = {}


func setup(skin: GameSkin, building: Building) -> void:
	_building = building
	_skin = skin
	ModelBuilder.add_light(self, skin)
	rebuild()
	_looking_at = _room.center()
	_add_camera()
	_player = CharacterView.new(skin, skin.player_file(building.site_number()))
	add_child(_player)
	_player.position = ModelBuilder.to_3d(_room.entrance())
	_player.play("idle")
	_player.add_child(_ring_mesh())


## De qué color viste el jugador.
func dye_player(color: String) -> void:
	_player.dye(color)


func show_day(day: Day) -> void:
	_day = day
	for map: Dictionary in [_customers, _orders, _plates, _stains, _workers]:
		for node: Node in map.values():
			node.queue_free()
		map.clear()
	_plate_ids.clear()
	_remove_crate()
	if day.crate != null:
		_crate = ModelBuilder.build(_skin, day.crate.kind, Vector3.ONE * 0.8)
		_crate.position = ModelBuilder.to_3d(day.crate.position)
		add_child(_crate)
	_player.position = ModelBuilder.to_3d(day.player.position)
	for worker in day.workers:
		var view := CharacterView.new(_skin, _skin.worker_file(worker.employee.variant))
		add_child(view)
		view.position = ModelBuilder.to_3d(worker.position)
		view.add_child(_ring_mesh("good"))
		_workers[worker] = view


func _remove_crate() -> void:
	if _crate != null:
		_crate.queue_free()
		_crate = null


func add_item(item: PlacedItem) -> void:
	_items[item] = _build_item(item)
	update_item(item)


## Vuelve a dibujar un mueble que ha cambiado, como un puesto mejorado.
func redraw_item(item: PlacedItem) -> void:
	_items[item].queue_free()
	add_item(item)


## Un botecito, para que se vea que ha cambiado.
func bounce(item: PlacedItem) -> void:
	var node := _items[item]
	node.scale = Vector3.ONE * 0.8
	node.create_tween().tween_property(node, "scale", Vector3.ONE, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Quita un mueble que se ha vendido.
func remove_item(item: PlacedItem) -> void:
	_items[item].queue_free()
	_items.erase(item)


## Pone un mueble donde diga la reforma.
func update_item(item: PlacedItem) -> void:
	_items[item].position = ModelBuilder.to_3d(item.position)
	_items[item].rotation.y = -item.turn * PI / 2.0


## Pinta huecos en el suelo, o a otra altura. Sin huecos, quita la marca.
func highlight(blocks: Array[Rect2], is_good := true, height := 0.08) -> void:
	if _highlight != null:
		_highlight.queue_free()
		_highlight = null
	if blocks.is_empty():
		return
	_highlight = Node3D.new()
	add_child(_highlight)
	var color := _skin.color("good" if is_good else "danger")
	for block in blocks:
		var plane := _add_plane(block.get_center(), block.size + Vector2.ONE * 0.4, height, color)
		plane.reparent(_highlight)
		plane.material_override.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED


## Una flecha en el suelo, delante del mueble que se está colocando. Se quita con la marca de highlight.
func show_front(item: PlacedItem, is_good := true) -> void:
	var front := _building.front(item)
	if front == Vector2.ZERO or _highlight == null:
		return
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for point: Vector2 in ARROW:
		tool.add_vertex(ModelBuilder.to_3d(point))
	var arrow := MeshInstance3D.new()
	arrow.mesh = tool.commit()
	var material := StandardMaterial3D.new()
	material.albedo_color = _skin.color("good" if is_good else "danger")
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	arrow.material_override = material
	arrow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var size := _building.body(item).size
	arrow.position = ModelBuilder.to_3d(item.position + front * (absf(size.dot(front)) / 2.0 + ARROW_GAP), ARROW_HEIGHT)
	arrow.rotation.y = ModelBuilder.angle(front)
	_highlight.add_child(arrow)


## El mueble que se ha tocado, o null. Si hay una alfombra bajo el dedo, a los demás hay que darles más de lleno.
func pick_item(screen: Vector2) -> PlacedItem:
	var options: Array[Dictionary] = []
	var rug: PlacedItem = null
	for item in _building.items:
		if _building.is_flat(item):
			if _building.body(item).has_point(ground_at(screen)):
				rug = item
			continue
		if _building.is_fixed(item) and _building.levels(item).is_empty():
			continue
		if _building.seats(item).is_empty():
			for point in _pick_points(item):
				options.append({"item": item, "at": ModelBuilder.to_3d(point, 0.8), "radius": PICK_STATION})
		else:
			options.append({"item": item, "at": ModelBuilder.to_3d(item.position, 0.8), "radius": PICK_TABLE})
	return _pick(screen, options, 1.0 if rug == null else PICK_ON_RUG).get("item", rug)


## factor mayor que 1 acerca. Lo que hay bajo el dedo se queda en su sitio.
func zoom(factor: float, at: Vector2) -> void:
	var before := ground_at(at)
	_height = clampf(_height / factor, CLOSEST, farthest())
	camera.position = _camera_position(_looking_at)
	look_at_ground(_looking_at + before - ground_at(at))


## Lo que enseña la cámara, para volver luego a ello: a dónde mira y cuántos metros de alto.
func view() -> Vector3:
	return Vector3(_looking_at.x, _looking_at.y, _height)


func set_view(new_view: Vector3) -> void:
	_height = clampf(new_view.z, CLOSEST, farthest())
	look_at_ground(Vector2(new_view.x, new_view.y))


## El centro de todo el local.
func plot_center() -> Vector2:
	return _room.plot_area().get_center()


func room_center() -> Vector2:
	return _room.center()


func looking_at() -> Vector2:
	return _looking_at


## Los metros de alto con los que cabe la parcela entera.
func farthest() -> float:
	var size := _room.plot_area().size
	return FARTHEST * (size.x + size.y)


## Cuánto más grande se ve todo que al empezar.
func zoom_level() -> float:
	return CAMERA_HEIGHT / _height


## Mueve la cámara para que el suelo siga al dedo. Sin salirse de la parcela.
func drag(from: Vector2, to: Vector2) -> void:
	look_at_ground(_looking_at + ground_at(from) - ground_at(to))


## Tiñe de rojo un mueble que no cabe donde está.
func mark_bad(item: PlacedItem, is_bad: bool) -> void:
	var tint: StandardMaterial3D = null
	if is_bad:
		tint = StandardMaterial3D.new()
		tint.albedo_color = Color(_skin.color("danger"), 0.6)
		tint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		tint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for mesh: MeshInstance3D in _items[item].find_children("*", "MeshInstance3D", true, false):
		mesh.material_overlay = tint


func look_at_ground(point: Vector2) -> void:
	_looking_at = point.clamp(_room.plot_area().position, _room.plot_area().end)
	camera.position = _camera_position(_looking_at)


## El punto del suelo que se ve en ese punto de la pantalla.
func ground_at(screen: Vector2) -> Vector2:
	var origin := camera.project_ray_origin(screen)
	var ray := camera.project_ray_normal(screen)
	var hit := origin + ray * (-origin.y / ray.y)
	return Vector2(hit.x, hit.z)


## Lo que se ha tocado durante la jornada: {"item": PlacedItem}, {"spot": Spot}, {"seat": Spot}, {"guest": Customer} o vacío si es el suelo.
## Si el toque no acierta en nada, vale lo que haya cerca: el dedo es gordo y, de lejos, todo es pequeño.
func pick(screen: Vector2) -> Dictionary:
	var options := _pick_options()
	var exact := _pick(screen, options)
	return exact if not exact.is_empty() else _pick(screen, options, PICK_LOOSE, PICK_FINGER)


## Lo más cercano al dedo, contando el tamaño de cada cosa. Lo que ahora sirve de algo ("useful") gana a lo que no, salvo que se toque justo en el centro.
## loose agranda los sitios y finger es lo mínimo que miden, desde su centro, en la pantalla.
func _pick(screen: Vector2, options: Array[Dictionary], loose := 1.0, finger := 0.0) -> Dictionary:
	var best := {}
	var best_distance := INF
	for option in options:
		var center := camera.unproject_position(option["at"])
		var edge := camera.unproject_position(option["at"] + camera.basis.x * float(option["radius"]))
		var distance := screen.distance_to(center) / maxf(center.distance_to(edge) * loose, finger)
		if distance >= 1.0:
			continue
		if option.get("useful", false):
			distance *= PICK_USEFUL
		if distance < best_distance:
			best_distance = distance
			best = option
	return best


## Dónde se puede tocar un mueble: en el centro y, si es alargado, también hacia las puntas.
func _pick_points(item: PlacedItem) -> Array[Vector2]:
	var body := _building.body(item)
	var spare := (body.size - Vector2.ONE * minf(body.size.x, body.size.y)) / 2.0
	var result: Array[Vector2] = [item.position]
	if spare != Vector2.ZERO:
		result.append_array([item.position - spare, item.position + spare])
	return result


func _pick_options() -> Array[Dictionary]:
	var options: Array[Dictionary] = []
	var hands := _day.player.carrying
	for item in _building.items:
		if _building.is_workplace(item):
			for point in _pick_points(item):
				options.append({"item": item, "at": ModelBuilder.to_3d(point, 0.8), "radius": PICK_STATION, "useful": hands.is_empty()})
	for item in _building.items:
		var waiting := _day.waiting_spot(item)
		if waiting != null:
			options.append({"spot": waiting, "at": ModelBuilder.to_3d(item.position, 0.8), "radius": PICK_TABLE, "useful": hands.has(waiting.customer.product)})
		var seat := _day.free_noble_spot(item)
		if seat != null:
			for point: Vector2 in [item.position, seat.position]:
				options.append({"seat": seat, "at": ModelBuilder.to_3d(point, 0.8), "radius": PICK_STATION})
	if _day.crate != null:
		options.append({"item": _day.crate, "at": ModelBuilder.to_3d(_day.crate.position, 0.5), "radius": PICK_CRATE, "useful": hands.any(func(p: String) -> bool: return _day.goods_left.get(p, 0) > 0)})
	for customer in _day.customers:
		if Guest.needs_player(customer):
			for height: float in [1.0, ORDER_HEIGHT]:
				options.append({"guest": customer, "at": ModelBuilder.to_3d(customer.position, height), "radius": PICK_GUEST})
		if customer.state == Customer.State.WAITING:
			var spot := customer.waiting_at()
			for height: float in [1.0, ORDER_HEIGHT]:
				options.append({"spot": spot, "at": ModelBuilder.to_3d(spot.position, height), "radius": PICK_PERSON, "useful": hands.has(customer.product)})
	return options


## Enseña a dónde va el jugador.
func mark(point: Vector2) -> void:
	var ring := _ring_mesh()
	ring.position = ModelBuilder.to_3d(point, 0.1)
	add_child(ring)
	var tween := ring.create_tween()
	tween.tween_property(ring, "scale", Vector3(0.3, 0.2, 0.3), MARK_TIME)
	tween.tween_callback(ring.queue_free)


func update(delta: float) -> void:
	if _day == null:
		return
	var from := _player.position
	_update_worker(_player, _day.player, delta)
	# Sentarse y levantarse es un paso, no un salto.
	_player.position = from.move_toward(_player.position, SEAT_SPEED * delta)
	for worker in _workers:
		_update_worker(_workers[worker], worker, delta)
	_update_making()
	for customer in _customers.keys():
		if not _day.customers.has(customer):
			_customers[customer].queue_free()
			_customers.erase(customer)
			if _orders.has(customer):
				_orders[customer].queue_free()
				_orders.erase(customer)
	for customer in _day.customers:
		_update_customer(customer, delta)
	for spot in _day.spots + _day.noble_spots:
		_update_plate(spot)
	_update_stains()
	_update_stocks()
	if _day.is_finished:
		_remove_crate()


## Dónde pintar en pantalla el aro de espera de un cliente.
func order_position(customer: Customer) -> Vector2:
	return camera.unproject_position(ModelBuilder.to_3d(customer.position, ORDER_HEIGHT))


## Dónde pintar lo que queda en un puesto.
func station_position(item: PlacedItem) -> Vector2:
	return camera.unproject_position(ModelBuilder.to_3d(item.position, STOCK_HEIGHT))


func ground_to_screen(point: Vector2) -> Vector2:
	return camera.unproject_position(ModelBuilder.to_3d(point))


func head_position(point: Vector2) -> Vector2:
	return camera.unproject_position(ModelBuilder.to_3d(point, ORDER_HEIGHT))


func _update_worker(view: CharacterView, worker: Worker, delta: float) -> void:
	view.position = ModelBuilder.to_3d(worker.position)
	view.turn_to(worker.look, delta)
	# Lo de la despensa ocupa las dos manos: tapa lo demás.
	if worker.supply.is_empty():
		view.hold(worker.carrying, "tray")
	else:
		view.hold([worker.supply] as Array[String], "arms")
	view.play("sit" if worker.is_seated else "walk" if worker.is_walking() else "work" if worker.working else "idle")


func _update_customer(customer: Customer, delta: float) -> void:
	if not _customers.has(customer):
		var created := _new_customer_view(customer)
		add_child(created)
		_customers[customer] = created
	var view := _customers[customer]
	# Quien se va porque no hay lo que quería lo va enseñando.
	var is_calling := Guest.needs_player(customer)
	var waiting := customer.state == Customer.State.WAITING or is_missing_order(customer) or is_calling
	var carried: Array[String] = []
	var grip := "hand"
	var consuming := _skin.consuming(customer.product) if customer.state == Customer.State.CONSUMING else {}
	if not consuming.is_empty():
		# Su jarra o su cubierto.
		if not consuming["hold"].is_empty():
			carried.append(consuming["hold"])
	elif customer.state == Customer.State.CARRYING:
		carried.append(customer.product)
		grip = "tray"
	elif not customer.guest.is_empty() and not customer.is_seated():
		# Lo que lleva en las manos dice quién es.
		carried.append(customer.guest["id"])
		grip = _skin.guest_grip(customer.guest["id"])
	view.hold(carried, grip)
	view.position = ModelBuilder.to_3d(customer.position)
	view.turn_to(customer.look, delta)
	view.play(consuming["animation"] if not consuming.is_empty() else "sit" if customer.is_seated() else "customer_walk" if customer.is_walking() else "idle")
	if waiting and not _orders.has(customer):
		_orders[customer] = _show_above(str(customer.guest["id"]) if is_calling else customer.missing if is_missing_order(customer) else customer.product, customer.position)
	elif waiting and customer.is_walking():
		_orders[customer].position = ModelBuilder.to_3d(customer.position, ORDER_HEIGHT - 0.4)
	elif not waiting and _orders.has(customer):
		_orders[customer].queue_free()
		_orders.erase(customer)


func _new_customer_view(customer: Customer) -> CharacterView:
	if customer.guest.is_empty():
		return CharacterView.new(_skin, _skin.customer_file(customer.variant, customer.is_noble))
	var id: String = customer.guest["id"]
	var view := CharacterView.new(_skin, _skin.guest_file(id), _skin.guest_tint(id))
	view.add_child(_ring_mesh("danger"))
	return view


func is_missing_order(customer: Customer) -> bool:
	return not customer.missing.is_empty() and customer.state == Customer.State.LEAVING


## Un producto, o un mueble en pequeño, flotando dentro de su aro.
func _show_above(product: String, at: Vector2) -> Node3D:
	var node := ModelBuilder.build(_skin, product)
	node.position = ModelBuilder.to_3d(at, ORDER_HEIGHT - 0.4)
	var size: Array = _building.rules.kind(product).get("size", [])
	node.scale = Vector3.ONE * (ORDER_SCALE if size.is_empty() else ORDER_WIDTH / float(size[0]))
	add_child(node)
	return node


## Cambia el modelo de los puestos que se vacían o se llenan, si la skin trae los dos.
func _update_stocks() -> void:
	for item in _day.stocks:
		var is_empty := _day.stocks[item].is_empty()
		if is_empty == _empty_items.has(item) or _skin.model(item.kind + EMPTY).is_empty():
			continue
		if is_empty:
			_empty_items.append(item)
		else:
			_empty_items.erase(item)
		redraw_item(item)


## Enseña lo que queda en la despensa. Con null, llena.
func show_pantry(pantry: Pantry) -> void:
	var units: Dictionary = {} if pantry == null else pantry.units
	if units == _units:
		return
	_units = units.duplicate()
	for item in _building.storages():
		if _items.has(item):
			redraw_item(item)


func _update_making() -> void:
	# Llenar un puesto enseña el puesto; preparar, lo que sale de él.
	var is_refill := _day.player.working and _day.needs_refill(_day.player.task)
	var id := _day.player.task.kind if is_refill else _day.product_in_progress()
	if id == _making_id:
		return
	_making_id = id
	if _making != null:
		_making.queue_free()
		_making = null
	if not id.is_empty():
		_making = _show_above(id, _day.player.position)
		if is_refill:
			_making.scale *= REFILL_SCALE


func _update_plate(spot: Spot) -> void:
	var id := ""
	if spot.customer != null and spot.customer.state == Customer.State.CONSUMING:
		id = spot.customer.product
		# Una jarra no está en la mesa: la tiene en la mano.
		if _skin.consuming(id)["hold"] == id:
			id = ""
	if _plate_ids.get(spot, "") == id:
		return
	_plate_ids[spot] = id
	if _plates.has(spot):
		_plates[spot].queue_free()
		_plates.erase(spot)
	if id.is_empty():
		return
	# Como con lo que se lleva: la skin puede traer uno solo para la mesa, "product_3_table", ya en su sitio.
	var plate := ModelBuilder.build(_skin, id if _skin.model(id + "_table").is_empty() else id + "_table")
	plate.position = ModelBuilder.to_3d(spot.position + spot.look * PLATE_DISTANCE, TABLE_HEIGHT)
	# Cada uno lo tiene de cara.
	plate.rotation.y = ModelBuilder.angle(-spot.look)
	add_child(plate)
	_plates[spot] = plate


func _update_stains() -> void:
	for stain in _stains.keys():
		if not _day.stains.has(stain):
			_stains[stain].queue_free()
			_stains.erase(stain)
	for stain in _day.stains:
		if not _stains.has(stain):
			_stains[stain] = ModelBuilder.build_stain(_skin, stain.variant)
			_stains[stain].position = ModelBuilder.to_3d(stain.position, STAIN_HEIGHT)
			add_child(_stains[stain])


## Vuelve a dibujar el local, tras cambiar de tamaño.
func rebuild() -> void:
	highlight([])
	if _room_root != null:
		_room_root.queue_free()
	_room_root = Node3D.new()
	add_child(_room_root)
	_items.clear()
	var room := Room.new(_building)
	_room = room
	var cell := room.cell_size
	_add_ground(room)
	var staff := _building.staff_cells()
	for at in room.cells:
		_place(_look("floor_staff" if staff.has(at) else "floor"), room.cell_center(at), Vector3(cell, 0.05, cell))
	for wall in room.walls():
		var side: Vector2i = wall["side"]
		var is_low: bool = wall["low"]
		var id: String = "wall_door" if wall["door"] else "wall_low" if is_low else "wall_staff" if staff.has(wall["cell"]) else "wall"
		var box := Vector3(cell, 1.0 if is_low else 4.0, 0.3)
		var node := _place(_wall_look(id, wall), room.wall_center(wall) + Vector2(side) * WALL_OUT, box)
		node.rotation.y = ModelBuilder.angle(-Vector2(side))
	for post in room.posts():
		_place(_look("wall_low_corner" if post["low"] else "wall_corner"), post["point"] + Vector2(post["out"]) * WALL_OUT, Vector3(0.6, 1.0 if post["low"] else 4.0, 0.6))
	for item in _building.items:
		add_item(item)
	_place(_look("board"), _board_position(), Vector3(2, 2, 0.3))
	_room_root.add_child(ModelBuilder.build_parts(_skin.decor().filter(_is_decor_visible)))


## El modelo de una parte del local: el propio de este, "floor_2", si la skin lo trae.
func _look(id: String) -> String:
	var own := "%s_%d" % [id, _building.site_number()]
	return id if _skin.model(own).is_empty() else own


## Las paredes se alternan según su casilla, así que al ampliar no cambian las que ya había. Las de los empleados, si la skin no trae
## unas para ellos, son como las demás.
func _wall_look(id: String, wall: Dictionary) -> String:
	if id == "wall_staff" and _skin.model(_look(id)).is_empty():
		id = "wall"
	var cell: Vector2i = wall["cell"]
	return _skin.variant(_look(id), cell.x if wall["side"].x == 0 else cell.y)


func _board_position() -> Vector2:
	return GameRules.point(_building.site["board"])


func _is_decor_visible(part: Dictionary) -> bool:
	if part["site"] > 0 and part["site"] != _building.site_number():
		return false
	var at := Vector2(part["position"].x, part["position"].z)
	if part["outside"]:
		return not _room.is_inside(at)
	if part["wall"] == Vector2.ZERO:
		return true
	# Lo que cuelga de una pared necesita que esté y que sea alta.
	var cell := Vector2i((at / _room.cell_size).floor())
	return _room.walls().any(func(w: Dictionary) -> bool:
		return w["cell"] == cell and Vector2(w["side"]) == part["wall"] and not w["low"])


## El suelo de fuera: la parcela, con las zonas sin comprar marcadas, y la calle.
func _add_ground(room: Room) -> void:
	var center := room.plot_area().get_center()
	_add_plane(center, Vector2.ONE * GROUND_SIZE, Scenery.GROUND, _skin.color("ground"))
	var scenery := Scenery.new(_skin, room, _building.site_number())
	_room_root.add_child(scenery)
	if not scenery.add_street(_look("street"), room.cell_size):
		_add_plane(Vector2(center.x, room.street(0.0).y), Vector2(GROUND_SIZE, Room.STREET * 1.6), -0.25, _skin.color("street"))
	for area: Dictionary in _building.site["areas"]:
		if not _building.areas.has(area["id"]):
			var area_size := GameRules.point(area["size"]) * room.cell_size
			var at := GameRules.point(area["position"]) * room.cell_size + area_size / 2.0
			_add_plane(at, area_size - Vector2.ONE * AREA_GAP, -0.2, _skin.color("plot"))


func _add_plane(at: Vector2, size: Vector2, height: float, color: Color) -> MeshInstance3D:
	var plane := MeshInstance3D.new()
	plane.mesh = PlaneMesh.new()
	plane.mesh.size = size
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	plane.material_override = material
	plane.position = ModelBuilder.to_3d(at, height)
	_room_root.add_child(plane)
	return plane


func _build_item(item: PlacedItem) -> Node3D:
	var root: Node3D
	if _empty_items.has(item):
		root = ModelBuilder.build(_skin, item.kind + EMPTY, Vector3.ONE, {}, item.level)
	else:
		root = ModelBuilder.build_item(_skin, _building.rules.kind(item.kind), _units, item.level)
	_room_root.add_child(root)
	return root


func _place(id: String, at: Vector2, box: Vector3) -> Node3D:
	var node := ModelBuilder.build(_skin, id, box)
	node.position = ModelBuilder.to_3d(at)
	_room_root.add_child(node)
	return node


## Un aro en el suelo: bajo el jugador y los empleados, para verlos de un vistazo, y donde se toca.
func _ring_mesh(color := "accent") -> MeshInstance3D:
	var mark := MeshInstance3D.new()
	var ring := TorusMesh.new()
	ring.inner_radius = 0.6
	ring.outer_radius = 0.75
	ring.rings = 24
	ring.ring_segments = 4
	mark.mesh = ring
	mark.scale.y = 0.2
	mark.position.y = 0.08
	var material := StandardMaterial3D.new()
	material.albedo_color = _skin.color(color)
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mark.material_override = material
	mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mark


## Se aleja lo justo para que quepa el alto del local, sea cual sea la pantalla.
func _add_camera() -> void:
	camera.keep_aspect = Camera3D.KEEP_HEIGHT
	camera.fov = CAMERA_FOV
	camera.rotation_degrees = CAMERA_ANGLES
	camera.position = _camera_position(_looking_at)
	camera.far = 200.0
	add_child(camera)
	camera.make_current()


func _camera_position(target: Vector2) -> Vector3:
	var distance := _height / 2.0 / tan(deg_to_rad(CAMERA_FOV / 2.0))
	return ModelBuilder.to_3d(target) + camera.basis.z * distance
