class_name GameState
extends RefCounted
## La partida: dinero, reputación, empleados, día y lo construido. Aquí se compra, y esto es lo que se guarda.

## Lo que se apunta de cada día.
const LAST_DAY: Array[String] = ["day", "earned", "tips", "wages", "served", "lost", "away",
		"speed", "quality", "ambience", "grade", "before", "reputation"]

## La nota de un día vacío: ni suma ni corta los días seguidos.
const NO_GRADE := -1.0

var rules: GameRules
var money: float
## De 0 a 1. Decide cuántos clientes vienen.
var reputation: float
var day_number: int = 1
## Nivel del local, desde 1. No baja nunca.
var level: int = 1
## Días seguidos acabando con la fama que pide el nivel siguiente.
var streak: int = 0
## True si ya ha llegado la oferta de mudarse. No caduca: el nivel no sube hasta aceptarla.
var can_move := false
## True si ya se ha cumplido el encargo final, el del último nivel. Se puede seguir jugando.
var is_complete := false
## True si ya ha visto el principio, al empezar la partida.
var is_intro_seen := false
## True si ya ha visto la mudanza, al llegar al segundo local.
var is_move_seen := false
## True si ya ha visto la fiesta del final.
var is_ending_seen := false
## La gente de más que traerá la publicidad en la próxima jornada. 0.5 es la mitad más.
var publicity: float = 0.0
## El cliente especial de la próxima jornada, o "", y lo que cambiaron los clientes los de ayer: 0.2 son un 20 % más.
var guest := ""
var crowd_change: float = 0.0
## El encargo que se ofrece para la próxima jornada, o "", y si se ha aceptado.
var offer := ""
var is_accepted := false
## La hoja del último día, con lo de LAST_DAY. Vacía si aún no hay ninguno.
var last_day: Dictionary = {}
var building: Building
var employees: Array[Employee] = []
## El jugador: también mejora, no cobra y se viene en la mudanza.
var manager: Employee
## De qué color viste: uno de los de la skin, o "" si no ha elegido.
var manager_color := ""
## Los productos que el jugador ya ha servido alguna vez.
var learned: Array[String] = []
## Los que se ofrecen hoy. Cambian cada día.
var candidates: Array[Employee] = []
## Lo que hay para llenar los puestos. Hasta que se desbloquea no se usa: ver active_pantry.
var pantry: Pantry

var _rng := RandomNumberGenerator.new()


func _init(new_rules: GameRules) -> void:
	rules = new_rules
	money = rules.start_money
	reputation = rules.opinion["start_reputation"]
	building = Building.new(rules)
	pantry = Pantry.new(rules)
	manager = Employee.manager(rules)
	_rng.randomize()
	_find_candidates()


## Apunta en la hoja cómo ha ido la jornada y la cierra. True si el local sube de nivel.
func close_day(day: Day) -> bool:
	last_day = {
		"day": day_number, "earned": day.earned, "tips": day.tips, "wages": wages(),
		"served": day.served, "lost": day.lost, "away": day.turned_away,
		"speed": day.average_score("speed"), "quality": day.average_score("quality"),
		"ambience": day.average_score("ambience"), "grade": day.grade(),
		"before": reputation, "reputation": day.reputation,
	}
	# Un día sin nadie a quien atender no dice nada del local.
	var is_empty := day.served + day.lost + day.without_seat == 0
	var is_level_up := end_day(day.earned, day.reputation, NO_GRADE if is_empty else day.grade(), day.request_left == 0, day.is_cut)
	crowd_change = day.crowd_change
	return is_level_up


