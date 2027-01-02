class_name Day
extends RefCounted
## Una jornada: llegan clientes, el jugador los atiende y al final se echan cuentas.
## Dura lo que se tarde en atender a los que vengan.
## No dibuja nada. La pantalla lee estas variables y escucha las señales.

signal product_made(product: String)
## by_player dice si lo ha servido el jugador o un empleado.
signal customer_served(customer: Customer, by_player: bool)
signal customer_lost(customer: Customer)
## Un cliente ha pagado. satisfaction va de 0 a 1.
signal money_earned(price: float, tip: float, satisfaction: float, position: Vector2)
## Ya no entran más clientes, pero quedan los de dentro.
signal closed
signal finished
## Se ha completado el encargo.
signal request_done
## El jugador ha ido a un puesto que no se puede llenar: no queda nada en la despensa.
signal sold_out(station: PlacedItem)
## Un cliente especial cruza la puerta.
signal guest_came(customer: Customer)
## Cómo ha acabado: "good" (bien para el local), "bad", "fair" (ni una cosa ni otra) o "poor" (no hay para pagarle).
signal guest_done(customer: Customer, result: String)

## A qué distancia se alcanza un puesto y a cuál a un cliente.
const STATION_REACH := 0.9
const SPOT_REACH := 1.3
const SIT_REACH := 1.3
## Por encima del mostrador se llega más lejos.
const COUNTER_REACH := 4.7
## Si se toca un sitio ocupado, a qué distancia vale quedarse.
const POINT_REACH := 1.6
## Lo que cuentan los empleados con un jugador que lleva algo y no hace nada, en segundos.
const PLAYER_WAIT := 3.0
## Lo cerca que hay que estar de un cliente especial, y cada cuántos segundos se mira por dónde anda.
const GUEST_REACH := 1.6
const CHASE_SECONDS := 0.4
## En qué parte del día puede venir, de 0 a 1.
const GUEST_FROM := 0.15
const GUEST_TO := 0.6
## Lejos del centro de su zona que pueden esperar los empleados.
const HOME_REACH := 2.5
## A qué distancia de la puerta aparecen los empleados al empezar, y lo que se separan entre ellos.
const STAFF_WALK := 3.0
const STAFF_APART := 1.2
## Metros de más que se andan por no ir a un puesto vacío o en el que ya hay alguien.
const EMPTY_COST := 100.0
const BUSY_COST := 40.0
## A qué distancia de la puerta aparecen los clientes por la calle, y se van.
const STREET_WALK := 10.0
## Lo que puede variar el número de clientes sobre lo esperado.
const CROWD_CHANGE := 0.1

var rules: GameRules
var building: Building
var room: Room
var player: Worker
## Las habilidades del jugador. null si no cuentan: entonces trabaja a ritmo 1 y no mejora lo que prepara.
var manager: Employee
var workers: Array[Worker] = []
## Asientos y huecos del mostrador.
var spots: Array[Spot] = []
var counter_spots: Array[Spot] = []
## Los que no son para cualquiera: para un noble o, si no hay ninguno, para que descanse el jugador.
var noble_spots: Array[Spot] = []
## Los puestos de la cola y quién está en ella, por orden.
var queue_spots: Array[Dictionary] = []
var queue: Array[Customer] = []
var customers: Array[Customer] = []
var stains: Array[Stain] = []
## Lo que queda en cada puesto que se gasta.
var stocks: Dictionary[PlacedItem, Stock] = {}
## De donde sale lo que los llena. Sin ella (null), se llenan en el sitio: solo en las pruebas.
var pantry: Pantry
## El encargo de hoy, de las reglas, o vacío. Lo que se prepara se deja en su caja.
var request: Dictionary = {}
var goods_left: Dictionary[String, int] = {}
## Las unidades que faltan, entre todo.
var request_left: int:
	get: return goods_left.values().reduce(func(a: int, b: int) -> int: return a + b, 0)
var crate: PlacedItem
## El cliente especial de hoy, de las reglas, o vacío. Cambia los clientes de mañana: 0.2 son un 20 % más.
var guest: Dictionary = {}
var crowd_change: float = 0.0
## El dinero que hay además de lo ganado hoy, para saber si llega para pagar algo.
var purse: float = INF
## Los que vendrán hoy y los que ya han venido.
var total_customers: int
var arrived: int = 0
var is_open := true
## True si se ha cerrado la puerta antes de que vinieran todos.
var is_cut := false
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
## Los que no se quedaron: había mucha cola o ningún asiento.
var turned_away: int = 0
## De esos, los que no tenían asiento. Se van enfadados: hacen falta más mesas.
var without_seat: int = 0
## Los que pidieron algo que aún no se hace, por producto. También están en "lost".
var missing: Dictionary[String, int] = {}

