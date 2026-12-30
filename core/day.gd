class_name Day
extends RefCounted
## Una jornada: llegan clientes, el jugador los atiende y al final se echan cuentas.
## No dibuja nada. La pantalla lee estas variables y escucha las señales.

signal product_made(product: String)
signal customer_served(customer: Customer)
signal customer_lost(customer: Customer)
## Un cliente ha pagado. satisfaction va de 0 a 1.
signal money_earned(price: float, tip: float, satisfaction: float, position: Vector2)
## Ya no entran más clientes, pero quedan los de dentro.
signal closed
signal finished

## A qué distancia se alcanza un puesto y a cuál a un cliente.
const STATION_REACH := 0.9
const SPOT_REACH := 1.3
const SIT_REACH := 1.3
## Por encima del mostrador se llega más lejos.
const COUNTER_REACH := 4.7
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
var workers: Array[Worker] = []
## Asientos y huecos del mostrador.
var spots: Array[Spot] = []
var counter_spots: Array[Spot] = []
## Los puestos de la cola y quién está en ella, por orden.
var queue_spots: Array[Dictionary] = []
var queue: Array[Customer] = []
var customers: Array[Customer] = []
var stains: Array[Stain] = []
var time_left: float
var is_open := true
var is_finished := false
## Lo ganado, propinas incluidas.
var earned: float = 0.0
var tips: float = 0.0
var reputation: float
## La suma de cada nota de los clientes atendidos.
var score_totals: Dictionary[String, float] = {}
var satisfaction_total: float = 0.0
var served: int = 0
var lost: int = 0
## Los que no llegaron a entrar, al ver la cola.
var turned_away: int = 0

var _rng: RandomNumberGenerator
## No cambia durante la jornada.
var _decoration: float
## Lo que cambia con el nivel del local.
var _level_data: Dictionary
var _next_arrival: float
## Segundos que tienen que andar los clientes, entre todos, hasta la próxima mancha.
var _next_stain: float


func _init(new_building: Building, rng: RandomNumberGenerator, start_reputation: float, level: int = 1, employees: Array[Employee] = []) -> void:
	reputation = start_reputation
	_level_data = new_building.rules.levels[level - 1]
	building = new_building
	rules = building.rules
	_rng = rng
	room = Room.new(building)
	player = Worker.new(rules.player, room.entrance())
	for item in building.items:
		for seat in building.seats(item):
			spots.append(Spot.new(seat, SPOT_REACH))
		queue_spots.append_array(building.queue_spots(item))
		for place in building.counter_spots(item):
			counter_spots.append(Spot.new(place, COUNTER_REACH))
	time_left = rules.day["seconds"]
	_next_arrival = rules.day["first_arrival"]
	_next_stain = _stain_seconds()
	_decoration = building.decoration()
	for employee in employees:
		workers.append(_new_worker(employee))


## El jugador va a un punto del suelo. False si no se puede.
func send_to_point(point: Vector2) -> bool:
	var path := room.path(player.position, point)
	if path.is_empty():
		path = room.path_to_reach(player.position, Rect2(point, Vector2.ZERO), POINT_REACH)
	return _send(path, null)


## El jugador va a un puesto a preparar o a la papelera a tirar.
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
	for worker in workers:
		Job.step(self, worker, delta)
		_serve(worker)
	_advance_queue()
	for customer: Customer in customers.duplicate():
		_step_customer(customer, delta)
		_step_stains(customer, delta)
	if not is_open and customers.is_empty():
		_finish()


## Cliente y sitio se apuntan el uno al otro: hay que soltarlos al dejar una jornada a medias.
func clear() -> void:
	for spot in spots + counter_spots:
		spot.customer = null
	queue.clear()
	for worker in workers:
		worker.customer = null
	customers.clear()


## Los empleados esperan en la zona de empleados, o en la puerta si no la hay.
func _new_worker(employee: Employee) -> Worker:
	var start := room.entrance()
	for id in building.areas:
		if building.area(id).get("staff", false):
			var path := room.path_to_reach(start, Rect2(building.area_rect(id).get_center(), Vector2.ZERO), POINT_REACH)
			start = start if path.is_empty() else path[-1]
			break
	var worker := Worker.new(rules.staff, start)
	worker.employee = employee
	worker.start_job(rules)
	return worker


