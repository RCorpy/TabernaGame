class_name Guest
extends RefCounted
## Los clientes especiales: como mucho uno al día. Lo que hace cada uno lo dice su "task", en las reglas:
## - "judge": pide como los demás, pero su nota cuenta mucho más y cambia los clientes de mañana.
## - "mess": no pide nada. Va dejando manchas hasta que se cansa o el jugador lo echa.
## - "extort": pide dinero, más cuanta más gente venga. Si el jugador no se lo lleva, mañana vienen menos clientes.
## - "unpaid": come y se va sin pagar, salvo que el jugador lo alcance antes de salir.
## - "gift": si queda contento, deja algo para la despensa.

## Los que entran sin pedir nada.
const VISITS: Array[String] = ["mess", "extort"]
## Intentos de encontrar un sitio al que ir por la sala.
const TRIES := 12


static func needs_seat(data: Dictionary) -> bool:
	return not data["task"] in VISITS


## True si el jugador puede hacer algo con él: cobrarle, pagarle o echarlo.
static func needs_player(customer: Customer) -> bool:
	return customer.state == Customer.State.VISITING or customer.owes > 0.0


## Cruza la puerta quien no viene a pedir.
static func enter(day: Day, customer: Customer) -> void:
	customer.state = Customer.State.VISITING
	customer.time_left = customer.guest["seconds"]
	_wander(day, customer)


static func step(day: Day, customer: Customer, delta: float) -> void:
	customer.time_left -= delta
	var arrived := customer.walk(delta * float(day.rules.customer["speed"]) * float(customer.guest.get("pace", 1.0)))
	if customer.guest["task"] == "mess":
		customer.next_stain -= delta
		if customer.next_stain <= 0.0:
			customer.next_stain = customer.guest["stain_seconds"]
			day.add_stain(customer.position)
		if arrived:
			_wander(day, customer)
	if customer.time_left <= 0.0:
		give_up(day, customer)
		day.leave(customer)


## Se va sin que nadie haya hecho nada con él.
static func give_up(day: Day, customer: Customer) -> void:
	if customer.guest["task"] == "extort":
		day.crowd_change -= float(customer.guest["crowd"])
		customer.upset = true
	day.guest_done.emit(customer, "bad")


## El jugador ha llegado hasta él.
static func meet(day: Day, customer: Customer) -> void:
	if customer.owes > 0.0:
		day.charge(customer, customer.owes)
		customer.owes = 0.0
	elif customer.guest["task"] == "extort":
		var cost: float = customer.guest["cost"]
		if day.purse + day.earned < cost:
			day.guest_done.emit(customer, "poor")
			return
		day.earned -= cost
		day.leave(customer)
	else:
		day.leave(customer)
	day.guest_done.emit(customer, "good")


## Lo que pasa además cuando uno que ha pedido da su opinión, de 0 a 1. 0 si se va sin nada.
static func opine(day: Day, customer: Customer, value: float) -> void:
	var data := customer.guest
	match data.get("task", ""):
		"judge":
			day.reputation = Opinion.new_reputation(day.rules, day.reputation, value, float(data["weight"]))
			var result := "good" if value >= float(data["happy"]) else "bad" if value < float(data["angry"]) else "fair"
			if result != "fair":
				day.crowd_change += float(data["crowd"]) * (1.0 if result == "good" else -1.0)
			day.guest_done.emit(customer, result)
		"gift":
			var is_happy := value >= float(data["happy"]) and _leave_gift(day)
			day.guest_done.emit(customer, "good" if is_happy else "bad")


## Una unidad de lo que menos quede, si cabe.
static func _leave_gift(day: Day) -> bool:
	if day.pantry == null or day.pantry.is_free:
		return false
	var best := ""
	for id in day.pantry.units:
		var is_used := day.building.items.any(func(i: PlacedItem) -> bool: return i.kind == day.rules.supply(id)["station"])
		if is_used and (best.is_empty() or day.pantry.units[id] < day.pantry.units[best]):
			best = id
	if best.is_empty() or day.pantry.units[best] >= day.building.storage():
		return false
	day.pantry.units[best] += 1
	return true


## Va a un sitio cualquiera de la sala, nunca detrás de la barra.
static func _wander(day: Day, customer: Customer) -> void:
	for i in TRIES:
		var point := day.random_hall_point()
		if day.room.is_free(point):
			var path := day.room.path(customer.position, point)
			if not path.is_empty():
				customer.go(path)
				return