var _rng: RandomNumberGenerator
## Segundos que lleva parado el jugador.
var _player_wait: float = 0.0
## A partir de cuántos clientes viene el especial.
var _guest_at: int = 0
var _has_guest_come := false
var _chase_wait: float = 0.0
## No cambia durante la jornada.
var _decoration: float
## Lo que cambia con el nivel del local.
var _level: int
var _level_data: Dictionary
## Segundos entre un cliente y otro, más o menos.
var _arrival_every: float
var _next_arrival: float
## Los segundos que se han dado para la próxima llegada.
var _arrival_seconds: float
## Segundos que tienen que andar los clientes, entre todos, hasta la próxima mancha.
var _next_stain: float


func _init(new_building: Building, rng: RandomNumberGenerator, start_reputation: float, level: int = 1, employees: Array[Employee] = [], publicity: float = 0.0, new_request: Dictionary = {}, new_pantry: Pantry = null, new_guest: Dictionary = {}, change: float = 0.0, new_manager: Employee = null) -> void:
	reputation = start_reputation
	_level = level
	_level_data = new_building.rules.levels[level - 1]
	building = new_building
	rules = building.rules
	_rng = rng
	pantry = new_pantry
	if pantry != null:
		pantry.start_day()
	room = Room.new(building)
	player = Worker.new(rules.player, room.entrance())
	manager = new_manager
	if manager != null:
		player.speed *= manager.pace(rules, Employee.SPEED)
	for item in building.items:
		for seat in building.seats(item):
			(noble_spots if building.is_noble(item) else spots).append(Spot.new(seat, SPOT_REACH))
		queue_spots.append_array(building.queue_spots(item))
		if rules.kind(item.kind).has("batch"):
			stocks[item] = _new_stock(item)
		for place in building.counter_spots(item):
			counter_spots.append(Spot.new(place, COUNTER_REACH))
	var expected := Opinion.expected_customers(rules, reputation, level, publicity, change)
	total_customers = maxi(roundi(expected * _rng.randf_range(1.0 - CROWD_CHANGE, 1.0 + CROWD_CHANGE)), 1)
	guest = new_guest.duplicate()
	if guest.has("cost_per_customer"):
		# De cinco en cinco: queda un número redondo.
		guest["cost"] = maxf(snappedf(float(guest["cost_per_customer"]) * expected, 5.0), 5.0)
	if not guest.is_empty():
		_guest_at = roundi(total_customers * _rng.randf_range(GUEST_FROM, GUEST_TO))
	# Con publicidad vienen más en el mismo tiempo: hay que dar abasto.
	_arrival_every = float(_level_data["arrival"]) / (1.0 + publicity)
	_arrival_seconds = rules.day["first_arrival"]
	_next_arrival = _arrival_seconds
	_next_stain = _stain_seconds()
	_decoration = building.decoration(level)
	request = new_request
	if not request.is_empty():
		goods_left = GameRules.goods_of(request)
		crate = PlacedItem.new("crate", GameRules.point(building.site["crate"]))
	for employee in employees:
		workers.append(_new_worker(employee))


## Empieza con lo que quedó ayer. Si hay despensa, llenar cuesta menos: ya se ha andado para traerlo.
func _new_stock(station: PlacedItem) -> Stock:
	var data: Dictionary = rules.kind(station.kind)["batch"]
	var servings := int(building.level_data(station)["servings"])
	var stock := Stock.new(data, servings, station.servings_left)
	if pantry != null:
		stock.seconds = data.get("supplied_seconds", stock.seconds)
	return stock


## El jugador va a un punto del suelo. False si no se puede.
func send_to_point(point: Vector2) -> bool:
	_stand_up()
	var path := room.path(player.position, point)
	if path.is_empty():
		path = room.path_to_reach(player.position, Rect2(point, Vector2.ZERO), POINT_REACH)
	return _send(path, null)


