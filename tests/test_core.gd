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
	# Guardar y cargar, pasando por texto como en el archivo.
	var saved: Dictionary = JSON.parse_string(JSON.stringify(state.to_data()))
	var loaded := GameState.new(state.rules)
	loaded.restore(saved)
	_check(JSON.stringify(loaded.to_data()) == JSON.stringify(state.to_data()), "se carga lo mismo que se guardó")
	saved["items"][0]["position"] = [99, 99]
	loaded = GameState.new(state.rules)
	loaded.restore(saved)
	_check(loaded.money == 1000.0 and ",".join(loaded.building.areas) == "area_1,area_2", "un local imposible vuelve al del principio y devuelve lo gastado")
	loaded.restore({"money": "x", "day": null, "areas": 3})
	_check(loaded.money == 1000.0 and loaded.day_number == 1, "datos rotos no rompen nada")
	state.money = 0.0
	_check(state.buy_item("furniture_1", Vector2(10, 12)) == null and not state.buy_area("area_4"), "sin dinero no se compra")


## Lo del mostrador se sirve por encima y el cliente se lo lleva a su asiento.
func _test_counter() -> void:
	var rng := RandomNumberGenerator.new()
	var day := Day.new(Building.new(GameRules.from_file()), rng)
	day.rules.products.remove_at(1)
	day.send_to_item(day.building.items[2])
	var seen: Dictionary[int, bool] = {}
	var stood := true
	for i in 1500:
		day.step(0.02)
		for customer in day.customers:
			seen[customer.state] = true
			if customer.state == Customer.State.WAITING:
				stood = stood and not customer.is_seated()
	_check(day.player.position.x < 3.0, "el barril se usa desde dentro de la barra")
	_check(stood and seen.has(Customer.State.CARRYING) and seen.has(Customer.State.CONSUMING), "pide de pie y se lleva la bebida")
	day.clear()


## Las órdenes que da el jugador con un toque.
func _test_orders() -> void:
	var day := Day.new(Building.new(GameRules.from_file()), RandomNumberGenerator.new())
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
	var day := Day.new(building, rng)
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
	var day := Day.new(Building.new(GameRules.from_file()), rng)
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
