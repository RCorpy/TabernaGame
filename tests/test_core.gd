extends SceneTree
## Pruebas del motor. Termina con código 1 si algo falla.

var _failed := 0


func _initialize() -> void:
	_test_rules()
	_test_skins_are_complete()
	_test_same_rules_other_skin()
	_test_skin_per_export()
	_test_save()
	_test_room()
	_test_building()
	_test_shopping()
	_test_counter()
	_test_queue()
	_test_opinion()
	_test_decoration()
	_test_levels()
	_test_cleaning()
	_test_jobs()
	_test_employees()
	_test_orders()
	_test_day()
	_test_world_without_models()
	print("Pruebas correctas" if _failed == 0 else "%d fallos" % _failed)
	quit(1 if _failed > 0 else 0)


func _test_rules() -> void:
	var rules := GameRules.from_file()
	_check(rules.errors.is_empty(), "rules.json: %s" % [rules.errors])
	_check(not rules.products.is_empty(), "hay productos")
	var broken := GameRules.from_data({"products": [{"id": "a", "station": "x"}, {"id": "a"}, 3]})
	_check(broken.errors.size() == 3, "avisa de ids repetidos, vacíos y puestos que no existen")


## Cada skin del juego nombra todo lo que hay en las reglas, en todos sus idiomas.
func _test_skins_are_complete() -> void:
	var ids := GameRules.from_file().ids()
	for id in DirAccess.get_directories_at(GameSkin.FOLDER):
		var folder := GameSkin.FOLDER.path_join(id)
		var skin := GameSkin.from_folder(folder)
		_check(not skin.name.is_empty(), "%s tiene nombre" % id)
		for item in ids:
			_check(skin.has_name(item), "%s nombra %s" % [id, item])
		for file in DirAccess.get_files_at(folder.path_join("lang")):
			var lang := JsonFile.read(folder.path_join("lang").path_join(file))
			var original := JsonFile.read(folder.path_join("skin.json"))
			for section: String in ["texts", "names"]:
				_check(lang.get(section, {}).keys() == original.get(section, {}).keys(),
						"%s/%s traduce todo «%s»" % [id, file, section])


func _test_same_rules_other_skin() -> void:
	var tavern := GameSkin.from_folder("res://skins/tavern")
	var other := GameSkin.from_folder("res://tests/skins/other")
	_check(tavern.name_of("product_1") == "Jarra de cerveza", "nombre en la taberna")
	_check(GameSkin.from_folder("res://skins/tavern", "en").name_of("product_1") == "Mug of beer", "traducción")
	_check(other.name_of("product_1") == "Masaje", "nombre en otra skin")
	_check(other.text("money", {"amount": 5}) == "5 €", "texto en otra skin")
	_check(other.name_of("worker_1") == "worker_1", "sin nombre usa el id")
	_check(other.color("text") == GameSkin.DEFAULT_COLORS["text"], "color no válido usa el normal")
	_check(other.image("product_1") == null, "sin imagen no falla")


## Un juego exportado con la etiqueta «spa» usa su propia skin.
func _test_skin_per_export() -> void:
	ProjectSettings.set_setting(GameSkin.SETTING + ".spa", "spa")
	var tagged: Variant = ProjectSettings.get_setting_with_override_and_custom_features(GameSkin.SETTING, ["spa"])
	_check(tagged == "spa", "la etiqueta cambia la skin")
	_check(ProjectSettings.get_setting_with_override(GameSkin.SETTING) == "tavern", "sin etiqueta, la normal")


func _test_save() -> void:
	var path := "user://test_save.json"
	SaveFile.delete(path)
	_check(SaveFile.write(path, {"money": 12.5}), "guarda")
	_check(SaveFile.read(path).get("money") == 12.5, "carga lo guardado")
	SaveFile.delete(path)
	_check(SaveFile.read(path).is_empty(), "borra")