## El jugador va a un puesto a preparar, o a la caja del encargo. Si hay que llenarlo, pasa antes por la despensa.
func send_to_item(item: PlacedItem) -> bool:
	if player.task == item:
		return true
	_stand_up()
	var is_far := can_fetch(player, item)
	if not _send(path_to_storage(player) if is_far else path_to_item(player, item), item):
		return false
	player.fetching = is_far
	return true


func path_to_item(person: Worker, item: PlacedItem, taken: Array[Vector2] = []) -> PackedVector2Array:
	var reach: float = rules.kind(item.kind).get("reach", STATION_REACH)
	return room.path_to_reach(person.position, building.work_area(item), reach, taken)


## El camino al mueble de la despensa que esté más cerca.
func path_to_storage(person: Worker, taken: Array[Vector2] = []) -> PackedVector2Array:
	var best: PackedVector2Array = []
	for item in building.storages():
		var path := room.path_to_reach(person.position, building.body(item), STATION_REACH, taken)
		if best.is_empty() or (not path.is_empty() and Room.length(person.position, path) < Room.length(person.position, best)):
			best = path
	return best


## Un empleado va a un puesto, pasando antes por la despensa si hace falta. El jugador, cuando vuelve de ella.
func go_to_station(person: Worker, station: PlacedItem) -> void:
	var taken: Array[Vector2] = []
	if person.employee != null:
		taken = taken_by_others(person)
	person.task = station
	person.fetching = can_fetch(person, station)
	person.go(path_to_storage(person, taken) if person.fetching else path_to_item(person, station, taken))


## True si para llenar ese puesto le falta traer algo de la despensa.
func needs_supply(person: Worker, station: PlacedItem) -> bool:
	return pantry != null and needs_refill(station) and not stocks[station].is_supplied \
			and person.supply != rules.supply_of(station.kind)


## True si puede ir a buscarlo: queda y no lo trae ya otro.
func can_fetch(person: Worker, station: PlacedItem) -> bool:
	return needs_supply(person, station) and pantry.can_fill(station.kind) \
			and not (workers + [player]).any(func(w: Worker) -> bool:
				return w != person and w.task == station and (w.fetching or w.supply == rules.supply_of(station.kind)))


## True si puede trabajar en ese puesto, aunque antes tenga que ir a la despensa.
func can_use(person: Worker, station: PlacedItem) -> bool:
	return not needs_supply(person, station) or can_fetch(person, station)


## Alguien ha llegado a donde iba. True si es su puesto y puede empezar; si no, coge lo que falta y sigue andando.
func is_ready(person: Worker) -> bool:
	var station := person.task
	if person.fetching:
		person.fetching = false
		if can_fetch(person, station):
			put_back(person)
			pantry.take(station.kind)
			person.supply = rules.supply_of(station.kind)
		go_to_station(person, station)
		return false
	if not needs_supply(person, station):
		return true
	if can_fetch(person, station):
		go_to_station(person, station)
	return false


## Lo que llevaba para llenar un puesto vuelve a la despensa.
func put_back(person: Worker) -> void:
	if not person.supply.is_empty():
		pantry.give_back(rules.supply(person.supply)["station"])
		person.supply = ""


## El jugador va junto a un cliente. Lo que lleve, si le sirve, será para él.
func send_to_spot(spot: Spot) -> bool:
	_stand_up()
	if not _send(room.path_to_reach(player.position, Rect2(spot.position, Vector2.ZERO), spot.reach), null):
		return false
	player.customer = spot.customer
	return true


## El jugador va a ver a un cliente especial, y le sigue si se mueve.
func send_to_guest(customer: Customer) -> void:
	_stand_up()
	_send(PackedVector2Array([player.position]), null)
	player.guest = customer
	_chase_wait = 0.0


## El asiento de nobles de un mueble, si el jugador puede ir a descansar en él. null si no lo tiene o hay alguien.
func free_noble_spot(item: PlacedItem) -> Spot:
	var places := building.seats(item).map(func(seat: Dictionary) -> Vector2: return seat["position"])
	for spot in noble_spots:
		if spot.is_free() and places.has(spot.position):
			return spot
	return null


## El jugador va a sentarse. Mientras esté ahí, no viene ningún noble.
func send_to_seat(spot: Spot) -> bool:
	if player.seat == spot:
		return true
	_stand_up()
	var path := room.path_to_reach(player.position, Rect2(spot.position, Vector2.ZERO), SIT_REACH)
	if not _send(path, null):
		return false
	player.seat = spot
	player.access = path[-1]
	return true