## Cambia de trabajo a un empleado, también en mitad de la jornada.
func set_job(worker: Worker, job: String) -> void:
	if worker.employee.job == job:
		return
	worker.employee.job = job
	worker.start_job(rules)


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
		_next_arrival = Opinion.arrival_seconds(rules, reputation) / float(_level_data["customers"]) * _rng.randf_range(0.7, 1.3)


## False si no queda sitio: entrará en cuanto lo haya.
func _add_customer() -> bool:
	var free := spots.filter(func(s: Spot) -> bool: return s.is_free())
	if free.is_empty():
		return false
	var customer := Customer.new()
	customer.spot = free[_rng.randi() % free.size()]
	customer.spot.customer = customer
	customer.product = _random_product()
	customer.time_left = rules.customer["patience"]
	customer.variant = _rng.randi() % 1000
	customer.position = room.street(_random_side())
	customer.go(PackedVector2Array([room.street(0.0), room.entrance()]))
	customers.append(customer)
	return true


## Ya está en la puerta: va a su mesa, a la cola, o se marcha si ya hay demasiada gente.
func _enter(customer: Customer) -> void:
	if rules.product(customer.product).get("delivery") != "counter":
		customer.state = Customer.State.ENTERING
		customer.go(_path_to_seat(customer, room.entrance()))
	elif queue.size() < queue_spots.size() or (queue.is_empty() and _free_counter_spot() != null):
		customer.state = Customer.State.QUEUING
		queue.append(customer)
		_advance_queue()
		_go_to_queue(customer)
	else:
		turned_away += 1
		_leave(customer)


## El primero de la cola pasa al mostrador en cuanto hay hueco, y los demás avanzan.
func _advance_queue() -> void:
	var moved := false
	while not queue.is_empty() and _free_counter_spot() != null:
		var customer: Customer = queue.pop_front()
		customer.counter = _free_counter_spot()
		customer.counter.customer = customer
		customer.state = Customer.State.ENTERING
		customer.go(room.path(customer.position, customer.counter.position))
		moved = true
	if moved:
		for customer in queue:
			_go_to_queue(customer)


func _go_to_queue(customer: Customer) -> void:
	var place := queue.find(customer)
	if place >= 0:
		customer.go(room.path(customer.position, queue_spots[place]["position"]))


## El hueco libre del mostrador más cercano al puesto, o null.
func _free_counter_spot() -> Spot:
	for spot in counter_spots:
		if spot.is_free():
			return spot
	return null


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
	_serve(player)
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
func _serve(person: Worker) -> void:
	for customer in customers:
		if customer.state != Customer.State.WAITING:
			continue
		var place := customer.waiting_at()
		if person.carrying.has(customer.product) and person.position.distance_to(place.position) <= place.reach:
			person.carrying.erase(customer.product)
			customer.scores["speed"] = Opinion.speed(rules, float(rules.customer["patience"]) - customer.time_left)
			customer.scores["quality"] = building.level_data(station_of(customer.product))["quality"]
			if customer.counter != null:
				customer.state = Customer.State.CARRYING
				customer.go(_path_to_seat(customer, customer.position))
				_free_counter(customer)
			else:
				_start_consuming(customer)
			customer_served.emit(customer)
			if person.employee != null:
				person.finish_task()


func _start_consuming(customer: Customer) -> void:
	customer.state = Customer.State.CONSUMING
	customer.scores["ambience"] = Opinion.ambience(rules, _decoration, dirt())
	customer.position = customer.spot.position
	customer.look = customer.spot.look
	customer.time_left = rules.customer["consume_seconds"]


func _free_counter(customer: Customer) -> void:
	if customer.counter != null:
		customer.counter.customer = null
		customer.counter = null


## El puesto donde se prepara algo.
func station_of(product: String) -> PlacedItem:
	for item in building.items:
		if item.kind == rules.product(product)["station"]:
			return item
	return null


## De 0, sin manchas, a 1, con "limit" o más.
func dirt() -> float:
	return clampf(stains.size() / float(rules.stains["limit"]), 0.0, 1.0)