func _test_room() -> void:
	var building := Building.new(GameRules.from_file())
	_check(building.available_areas() == ["area_3", "area_4", "area_5"], "solo se ofrecen zonas pegadas al local")
	_check_room(building, "al empezar")
	building.areas.append("area_4")
	_check_room(building, "ampliado al fondo")
	_check(building.available_areas().size() == 3, "ampliar ofrece zonas nuevas")
	_check(not Room.new(building).path(Vector2(10, 12), Vector2(13, 5)).is_empty(), "se entra en la ampliación")
	building.areas.append("area_3")
	var hidden := Room.new(building).walls().filter(func(w: Dictionary) -> bool:
		return w["cell"] == Vector2i(4, 2) and w["side"] == Vector2i.UP)
	_check(hidden[0]["low"], "una pared que taparía otra sala es baja")


func _check_room(building: Building, when: String) -> void:
	var room := Room.new(building)
	_check(building.is_usable(), "%s: se llega a todo" % when)
	for item in building.items:
		_check(building.fits(item), "%s: %s cabe en su sitio" % [when, item.kind])
		for seat in building.seats(item):
			# Ningún camino pisa nada, tampoco los asientos.
			var walker := Walker.new()
			walker.position = room.entrance()
			walker.go(room.path_to_reach(walker.position, Rect2(seat["position"], Vector2.ZERO), Day.SIT_REACH))
			while not walker.walk(0.05):
				if not room.is_free(walker.position):
					_check(false, "%s: el camino a %s choca en %s" % [when, seat["position"], walker.position])
					break


## Reformar: girar una mesa gira sus asientos, y no se admite lo que no cabe o cierra el paso.
func _test_building() -> void:
	var building := Building.new(GameRules.from_file())
	var table := PlacedItem.new("furniture_1", Vector2(10, 10))
	_check(building.seats(table)[0]["position"].is_equal_approx(Vector2(8.5, 10)), "asiento sin girar")
	table.turn = 1
	_check(building.seats(table)[0]["position"].is_equal_approx(Vector2(10, 8.5)), "asiento girado")
	_check(building.seats(table)[0]["look"].is_equal_approx(Vector2(0, 1)), "el asiento girado mira a la mesa")
	var item := building.items[5]
	item.position = building.items[0].position
	_check(not building.fits(item), "no se puede poner encima de otro")
	item.position = Vector2(16, 14)
	_check(not building.fits(item), "no se puede atravesar la pared")
	item.position = Vector2(10, 18.5)
	_check(building.fits(item) and not building.is_usable(), "no se puede tapar la puerta")
	item.position = Vector2(2, 16)
	_check(not building.fits(item), "las mesas no van en la zona de empleados")
	building.items[3].position = Vector2(8, 16)
	_check(not building.fits(building.items[3]), "la cocina no sale de la zona de empleados")


func _test_shopping() -> void:
	var state := GameState.new(GameRules.from_file())
	state.money = 1000.0
	_check(not state.buy_area("area_9"), "no se compra una zona que no existe")
	_check(state.buy_area("area_3") and state.money == 1000.0 - state.building.area("area_3")["cost"], "comprar una zona cuesta")
	_check(state.buy_area("area_6"), "ahora la esquina ya toca")
	_check(not state.buy_area("area_6"), "no se compra dos veces")
	var item := state.buy_item("furniture_1", Vector2(10, 12))
	_check(item != null and state.building.fits(item) and state.building.is_usable(), "la mesa nueva cae en un sitio válido")
	var keg := state.building.items[2]
	var before := state.money
	_check(state.buy_upgrade(keg) and keg.level == 2 and state.money < before, "mejorar un puesto cuesta")
	_check(state.building.upgrade_cost(state.building.items[0]) == INF, "lo que no tiene niveles no se mejora")
	state.reputation = 0.55
	state.level = 2
	state.streak = 1
	# Guardar y cargar, pasando por texto como en el archivo.
	var saved: Dictionary = JSON.parse_string(JSON.stringify(state.to_data()))
	var loaded := GameState.new(state.rules)
	loaded.restore(saved)
	_check(JSON.stringify(loaded.to_data()) == JSON.stringify(state.to_data()), "se carga lo mismo que se guardó")
	saved["items"][3]["position"] = [99, 99]
	loaded = GameState.new(state.rules)
	loaded.restore(saved)
	_check(is_equal_approx(loaded.money, 1000.0) and ",".join(loaded.building.areas) == "area_1,area_2", "un local imposible vuelve al del principio y devuelve lo gastado")
	loaded.restore({"money": "x", "day": null, "areas": 3})
	_check(loaded.money == 1000.0 and loaded.day_number == 1, "datos rotos no rompen nada")
	state.money = 0.0
	_check(state.buy_item("furniture_1", Vector2(10, 12)) == null and not state.buy_area("area_4"), "sin dinero no se compra")