## Se cierra una jornada y se pagan los sueldos, hasta donde llegue el dinero. True si el local sube de nivel.
## is_request_done dice si se ha entregado todo lo del encargo, e is_cut, si se ha cerrado antes de tiempo.
func end_day(earned: float, new_reputation: float, grade: float, is_request_done := false, is_cut := false) -> bool:
	money = maxf(money + earned - wages(), 0.0)
	reputation = new_reputation
	publicity = 0.0
	crowd_change = 0.0
	day_number += 1
	_find_candidates()
	_step_final(grade, is_request_done, is_cut)
	var is_level_up := _try_level_up(grade, is_cut)
	_find_offer(is_level_up and new_unlock() == "request")
	_find_guest(is_level_up and new_unlock() == "guests")
	if is_level_up and new_unlock() == "pantry":
		# El primer día se regala llena.
		pantry.fill(building.storage())
	return is_level_up


## En el último nivel hay que mantener la fama varios días y, después, entregar el encargo final.
## La cuenta espera un día antes del final hasta que se acepte. Si no sale bien, se empieza de nuevo.
func _step_final(grade: float, is_request_done: bool, is_cut: bool) -> void:
	if not has_final():
		return
	var is_famous := roundi(reputation * 100.0) >= next_reputation()
	if accepted_request().get("final", false):
		is_complete = is_request_done
		streak = 0
	elif grade != NO_GRADE:
		_count_day(is_famous, is_cut)
		streak = mini(streak, level_days() - 1)


## True si queda por cumplir el encargo final y ya se está en el último nivel.
func has_final() -> bool:
	return is_top_level() and not is_complete and not rules.final_request().is_empty()


## True si hoy se puede aceptar el encargo final.
func is_final_ready() -> bool:
	return has_final() and streak == level_days() - 1


## Un día cortado no suma, pero sin la fama pedida la cuenta se pierde igual.
func _count_day(is_famous: bool, is_cut: bool) -> void:
	if not is_famous:
		streak = 0
	elif not is_cut:
		streak += 1


func _try_level_up(grade: float, is_cut: bool) -> bool:
	if is_top_level():
		return false
	if grade == NO_GRADE:
		return false
	_count_day(roundi(reputation * 100.0) >= next_reputation(), is_cut)
	if streak < level_days():
		return false
	streak = 0
	if rules.site_index(level + 1) != rules.site_index(level):
		can_move = true
		return false
	level += 1
	return true


## El oro con el que se empieza en el local siguiente.
func move_money() -> float:
	return float(rules.sites[rules.site_index(level + 1)]["money"])


## Deja este local y todo lo que tiene, y empieza en el siguiente. False si aún no se puede.
func move() -> bool:
	if not can_move:
		return false
	can_move = false
	money = move_money()
	level += 1
	streak = 0
	reputation = rules.opinion["start_reputation"]
	publicity = 0.0
	crowd_change = 0.0
	guest = ""
	offer = ""
	is_accepted = false
	last_day = {}
	building = Building.new(rules, level)
	pantry = Pantry.new(rules)
	employees.clear()
	_find_candidates()
	return true


## A veces se ofrece un encargo de algo que se pueda preparar. Al desbloquearlos, seguro.
func _find_offer(is_sure: bool) -> void:
	offer = ""
	is_accepted = false
	if is_final_ready():
		offer = rules.final_request()["id"]
		return
	if not has_unlocked("request") or (not is_sure and _rng.randf() >= rules.requests_chance):
		return
	var possible := rules.requests.filter(func(data: Dictionary) -> bool:
		return not data.get("final", false) and GameRules.goods_of(data).keys().all(func(id: String) -> bool: return building.station_of(id) != null))
	if not possible.is_empty():
		offer = possible[_rng.randi() % possible.size()]["id"]


## Casi todos los días viene un cliente especial, distinto del de ayer. Al desbloquearlos, seguro, y es el primero.
func _find_guest(is_first: bool) -> void:
	var before := guest
	guest = ""
	if is_first:
		guest = rules.guests[0]["id"]
	elif has_unlocked("guests") and _rng.randf() < rules.guests_chance:
		var others := rules.guests.filter(func(data: Dictionary) -> bool: return data["id"] != before)
		guest = others[_rng.randi() % others.size()]["id"]


## El encargo aceptado para la próxima jornada, o vacío.
func accepted_request() -> Dictionary:
	return offered_request() if is_accepted else {}


