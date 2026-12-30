class_name Job
extends RefCounted
## Lo que hace solo cada empleado, según el "task" de su trabajo en las reglas.

const STAIN_REACH := 0.9


static func step(day: Day, worker: Worker, delta: float) -> void:
	var data := day.rules.job(worker.employee.job)
	match data.get("task"):
		"clean":
			_clean(day, worker, data, delta)
		"serve":
			_serve(day, worker, data["product"], delta)


## Va a la mancha más cercana y la quita. Sin manchas, vuelve a su sitio.
static func _clean(day: Day, worker: Worker, data: Dictionary, delta: float) -> void:
	if worker.stain == null:
		_choose_stain(day, worker)
	var arrived := worker.walk(worker.speed * delta)
	worker.working = arrived and worker.stain != null
	if not worker.working:
		return
	worker.look = worker.position.direction_to(worker.stain.position)
	worker.progress += delta * worker.pace / float(data["seconds"])
	if worker.progress >= 1.0:
		day.stains.erase(worker.stain)
		worker.finish_task()


static func _choose_stain(day: Day, worker: Worker) -> void:
	var best: Stain = null
	for stain in day.stains:
		# Dos empleados no van a la misma.
		if day.workers.any(func(w: Worker) -> bool: return w.stain == stain):
			continue
		if best == null or worker.position.distance_to(stain.position) < worker.position.distance_to(best.position):
			best = stain
	if best == null:
		if not worker.is_walking() and worker.position != worker.home:
			worker.go(day.room.path(worker.position, worker.home))
		return
	var path := day.room.path_to_reach(worker.position, Rect2(best.position, Vector2.ZERO), STAIN_REACH)
	if not path.is_empty():
		worker.stain = best
		worker.go(path)


## Prepara su producto y se lo lleva a quien menos paciencia le quede.
## Si nadie lo quiere aún, espera con uno ya hecho. Entregarlo es cosa de Day.
static func _serve(day: Day, worker: Worker, product: String, delta: float) -> void:
	if worker.carrying.is_empty():
		_prepare(day, worker, product, delta)
		return
	if worker.customer != null and worker.customer.state != Customer.State.WAITING:
		worker.customer = null
		worker.go([])
	if worker.customer == null:
		_choose_customer(day, worker, product)
	worker.walk(worker.speed * delta)


static func _prepare(day: Day, worker: Worker, product: String, delta: float) -> void:
	var station := day.station_of(product)
	if worker.task != station:
		worker.task = station
		worker.go(day.room.path_to_reach(worker.position, day.building.work_area(station), Day.STATION_REACH))
	worker.working = worker.walk(worker.speed * delta)
	if not worker.working:
		return
	worker.look = worker.position.direction_to(station.position)
	worker.progress += delta * worker.pace / day.making_seconds(product)
	if worker.progress >= 1.0:
		worker.progress = 0.0
		worker.working = false
		worker.task = null
		worker.carrying.append(product)


static func _choose_customer(day: Day, worker: Worker, product: String) -> void:
	var best: Customer = null
	for customer in day.customers:
		if customer.state != Customer.State.WAITING or customer.product != product:
			continue
		if day.workers.any(func(w: Worker) -> bool: return w.customer == customer):
			continue
		if best == null or customer.time_left < best.time_left:
			best = customer
	if best == null:
		return
	worker.customer = best
	var place := best.waiting_at()
	worker.go(day.room.path_to_reach(worker.position, Rect2(place.position, Vector2.ZERO), place.reach))
