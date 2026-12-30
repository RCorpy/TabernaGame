class_name GameState
extends RefCounted
## La partida: dinero, reputación, empleados, día y lo construido. Aquí se compra, y esto es lo que se guarda.

var rules: GameRules
var money: float
## De 0 a 1. Decide cuántos clientes vienen.
var reputation: float
var day_number: int = 1
## Nivel del local, desde 1. No baja nunca.
var level: int = 1
## Días seguidos con la nota que pide el nivel siguiente, si pide nota.
var streak: int = 0
var building: Building
var employees: Array[Employee] = []
## Los que se ofrecen hoy. Cambian cada día.
var candidates: Array[Employee] = []

var _rng := RandomNumberGenerator.new()


func _init(new_rules: GameRules) -> void:
	rules = new_rules
	money = rules.start_money
	reputation = rules.opinion["start_reputation"]
	building = Building.new(rules)
	_rng.randomize()
	_find_candidates()


## Se cierra una jornada y se pagan los sueldos, hasta donde llegue el dinero. True si el local sube de nivel.
func end_day(earned: float, new_reputation: float, grade: float) -> bool:
	money = maxf(money + earned - wages(), 0.0)
	reputation = new_reputation
	day_number += 1
	_find_candidates()
	if is_top_level():
		return false
	if next_reputation() > 0:
		if roundi(reputation * 100.0) < next_reputation():
			return false
	else:
		streak = streak + 1 if roundi(grade * 100.0) >= next_grade() else 0
		if streak < rules.level_days:
			return false
	streak = 0
	level += 1
	return true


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
		employee.job = employee.best_job(employee.skills.keys().filter(building.can_do))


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
	return float(rules.staff["wage_per_skill"]) * employee.total_skill()


## Lo que cuesta cada jornada tener a todos.
func wages() -> float:
	var total := 0.0
	for employee in employees:
		total += wage(employee)
	return total


func is_top_level() -> bool:
	return level >= rules.levels.size()


## Los clientes que se esperan en la próxima jornada. No se enseña: servirá para la publicidad.
func expected_customers() -> int:
	return Opinion.expected_customers(rules, reputation, level)


## La fama que pide el nivel siguiente, de 0 a 100. 0 si lo que pide es nota.
func next_reputation() -> int:
	return int(rules.levels[level - 1].get("next_reputation", 0))


## La nota del día que pide el nivel siguiente, de 0 a 100.
func next_grade() -> int:
	return int(rules.levels[level - 1].get("next_grade", 0))


## True si el local ya tiene el nivel que pide esa zona.
func is_unlocked(area: String) -> bool:
	return level >= int(building.area(area).get("level", 1))


## Las zonas que se abren justo en el nivel de ahora.
func new_areas() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for data: Dictionary in rules.room["areas"]:
		if int(data.get("level", 1)) == level:
			result.append(data)
	return result


## Compra una zona entera. False si no llega el dinero, no toca al local o pide más nivel.
func buy_area(id: String) -> bool:
	var cost: float = building.area(id).get("cost", INF)
	if money < cost or not building.available_areas().has(id) or not is_unlocked(id):
		return false
	money -= cost
	building.add_area(id)
	return true


## Compra un mueble y lo pone en el hueco libre más cercano a ese punto. null si no se puede.
func buy_item(kind: String, near: Vector2) -> PlacedItem:
	var cost: float = rules.kind(kind).get("cost", INF)
	if money < cost:
		return null
	var item := building.place_new(kind, near)
	if item != null:
		money -= cost
	return item


## Sube de nivel un puesto. False si no llega el dinero o ya está al máximo.
func buy_upgrade(item: PlacedItem) -> bool:
	var cost := building.upgrade_cost(item)
	if money < cost:
		return false
	money -= cost
	item.level += 1
	return true


func to_data() -> Dictionary:
	var items: Array[Dictionary] = []
	for item in building.items:
		items.append({"kind": item.kind, "position": [item.position.x, item.position.y], "turn": item.turn, "level": item.level})
	var to_dictionary := func(e: Employee) -> Dictionary: return e.to_data()
	return {"employees": employees.map(to_dictionary), "candidates": candidates.map(to_dictionary), "money": money, "reputation": reputation, "day": day_number, "level": level, "streak": streak, "areas": building.areas, "items": items}


## Recupera una partida guardada. Si lo construido ya no vale con las reglas de ahora,
## se devuelve lo gastado y se vuelve al local del principio.
func restore(data: Dictionary) -> void:
	money = maxf(_number(data.get("money"), money), 0.0)
	reputation = clampf(_number(data.get("reputation"), reputation), 0.0, 1.0)
	day_number = maxi(int(_number(data.get("day"), day_number)), 1)
	level = clampi(int(_number(data.get("level"), level)), 1, rules.levels.size())
	streak = clampi(int(_number(data.get("streak"), streak)), 0, rules.level_days - 1)
	employees = _read_employees(data.get("employees"), max_employees())
	var offered := _read_employees(data.get("candidates"), int(rules.staff["candidates"]))
	if data.has("candidates"):
		candidates = offered
	var saved := Building.new(rules)
	if saved.restore(data.get("areas"), data.get("items")):
		building = saved
		money += saved.removed_value
	else:
		money += building.refund(data.get("areas"), data.get("items"))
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