## Ya está junto al asiento. Si entretanto lo ha pedido un noble, es suyo.
func _sit_down() -> void:
	if not player.seat.is_free():
		player.seat = null
		return
	player.is_seated = true
	player.position = player.seat.position
	player.look = player.seat.look


## Del asiento no sale ningún camino: primero hay que ponerse a su lado.
func _stand_up() -> void:
	if player.is_seated:
		player.position = player.access
	player.is_seated = false
	player.seat = null


## A quién servir al tocar una mesa: a quien quiera lo que lleva el jugador o, si no, al que menos
## paciencia le quede. null si nadie espera en ella.
func waiting_spot(item: PlacedItem) -> Spot:
	var places := building.seats(item).map(func(seat: Dictionary) -> Vector2: return seat["position"])
	var best: Customer = null
	for customer in customers:
		if customer.state != Customer.State.WAITING or customer.counter != null or not places.has(customer.spot.position):
			continue
		var fits_better := best != null and player.carrying.has(customer.product) and not player.carrying.has(best.product)
		var fits_same := best != null and player.carrying.has(customer.product) == player.carrying.has(best.product)
		if best == null or fits_better or (fits_same and customer.time_left < best.time_left):
			best = customer
	return null if best == null else best.spot


func _send(path: PackedVector2Array, task: PlacedItem) -> bool:
	if path.is_empty():
		return false
	player.go(path)
	player.task = task
	player.guest = null
	player.fetching = false
	player.customer = null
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
	for spot in spots + counter_spots + noble_spots:
		spot.customer = null
	queue.clear()
	for worker in workers + [player]:
		worker.customer = null
		worker.guest = null
	customers.clear()


## Los empleados entran de la calle, uno tras otro. Cada uno espera en su sitio de la zona de empleados,
## o en la puerta si no la hay.
func _new_worker(employee: Employee) -> Worker:
	var home := room.entrance()
	for id in building.areas:
		if building.area(id).get("staff", false):
			var homes: Array[Vector2] = []
			for other in workers:
				homes.append(other.home)
			var path := room.path_to_reach(home, Rect2(building.area_rect(id).get_center(), Vector2.ZERO), HOME_REACH, homes)
			home = home if path.is_empty() else path[-1]
			break
	var worker := Worker.new(rules.staff, home)
	worker.employee = employee
	worker.start_job(rules)
	worker.position = room.street(STAFF_WALK + STAFF_APART * workers.size())
	worker.go(PackedVector2Array([room.street(0.0), room.entrance()]))
	worker.entering = true
	return worker


## Dónde están, o van a estar, los demás que trabajan.
func taken_by_others(person: Worker) -> Array[Vector2]:
	var result: Array[Vector2] = []
	for other: Worker in workers + [player]:
		if other != person:
			result.append(other.destination())
	return result


## True si el jugador ya le lleva lo suyo a ese cliente.
func is_players(customer: Customer) -> bool:
	return player.customer == customer and player.carrying.has(customer.product)


## True si el jugador está con ese producto, para quien toque: lo prepara, o lo acaba de coger.
## Si se queda parado con él en la mano, los empleados dejan de contar con él.
func is_player_busy_with(product: String) -> bool:
	if player.task != null and player.task.kind == rules.product(product)["station"]:
		return true
	return player.customer == null and player.carrying.has(product) and _player_wait < PLAYER_WAIT


func _step_clock(delta: float) -> void:
	if not is_open:
		return
	_next_arrival -= delta
	if _next_arrival > 0.0:
		return
	# Sin asientos libres se espera un poco. Si no queda ninguno, vendrá y se irá.
	var free := spots.filter(func(s: Spot) -> bool: return s.is_free())
	if free.is_empty() and _next_arrival > -float(_level_data["seat_wait"]):
		return
	_add_customer(null if free.is_empty() else free[_rng.randi() % free.size()])
	arrived += 1
	_arrival_seconds = _arrival_every * _rng.randf_range(0.7, 1.3)
	_next_arrival = _arrival_seconds
	if arrived >= total_customers:
		is_open = false
		closed.emit()