## El encargo del tablón, o vacío. Donde se cobra más, también se paga más.
func offered_request() -> Dictionary:
	var data := rules.request(offer).duplicate()
	if not data.is_empty():
		data["reward"] = roundf(float(data["reward"]) * float(building.site.get("prices", 1.0)))
	return data


## La despensa, o null mientras todo sea gratis y no se acabe.
func active_pantry() -> Pantry:
	return pantry if has_unlocked("pantry") else null


## De donde salen las cosas en la jornada: la despensa o, antes de tenerla que llenar, una que no se acaba.
func day_pantry() -> Pantry:
	if active_pantry() != null:
		return pantry
	var free := Pantry.new(rules)
	free.is_free = true
	return free


## Lo que se gasta en los puestos que ya se tienen.
func used_supplies() -> Array[Dictionary]:
	return rules.supplies.filter(func(data: Dictionary) -> bool:
		return building.items.any(func(i: PlacedItem) -> bool: return i.kind == data["station"]))


## Compra una unidad. False si no cabe o no llega el dinero.
func buy_supply(id: String) -> bool:
	var cost: float = rules.supply(id)["cost"]
	if pantry.units[id] >= building.storage() or money < cost:
		return false
	money -= cost
	pantry.units[id] += 1
	pantry.bought[id] += 1
	return true


## Devuelve una unidad comprada hoy, por lo que costó.
func return_supply(id: String) -> bool:
	if pantry.bought[id] == 0:
		return false
	money += float(rules.supply(id)["cost"])
	pantry.units[id] -= 1
	pantry.bought[id] -= 1
	return true


## Lo que costaría llenar la despensa entera con lo que aquí se usa.
func fill_cost() -> float:
	var total := 0.0
	for data in used_supplies():
		total += (building.storage() - pantry.units[data["id"]]) * float(data["cost"])
	return total


## Lo que se compraría al llenarla, en orden. Si no llega el dinero, primero lo que menos queda.
func fill_order() -> Array[String]:
	var order: Array[String] = []
	var units := pantry.units.duplicate()
	var left := money
	while true:
		var next := ""
		for data in used_supplies():
			var id: String = data["id"]
			if units[id] < building.storage() and float(data["cost"]) <= left and (next.is_empty() or units[id] < units[next]):
				next = id
		if next.is_empty():
			break
		order.append(next)
		units[next] += 1
		left -= float(rules.supply(next)["cost"])
	return order


## Llena la despensa hasta donde llegue el dinero.
func fill_pantry() -> void:
	for id in fill_order():
		buy_supply(id)


## True si no queda nada que servir ni oro para comprarlo: así no se podría seguir.
func is_ruined() -> bool:
	if active_pantry() == null:
		return false
	for item in building.items:
		var id := rules.supply_of(item.kind)
		if not id.is_empty() and (building.has_servings(item) or pantry.units[id] > 0 or money >= float(rules.supply(id)["cost"])):
			return false
	return true


## El regalo de quien se arruina: lo justo para un día. No se debe nada.
func take_gift() -> void:
	for data in used_supplies():
		pantry.units[data["id"]] += int(data.get("gift", 0))


## True si los sueldos de un día se llevan más de lo que vale el regalo: con tanta gente no se sale de la ruina.
func has_too_many_employees() -> bool:
	var value := 0.0
	for data in rules.supplies:
		for item in building.items:
			if item.kind == data["station"]:
				var servings := float(building.level_data(item)["servings"])
				value += float(data.get("gift", 0)) * servings * building.base_price(rules.product_of(item.kind)["id"])
				break
	return wages() > value


func max_employees() -> int:
	return int(rules.levels[level - 1]["workers"])


func _find_candidates() -> void:
	candidates.clear()
	var count := int(rules.staff["candidates"])
	for i in count:
		# Números seguidos, para que los de un mismo día no se repitan.
		candidates.append(Employee.random(rules, _rng, day_number * count + i))


func hire_cost(employee: Employee) -> float:
	return float(rules.staff["hire_cost_per_skill"]) * employee.total_skill()


