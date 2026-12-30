class_name Day
extends RefCounted
## Una jornada: llegan clientes, el jugador los atiende y al final se echan cuentas.
## No dibuja nada. La pantalla lee estas variables y escucha las señales.

signal product_made(product: String)
signal customer_served(customer: Customer)
signal customer_lost(customer: Customer)
signal money_earned(amount: float, position: Vector2)
## Ya no entran más clientes, pero quedan los de dentro.
signal closed
signal finished

## A qué distancia se alcanza un puesto y a cuál a un cliente.
const STATION_REACH := 0.9
const SPOT_REACH := 1.3
const SIT_REACH := 1.3
## Por encima del mostrador se llega más lejos.
const COUNTER_REACH := 3.3
## Si se toca un sitio ocupado, a qué distancia vale quedarse.
const POINT_REACH := 1.6
## Segundos junto a la papelera para tirar un producto.
const BIN_SECONDS := 0.5
## A qué distancia de la puerta aparecen los clientes por la calle, y se van.
const STREET_WALK := 10.0

var rules: GameRules
var building: Building
var room: Room
var player: Worker
## Asientos y huecos del mostrador.
var spots: Array[Spot] = []
var counter_spots: Array[Spot] = []
var customers: Array[Customer] = []
var time_left: float
var is_open := true
var is_finished := false
var earned: float = 0.0
var served: int = 0
var lost: int = 0

var _rng: RandomNumberGenerator
var _next_arrival: float


func _init(new_building: Building, rng: RandomNumberGenerator) -> void:
	building = new_building
	rules = building.rules
	_rng = rng
	room = Room.new(building)
	player = Worker.new(rules.player, room.entrance())
	for item in building.items:
		for seat in building.seats(item):
			spots.append(Spot.new(seat, SPOT_REACH))
		for place in building.counter_spots(item):
			counter_spots.append(Spot.new(place, COUNTER_REACH))
	time_left = rules.day["seconds"]
	_next_arrival = rules.day["first_arrival"]


## El jugador va a un punto del suelo. False si no se puede.
func send_to_point(point: Vector2) -> bool:
	var path := room.path(player.position, point)
	if path.is_empty():
		path = room.path_to_reach(player.position, Rect2(point, Vector2.ZERO), POINT_REACH)
	return _send(path, null)


## El jugador va a un puesto a preparar, o a la papelera a tirar.
func send_to_item(item: PlacedItem) -> bool:
	if player.task == item:
		return true
	return _send(room.path_to_reach(player.position, building.work_area(item), STATION_REACH), item)


## El jugador va junto a un cliente.
func send_to_spot(spot: Spot) -> bool:
	return _send(room.path_to_reach(player.position, Rect2(spot.position, Vector2.ZERO), spot.reach), null)


func _send(path: PackedVector2Array, task: PlacedItem) -> bool:
	if path.is_empty():
		return false
	player.go(path)
	player.task = task
	player.working = false
	player.progress = 0.0
	return true


func step(delta: float) -> void:
	if is_finished:
		return
	_step_clock(delta)
	_step_player(delta)
	for customer: Customer in customers.duplicate():
		_step_customer(customer, delta)
	if not is_open and customers.is_empty():
		_finish()


## Cliente y sitio se apuntan el uno al otro: hay que soltarlos al dejar una jornada a medias.
func clear() -> void:
	for spot in spots + counter_spots:
		spot.customer = null
	customers.clear()


func _step_clock(delta: float) -> void:
	if not is_open:
		return
	time_left = maxf(time_left - delta, 0.0)
	if time_left == 0.0:
		is_open = false
		closed.emit()
		return
	_next_arrival -= delta
	if _next_arrival <= 0.0 and _add_customer():
		_next_arrival = float(rules.day["arrival_seconds"]) * _rng.randf_range(0.7, 1.3)


## False si no queda sitio: entrará en cuanto lo haya.
func _add_customer() -> bool:
	var free := spots.filter(func(s: Spot) -> bool: return s.is_free())
	if free.is_empty():
		return false
	var product := _random_product()
	var counter: Spot = null
	if rules.product(product).get("delivery") == "counter":
		var places := counter_spots.filter(func(s: Spot) -> bool: return s.is_free())
		if places.is_empty():
			return false
		counter = places[_rng.randi() % places.size()]
	var customer := Customer.new()
	if counter != null:
		customer.counter = counter
		counter.customer = customer
	customer.spot = free[_rng.randi() % free.size()]
	customer.spot.customer = customer
	customer.product = product
	customer.variant = _rng.randi() % 1000
	customer.position = room.street(_random_side())
	var path := PackedVector2Array([room.street(0.0), room.entrance()])
	if counter != null:
		path.append_array(room.path(room.entrance(), counter.position))
	else:
		path.append_array(_path_to_seat(customer, room.entrance()))
	customer.go(path)
	customers.append(customer)
	return true