## Lo del mostrador se sirve por encima y el cliente se lo lleva a su asiento. Con cualquier azar.
func _test_counter() -> void:
	for i in 40:
		var rng := RandomNumberGenerator.new()
		rng.seed = i
		var day := Day.new(Building.new(GameRules.from_file()), rng, 0.3)
		day.rules.products.remove_at(1)
		var bot := TestBot.new(day)
		var seen: Dictionary[int, bool] = {}
		var stood := true
		var inside := true
		for step in 1500:
			bot.think()
			day.step(0.02)
			inside = inside and day.player.position.x < 3.0 if day.player.working else inside
			for customer in day.customers:
				seen[customer.state] = true
				if customer.state == Customer.State.WAITING:
					stood = stood and not customer.is_seated()
		_check(inside, "azar %d: el barril se usa desde dentro de la barra" % i)
		_check(stood and seen.has(Customer.State.CARRYING) and seen.has(Customer.State.CONSUMING),
				"azar %d: pide de pie y se lleva la bebida" % i)
		day.clear()


## Con el mostrador lleno se hace cola, y con la cola llena no se entra. Nadie se salta el camino.
func _test_queue() -> void:
	var state := GameState.new(GameRules.from_file())
	state.money = 1000.0
	state.buy_area("area_3")
	for i in 3:
		_check(state.buy_item("furniture_1", Vector2(15, 14)) != null, "hay sitio para más mesas")
	state.rules.products.remove_at(1)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	var day := Day.new(state.building, rng, 1.0)
	var longest := 0
	var before: Dictionary[Customer, Vector2] = {}
	for i in 9000:
		day.step(0.02)
		longest = maxi(longest, day.queue.size())
		for customer in day.customers:
			if before.has(customer) and before[customer].distance_to(customer.position) > 0.3:
				_check(false, "un cliente salta de %s a %s" % [before[customer], customer.position])
			before[customer] = customer.position
	_check(longest == day.queue_spots.size() and day.turned_away > 0, "se llena la cola y los siguientes se van")
	_check(day.is_finished and day.queue.is_empty(), "la cola se vacía al cerrar")
	day.clear()
	# Una partida anterior con una mesa donde ahora hay cola.
	var data: Dictionary = JSON.parse_string(JSON.stringify(GameState.new(GameRules.from_file()).to_data()))
	data["items"][5]["position"] = [8, 17]
	data["items"][2]["position"] = [4, 14]
	var loaded := GameState.new(GameRules.from_file())
	loaded.restore(data)
	var moved := loaded.building.items[-1]
	_check(loaded.building.is_usable() and moved.position != Vector2(8, 17) and moved.position.distance_to(Vector2(8, 17)) < 4.0, "la mesa que estorba se aparta")
	_check(loaded.building.items[2].position == Vector2(4, 13), "el barril va donde dicen las reglas de ahora")
	moved.position = Vector2(8, 17)
	_check(not loaded.building.leaves_queue_free(moved) and not loaded.building.is_usable(), "no se deja un mueble en la cola")


