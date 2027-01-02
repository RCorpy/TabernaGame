class_name Job
extends RefCounted
## Lo que hace solo cada empleado. Primero, su trabajo. Si está parado, ayuda en otro que haga falta.
## Lo que se hace en cada trabajo lo dice su "task", en las reglas.

const STAIN_REACH := 0.9
## Lo que cuenta de más, al llenar la caja del encargo, que algo sea de su trabajo.
const OWN_JOB := 1000


static func step(day: Day, worker: Worker, delta: float) -> void:
	if worker.entering:
		worker.entering = not worker.walk(worker.speed * delta)
		return
	if worker.is_idle():
		_choose(day, worker)
	var arrived := worker.walk(worker.speed * delta)
	worker.working = false
	if worker.stain != null:
		_clean(day, worker, arrived, delta)
	elif worker.customer != null or worker.task != null:
		_serve(day, worker, arrived, delta)


## Busca algo que hacer: alguien o algo que atender en su trabajo, dejar lleno su puesto,
## ayudar en lo que mejor se le dé de lo demás, si no lo tiene prohibido, llenar la caja del encargo o, sin nada, volver a su sitio.
static func _choose(day: Day, worker: Worker) -> void:
	if _finish_bringing(day, worker):
		return
	var own := worker.employee.job
	if _find_task(day, worker, own) or _refill(day, worker, own):
		return
	var others: Array = worker.employee.jobs()
	others.erase(own)
	others.sort_custom(func(a: String, b: String) -> bool: return worker.employee.skills[a] > worker.employee.skills[b])
	for job: String in others:
		if not worker.employee.forbidden.has(job) and _find_task(day, worker, job):
			return
	if not _choose_crate(day, worker):
		_go_home(day, worker)


## Si se quedó con algo de la despensa en las manos, lo lleva a su puesto. Si ya no hace falta, vuelve a su sitio.
static func _finish_bringing(day: Day, worker: Worker) -> bool:
	if worker.supply.is_empty():
		return false
	for station in day.stocks:
		if day.rules.supply_of(station.kind) == worker.supply and day.needs_refill(station) and not day.stocks[station].is_supplied:
			_go_to_station(day, worker, station)
			return true
	day.put_back(worker)
	return false


static func _find_task(day: Day, worker: Worker, job: String) -> bool:
	if not day.building.can_do(job):
		return false
	var data := day.rules.job(job)
	match data["task"]:
		"clean":
			return _choose_stain(day, worker, job)
		"serve":
			return _choose_customer(day, worker, job)
	return false


## La mancha más cercana. Dos empleados no van a la misma.
static func _choose_stain(day: Day, worker: Worker, job: String) -> bool:
	var best: Stain = null
	for stain in day.stains:
		if day.workers.any(func(w: Worker) -> bool: return w.stain == stain):
			continue
		if best == null or worker.position.distance_to(stain.position) < worker.position.distance_to(best.position):
			best = stain
	if best == null:
		return false
	var path := day.room.path_to_reach(worker.position, Rect2(best.position, Vector2.ZERO), STAIN_REACH)
	if path.is_empty():
		return false
	worker.use_job(day.rules, job)
	worker.stain = best
	worker.go(path)
	return true


static func _clean(day: Day, worker: Worker, arrived: bool, delta: float) -> void:
	if not arrived:
		return
	worker.working = true
	worker.look = worker.position.direction_to(worker.stain.position)
	worker.progress += delta * worker.pace / float(day.rules.job(worker.job)["seconds"])
	if worker.progress >= 1.0:
		day.stains.erase(worker.stain)
		worker.finish_task()


## El cliente al que menos paciencia le quede, de los que piden algo de ese trabajo,
## si no va ya otro empleado ni el jugador.
static func _choose_customer(day: Day, worker: Worker, job: String) -> bool:
	var waiting: Array[Customer] = []
	for product: String in day.rules.products_of(job):
		if day.station_for(worker, product) != null or worker.carrying.has(product):
			waiting.append_array(_waiting_for(day, product))
	if waiting.is_empty():
		return false
	waiting.sort_custom(_is_more_urgent)
	var product := waiting[0].product
	worker.use_job(day.rules, job)
	worker.customer = waiting[0]
	if worker.carrying.has(product):
		_go_to_customer(day, worker)
	else:
		# Lo que llevara para otro ya no le sirve.
		worker.carrying.clear()
		_go_to_station(day, worker, day.station_for(worker, product))
	return true


## Los que esperan un producto y no tienen quien se lo lleve, del más urgente al menos.
static func _waiting_for(day: Day, product: String) -> Array[Customer]:
	var result: Array[Customer] = day.customers.filter(func(c: Customer) -> bool:
		return is_servable(c) and c.product == product and not day.is_players(c) \
				and not day.workers.any(func(w: Worker) -> bool: return w.customer == c))
	result.sort_custom(_is_more_urgent)
	if day.is_player_busy_with(product):
		result.pop_front()
	return result


## True si espera lo suyo, o ya va hacia el mostrador a por ello: se le puede ir preparando.
static func is_servable(customer: Customer) -> bool:
	return customer.state == Customer.State.WAITING or (customer.state == Customer.State.ENTERING and customer.counter != null)


static func _is_more_urgent(a: Customer, b: Customer) -> bool:
	return a.time_left < b.time_left


static func _go_to_customer(day: Day, worker: Worker) -> void:
	var place := worker.customer.waiting_at()
	worker.go(day.room.path_to_reach(worker.position, Rect2(place.position, Vector2.ZERO), place.reach))