## Lo que queda de jornada, de 1 a 0, según los clientes que faltan por venir.
func remaining() -> float:
	if not is_open:
		return 0.0
	return (total_customers - arrived - 1 + clampf(_next_arrival / _arrival_seconds, 0.0, 1.0)) / total_customers


## spot es su asiento, o null si no hay para él.
func _add_customer(spot: Spot) -> void:
	var customer := Customer.new()
	customer.product = _random_product()
	var throne := _noble_turn()
	if _is_guest_turn(spot):
		_has_guest_come = true
		customer.guest = guest
		if Guest.needs_seat(guest):
			customer.product = _guest_product()
	elif throne != null and customer.guest.is_empty():
		customer.is_noble = true
		customer.product = _guest_product()
		spot = throne
	# Quien se va a dar la vuelta, o no viene a sentarse, no le quita el asiento a nadie.
	if not customer.guest.is_empty() and not Guest.needs_seat(guest):
		pass
	elif building.station_of(customer.product) == null or is_sold_out(customer.product):
		customer.missing = customer.product
	elif spot == null:
		customer.missing = rules.seat_kind()
	else:
		customer.spot = spot
		spot.customer = customer
	customer.time_left = rules.customer["patience"]
	customer.variant = _rng.randi() % 1000
	customer.position = room.street(_random_side())
	customer.go(PackedVector2Array([room.street(0.0), room.entrance()]))
	customers.append(customer)


## El especial espera a que haya sitio y algo que servirle en la mesa: la cola sería mala suerte, no mal servicio.
func _is_guest_turn(spot: Spot) -> bool:
	if guest.is_empty() or _has_guest_come or arrived < _guest_at:
		return false
	return not Guest.needs_seat(guest) or (spot != null and not _guest_product().is_empty())


## El asiento para un noble, si el que llega lo es. null si no lo es, no hay sitio para él o no hay plato que servirle.
func _noble_turn() -> Spot:
	var free := noble_spots.filter(func(s: Spot) -> bool: return s.is_free() and player.seat != s)
	if free.is_empty() or _guest_product().is_empty() or _rng.randf() >= float(rules.nobles.get("chance", 0.0)):
		return null
	return free[0]


## El plato más caro que se pueda preparar, o "".
func _guest_product() -> String:
	var best := ""
	for product in rules.products:
		if product.get("delivery") != "counter" and can_make(product["id"]) \
				and (best.is_empty() or float(product["price"]) > float(rules.product(best)["price"])):
			best = product["id"]
	return best


## Ya está en la puerta: va a su mesa, a la cola, o se marcha si ya hay demasiada gente.
func _enter(customer: Customer) -> void:
	if not customer.guest.is_empty():
		guest_came.emit(customer)
		if not Guest.needs_seat(customer.guest):
			Guest.enter(self, customer)
			return
	if customer.missing == customer.product:
		missing[customer.product] = missing.get(customer.product, 0) + 1
		_lose(customer)
	elif customer.spot == null:
		turned_away += 1
		without_seat += 1
		_complain(customer)
		leave(customer)
	elif rules.product(customer.product).get("delivery") != "counter":
		customer.state = Customer.State.ENTERING
		customer.go(_path_to_seat(customer, room.entrance()))
	elif queue.size() < queue_spots.size() or (queue.is_empty() and _free_counter_spot() != null):
		customer.state = Customer.State.QUEUING
		queue.append(customer)
		_advance_queue()
		_go_to_queue(customer)
	else:
		turned_away += 1
		leave(customer)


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


## Se pide lo que ya se prepara y lo que, por nivel ("level"), ya se podría preparar. Los productos con más "weight" se piden más.
func _random_product() -> String:
	var menu := rules.products.filter(func(p: Dictionary) -> bool:
		return _level >= int(p.get("level", 1)) or building.station_of(p["id"]) != null)
	var weights := PackedFloat32Array()
	for product: Dictionary in menu:
		weights.append(product.get("weight", 1.0))
	return menu[_rng.rand_weighted(weights)]["id"]