## Contrata a uno de los candidatos. False si no llega el dinero o no caben más.
func hire(candidate: Employee) -> bool:
	var cost := hire_cost(candidate)
	if money < cost or employees.size() >= max_employees() or not candidates.has(candidate):
		return false
	money -= cost
	candidates.erase(candidate)
	employees.append(candidate)
	_give_possible_job(candidate)
	return true


## Si su trabajo aún no se puede hacer aquí, le da el que mejor se le dé de los demás.
func _give_possible_job(employee: Employee) -> void:
	if not building.can_do(employee.job):
		employee.job = employee.best_job(possible_jobs())
		employee.forbidden.erase(employee.job)


## Los trabajos que ya se pueden hacer aquí.
func possible_jobs() -> Array:
	return rules.jobs.map(func(data: Dictionary) -> String: return data["id"]).filter(building.can_do)


## Los que tienen prohibidos todos los empleados. Servir puede hacerlo el jugador; limpiar, no.
func uncovered_jobs() -> Array:
	return [] if employees.is_empty() else possible_jobs().filter(func(id: String) -> bool:
		return employees.all(func(e: Employee) -> bool: return e.forbidden.has(id)))


func dismiss(employee: Employee) -> void:
	employees.erase(employee)


## Tareas que hay que hacer en un trabajo para poder mejorar en él.
func experience_needed(employee: Employee, job: String) -> int:
	return int(rules.staff["experience"]) + int(rules.staff["experience_per_skill"]) * employee.skills[job]


func training_cost(employee: Employee, job: String) -> float:
	return float(rules.staff["training_cost_per_skill"]) * employee.skills[job]


## True si ya tiene experiencia para mejorar en ese trabajo, llegue o no el dinero.
func is_ready_to_train(employee: Employee, job: String) -> bool:
	return employee.skills[job] < int(rules.staff["skill_max"]) \
			and employee.experience.get(job, 0) >= experience_needed(employee, job)


## Mejora una habilidad con experiencia suficiente.
func train(employee: Employee, job: String) -> bool:
	var cost := training_cost(employee, job)
	if not is_ready_to_train(employee, job) or money < cost:
		return false
	money -= cost
	employee.experience[job] -= experience_needed(employee, job)
	employee.skills[job] += 1
	return true


func wage(employee: Employee) -> float:
	return roundf(float(rules.staff["wage_per_skill"]) * employee.total_skill())


## Lo que cuesta cada jornada tener a todos.
func wages() -> float:
	var total := 0.0
	for employee in employees:
		total += wage(employee)
	return total


func learn(product: String) -> void:
	if not learned.has(product):
		learned.append(product)


## Los productos con "guide" que aún no ha servido. Solo en su nivel y el siguiente: después ya no hace falta enseñarlo.
func products_to_teach() -> Array[String]:
	var result: Array[String] = []
	for data in rules.products:
		if data.get("guide", false) and not learned.has(data["id"]) and level <= int(data.get("level", 1)) + 1:
			result.append(data["id"])
	return result


## El puesto con "guide" que ya se puede pagar y aún no se tiene, o "".
func station_to_teach() -> String:
	for data in rules.stations:
		var id: String = data["id"]
		if data.get("guide", false) and is_for_sale(id) and money >= float(data["cost"]) and not building.items.any(func(i: PlacedItem) -> bool: return i.kind == id):
			return id
	return ""


func is_top_level() -> bool:
	return level >= rules.levels.size()


## Los clientes que se esperan en la próxima jornada. Solo se enseña al hablar de publicidad.
func expected_customers(extra: float = publicity) -> int:
	return Opinion.expected_customers(rules, reputation, level, extra, crowd_change)


## Los clientes que añade una opción de publicidad.
func publicity_customers(extra: float) -> int:
	return expected_customers(extra) - expected_customers(0.0)


func publicity_cost(extra: float) -> float:
	return float(rules.publicity["cost_per_customer"]) * publicity_customers(extra)