func _test_opinion() -> void:
	var rules := GameRules.from_file()
	_check(Opinion.speed(rules, 5) > Opinion.speed(rules, 25) and Opinion.speed(rules, 25) > 0.0, "no da igual esperar 5 segundos que 25")
	var perfect := {"speed": 1.0, "quality": 1.0, "ambience": 1.0}
	_check(is_equal_approx(Opinion.satisfaction(rules, perfect), 1.0), "todo bien es un 1")
	for id: String in perfect:
		var worse := perfect.duplicate()
		worse[id] = 0.0
		_check(Opinion.satisfaction(rules, worse) < 1.0, "%s cuenta" % id)
	_check(Opinion.tip(rules, 9, 1.0) > 0.0 and Opinion.tip(rules, 9, 0.5) == 0.0, "solo hay propina si está contento")
	_check(Opinion.arrival_seconds(rules, 0.9) < Opinion.arrival_seconds(rules, 0.1), "con fama vienen más")


## Decorar sube el ambiente, repetir suma igual, lo caro suma más y la suciedad lo estropea.
func _test_decoration() -> void:
	var state := GameState.new(GameRules.from_file())
	state.money = 5000.0
	_check(state.building.decoration() == 0.0, "se empieza sin decorar")
	var gains: Array[float] = []
	for i in 2:
		var before := state.building.decoration()
		_check(state.buy_item("decor_1", Vector2(10, 14)) != null, "se compra un adorno")
		gains.append(state.building.decoration() - before)
	_check(is_equal_approx(gains[0], gains[1]) and gains[1] > 0.0, "repetir un adorno suma lo mismo")
	var decor := state.rules.for_sale().filter(func(f: Dictionary) -> bool: return f.has("decor"))
	for i in range(1, decor.size()):
		_check(decor[i]["cost"] > decor[i - 1]["cost"] and decor[i]["decor"] > decor[i - 1]["decor"], "lo más caro decora más")
	for i in range(2, 6):
		_check(state.buy_item("decor_%d" % i, Vector2(10, 14)) != null, "hay sitio para decor_%d" % i)
	_check(state.building.decoration() == 1.0, "con un adorno de cada se llega al máximo")
	var rules := state.rules
	_check(Opinion.ambience(rules, 1.0, 0.0) == 1.0, "decorado y limpio es un 1")
	_check(Opinion.ambience(rules, 1.0, 1.0) < Opinion.ambience(rules, 0.0, 0.0), "muy sucio, da igual lo decorado")


## Se sube tras varios días buenos seguidos, y no se baja.
func _test_levels() -> void:
	var state := GameState.new(GameRules.from_file())
	var good := state.next_grade() / 100.0
	_check(not state.end_day(0, 0.3, good) and not state.end_day(0, 0.3, good), "dos días buenos no bastan")
	_check(not state.end_day(0, 0.3, good - 0.01) and state.streak == 0, "un día malo pone la cuenta a cero")
	_check(not state.end_day(0, 0.3, good) and not state.end_day(0, 0.3, good) and state.end_day(0, 0.3, good), "tres seguidos suben de nivel")
	_check(state.level == 2 and state.next_grade() / 100.0 > good, "el siguiente nivel pide más")
	state.end_day(0, 0.0, 0.0)
	_check(state.level == 2, "el nivel no baja")
	for i in 50:
		state.end_day(0, 1.0, 1.0)
	_check(state.level == state.rules.levels.size() and state.is_top_level(), "se llega al último nivel y no se pasa")
	for i in range(1, state.rules.levels.size()):
		var before: Dictionary = state.rules.levels[i - 1]
		var after: Dictionary = state.rules.levels[i]
		_check(after["customers"] > before["customers"] and after["stains"] > before["stains"], "cada nivel trae más gente y más manchas")


