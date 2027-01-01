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
	var covered := []
	for worker in day.workers:
		covered.append_array(day.rules.products_of(worker.employee.job))
	var waiting: Array[Customer] = day.customers.filter(func(c: Customer) -> bool:
		return c.state == Customer.State.WAITING and not covered.has(c.product))
	waiting.sort_custom(func(a: Customer, b: Customer) -> bool: return a.time_left < b.time_left)
	if player.task != null:
		return
	for customer in waiting:
		if player.carrying.has(customer.product):
			day.send_to_spot(customer.waiting_at())
			return
	if not waiting.is_empty():
		day.send_to_item(_item(day.rules.product(waiting[0].product)["station"]))
		return
	# Sin nadie que espere, el encargo.
	if day.request_left > 0:
		var left := day.goods_left.keys().filter(func(id: String) -> bool: return day.goods_left[id] > 0 and day.can_make(id))
		if left.is_empty():
			return
		var product: String = left[0]
		if player.carrying.has(product):
			day.send_to_item(day.crate)
			return
		day.send_to_item(_item(day.rules.product(product)["station"]))


func _item(kind: String) -> PlacedItem:
	for item in day.building.items:
		if item.kind == kind:
			return item
	return null