## Cuanta más gente anda por dentro, antes se ensucia el suelo.
func _step_stains(customer: Customer, delta: float) -> void:
	if not customer.is_walking() or not room.is_free(customer.position):
		return
	_next_stain -= delta
	if _next_stain > 0.0 or stains.size() >= int(rules.stains["limit"]):
		return
	for stain in stains:
		if stain.position.distance_to(customer.position) < float(rules.stains["apart"]):
			return
	stains.append(Stain.new(customer.position, _rng.randi() % 1000))
	_next_stain = _stain_seconds()


func _stain_seconds() -> float:
	return float(rules.stains["seconds"]) / float(_level_data["stains"]) * _rng.randf_range(0.6, 1.4)


## Lo que está preparando el jugador, o "" si nada.
func product_in_progress() -> String:
	if not player.working or player.task == null:
		return ""
	for product in rules.products:
		if product["station"] == player.task.kind:
			return product["id"]
	return ""


## Lo que se tarda en preparar algo, según el nivel de su puesto.
func making_seconds(product: String) -> float:
	return float(rules.product(product)["seconds"]) / float(building.level_data(station_of(product))["speed"])


func _work(delta: float) -> void:
	var product := product_in_progress()
	if product.is_empty():
		return
	player.progress += delta / making_seconds(product)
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
		Customer.State.ARRIVING:
			if customer.walk(step):
				_enter(customer)
		Customer.State.QUEUING:
			if customer.walk(step):
				customer.look = queue_spots[queue.find(customer)]["look"]
			_wait(customer, delta)
		Customer.State.ENTERING:
			if customer.walk(step):
				customer.state = Customer.State.WAITING
				customer.position = customer.waiting_at().position
				customer.look = customer.waiting_at().look
		Customer.State.CARRYING:
			if customer.walk(step):
				_start_consuming(customer)
		Customer.State.WAITING:
			_wait(customer, delta)
		Customer.State.CONSUMING:
			customer.time_left -= delta
			if customer.time_left <= 0.0:
				_pay(customer)
				_leave(customer)
		Customer.State.LEAVING:
			if customer.walk(step):
				customers.erase(customer)


## Se le acaba la paciencia y se va sin nada.
func _wait(customer: Customer, delta: float) -> void:
	customer.time_left -= delta
	if customer.time_left > 0.0:
		return
	customer.upset = true
	lost += 1
	reputation = Opinion.new_reputation(rules, reputation, 0.0)
	customer_lost.emit(customer)
	_leave(customer)


## Paga, deja propina si está contento y cuenta por ahí cómo le ha ido.
func _pay(customer: Customer) -> void:
	served += 1
	for id in customer.scores:
		score_totals[id] = score_totals.get(id, 0.0) + customer.scores[id]
	var satisfaction := Opinion.satisfaction(rules, customer.scores)
	satisfaction_total += satisfaction
	reputation = Opinion.new_reputation(rules, reputation, satisfaction)
	var price: float = rules.product(customer.product)["price"]
	var tip := Opinion.tip(rules, price, satisfaction)
	tips += tip
	earned += price + tip
	money_earned.emit(price, tip, satisfaction, customer.position)


## La nota del día, de 0 a 1. Los que se van sin nada cuentan como un 0.
func grade() -> float:
	return satisfaction_total / maxi(served + lost, 1)


## La nota media de los clientes atendidos en algo, de 0 a 1.
func average_score(id: String) -> float:
	return score_totals.get(id, 0.0) / maxi(served, 1)


func _leave(customer: Customer) -> void:
	# Quien no se ha sentado sale desde donde está.
	if not customer.is_seated():
		customer.access = customer.position
	customer.state = Customer.State.LEAVING
	_free_counter(customer)
	if queue.has(customer):
		queue.erase(customer)
		for other in queue:
			_go_to_queue(other)
	var path := PackedVector2Array([customer.access])
	path.append_array(room.path(customer.access, room.entrance()))
	path.append_array([room.street(0.0), room.street(_random_side())])
	customer.go(path)
	customer.spot.customer = null
	customer.spot = null


func _finish() -> void:
	is_finished = true
	finished.emit()