func _path_to_seat(customer: Customer, from: Vector2) -> PackedVector2Array:
	var path := room.path_to_reach(from, Rect2(customer.spot.position, Vector2.ZERO), SIT_REACH)
	customer.access = path[-1]
	path.append(customer.spot.position)
	return path


func _random_side() -> float:
	return STREET_WALK if _rng.randf() < 0.5 else -STREET_WALK


## Los productos con más "weight" se piden más.
func _random_product() -> String:
	var weights := PackedFloat32Array()
	for product in rules.products:
		weights.append(product.get("weight", 1.0))
	return rules.products[_rng.rand_weighted(weights)]["id"]


func _step_player(delta: float) -> void:
	var arrived := player.walk(player.speed * delta)
	_serve()
	var at_task := arrived and player.task != null
	var at_bin := at_task and player.task.kind == Building.BIN
	player.working = at_task and not at_bin and not player.is_full()
	if player.working:
		_look_at_task()
		_work(delta)
	elif at_bin:
		_look_at_task()
		_throw_away(delta)


func _look_at_task() -> void:
	player.look = player.position.direction_to(player.task.position)


## Sirve a quien pille al lado, también de camino.
func _serve() -> void:
	for customer in customers:
		if customer.state != Customer.State.WAITING:
			continue
		var place := customer.waiting_at()
		if player.carrying.has(customer.product) and player.position.distance_to(place.position) <= place.reach:
			player.carrying.erase(customer.product)
			if customer.counter != null:
				customer.state = Customer.State.CARRYING
				customer.go(_path_to_seat(customer, customer.position))
				_free_counter(customer)
			else:
				_start_consuming(customer)
			customer_served.emit(customer)


func _start_consuming(customer: Customer) -> void:
	customer.state = Customer.State.CONSUMING
	customer.position = customer.spot.position
	customer.look = customer.spot.look
	customer.time_left = rules.customer["consume_seconds"]


func _free_counter(customer: Customer) -> void:
	if customer.counter != null:
		customer.counter.customer = null
		customer.counter = null


## Lo que está preparando el jugador, o "" si nada.
func product_in_progress() -> String:
	if not player.working:
		return ""
	for product in rules.products:
		if product["station"] == player.task.kind:
			return product["id"]
	return ""


func _work(delta: float) -> void:
	var product := product_in_progress()
	if product.is_empty():
		return
	player.progress += delta / float(rules.product(product)["seconds"])
	if player.progress >= 1.0:
		player.progress = 0.0
		player.carrying.append(product)
		player.working = not player.is_full()
		product_made.emit(product)


func _throw_away(delta: float) -> void:
	player.progress += delta / BIN_SECONDS
	if player.progress >= 1.0:
		player.progress = 0.0
		player.carrying.pop_back()
	if player.carrying.is_empty():
		player.task = null


func _step_customer(customer: Customer, delta: float) -> void:
	var step: float = float(rules.customer["speed"]) * delta
	match customer.state:
		Customer.State.ENTERING:
			if customer.walk(step):
				customer.state = Customer.State.WAITING
				customer.position = customer.waiting_at().position
				customer.look = customer.waiting_at().look
				customer.time_left = rules.customer["patience"]
		Customer.State.CARRYING:
			if customer.walk(step):
				_start_consuming(customer)
		Customer.State.WAITING:
			customer.time_left -= delta
			if customer.time_left <= 0.0:
				customer.upset = true
				lost += 1
				customer_lost.emit(customer)
				_leave(customer)
		Customer.State.CONSUMING:
			customer.time_left -= delta
			if customer.time_left <= 0.0:
				served += 1
				var price: float = rules.product(customer.product)["price"]
				earned += price
				money_earned.emit(price, customer.position)
				_leave(customer)
		Customer.State.LEAVING:
			if customer.walk(step):
				customers.erase(customer)


func _leave(customer: Customer) -> void:
	customer.state = Customer.State.LEAVING
	if customer.counter != null:
		customer.access = customer.counter.position
		_free_counter(customer)
	var path := PackedVector2Array([customer.access])
	path.append_array(room.path(customer.access, room.entrance()))
	path.append_array([room.street(0.0), room.street(_random_side())])
	customer.go(path)
	customer.spot.customer = null
	customer.spot = null


func _finish() -> void:
	is_finished = true
	finished.emit()