func _step_player(delta: float) -> void:
	if player.guest != null:
		_chase(delta)
		return
	if player.is_seated:
		return
	var arrived := player.walk(player.speed * delta)
	if arrived and player.seat != null:
		_sit_down()
		return
	if crate != null and player.task == crate:
		# Lo que se lleva a la caja no se lo queda un cliente.
		player.working = false
		if arrived:
			fill_crate(player)
			player.task = null
		return
	_serve(player)
	_player_wait = _player_wait + delta if arrived and player.task == null else 0.0
	player.working = false
	if not arrived or player.task == null:
		return
	if is_useless(player.task):
		sold_out.emit(player.task)
		player.task = null
		return
	# Un toque es una sola cosa. Con lo mismo en las manos no se prepara otra, pero sí se llena un puesto vacío.
	if not needs_refill(player.task) and player.carrying.has(product_of(player.task)):
		player.task = null
		return
	if not is_ready(player):
		return
	player.working = true
	_look_at_task()
	_work(delta)


## El jugador sigue a un cliente especial hasta alcanzarlo.
func _chase(delta: float) -> void:
	var customer := player.guest
	player.working = false
	_player_wait = 0.0
	if not customers.has(customer) or not Guest.needs_player(customer):
		player.guest = null
		player.go([])
		return
	if player.position.distance_to(customer.position) <= GUEST_REACH:
		player.guest = null
		player.go([])
		player.look = player.position.direction_to(customer.position)
		Guest.meet(self, customer)
		return
	var arrived_there := player.walk(player.speed * delta)
	_chase_wait -= delta
	if arrived_there or _chase_wait <= 0.0:
		_chase_wait = CHASE_SECONDS
		player.go(room.path_to_reach(player.position, Rect2(customer.position, Vector2.ZERO), SPOT_REACH))


## Un punto cualquiera de la sala. Puede estar ocupado.
func random_hall_point() -> Vector2:
	var staff := building.staff_cells()
	var hall := room.cells.filter(func(c: Vector2i) -> bool: return not staff.has(c))
	var cell: Vector2i = hall[_rng.randi() % hall.size()]
	return room.cell_center(cell) + Vector2(_rng.randf_range(-0.5, 0.5), _rng.randf_range(-0.5, 0.5)) * room.cell_size


func _look_at_task() -> void:
	player.look = building.look_from(player.position, player.task)


## Quien va a por un cliente solo le sirve a él, aunque pase junto a otro que quiera lo mismo.
## Sin nadie elegido, al pararse sirve a quien tenga al lado.
func _serve(person: Worker) -> void:
	var chosen := person.customer
	var has_chosen := chosen != null and chosen.state == Customer.State.WAITING and person.carrying.has(chosen.product)
	if not has_chosen and person.is_walking():
		return
	for customer in customers:
		if customer.state != Customer.State.WAITING or (has_chosen and customer != chosen):
			continue
		var place := customer.waiting_at()
		if person.carrying.has(customer.product) and person.position.distance_to(place.position) <= place.reach:
			person.carrying.erase(customer.product)
			customer.scores["speed"] = Opinion.speed(rules, float(rules.customer["patience"]) - customer.time_left)
			customer.quality = person.quality
			customer.scores["quality"] = minf(person.quality, 1.0)
			if customer.counter != null:
				customer.state = Customer.State.CARRYING
				customer.go(_path_to_seat(customer, customer.position))
				_free_counter(customer)
			else:
				_start_consuming(customer)
			customer_served.emit(customer, person == player)
			if person == player:
				_practice(customer.product)
			# Lo que le sobraba también se entrega, pero no cuenta como tarea.
			if person.employee != null and person.customer != null:
				person.finish_task()
			elif customer == person.customer:
				person.customer = null


## El jugador aprende sirviendo, como los empleados.
func _practice(product: String) -> void:
	if manager != null:
		manager.practice(rules.job_of_station(rules.product(product)["station"]))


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


## De 0, sin manchas, a 1, con "limit" o más.
func dirt() -> float:
	return clampf(stains.size() / stains_limit(), 0.0, 1.0)


## Con cuántas manchas está todo sucio. En un local más grande caben más.
func stains_limit() -> float:
	return float(building.site.get("stains_limit", rules.stains["limit"]))


## Cuanta más gente anda por dentro, antes se ensucia el suelo.
func _step_stains(customer: Customer, delta: float) -> void:
	if not customer.is_walking() or not room.is_free(customer.position):
		return
	_next_stain -= delta
	if _next_stain <= 0.0 and add_stain(customer.position):
		_next_stain = _stain_seconds()


## Mancha el suelo. False si ya hay demasiadas, o una al lado.
func add_stain(at: Vector2) -> bool:
	if stains.size() >= stains_limit():
		return false
	for stain in stains:
		if stain.position.distance_to(at) < float(rules.stains["apart"]):
			return false
	stains.append(Stain.new(at, _rng.randi() % 1000))
	return true


