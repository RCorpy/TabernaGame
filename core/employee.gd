class_name Employee
extends RefCounted
## Alguien contratado, o que se ofrece. Esto es lo que se guarda; en la jornada lo mueve un Worker.

## La habilidad de andar deprisa. No es de ningún trabajo: vale para todos.
const SPEED := "speed"

## Número para elegir su nombre y su aspecto. El motor no sabe cuáles son.
var variant: int = 0
## Trabajo, o SPEED -> lo bien que se le da, desde 1. Cambia lo rápido que lo hace y la calidad de lo que prepara.
var skills: Dictionary[String, int] = {}
## Trabajo -> tareas hechas desde la última mejora en él.
var experience: Dictionary[String, int] = {}
## El trabajo que tiene asignado. Es lo primero que atiende.
var job: String
## Los trabajos en los que no puede ayudar aunque esté parado. Nunca está el suyo.
var forbidden: Array[String] = []

## El que tenía asignado antes de este, para volver a él. No se guarda.
var _previous_job := ""


## Los trabajos que sabe hacer: todas sus habilidades menos la velocidad.
func jobs() -> Array:
	return skills.keys().filter(func(id: String) -> bool: return id != SPEED)


## Cambia un trabajo: de ayudar a ser el suyo, de ahí a prohibido y otra vez a ayudar.
## Siempre tiene uno: al prohibir el suyo vuelve al de antes, o al que mejor se le dé. "options" son los que se pueden hacer.
func cycle_job(id: String, options: Array) -> void:
	if forbidden.has(id):
		forbidden.erase(id)
	elif id != job:
		_previous_job = job
		job = id
	else:
		var others := options.filter(func(o: String) -> bool: return o != id and not forbidden.has(o))
		if not others.is_empty():
			forbidden.append(id)
			job = _previous_job if others.has(_previous_job) else best_job(others)


## Lo que valen todas sus habilidades juntas: de ahí sale su sueldo.
func total_skill() -> int:
	var total := 0
	for id in skills:
		total += skills[id]
	return total


## El trabajo que mejor se le da, de todos o de esa lista.
func best_job(options: Array = jobs()) -> String:
	var best := ""
	for id: String in options:
		if best.is_empty() or skills[id] > skills[best]:
			best = id
	return best


## Lo rápido que hace un trabajo o, con SPEED, que anda.
func pace(rules: GameRules, in_job: String) -> float:
	return float(rules.staff["pace"]) + float(rules.staff["pace_per_skill"]) * skills.get(in_job, 1)


## Lo que suma a la calidad de lo que prepara en un trabajo.
func quality_bonus(rules: GameRules, in_job: String) -> float:
	return float(rules.staff["quality_per_skill"]) * skills.get(in_job, 1)


## El jugador. No se contrata ni cobra, y solo tiene los trabajos de servir. "data" es lo guardado, si lo hay.
static func manager(rules: GameRules, data: Variant = null) -> Employee:
	var start := int(rules.player["skill"])
	var saved := from_data(rules, data)
	var employee := Employee.new()
	for item in rules.jobs:
		if item.has("products"):
			employee.skills[item["id"]] = start
	employee.skills[SPEED] = start
	for id in employee.skills:
		employee.experience[id] = 0
		if saved != null:
			employee.skills[id] = maxi(saved.skills[id], start)
			employee.experience[id] = saved.experience[id]
	employee.job = employee.best_job()
	return employee


## Una tarea hecha en un trabajo: se aprende de él y de andar.
func practice(in_job: String) -> void:
	for id: String in [in_job, SPEED]:
		experience[id] = experience.get(id, 0) + 1


static func random(rules: GameRules, rng: RandomNumberGenerator, new_variant: int) -> Employee:
	var employee := Employee.new()
	employee.variant = new_variant
	for data in rules.jobs:
		employee.skills[data["id"]] = rng.randi_range(1, int(rules.staff["start_skill_max"]))
		employee.experience[data["id"]] = 0
	employee.skills[SPEED] = rng.randi_range(1, int(rules.staff["start_skill_max"]))
	employee.experience[SPEED] = 0
	employee.job = employee.best_job()
	return employee


func to_data() -> Dictionary:
	return {"variant": variant, "skills": skills, "experience": experience, "job": job, "forbidden": forbidden}


## null si lo guardado no vale. Un trabajo que antes no existía empieza en 1.
static func from_data(rules: GameRules, data: Variant) -> Employee:
	if not data is Dictionary or not data.get("skills") is Dictionary:
		return null
	var employee := Employee.new()
	employee.variant = maxi(_int(data.get("variant")), 0)
	var done: Variant = data.get("experience")
	for item in rules.jobs:
		var id: String = item["id"]
		employee.skills[id] = clampi(_int(data["skills"].get(id)), 1, int(rules.staff["skill_max"]))
		employee.experience[id] = maxi(_int(done.get(id)) if done is Dictionary else 0, 0)
	# De antes de que hubiera velocidad: anda como hacía su mejor trabajo.
	var fast: Variant = data["skills"].get(SPEED)
	employee.skills[SPEED] = clampi(_int(fast), 1, int(rules.staff["skill_max"])) if fast != null else employee.skills[employee.best_job()]
	employee.experience[SPEED] = maxi(_int(done.get(SPEED)) if done is Dictionary else 0, 0)
	employee.job = str(data.get("job"))
	if not employee.jobs().has(employee.job):
		employee.job = employee.best_job()
	var banned: Variant = data.get("forbidden")
	for id: String in employee.jobs():
		if banned is Array and banned.has(id) and id != employee.job:
			employee.forbidden.append(id)
	return employee


static func _int(value: Variant) -> int:
	return int(value) if value is float or value is int else 0