## Paga publicidad para la próxima jornada. Una sola vez al día.
func buy_publicity(extra: float) -> bool:
	var cost := publicity_cost(extra)
	if not has_unlocked("publicity") or publicity > 0.0 or money < cost or not extra in rules.publicity["options"]:
		return false
	money -= cost
	publicity = extra
	return true


## La fama que pide el nivel siguiente, de 0 a 100. 0 si lo que pide es nota.
func next_reputation() -> int:
	return int(rules.levels[level - 1].get("next_reputation", 0))


## Cuántos días seguidos hay que acabar con esa fama.
func level_days() -> int:
	return int(rules.levels[level - 1].get("days", 1))


## True si el local ya tiene el nivel que pide esa zona.
func is_unlocked(area: String) -> bool:
	return level >= int(building.area(area).get("level", 1))


## Lo nuevo que trae el nivel de ahora, o "" si nada.
func new_unlock() -> String:
	return rules.levels[level - 1].get("unlock", "")


## True si ya se ha llegado al nivel que abre eso.
func has_unlocked(id: String) -> bool:
	return rules.levels.slice(0, level).any(func(data: Dictionary) -> bool: return data.get("unlock") == id)


## El nivel que hace falta para comprar algo.
func level_of(kind: String) -> int:
	return int(rules.kind(kind).get("level", 1))


## True si hoy se puede comprar otro de esos, sin mirar el dinero.
func is_for_sale(kind: String) -> bool:
	return level >= level_of(kind) and is_earned(kind) and building.can_have_more(kind)


## Lo que lleva "final" es el premio de haber cumplido el encargo final.
func is_earned(kind: String) -> bool:
	return is_complete or not rules.kind(kind).get("final", false)


## Compra una zona entera. False si no llega el dinero, no toca al local o pide más nivel.
func buy_area(id: String) -> bool:
	var cost := building.area_cost(id)
	if money < cost or not building.available_areas().has(id) or not is_unlocked(id):
		return false
	money -= cost
	building.add_area(id)
	return true


## Compra un mueble y lo pone en el hueco libre más cercano a ese punto. null si no se puede.
func buy_item(kind: String, near: Vector2) -> PlacedItem:
	var cost: float = rules.kind(kind).get("cost", INF)
	if money < cost or not is_for_sale(kind):
		return null
	# Lo que tiene un sitio pensado va allí, si está libre.
	var place: Array = building.site.get("places", {}).get(kind, rules.kind(kind).get("place", [near.x, near.y]))
	# El tercer número, si lo hay, es hacia dónde se gira.
	var turns: Array = [int(place[2]), 0] if place.size() > 2 else []
	var item := building.place_new(kind, GameRules.point(place.slice(0, 2)), turns)
	if item != null:
		money -= cost
	return item


## Lo que se recupera al quitar un mueble: una parte de lo pagado, o todo si se acaba de comprar.
func sell_price(item: PlacedItem, is_new := false) -> float:
	return roundf(building.paid(item) * (1.0 if is_new else rules.resale))


## Quita un mueble y devuelve ese dinero. False si no se puede vender.
func sell(item: PlacedItem, is_new := false) -> bool:
	if not building.can_sell(item, is_new):
		return false
	money += sell_price(item, is_new)
	building.items.erase(item)
	return true


## True si ya se puede mejorar algo, sin mirar el dinero. Lo que está al máximo también vale: se enseña cómo es.
func can_upgrade(item: PlacedItem) -> bool:
	return not building.levels(item).is_empty() and level >= building.upgrade_level(item)


## Sube de nivel un puesto o una mesa. False si no llega el dinero, pide más nivel o ya está al máximo.
func buy_upgrade(item: PlacedItem) -> bool:
	var cost := building.upgrade_cost(item)
	if money < cost or not can_upgrade(item):
		return false
	money -= cost
	item.level += 1
	return true