func _stain_seconds() -> float:
	return float(rules.stains["seconds"]) / float(_level_data["stains"]) * _rng.randf_range(0.6, 1.4)


## Lo que está preparando el jugador, o "" si nada.
func product_in_progress() -> String:
	if not player.working or player.task == null:
		return ""
	return product_of(player.task)


## Lo que se prepara en un puesto, o "".
func product_of(station: PlacedItem) -> String:
	for product in rules.products:
		if product["station"] == station.kind:
			return product["id"]
	return ""


func needs_refill(station: PlacedItem) -> bool:
	return stocks.has(station) and stocks[station].is_empty()


## True si un puesto está vacío y no queda con qué llenarlo, ni en las manos de nadie.
func is_useless(station: PlacedItem) -> bool:
	return pantry != null and needs_refill(station) and not stocks[station].is_supplied and not pantry.can_fill(station.kind) \
			and not (workers + [player]).any(func(w: Worker) -> bool: return w.supply == rules.supply_of(station.kind))


## True si de algo ya no queda nada: ni en sus puestos, ni en la despensa, ni en las manos de nadie.
func is_sold_out(product: String) -> bool:
	return pantry != null and not can_make(product) \
			and not (workers + [player]).any(func(w: Worker) -> bool: return w.carrying.has(product))


## True si hay algún puesto donde preparar otro.
func can_make(product: String) -> bool:
	return building.stations_of(product).any(func(s: PlacedItem) -> bool: return not is_useless(s))


## El mejor puesto para que alguien prepare algo: el más cercano que no esté vacío ni ocupado.
## null si no hay, ya no queda o hay que esperar a que otro traiga con qué llenarlo.
func station_for(person: Worker, product: String) -> PlacedItem:
	var best: PlacedItem = null
	var best_cost := INF
	for station in building.stations_of(product):
		if not can_use(person, station):
			continue
		var cost := person.position.distance_to(station.position)
		if needs_refill(station):
			cost += EMPTY_COST
		if (workers + [player]).any(func(w: Worker) -> bool: return w != person and w.task == station):
			cost += BUSY_COST
		if cost < best_cost:
			best_cost = cost
			best = station
	return best


## Alguien trabaja en el puesto de un producto: lo llena si está vacío y, si no, prepara uno.
## True cuando ya lo tiene en las manos.
func prepare(person: Worker, product: String, delta: float) -> bool:
	var station := person.task if person.task != null else building.station_of(product)
	var work := delta * person.pace * float(building.level_data(station)["speed"])
	var stock: Stock = stocks.get(station)
	if stock != null and stock.is_empty():
		if needs_supply(person, station):
			return false
		if pantry != null and not stock.is_supplied:
			person.supply = ""
			stock.is_supplied = true
		stock.fill(work / stock.seconds)
		person.progress = stock.progress
		return false
	# Con un barril en los brazos no se sirve: se deja en su sitio.
	put_back(person)
	person.progress += work / float(rules.product(product)["seconds"])
	if person.progress < 1.0:
		return false
	person.progress = 0.0
	# Coger algo con las manos llenas es dejar lo que se llevaba.
	while person.carrying.size() >= maxi(person.capacity, 1):
		person.carrying.pop_front()
	person.carrying.append(product)
	# La ponen el puesto y los adornos, y la habilidad de quien lo prepara la sube.
	person.quality = building.quality(station, _level) + person.quality_bonus
	if stock != null:
		stock.left -= 1
	return true


## Un toque prepara una sola cosa. Si había que llenar el puesto y ya se llevaba algo, solo lo llena.
func _work(delta: float) -> void:
	var product := product_in_progress()
	var was_empty := needs_refill(player.task)
	if manager != null:
		var job := rules.job_of_station(player.task.kind)
		player.pace = manager.pace(rules, job)
		player.quality_bonus = manager.quality_bonus(rules, job)
	var is_made := prepare(player, product, delta)
	if is_made or (was_empty and not needs_refill(player.task) and not player.carrying.is_empty()):
		player.working = false
		player.task = null
	if is_made:
		product_made.emit(product)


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
				leave(customer)
		Customer.State.VISITING:
			Guest.step(self, customer, delta)
		Customer.State.LEAVING:
			# Quien se va sin pagar lo hace despacio, disimulando.
			if customer.walk(step * (float(customer.guest["pace"]) if customer.owes > 0.0 else 1.0)):
				customers.erase(customer)
				if customer.owes > 0.0:
					Guest.give_up(self, customer)