## Los clientes manchan el suelo, y solo lo limpian los empleados, que llegan a todas las manchas.
func _test_cleaning() -> void:
	for i in 10:
		var dirty := _day_with([], i)
		var clean := _day_with([_employee("job_1", 3)], i)
		var worker := clean.workers[0]
		var most := 0
		var stays := true
		for step in 4000:
			dirty.step(0.02)
			clean.step(0.02)
			stays = stays and dirty.stains.size() >= most
			most = dirty.stains.size()
			if not clean.room.is_free(worker.position):
				_check(false, "azar %d: el empleado pisa algo en %s" % [i, worker.position])
				break
		_check(stays and most > 0, "azar %d: sin nadie que limpie, las manchas se quedan" % i)
		_check(clean.dirt() < dirty.dirt() and worker.employee.experience["job_1"] > 0, "azar %d: el empleado limpia y gana experiencia" % i)
		for step in 9000:
			clean.step(0.02)
			if clean.is_finished:
				break
		dirty.clear()
		clean.clear()


func _day_with(employees: Array[Employee], rng_seed: int) -> Day:
	var rng := RandomNumberGenerator.new()
	rng.seed = rng_seed
	return Day.new(Building.new(GameRules.from_file()), rng, 1.0, 1, employees)


func _employee(job: String, skill: int) -> Employee:
	var employee := Employee.from_data(GameRules.from_file(), {"skills": {job: skill}, "job": job})
	return employee


## Cada trabajo se hace solo, más rápido con más habilidad, y se puede cambiar a media jornada.
func _test_jobs() -> void:
	for data in GameRules.from_file().jobs:
		var job: String = data["id"]
		var done: Array[int] = []
		for skill in [1, 10]:
			var total := 0
			for i in 4:
				var employee := _employee(job, skill)
				var day := _day_with([employee], i)
				for step in 20000:
					day.step(0.02)
					if not day.room.is_free(day.workers[0].position):
						_check(false, "%s: el empleado pisa algo en %s" % [job, day.workers[0].position])
						break
					if day.is_finished:
						break
				_check(day.is_finished, "%s: la jornada termina" % job)
				total += employee.experience[job]
				day.clear()
			done.append(total)
		_check(done[0] > 0 and done[1] > done[0], "%s: con más habilidad hace más %s" % [job, done])
	# Cambiar cada 18 segundos, con las manos llenas o vacías.
	var worker_day := _day_with([_employee("job_2", 5), _employee("job_3", 5)], 1)
	var jobs := worker_day.rules.jobs
	for step in 5900:
		if step % 900 == 0:
			for i in 2:
				worker_day.set_job(worker_day.workers[i], jobs[(step / 900 + i) % jobs.size()]["id"])
		worker_day.step(0.02)
	var used := worker_day.workers[0].employee.experience
	_check(jobs.all(func(j: Dictionary) -> bool: return used[j["id"]] > 0), "tras cambiar de trabajo sigue trabajando: %s" % used)
	worker_day.clear()


func _test_employees() -> void:
	var state := GameState.new(GameRules.from_file())
	_check(state.candidates.size() == int(state.rules.staff["candidates"]), "hay candidatos")
	_check(not state.hire(state.candidates[0]), "sin dinero no se contrata")
	state.money = 1000.0
	var employee := state.candidates[0]
	_check(state.hire(employee) and state.money == 1000.0 - state.hire_cost(employee) and not state.candidates.has(employee), "contratar cuesta")
	_check(not state.hire(state.candidates[0]), "al principio solo cabe uno")
	_check(not state.train(employee, "job_2"), "sin experiencia no mejora")
	var old_wage := state.wage(employee)
	var old_skill := employee.skills["job_2"]
	employee.experience["job_2"] = state.experience_needed(employee, "job_2") + 2
	_check(not state.train(employee, "job_1"), "la experiencia de un trabajo no vale para otro")
	_check(state.train(employee, "job_2") and employee.skills["job_2"] == old_skill + 1 and employee.experience["job_2"] == 2, "mejora y conserva lo que sobra")
	_check(state.wage(employee) > old_wage, "con más habilidad cobra más")
	var before := state.money
	state.end_day(100.0, 0.3, 0.0)
	_check(is_equal_approx(state.money, before + 100.0 - state.wages()), "se paga el sueldo al cerrar")
	var loaded := GameState.new(state.rules)
	loaded.restore(JSON.parse_string(JSON.stringify(state.to_data())))
	_check(loaded.employees.size() == 1 and loaded.employees[0].skills == employee.skills and loaded.employees[0].job == employee.job, "los empleados se guardan")
	_check(loaded.candidates.size() == state.candidates.size() and loaded.candidates[0].skills == state.candidates[0].skills, "los candidatos no cambian al reabrir")
	loaded.restore({"employees": [{"kind": "nadie"}, 3, {"skills": {"job_1": 99.0, "nada": 5}, "job": "x"}]})
	_check(loaded.employees.size() == 1 and loaded.employees[0].skills["job_1"] == 10 and loaded.employees[0].job == "job_1", "los empleados imposibles se corrigen o se descartan")
	state.dismiss(employee)
	_check(state.employees.is_empty() and state.wages() == 0.0, "se puede despedir")
	state.money = 0.0
	state.end_day(0.0, 0.3, 0.0)
	_check(state.money == 0.0, "no se queda a deber")