func to_data() -> Dictionary:
	var items: Array[Dictionary] = []
	for item in building.items:
		items.append({"kind": item.kind, "position": [item.position.x, item.position.y], "turn": item.turn, "level": item.level, "left": item.servings_left})
	var to_dictionary := func(e: Employee) -> Dictionary: return e.to_data()
	return {"manager": manager.to_data(), "manager_color": manager_color, "learned": learned, "employees": employees.map(to_dictionary), "candidates": candidates.map(to_dictionary), "money": money, "reputation": reputation, "day": day_number, "level": level, "streak": streak, "can_move": can_move, "complete": is_complete, "intro_seen": is_intro_seen, "move_seen": is_move_seen, "ending_seen": is_ending_seen, "publicity": publicity, "guest": guest, "crowd_change": crowd_change, "offer": offer, "accepted": is_accepted, "last_day": last_day, "pantry": pantry.to_data(), "areas": building.areas, "items": items}


## Recupera una partida guardada. Si lo construido ya no vale con las reglas de ahora,
## se devuelve lo gastado y se vuelve al local del principio.
func restore(data: Dictionary) -> void:
	money = maxf(_number(data.get("money"), money), 0.0)
	reputation = clampf(_number(data.get("reputation"), reputation), 0.0, 1.0)
	day_number = maxi(int(_number(data.get("day"), day_number)), 1)
	level = clampi(int(_number(data.get("level"), level)), 1, rules.levels.size())
	streak = clampi(int(_number(data.get("streak"), streak)), 0, level_days() - 1)
	can_move = data.get("can_move") == true and not is_top_level() and rules.site_index(level + 1) != rules.site_index(level)
	is_complete = data.get("complete") == true
	is_intro_seen = data.get("intro_seen") == true
	is_move_seen = data.get("move_seen") == true
	is_ending_seen = data.get("ending_seen") == true
	var paid := _number(data.get("publicity"), 0.0)
	publicity = paid if paid in rules.publicity["options"] else 0.0
	guest = str(data.get("guest", ""))
	if rules.guest(guest).is_empty():
		guest = ""
	crowd_change = clampf(_number(data.get("crowd_change"), 0.0), -0.5, 0.5)
	offer = str(data.get("offer", ""))
	if rules.request(offer).is_empty() or (rules.request(offer).get("final", false) and not is_final_ready()):
		offer = ""
	is_accepted = not offer.is_empty() and data.get("accepted") == true
	var page: Variant = data.get("last_day")
	var is_page: bool = page is Dictionary and LAST_DAY.all(func(id: String) -> bool: return page.get(id) is float or page.get(id) is int)
	last_day = page if is_page else {}
	manager = Employee.manager(rules, data.get("manager"))
	manager_color = str(data.get("manager_color", ""))
	learned.clear()
	var served: Variant = data.get("learned")
	for id: Variant in served if served is Array else []:
		if id is String and not rules.product(id).is_empty():
			learn(id)
	# Quien ya estaba contratado se queda, aunque con las reglas de ahora no cupiera.
	var saved_employees: Variant = data.get("employees")
	employees = _read_employees(saved_employees, saved_employees.size() if saved_employees is Array else 0)
	var offered := _read_employees(data.get("candidates"), int(rules.staff["candidates"]))
	if data.has("candidates"):
		candidates = offered
	building = Building.new(rules, level)
	var saved := Building.new(rules, level)
	if saved.restore(data.get("areas"), data.get("items")):
		building = saved
		money += saved.removed_value
	else:
		money += building.refund(data.get("areas"), data.get("items"))
	if data.get("pantry") is Dictionary:
		pantry.restore(data["pantry"], building.storage())
	else:
		pantry.fill(building.storage())
	for employee in employees:
		_give_possible_job(employee)


func _read_employees(list: Variant, most: int) -> Array[Employee]:
	var result: Array[Employee] = []
	for item: Variant in list if list is Array else []:
		var employee := Employee.from_data(rules, item)
		if employee != null and result.size() < most:
			result.append(employee)
	return result


static func _number(value: Variant, fallback: float) -> float:
	return value if value is float or value is int else fallback