## Se le acaba la paciencia, o lo que quería, y se va sin nada.
func _wait(customer: Customer, delta: float) -> void:
	customer.time_left -= delta
	if is_sold_out(customer.product):
		customer.missing = customer.product
		missing[customer.product] = missing.get(customer.product, 0) + 1
		_lose(customer)
	elif customer.time_left <= 0.0:
		_lose(customer)


## Se va enfadado, y lo cuenta por ahí.
func _lose(customer: Customer) -> void:
	lost += 1
	_complain(customer)
	Guest.opine(self, customer, 0.0)
	customer_lost.emit(customer)
	leave(customer)


func _complain(customer: Customer) -> void:
	customer.upset = true
	reputation = Opinion.new_reputation(rules, reputation, 0.0)


## Paga, deja propina si está contento y cuenta por ahí cómo le ha ido.
func _pay(customer: Customer) -> void:
	served += 1
	for id in customer.scores:
		score_totals[id] = score_totals.get(id, 0.0) + customer.scores[id]
	var satisfaction := Opinion.satisfaction(rules, customer.scores)
	satisfaction_total += satisfaction
	reputation = Opinion.new_reputation(rules, reputation, satisfaction)
	var price := Opinion.price(rules, building.base_price(customer.product), customer.quality)
	if customer.is_noble:
		price *= float(rules.nobles["pays"])
	if customer.guest.get("task") == "unpaid":
		customer.owes = price * float(customer.guest["fine"])
		return
	Guest.opine(self, customer, satisfaction)
	var tip := Opinion.tip(rules, price, satisfaction)
	tips += tip
	earned += price + tip
	money_earned.emit(price, tip, satisfaction, customer.position)


## Cobra algo a un cliente, sin propina.
func charge(customer: Customer, amount: float) -> void:
	earned += amount
	money_earned.emit(amount, 0.0, 1.0, customer.position)


## La nota del día, de 0 a 1. Los que se van sin nada, o por no haber mesa, cuentan como un 0.
func grade() -> float:
	return satisfaction_total / maxi(served + lost + without_seat, 1)


## La nota media de los clientes atendidos en algo, de 0 a 1.
func average_score(id: String) -> float:
	return score_totals.get(id, 0.0) / maxi(served, 1)


## Se va del local, desde donde esté.
func leave(customer: Customer) -> void:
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
	if customer.spot != null:
		customer.spot.customer = null
		customer.spot = null


## Deja en la caja lo que lleve, si es del encargo. Con la última unidad se cobra.
func fill_crate(person: Worker) -> void:
	var wanted := person.carrying.filter(func(p: String) -> bool: return goods_left.get(p, 0) > 0)
	if wanted.is_empty():
		return
	person.carrying.erase(wanted[0])
	person.look = person.position.direction_to(crate.position)
	goods_left[wanted[0]] -= 1
	if person == player:
		_practice(wanted[0])
	if request_left > 0:
		return
	earned += float(request["reward"])
	reputation = clampf(reputation + float(request["reputation"]), 0.0, 1.0)
	if float(request["reward"]) > 0.0:
		money_earned.emit(float(request["reward"]), 0.0, 1.0, crate.position)
	request_done.emit()


## Cierra la puerta antes de tiempo: no entra nadie más, pero se atiende a los de dentro. Ese día no se sube de nivel: ver GameState.
func close_early() -> void:
	if not is_open:
		return
	is_open = false
	is_cut = true
	total_customers = arrived
	closed.emit()


## Al cerrar vienen a por el encargo. Si falta algo, se pierde fama.
func _finish() -> void:
	if request_left > 0:
		reputation = maxf(reputation - rules.requests_fail, 0.0)
	_keep_stocks()
	is_finished = true
	finished.emit()


## Lo que queda en cada puesto se guarda para mañana. Lo que se estaba llenando, o trayendo, vuelve a la despensa.
func _keep_stocks() -> void:
	for person in workers + [player]:
		put_back(person)
	for station in stocks:
		station.servings_left = stocks[station].left
		if stocks[station].is_supplied:
			pantry.give_back(station.kind)