## Las órdenes que da el jugador con un toque.
func _test_orders() -> void:
	var day := Day.new(Building.new(GameRules.from_file()), RandomNumberGenerator.new(), 0.3)
	_check(day.send_to_item(day.building.items[3]), "va a un puesto")
	for i in 600:
		day.step(0.02)
	_check(", ".join(day.player.carrying) == "product_2", "prepara lo del puesto tocado hasta llenarse")
	_check(day.send_to_point(Vector2(10, 11)), "tocar encima de una mesa acerca al jugador")
	_check(not day.send_to_point(Vector2(1, 1)), "tocar lejos del local no hace nada")
	day.send_to_item(day.building.items[4])
	for i in 400:
		day.step(0.02)
	_check(day.player.carrying.is_empty() and day.player.task == null, "vacía las manos en la papelera")
	day.clear()


func _test_day() -> void:
	# Sin hacer nada no se gana: todos se van enfadados y la jornada termina.
	var idle := _play(1, false)
	_check(idle.is_finished and idle.earned == 0.0 and idle.served == 0 and idle.lost > 0, "sin jugar no hay dinero")
	var total := Vector3.ZERO
	for i in 8:
		var day := _play(i, true)
		_check(day.is_finished and day.served > 0, "la jornada %d termina con clientes atendidos" % i)
		_check(day.spots.all(func(s: Spot) -> bool: return s.is_free()), "todo recogido al cerrar")
		total += Vector3(day.earned, day.served, day.lost) / 8.0
	_check(total.y > total.z * 4.0, "jugando bien se atiende a casi todos")
	print("Media del bot: %.0f de dinero, %.1f atendidos, %.1f perdidos" % [total.x, total.y, total.z])


## Una skin sin modelos se ve con cajas, pero se puede jugar.
func _test_world_without_models() -> void:
	var building := Building.new(GameRules.from_file())
	var world := WorldView.new()
	root.add_child(world)
	world.setup(GameSkin.from_folder("res://tests/skins/other"), building)
	var rng := RandomNumberGenerator.new()
	var day := Day.new(building, rng, 0.3)
	world.show_day(day)
	for i in 600:
		day.step(0.05)
		world.update(0.05)
	_check(world.find_children("*", "MeshInstance3D", true, false).size() > 20, "el local se construye sin modelos")
	day.clear()
	world.free()


func _play(rng_seed: int, with_bot: bool) -> Day:
	var rng := RandomNumberGenerator.new()
	rng.seed = rng_seed
	var day := Day.new(Building.new(GameRules.from_file()), rng, 0.3)
	var bot := TestBot.new(day)
	for i in 20000:
		if day.is_finished:
			break
		if with_bot:
			bot.think()
		day.step(1.0 / 60.0)
	return day


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failed += 1
		printerr("FALLA: ", what)
