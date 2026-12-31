class_name TestBot
extends RefCounted
## Juega solo una jornada, para las pruebas y las capturas. No es muy listo.

var day: Day


func _init(new_day: Day) -> void:
	day = new_day


## Da órdenes como las daría un dedo. Llamarlo antes de cada day.step().
func think() -> void:
	var player := day.player
	if player.is_walking():
		return
	# Lo que ya hace un empleado se lo deja a él.
	var covered := day.workers.map(func(w: Worker) -> String:
		return day.rules.job(w.employee.job).get("product", ""))
	var waiting: Array[Customer] = day.customers.filter(func(c: Customer) -> bool:
		return c.state == Customer.State.WAITING and not covered.has(c.product))
	waiting.sort_custom(func(a: Customer, b: Customer) -> bool: return a.time_left < b.time_left)
	var missing: Array[String] = []
	for customer in waiting:
		missing.append(customer.product)
	for product in player.carrying:
		missing.erase(product)
	var at_station := player.task != null
	if not player.is_full() and not missing.is_empty() and (player.carrying.is_empty() or at_station):
		day.send_to_item(_item(day.rules.product(missing[0])["station"]))
		return
	for customer in waiting:
		if player.carrying.has(customer.product):
			day.send_to_spot(customer.waiting_at())
			return
	# Sin nadie que espere, el encargo.
	if waiting.is_empty() and day.request_left > 0:
		var product: String = day.request["product"]
		if player.carrying.has(product):
			day.send_to_item(day.crate)
			return
		if player.carrying.is_empty():
			day.send_to_item(_item(day.rules.product(product)["station"]))
			return
	if player.is_full() and not waiting.is_empty():
		day.send_to_item(_item(Building.BIN))
	elif at_station and missing.is_empty():
		day.send_to_point(day.room.entrance())


func _item(kind: String) -> PlacedItem:
	for item in day.building.items:
		if item.kind == kind:
			return item
	return null