static func _go_to_station(day: Day, worker: Worker, station: PlacedItem) -> void:
	day.go_to_station(worker, station)


## True si en la cola, o de camino a su mesa, hay alguien que querrá algo de ese trabajo y a quien aún no se le prepara.
static func _is_someone_coming(day: Day, job: String) -> bool:
	var products: Array = day.rules.products_of(job)
	return day.customers.any(func(c: Customer) -> bool:
		return products.has(c.product) and (c.state == Customer.State.QUEUING or (c.state == Customer.State.ENTERING and c.counter == null)))


## Prepara una unidad del encargo, si no hay ya bastantes empleados con ello. Mejor algo de su trabajo y, si no, lo que más falte.
## Antes que la caja van los clientes: si viene alguien para él, se queda en su puesto con una ya lista en las manos.
static func _choose_crate(day: Day, worker: Worker) -> bool:
	if not worker.carrying.is_empty() and _is_someone_coming(day, worker.employee.job):
		return false
	var product := ""
	var best := -1
	for id in day.goods_left:
		var busy := day.workers.filter(func(w: Worker) -> bool: return w.crate_product == id).size()
		var left := day.goods_left[id] - busy
		if left <= 0 or worker.employee.forbidden.any(func(j: String) -> bool: return day.rules.products_of(j).has(id)):
			continue
		if day.station_for(worker, id) == null and not worker.carrying.has(id):
			continue
		var value := left + (OWN_JOB if day.rules.products_of(worker.employee.job).has(id) else 0)
		if value > best:
			best = value
			product = id
	if product.is_empty():
		return false
	for job in day.rules.jobs:
		if day.rules.products_of(job["id"]).has(product):
			worker.use_job(day.rules, job["id"])
	worker.crate_product = product
	if worker.carrying.has(product):
		_go_to_crate(day, worker)
	else:
		worker.carrying.clear()
		_go_to_station(day, worker, day.station_for(worker, product))
	return true


static func _go_to_crate(day: Day, worker: Worker) -> void:
	worker.task = day.crate
	worker.go(day.path_to_item(worker, day.crate))


## Deja llenos los puestos de su trabajo, para cuando vengan. Mejor uno en el que no haya nadie.
static func _refill(day: Day, worker: Worker, job: String) -> bool:
	var empty: Array[PlacedItem] = []
	for product: String in day.rules.products_of(job):
		empty.append_array(day.building.stations_of(product).filter(func(s: PlacedItem) -> bool: return day.needs_refill(s) and day.can_use(worker, s)))
	if empty.is_empty():
		return false
	var alone := empty.filter(func(s: PlacedItem) -> bool:
		return not day.workers.any(func(w: Worker) -> bool: return w.task == s))
	worker.use_job(day.rules, job)
	_go_to_station(day, worker, (empty if alone.is_empty() else alone)[0])
	return true


## Prepara lo que le han pedido y lo lleva. Entregarlo es cosa de Day.
static func _serve(day: Day, worker: Worker, arrived: bool, delta: float) -> void:
	if worker.customer != null and not is_servable(worker.customer):
		# Se ha ido, o le ha servido otro.
		worker.drop_task()
		return
	if not arrived or worker.task == null:
		return
	if not worker.crate_product.is_empty() and day.goods_left[worker.crate_product] == 0:
		worker.drop_task()
		return
	if worker.task == day.crate:
		day.fill_crate(worker)
		worker.finish_task()
		return
	if worker.customer == null and worker.crate_product.is_empty() and not day.needs_refill(worker.task):
		worker.drop_task()
		return
	if not worker.fetching and not day.can_use(worker, worker.task):
		# Otro se ha llevado lo último, o ya lo trae.
		worker.drop_task()
		return
	if not day.is_ready(worker):
		return
	worker.working = true
	worker.look = day.building.look_from(worker.position, worker.task)
	if day.prepare(worker, day.product_of(worker.task), delta):
		worker.working = false
		worker.task = null
		if not worker.crate_product.is_empty():
			if _is_wanted(day, worker):
				# Se queda con ello en las manos, y en seguida elige a quién dárselo.
				worker.drop_task()
			else:
				_go_to_crate(day, worker)
		else:
			_go_to_customer(day, worker)


## True si lo que iba para la caja lo quiere ahora un cliente, o alguien que viene para él.
static func _is_wanted(day: Day, worker: Worker) -> bool:
	return not _waiting_for(day, worker.crate_product).is_empty() or _is_someone_coming(day, worker.employee.job)


## Quien sirve espera junto a su puesto, si no hay ya otro esperando. El resto, en la zona de empleados.
static func _go_home(day: Day, worker: Worker) -> void:
	if worker.is_walking():
		return
	var station: PlacedItem = null
	for product: String in day.rules.products_of(worker.employee.job):
		station = day.building.station_of(product) if station == null else station
	var area := Rect2() if station == null else day.building.work_area(station)
	if station == null or day.workers.any(func(w: Worker) -> bool:
			return w != worker and w.is_idle() and Room.distance(w.destination(), area) < Day.STATION_REACH):
		if worker.position != worker.home:
			worker.go(day.room.path(worker.position, worker.home))
	elif Room.distance(worker.position, area) >= Day.STATION_REACH:
		worker.go(day.room.path_to_reach(worker.position, area, Day.STATION_REACH, day.taken_by_others(worker)))
