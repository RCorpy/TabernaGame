extends SceneTree
## Pruebas del motor. Termina con código 1 si algo falla.

var _failed := 0


func _initialize() -> void:
	var tests: Array[Callable] = [
		_test_rules, _test_skins_are_complete, _test_characters, _test_same_rules_other_skin, _test_skin_per_export, _test_save,
		_test_room, _test_building, _test_shopping, _test_kitchen, _test_queue, _test_opinion, _test_crowd, _test_stock, _test_decoration,
		_test_levels, _test_employees, _test_orders, _test_world_without_models,
		_test_manager, _test_room_behind_seats, _test_counter, _test_cleaning, _test_help, _test_chosen_customer, _test_last_day, _test_two_stations, _test_close_early, _test_language, _test_sounds, _test_menu, _test_scenery, _test_unlocks, _test_offers, _test_second_drink, _test_deliveries, _test_improvers, _test_quality_price, _test_big_team, _test_guests, _test_meat, _test_move, _test_final, _test_throne, _test_stories, _test_forbidden, _test_pantry, _test_pantry_day, _test_kept_stew, _test_front, _test_gift, _test_bigger_kitchen, _test_staff_idle, _test_sell, _test_speed_skill, _test_waiting_spot, _test_no_seat, _test_skill_quality, _test_slots, _test_missing_product, _test_request, _test_many_goods, _test_publicity, _test_jobs, _test_day, _test_first_steps, _test_teach_food, _test_title_font, _test_vibration, _test_wider_stations, _test_rugs, _test_crate_waits, _test_better_tables, _test_station_looks, _test_free_pantry, _test_credits,
	]
	# Con «-- 0 4» hace solo la primera de cuatro partes, para lanzar las cuatro a la vez.
	var args := OS.get_cmdline_user_args()
	var part := int(args[0]) if args.size() == 2 else 0
	var parts := int(args[1]) if args.size() == 2 else 1
	for i in tests.size():
		if i % parts == part:
			tests[i].call()
	print("Pruebas correctas" if _failed == 0 else "%d fallos" % _failed)
	quit(1 if _failed > 0 else 0)


## El último nivel de la primera taberna: después hay que mudarse.
const FIRST_SITE_LEVELS := 10


## Un local con el caldero ya comprado.
func _with_kitchen() -> Building:
	var building := Building.new(GameRules.from_file())
	_add_pot(building)
	return building


func _add_pot(building: Building) -> void:
	building.place_new("station_2", Vector2(3, 1.5))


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


## Nadie se queda sin animación ni con algo invisible en las manos. Hombres y mujeres se turnan, como sus nombres.
func _test_characters() -> void:
	var skin := GameSkin.from_folder("res://skins/tavern")
	var rules := GameRules.from_file()
	var data := skin.characters()
	var players := range(1, rules.sites.size() + 1).map(func(site: int) -> String: return skin.player_file(site))
	var files: Array = players + [data["crier"]] + data["customers"] + data["nobles"] + data["workers"]
	for guest: Dictionary in rules.guests:
		files.append(skin.guest_file(guest["id"]))
		_check(not skin.grip(skin.guest_grip(guest["id"])).is_empty(), "%s lleva lo suyo de alguna manera" % guest["id"])
	for file: String in files:
		_check(skin.scene(file) != null, "está el personaje %s" % file)
	_check(data["workers"].size() % 2 == 0 and data["worker_names"].size() % 2 == 0, "las caras van con los nombres")
	for player: String in players:
		_check(not data["customers"].has(player) and not data["workers"].has(player), "nadie se parece al jugador")
	_check(players[0] != players[1], "al mudarse viste mejor")
	_check(GameSkin.from_folder("res://tests/skins/other").player_file(2) == "", "sin modelo, una caja")
	_test_player_colors(skin, players)
	var library := CharacterView._library(skin)
	for id: String in data["animations"]:
		_check(library.has_animation(id), "animación %s" % id)
	for grip: String in data["grips"]:
		for move in CharacterView.MOVES:
			_check(library.has_animation("%s_%s" % [move, grip]), "%s llevando algo: %s" % [move, grip])
	var legs := NodePath("Rig_Medium/Skeleton3D:upperleg.l")
	var walk := library.get_animation("walk_tray")
	var steps := walk.find_track(legs, Animation.TYPE_ROTATION_3D)
	_check(steps >= 0 and walk.track_get_key_count(steps) > 2, "con la bandeja se siguen moviendo las piernas")
	# Quien llega andando bebe igual que quien ya estaba sentado: la jarra no se le mete en la cara.
	var hands: Array[Quaternion] = []
	for before: String in ["drink", "customer_walk"]:
		var view := CharacterView.new(skin, data["customers"][0])
		root.add_child(view)
		view.play(before)
		view._player.advance(0.4)
		view.play("drink")
		view._player.advance(1.0)
		view._player.seek(2.0, true)
		hands.append(view._skeleton.get_bone_pose_rotation(view._skeleton.find_bone("hand.r")))
		view.free()
	_check(hands[0].is_equal_approx(hands[1]), "la mano no se queda como al andar")
	for product: Dictionary in rules.products:
		var consuming := skin.consuming(product["id"])
		_check(library.has_animation(consuming["animation"]), "%s se toma" % product["id"])
		_check(not skin.model(consuming["hold"] + "_hand").is_empty(), "%s se toma con algo en la mano" % product["id"])
	_check(GameSkin.from_folder("res://tests/skins/other").consuming("product_1") == {"animation": "sit", "hold": ""}, "sin decirlo, solo se sienta")


## El color del jugador se guarda, y tiñe su ropa y nada más.
func _test_player_colors(skin: GameSkin, players: Array) -> void:
	var colors := skin.player_colors()
	_check(colors.size() > 1, "hay colores para elegir")
	_check(skin.player_color("") == colors[0] and skin.player_color("no_existe") == colors[0], "sin elegir, el suyo")
	var state := GameState.new(GameRules.from_file())
	state.manager_color = colors[2]
	var loaded := GameState.new(state.rules)
	loaded.restore(state.to_data())
	_check(loaded.manager_color == colors[2], "se guarda el color")
	loaded.restore({})
	_check(loaded.manager_color == "", "una partida de antes, sin color")
	for file: String in players:
		var view := CharacterView.new(skin, file)
		var mesh: MeshInstance3D = view._meshes[0]
		var original := (mesh.mesh.surface_get_material(0) as BaseMaterial3D).albedo_texture
		view.dye(colors[2])
		var dyed := (mesh.get_active_material(0) as BaseMaterial3D).albedo_texture
		_check(dyed != original, "%s cambia de color" % file)
		var before := original.get_image()
		var after := dyed.get_image()
		var cells: Array[String] = []
		for cell in 32:
			var at := Vector2i(cell % 8, cell / 8) * Vector2i(64, 128) + Vector2i(32, 20)
			if before.get_pixelv(at) != after.get_pixelv(at):
				cells.append(str(cell))
		_check(cells == ["13", "14"], "solo cambia la ropa: %s" % [cells])
		view.dye(colors[0])
		_check((mesh.get_active_material(0) as BaseMaterial3D).albedo_texture == original, "y se puede volver al suyo")
		view.free()
	var other := GameSkin.from_folder("res://tests/skins/other")
	_check(other.player_colors().is_empty() and other.player_color("color_2") == "", "sin colores no se elige")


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
	_check(building.available_areas() == ["area_3", "area_4", "area_8", "area_9", "area_10"], "solo se ofrecen zonas pegadas al local")
	_check_room(building, "al empezar")
	_check_room(_with_kitchen(), "con cocina")
	building.add_area("area_4")
	_check_room(building, "ampliado al fondo")
	_check(building.available_areas().size() == 5, "ampliar ofrece zonas nuevas")
	_check(not Room.new(building).path(Vector2(10, 12), Vector2(13, 5)).is_empty(), "se entra en la ampliación")
	_add_pot(building)
	_check_room(building, "con cocina y ampliado")
	building.add_area("area_3")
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


## El jugador mejora como los empleados, no cobra y se viene en la mudanza.
func _test_manager() -> void:
	var state := GameState.new(GameRules.from_file())
	var me := state.manager
	_check(me.skills.values().all(func(s: int) -> bool: return s == 5) and not me.skills.has("job_1") and state.wages() == 0.0, "empieza con 5, no limpia ni cobra")
	_check(is_equal_approx(me.pace(state.rules, "job_2"), 1.0), "con 5 va al ritmo de siempre")
	var rng := RandomNumberGenerator.new()
	var day := Day.new(_with_kitchen(), rng, 0.5, 1, [], 0.0, {}, null, {}, 0.0, me)
	var bot := TestBot.new(day)
	for i in 20000:
		if day.is_finished:
			break
		bot.think()
		day.step(1.0 / 60.0)
	_check(me.experience[Employee.SPEED] == day.served and day.served > 0, "aprende con cada cliente que sirve")
	_check(day.player.quality > day.building.quality(day.building.station_of("product_1"), 1), "su habilidad sube la calidad")
	day.clear()
	me.experience["job_2"] = 1000
	state.money = 1000.0
	_check(state.train(me, "job_2") and me.skills["job_2"] == 6, "se puede mejorar")
	var loaded := GameState.new(state.rules)
	loaded.restore(JSON.parse_string(JSON.stringify(state.to_data())))
	_check(loaded.manager.skills == me.skills and loaded.manager.experience == me.experience, "se guarda")
	var old := state.to_data()
	old.erase("manager")
	loaded.restore(JSON.parse_string(JSON.stringify(old)))
	_check(loaded.manager.skills["job_2"] == 5, "una partida de antes empieza con 5")
	# Un local que ya no existe se devuelve en oro, y sin tardar.
	var moved := GameState.new(state.rules)
	moved.level = 20
	moved.building = Building.new(state.rules, 20)
	old = JSON.parse_string(JSON.stringify(moved.to_data()))
	for i in 12:
		old["items"].append({"kind": "decor_5", "position": [23.0, 9.0], "turn": 1.0, "level": 1.0})
	var start := Time.get_ticks_msec()
	loaded.restore(old)
	_check(loaded.building.items.size() == moved.building.items.size() and loaded.money == moved.money + 12 * 180.0, "se devuelve lo que ya no vale")
	_check(Time.get_ticks_msec() - start < 5000, "y sin colgarse")
	state.level = FIRST_SITE_LEVELS
	state.can_move = true
	_check(state.move() and state.manager.skills["job_2"] == 6, "lo aprendido se viene en la mudanza")


## Detrás de las sillas se tiene que poder pasar. Por los otros lados las mesas se pueden juntar.
func _test_room_behind_seats() -> void:
	var building := Building.new(GameRules.from_file())
	building.items = building.items.filter(func(i: PlacedItem) -> bool: return building.seats(i).is_empty())
	building.items.append(PlacedItem.new("furniture_1", Vector2(8, 11)))
	for option: Array in [[Vector2(8, 13), 0, true], [Vector2(12.5, 11), 0, false], [Vector2(13, 11), 0, true], [Vector2(11.5, 11), 1, false]]:
		var table := PlacedItem.new("furniture_1", option[0], option[1])
		building.items.append(table)
		_check(building.leaves_seats_free(table) == option[2], "mesa en %s" % option[0])
		building.items.erase(table)


## Reformar: girar una mesa gira sus asientos, y no se admite lo que no cabe o cierra el paso.
func _test_building() -> void:
	var building := Building.new(GameRules.from_file())
	var table := PlacedItem.new("furniture_1", Vector2(10, 10))
	_check(building.seats(table)[0]["position"].is_equal_approx(Vector2(8.5, 10)), "asiento sin girar")
	table.turn = 1
	_check(building.seats(table)[0]["position"].is_equal_approx(Vector2(10, 8.5)), "asiento girado")
	_check(building.seats(table)[0]["look"].is_equal_approx(Vector2(0, 1)), "el asiento girado mira a la mesa")
	var item := building.items[3]
	item.position = building.items[0].position
	_check(not building.fits(item), "no se puede poner encima de otro")
	item.position = Vector2(16, 14)
	_check(not building.fits(item), "no se puede atravesar la pared")
	item.position = Vector2(10, 18.5)
	_check(building.fits(item) and not building.is_usable(), "no se puede tapar la puerta")
	item.position = Vector2(2, 16)
	_check(not building.fits(item), "las mesas no van en la zona de empleados")
	var kitchen := _with_kitchen()
	var stove := kitchen.station_of("product_2")
	stove.position = Vector2(1, 11)
	_check(not kitchen.fits(stove), "el fogón no sale de la cocina, ni siquiera a la barra")


## Sin cocina solo se sirve lo de la barra. La cocina pide nivel, trae el fogón y va aparte de la sala.
func _test_kitchen() -> void:
	var state := GameState.new(GameRules.from_file())
	state.money = 2000.0
	_check(not state.building.can_do("job_3") and state.building.can_do("job_1") and state.building.can_do("job_2"), "sin fogón no hay trabajo de cocina")
	var candidate := state.candidates[0]
	candidate.job = "job_3"
	state.level = 3
	_check(state.hire(candidate) and candidate.job != "job_3", "a quien cocina se le da otro trabajo si no hay cocina")
	state.level = 1
	_check(state.buy_item("station_2", Vector2(14, 14)) == null, "el caldero pide más nivel")
	_check(_orders(state.building).keys() == ["product_1"], "sin cocina nadie pide comida")
	state.level = 2
	var new_pot := state.buy_item("station_2", Vector2(14, 14))
	_check(new_pot != null and new_pot.position == Vector2(3, 1.5) and state.building.can_do("job_3") and state.building.is_usable(), "el caldero va a la cocina y se llega")
	_check(_orders(state.building).size() == 2, "con cocina se pide de todo")
	var room := Room.new(state.building)
	_check(not room.is_free(Vector2(6, 8)) and not room.is_free(Vector2(8, 4)) and room.is_free(Vector2(2, 8)), "la cocina solo se abre a la barra")
	# Guardar y cargar con la cocina, y una partida de cuando la olla estaba en la barra.
	var loaded := GameState.new(state.rules)
	loaded.restore(JSON.parse_string(JSON.stringify(state.to_data())))
	_check(loaded.building.can_do("job_3") and loaded.money == state.money, "la cocina se guarda")
	var old: Dictionary = JSON.parse_string(JSON.stringify(GameState.new(state.rules).to_data()))
	old["money"] = 100.0
	# También de cuando había papelera.
	old["items"].append({"kind": "bin", "position": [0.5, 19.5], "turn": 0.0, "level": 1.0})
	old["items"].insert(3, {"kind": "station_2", "position": [1.0, 11.0], "turn": 0.0, "level": 2.0})
	loaded = GameState.new(state.rules)
	loaded.restore(old)
	_check(loaded.building.can_do("job_3") and loaded.building.station_of("product_2").level == 2 and loaded.building.is_usable(), "la olla antigua pasa a la cocina")


## La jornada dura según los clientes que vengan, y vienen todos los anunciados.
func _test_crowd() -> void:
	var rules := GameRules.from_file()
	var times: Array[float] = []
	for level: int in [1, 5]:
		var rng := RandomNumberGenerator.new()
		rng.seed = level
		var state := GameState.new(rules)
		state.level = level
		var day := Day.new(state.building, rng, state.reputation, level)
		var bot := TestBot.new(day)
		var time := 0.0
		var before := day.remaining()
		_check(before == 1.0, "la barra empieza llena")
		while not day.is_finished and time < 600.0:
			bot.think()
			day.step(0.02)
			time += 0.02
			_check(day.remaining() <= before, "la barra solo baja")
			before = day.remaining()
		_check(absf(day.total_customers - state.expected_customers()) <= ceilf(state.expected_customers() * 0.1), "vienen más o menos los anunciados")
		_check(day.served + day.lost + day.turned_away == day.total_customers, "cada cliente cuenta una vez")
		times.append(time)
	_check(times[1] > times[0] * 1.5, "con más clientes la jornada dura más: %s" % [times])


## Los puestos se gastan por raciones y hay que llenarlos. Lo que se deja a medias no se pierde.
func _test_stock() -> void:
	var day := _day_with([], 1)
	var pot := day.building.station_of("product_2")
	var keg := day.building.station_of("product_1")
	_check(day.stocks[pot].is_empty() and day.stocks[keg].left == day.stocks[keg].most, "la olla empieza vacía y el barril, lleno")
	var cook := Worker.new(day.rules.player, Vector2.ZERO)
	_check(not day.prepare(cook, "product_2", 5.0) and day.stocks[pot].progress > 0.0, "guisar lleva su tiempo")
	var helper := Worker.new(day.rules.player, Vector2.ZERO)
	var before := day.stocks[pot].progress
	day.prepare(helper, "product_2", 5.0)
	_check(day.stocks[pot].progress > before, "otro puede seguir con lo que está a medias")
	day.prepare(cook, "product_2", 100.0)
	_check(day.stocks[pot].left == day.stocks[pot].most and cook.carrying.is_empty(), "al terminar hay un puchero entero")
	for i in day.stocks[pot].most:
		_check(day.prepare(cook, "product_2", 100.0), "llenar un plato gasta una ración")
	_check(day.stocks[pot].is_empty() and cook.carrying.size() == 1, "salen justo las raciones que caben, y se lleva solo una")
	day.player.carrying.append("product_2")
	day.stocks[keg].left = 0
	day.send_to_item(keg)
	for i in 600:
		day.step(0.02)
	_check(day.stocks[keg].left == day.stocks[keg].most and ", ".join(day.player.carrying) == "product_2", "se cambia el barril sin perder lo que se lleva")
	day.clear()


## Lo que se pide en una jornada.
func _orders(building: Building) -> Dictionary[String, bool]:
	var rng := RandomNumberGenerator.new()
	rng.seed = 2
	var day := Day.new(building, rng, 1.0)
	var seen: Dictionary[String, bool] = {}
	for i in 3000:
		day.step(0.04)
		for customer in day.customers:
			seen[customer.product] = true
	day.clear()
	return seen


func _test_shopping() -> void:
	var state := GameState.new(GameRules.from_file())
	state.money = 1000.0
	_check(not state.buy_area("area_9"), "no se compra una zona que no existe")
	var lands: Array = state.building.site["land_costs"]
	var kitchen := state.building.area_cost("area_8")
	_check(state.buy_area("area_3") and state.money == 1000.0 - lands[0], "comprar una zona cuesta")
	_check(state.building.area_cost("area_6") == lands[1] and lands[1] > lands[0] and lands[2] > lands[1], "la siguiente es más cara")
	_check(state.building.area_cost("area_8") == kitchen, "ampliar la cocina tiene su precio")
	_check(state.buy_area("area_6") and state.money == 1000.0 - lands[0] - lands[1], "ahora la esquina ya toca")
	_check(Building.new(state.rules).refund(["area_3", "area_8", "area_6"], []) == lands[0] + lands[1] + kitchen, "se devuelve lo que costaron")
	_check(not state.buy_area("area_6"), "no se compra dos veces")
	var item := state.buy_item("furniture_1", Vector2(10, 12))
	_check(item != null and state.building.fits(item) and state.building.is_usable(), "la mesa nueva cae en un sitio válido")
	var keg := state.building.items[2]
	var before := state.money
	_check(state.buy_upgrade(keg) and keg.level == 2 and state.money < before, "mejorar un puesto cuesta")
	_check(state.building.upgrade_cost(state.building.items[0]) == INF, "lo que no tiene niveles no se mejora")
	state.reputation = 0.55
	state.level = 4
	state.rules.levels[3]["days"] = 3
	state.streak = 1
	# Guardar y cargar, pasando por texto como en el archivo.
	var saved: Dictionary = JSON.parse_string(JSON.stringify(state.to_data()))
	var loaded := GameState.new(state.rules)
	loaded.restore(saved)
	_check(JSON.stringify(loaded.to_data()) == JSON.stringify(state.to_data()), "se carga lo mismo que se guardó")
	saved["items"][3]["position"] = [99, 99]
	loaded = GameState.new(state.rules)
	loaded.restore(saved)
	_check(is_equal_approx(loaded.money, 1000.0) and ",".join(loaded.building.areas) == "area_1,area_2,area_5,area_7", "un local imposible vuelve al del principio y devuelve lo gastado")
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
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	var day := Day.new(state.building, rng, 1.0, 5)
	var longest := 0
	var before: Dictionary[Customer, Vector2] = {}
	for i in 20000:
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
	data["items"][4]["position"] = [8, 17]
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
	_check(Opinion.expected_customers(rules, 0.9, 1) > Opinion.expected_customers(rules, 0.1, 1), "con fama vienen más")


## Decorar sube el ambiente, repetir suma igual, lo caro suma más y la suciedad lo estropea.
func _test_decoration() -> void:
	var state := GameState.new(GameRules.from_file())
	state.money = 5000.0
	_check(state.building.decoration(5) == 0.0, "se empieza sin decorar")
	var gains: Array[float] = []
	for i in 2:
		var before := state.building.decoration(5)
		_check(state.buy_item("decor_1", Vector2(10, 14)) != null, "se compra un adorno")
		gains.append(state.building.decoration(5) - before)
	_check(is_equal_approx(gains[0], gains[1]) and gains[1] > 0.0, "repetir un adorno suma lo mismo")
	var decor := state.rules.for_sale().filter(func(f: Dictionary) -> bool: return f.has("decor"))
	for i in range(1, decor.size()):
		_check(decor[i]["cost"] > decor[i - 1]["cost"] and decor[i]["decor"] > decor[i - 1]["decor"], "lo más caro decora más")
	for i in range(2, 6):
		_check(state.buy_item("decor_%d" % i, Vector2(10, 14)) != null, "hay sitio para decor_%d" % i)
	_check(state.building.decoration(5) == 1.0, "con un adorno de cada se llega al máximo")
	_check(state.building.decoration(3) == 1.0 and state.building.decoration(6) < 1.0, "lo que basta en un nivel se queda corto en otro")
	for i in range(1, state.rules.levels.size()):
		if state.rules.site_index(i) != state.rules.site_index(i + 1):
			continue
		_check(state.rules.levels[i]["decor"] > state.rules.levels[i - 1]["decor"], "cada nivel espera más decoración")
	var rules := state.rules
	_check(Opinion.ambience(rules, 1.0, 0.0) == 1.0, "decorado y limpio es un 1")
	_check(Opinion.ambience(rules, 1.0, 1.0) < Opinion.ambience(rules, 0.0, 0.0), "muy sucio, da igual lo decorado")


## Se sube tras varios días buenos seguidos, y no se baja.
func _test_levels() -> void:
	var state := GameState.new(GameRules.from_file())
	_check(state.rules.levels.slice(0, -1).all(func(l: Dictionary) -> bool: return not l.has("days")), "para subir basta con llegar a la fama")
	# Un nivel podría pedir mantenerla: se prueba con el cuarto.
	state.rules.levels[3]["days"] = 3
	while state.level_days() == 1:
		var level := state.level
		var goal := state.next_reputation() / 100.0
		_check(not state.end_day(0, goal - 0.01, 1.0), "sin fama suficiente no se sube del %d" % level)
		_check(state.end_day(0, goal, 0.0) and state.level == level + 1, "con la fama del nivel %d se sube ese mismo día" % level)
	_check(state.level == 4, "los tres primeros niveles se suben el mismo día")
	# Cuenta la fama con la que se acaba, aunque la nota del día haya sido mala.
	var good := state.next_reputation() / 100.0
	_check(not state.end_day(0, good, 0.0) and not state.end_day(0, good, 0.0), "dos días no bastan")
	_check(not state.end_day(0, good - 0.01, 1.0) and state.streak == 0, "acabar con menos fama pone la cuenta a cero")
	_check(not state.end_day(0, good, 0.0) and not state.end_day(0, good, 0.0), "se vuelve a contar")
	state.end_day(0, good, GameState.NO_GRADE)
	_check(state.level == 4 and state.streak == 2, "un día vacío ni suma ni corta")
	_check(state.end_day(0, good, 0.0), "tres seguidos suben de nivel")
	state.end_day(0, 0.0, 0.0)
	_check(state.level == 5, "el nivel no baja")
	for i in 50:
		state.end_day(0, 1.0, 1.0)
	_check(state.level == FIRST_SITE_LEVELS and state.can_move, "sin mudarse no se pasa del 10")
	state.move()
	for i in 50:
		state.end_day(0, 1.0, 1.0)
	_check(state.level == state.rules.levels.size() and state.is_top_level(), "se llega al último nivel y no se pasa")
	for i in range(1, state.rules.levels.size()):
		if state.rules.site_index(i) != state.rules.site_index(i + 1):
			continue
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
			if not worker.entering and not clean.room.is_free(worker.position):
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


func _day_with(employees: Array[Employee], rng_seed: int, level := 1) -> Day:
	var rng := RandomNumberGenerator.new()
	rng.seed = rng_seed
	return Day.new(_with_kitchen(), rng, 1.0, level, employees)


func _employee(job: String, skill: int) -> Employee:
	var employee := Employee.from_data(GameRules.from_file(), {"skills": {job: skill}, "job": job})
	return employee


## Cada trabajo se hace solo, más rápido con más habilidad, y los tres se hacen.
func _test_jobs() -> void:
	for data in GameRules.from_file().jobs:
		var job: String = data["id"]
		# Segundos ocupado por cada tarea terminada.
		var pace: Array[float] = []
		for skill in [1, 10]:
			var total := 0
			var busy := 0.0
			for i in 4:
				var employee := _employee(job, skill)
				var day := _day_with([employee], i, 5)
				for step in 50000:
					day.step(0.02)
					var busy_now := day.workers[0].is_walking() or day.workers[0].working
					if busy_now and day.workers[0].job == job and not day.workers[0].is_idle():
						busy += 0.02
					if not day.workers[0].entering and not day.room.is_free(day.workers[0].position):
						_check(false, "%s: el empleado pisa algo en %s" % [job, day.workers[0].position])
						break
					if day.is_finished:
						break
				_check(day.is_finished, "%s: la jornada termina" % job)
				total += employee.experience[job]
				day.clear()
			_check(total > 0, "%s: hace su trabajo" % job)
			pace.append(busy / maxi(total, 1))
		_check(pace[1] < pace[0] * 0.7, "%s: con más habilidad tarda bastante menos %s" % [job, pace])
		print("%s: %.1f segundos por tarea con habilidad 1 y %.1f con 10" % [job, pace[0], pace[1]])


## Al llevar algo a un cliente no se lo queda otro que quiera lo mismo y esté de camino.
func _test_chosen_customer() -> void:
	for is_player: bool in [true, false]:
		var team: Array[Employee] = []
		if not is_player:
			team.append(_employee("job_3", 5))
		var day := _day_with(team, 1)
		var person := day.player if is_player else day.workers[0]
		# Dos clientes sentados que quieren lo mismo. Se sale pegado al que no se ha elegido.
		var pair: Array[Customer] = []
		for spot in [day.spots[0], day.spots[-1]]:
			var customer := Customer.new()
			customer.spot = spot
			spot.customer = customer
			customer.product = "product_2"
			customer.state = Customer.State.WAITING
			customer.position = spot.position
			customer.time_left = 1000.0
			day.customers.append(customer)
			pair.append(customer)
		person.position = day.room.path_to_reach(day.room.entrance(), Rect2(pair[0].spot.position, Vector2.ZERO), Day.SPOT_REACH)[-1]
		person.drop_task()
		person.carrying.assign(["product_2"])
		if is_player:
			day.send_to_spot(pair[1].spot)
		else:
			person.customer = pair[1]
			person.go(day.room.path_to_reach(person.position, Rect2(pair[1].spot.position, Vector2.ZERO), Day.SPOT_REACH))
		for i in 400:
			day.step(0.02)
			if pair[1].state == Customer.State.CONSUMING:
				break
		_check(pair[0].state == Customer.State.WAITING and pair[1].state == Customer.State.CONSUMING,
				"se sirve al elegido, no al que está de camino (jugador: %s)" % is_player)
		day.clear()


## Con dos calderos se reparten el trabajo, y cada ración sale del suyo.
func _test_two_stations() -> void:
	var state := GameState.new(GameRules.from_file())
	state.money = 5000.0
	state.level = FIRST_SITE_LEVELS
	# Esta taberna solo deja uno, pero el motor sirve para más.
	state.rules.kind("station_2")["most"] = 5
	state.buy_item("station_2", Vector2(3, 5))
	var second := state.buy_item("station_2", Vector2(3, 5))
	_check(second != null and state.building.is_usable(), "en la cocina cabe otro caldero")
	state.level = 1
	_check(not state.is_for_sale("station_2"), "otro caldero pide más nivel")
	state.level = FIRST_SITE_LEVELS
	state.buy_upgrade(second)
	var loaded := GameState.new(state.rules)
	loaded.restore(JSON.parse_string(JSON.stringify(state.to_data())))
	_check(loaded.building.stations_of("product_2").size() == 2 and loaded.money == state.money, "los dos calderos se guardan")
	while state.is_for_sale("station_2") and state.buy_item("station_2", Vector2(3, 5)) != null:
		pass
	_check(state.building.stations_of("product_2").size() <= int(state.rules.kind("station_2")["most"]), "no se pasa del máximo")
	var team: Array[Employee] = [_employee("job_3", 5), _employee("job_3", 5)]
	var day := Day.new(loaded.building, RandomNumberGenerator.new(), 0.5, 5, team)
	var first := loaded.building.station_of("product_2")
	second = loaded.building.stations_of("product_2")[1]
	_check(day.stocks[second].most > day.stocks[first].most, "el mejorado hace más raciones")
	while day.workers.any(func(w: Worker) -> bool: return w.is_idle()):
		day.step(0.02)
	_check(day.workers[0].task != day.workers[1].task and day.workers[1].task != null, "cada cocinero va a un caldero")
	for i in 1500:
		day.step(0.02)
	_check(not day.stocks[first].is_empty() or not day.stocks[second].is_empty(), "se guisa")
	var cook := Worker.new(day.rules.player, second.position)
	cook.task = second
	day.stocks[second].left = 1
	var other := day.stocks[first].left
	day.prepare(cook, "product_2", 100.0)
	_check(day.stocks[second].left == 0 and day.stocks[first].left == other and cook.quality > 0.4, "la ración sale de su caldero y lleva su calidad")
	day.clear()


## Cerrar antes no deja entrar a nadie más. Terminar ya cobra a los servidos y pierde a los que esperan.
func _test_close_early() -> void:
	var day := _day_with([], 2)
	while not day.customers.any(func(c: Customer) -> bool: return c.state == Customer.State.WAITING):
		day.step(0.02)
	day.close_early()
	var arrived := day.arrived
	for i in 6000:
		day.step(0.02)
	_check(day.is_finished and day.is_cut and day.arrived == arrived and day.remaining() == 0.0, "con la puerta cerrada no viene nadie más")
	day.clear()
	# Un día cortado no sube de nivel, ni trae la carta, ni vale para el encargo final.
	var state := GameState.new(GameRules.from_file())
	_check(not state.end_day(0.0, 1.0, 1.0, false, true) and state.level == 1, "cortando el día no se sube")
	_check(state.end_day(0.0, 1.0, 1.0) and state.level == 2, "y al siguiente, sí")
	state.level = FIRST_SITE_LEVELS
	state.end_day(0.0, 1.0, 1.0, false, true)
	_check(not state.can_move, "ni llega la carta")
	state.level = state.rules.levels.size()
	state.building = Building.new(state.rules, state.level)
	state.end_day(0.0, 1.0, 1.0)
	state.end_day(0.0, 1.0, 1.0, false, true)
	_check(state.streak == 1, "ni suma ni corta la cuenta")
	state.end_day(0.0, 1.0, 1.0)
	state.is_accepted = true
	state.end_day(0.0, 1.0, 1.0, true, true)
	_check(state.is_complete and state.streak == 0, "el encargo final entregado vale aunque se cierre antes")
	state.is_complete = false
	state.end_day(0.0, 1.0, 1.0)
	state.end_day(0.0, 0.0, 1.0, false, true)
	_check(state.streak == 0, "cortar no salva la cuenta si falta fama")


## La flecha del primer día: el puesto, luego el cliente y, servido uno, ninguna.
func _test_first_steps() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var day := Day.new(Building.new(GameRules.from_file()), rng, 0.3)
	var steps := FirstSteps.new(day, null, null, ["product_1"] as Array[String])
	_check(steps.goal() == null, "sin clientes no señala nada")
	var bot := TestBot.new(day)
	var seen: Array = []
	var served := [0]
	day.customer_served.connect(func(_customer: Customer, _by_player: bool) -> void: served[0] += 1)
	for i in 2000:
		var goal: Variant = steps.goal()
		var kind := "none" if goal == null else "customer" if goal is Customer else "station"
		if seen.is_empty() or seen.back() != kind:
			seen.append(kind)
		if served[0] > 0:
			break
		bot.think()
		day.step(0.05)
	_check(served[0] == 1, "se sirve al primero")
	_check(seen.slice(0, 4) == ["none", "station", "none", "customer"], "señala el puesto y después al cliente: %s" % [seen])
	_check(steps.is_queued_for_deletion(), "al servir a uno, la flecha se va")
	day.clear()


## Con la cocina recién comprada, la flecha enseña también a guisar y a llevar el plato.
func _test_teach_food() -> void:
	var state := GameState.new(GameRules.from_file())
	_check(state.products_to_teach() == ["product_1", "product_2"], "al principio hay que enseñar los dos: %s" % [state.products_to_teach()])
	state.learn("product_1")
	state.level = 2
	state.building = Building.new(state.rules, 2)
	state.money = 29.0
	_check(state.station_to_teach() == "", "sin oro no se señala el caldero")
	state.money = 30.0
	_check(state.station_to_teach() == "station_2" and state.buy_item("station_2", Vector2(3, 5)) != null and state.station_to_teach() == "", "se señala hasta comprarla")
	var loaded := GameState.new(state.rules)
	loaded.restore(JSON.parse_string(JSON.stringify(state.to_data())))
	_check(loaded.products_to_teach() == ["product_2"], "se recuerda lo aprendido")
	loaded.restore({"learned": [3, "x", "product_1", "product_1"]})
	_check(loaded.learned == ["product_1"], "lo que no vale no se carga")
	state.level = 4
	_check(state.products_to_teach().is_empty(), "más adelante ya no se enseña")
	state.level = 2
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var day := Day.new(state.building, rng, 0.4, 2)
	var steps := FirstSteps.new(day, null, null, state.products_to_teach())
	var station: PlacedItem = state.building.station_of("product_2")
	var seen: Array = []
	# Hace solo lo que dice la flecha.
	for i in 4000:
		if steps.is_queued_for_deletion() or day.is_finished:
			break
		var goal: Variant = steps.goal()
		if goal != null and not day.player.is_walking():
			if goal is Customer:
				_check(goal.product == "product_2", "solo señala a quien quiere comida")
				day.send_to_spot(goal.waiting_at())
			else:
				_check(goal == station, "señala el caldero")
				day.send_to_item(goal)
			if seen.is_empty() or seen.back() != (goal is Customer):
				seen.append(goal is Customer)
		day.step(0.05)
	_check(seen == [false, true] and steps.products.is_empty(), "siguiendo la flecha se sirve un plato: %s" % [seen])
	day.clear()


## La vibración viene puesta y se recuerda si se quita.
func _test_vibration() -> void:
	_check(Settings.vibrates(), "al principio vibra")
	Settings.set_vibrates(false)
	_check(not Settings.vibrates(), "se quita")
	Settings.set_vibrates(true)
	_check(Settings.vibrates(), "y se vuelve a poner")


## La letra de los títulos tiene todo lo que se escribe en todos los idiomas, y una skin sin ella usa la de siempre.
func _test_title_font() -> void:
	var skin := GameSkin.from_folder("res://skins/tavern")
	var font := skin.title_font()
	_check(font != ThemeDB.fallback_font, "la taberna trae su letra")
	var missing := ""
	for file in ["skin.json", "lang/en.json"]:
		var texts: Dictionary = JsonFile.read("res://skins/tavern".path_join(file)).get("texts", {})
		# «41 → 46» va siempre con la letra de leer.
		texts.erase("change")
		for letter: String in JSON.stringify(texts):
			if letter.unicode_at(0) > 32 and not font.has_char(letter.unicode_at(0)) and not missing.contains(letter):
				missing += letter
	_check(missing.is_empty(), "no falta ninguna letra: %s" % missing)
	_check(GameSkin.from_folder("res://tests/skins/other").title_font() == ThemeDB.fallback_font, "sin letra propia, la de siempre")


## Los créditos nombran a todos y las licencias están en su archivo.
func _test_credits() -> void:
	var skin := GameSkin.from_folder("res://skins/tavern")
	_check(skin.credits().size() >= 5, "hay créditos")
	for section in skin.credits():
		_check(skin.text(section["title"]) != section["title"] and not section["lines"].is_empty(), "se lee %s" % section["title"])
	_check(skin.licenses().size() == 2, "una licencia por letra")
	for entry in skin.licenses():
		_check(FileAccess.get_file_as_string(entry["file"]).contains("SIL OPEN FONT LICENSE"), "está %s" % entry["title"])
	_check(GameSkin.from_folder("res://tests/skins/other").credits().is_empty(), "sin créditos no falla")


## La portada del menú: están todas sus piezas y personajes, y la skin a medias también vale.
func _test_menu() -> void:
	var skin := GameSkin.from_folder("res://skins/tavern")
	var menu := skin.menu()
	_check(skin.menu_parts().size() == menu["pieces"].size(), "no falta ninguna pieza")
	# El que corre es el jugador: no dice quién es.
	for person: Dictionary in menu["people"]:
		_check(skin.scene(person["file"]) != null, "existe %s" % person["file"])
	var stage := MenuStage.new()
	root.add_child(stage)
	stage.setup(skin, 1, "")
	var before := stage._runner
	stage.dress(2, skin.player_colors()[1])
	_check(stage._runner != before and stage._runner.held() == before.held(), "cambia de traje sin soltar lo que lleva")
	stage.free()
	_check(menu["runner"]["stops"].size() > 1, "el tabernero tiene a dónde ir")
	_check(GameSkin.from_folder("res://tests/skins/other").menu_parts().is_empty(), "sin portada no falla")


## No falta ningún archivo de sonido, y una skin sin sonidos no falla.
func _test_sounds() -> void:
	var skin := GameSkin.from_folder("res://skins/tavern")
	var data := JsonFile.read("res://skins/tavern/skin.json")
	for id: String in data["sounds"]:
		for file: String in data["sounds"][id]["files"]:
			_check(ResourceLoader.exists("res://skins/tavern/sounds/" + file), "existe el sonido %s" % file)
		_check(skin.sound(id) != null, "suena %s" % id)
	for station in GameRules.from_file().stations:
		_check(data["sounds"].has("work_" + str(station["id"])), "suena %s al usarlo" % station["id"])
	for job in GameRules.from_file().jobs:
		if job["task"] == "serve":
			_check(data["sounds"].has("serve_" + str(job["id"])), "suena servir con %s" % job["id"])
	for id: String in data["music"]:
		_check(skin.music(id).size() == data["music"][id].size(), "no falta música en %s" % id)
	var other := GameSkin.from_folder("res://tests/skins/other")
	_check(other.sound("coin") == null and other.music("day").is_empty(), "sin sonidos no falla")


## Cambiar de idioma a mitad cambia los textos, y se puede volver.
func _test_language() -> void:
	var skin := GameSkin.from_folder("res://skins/tavern", "en")
	_check(skin.text("pause") == "Paused", "empieza en inglés")
	skin.set_language("es")
	_check(skin.text("pause") == "Pausa" and skin.name_of("job_2") == "Bebidas", "pasa a español")
	skin.set_language("en")
	_check(skin.text("pause") == "Paused" and skin.languages.size() == 2, "y vuelve")


## Cada uno de los primeros niveles trae algo nuevo, y la skin lo explica.
func _test_unlocks() -> void:
	var state := GameState.new(GameRules.from_file())
	var skin := GameSkin.from_folder("res://skins/tavern")
	_check(state.max_employees() == 0 and not state.has_unlocked("staff"), "al empezar no hay empleados")
	for data: Dictionary in state.rules.levels:
		var id: String = data.get("unlock", "")
		if not id.is_empty():
			_check(not skin.text("unlock_" + id).is_empty() and skin.text("unlock_%s_title" % id) != "!", "la skin explica %s" % id)
			_check(id in ["staff", "publicity", "request", "team", "pantry", "guests"] or state.rules.is_station(id), "%s existe" % id)
	state.level = 3
	_check(state.has_unlocked("staff") and state.has_unlocked("station_2") and not state.has_unlocked("publicity"), "se abre por orden")


## Los encargos salen a partir de su nivel, se aceptan, se guardan y duran una jornada.
func _test_offers() -> void:
	var state := GameState.new(GameRules.from_file())
	for i in 30:
		state.end_day(0.0, 0.0, 0.0)
		_check(state.offer.is_empty(), "sin el nivel no hay encargos")
	state.level = FIRST_SITE_LEVELS
	var seen := 0
	for i in 60:
		state.end_day(0.0, 0.5, 0.0)
		if not state.offer.is_empty():
			seen += 1
			_check(state.building.station_of(state.rules.request(state.offer)["product"]) != null, "solo se encarga lo que se puede preparar")
	_check(seen > 10 and seen < 50, "salen a veces: %d de 60" % seen)
	_check(state.accepted_request().is_empty(), "sin aceptar no hay encargo")
	state.offer = "request_1"
	state.is_accepted = true
	var loaded := GameState.new(state.rules)
	loaded.restore(JSON.parse_string(JSON.stringify(state.to_data())))
	_check(loaded.accepted_request().get("id") == "request_1", "el encargo aceptado se guarda")
	loaded.restore({"offer": "nada", "accepted": true})
	_check(loaded.accepted_request().is_empty(), "un encargo inventado no vale")
	state.end_day(0.0, 0.5, 0.0)
	_check(not state.is_accepted, "vale para una jornada")


## La caja se llena entre el jugador y quien esté parado. Entero, da oro y fama; a medias, quita fama.
func _test_request() -> void:
	var rules := GameRules.from_file()
	var data := {"id": "x", "product": "product_1", "count": 2, "reward": 50, "reputation": 0.05}
	var rng := RandomNumberGenerator.new()
	var day := Day.new(_with_kitchen(), rng, 0.5, 1, [], 0.0, data)
	var before := day.earned
	for i in 2:
		day.player.carrying.assign(["product_1"])
		_check(day.send_to_item(day.crate), "se llega a la caja")
		for step in 200:
			day._step_player(0.02)
	_check(day.request_left == 0 and day.earned == before + 50.0 and is_equal_approx(day.reputation, 0.55), "completo da oro y fama")
	day.player.carrying.assign(["product_1"])
	day.fill_crate(day.player)
	_check(day.earned == before + 50.0 and day.player.carrying.size() == 1, "no se cobra dos veces ni se tira lo que sobra")
	day.clear()
	day = Day.new(_with_kitchen(), rng, 0.5, 1, [], 0.0, data)
	day.clear()
	day._finish()
	_check(is_equal_approx(day.reputation, 0.5 - rules.requests_fail), "sin acabarlo se pierde fama")
	day.clear()
	for request in rules.requests:
		var team: Array[Employee] = [_employee("job_2", 5), _employee("job_3", 5)]
		var building := _with_kitchen()
		var goods := GameRules.goods_of(request)
		for id in goods:
			if building.station_of(id) == null:
				building.place_new(rules.product(id)["station"], Vector2(1, 17))
		day = Day.new(building, rng, 0.5, 1, team, 0.0, request)
		for step in 9000:
			day.step(0.02)
			if day.is_finished:
				break
		_check(day.request_left < goods.values().reduce(func(a: int, b: int) -> int: return a + b) and day.served > 0, "%s: los empleados parados ayudan y se atiende a la gente" % request["id"])
		day.clear()


## Cada mejora de un puesto se ve: cambian sus piezas, esté lleno o vacío, y nunca se queda sin ninguna.
func _test_station_looks() -> void:
	var skin := GameSkin.from_folder("res://skins/tavern")
	for station in GameRules.from_file().stations:
		for id: String in [station["id"], station["id"] + "_empty"]:
			var seen: Array[int] = []
			for level in range(1, station["levels"].size() + 1):
				var model := ModelBuilder.build(skin, id, Vector3.ONE, {}, level)
				seen.append(model.get_child_count())
				model.free()
			_check(seen[0] > 0 and seen[0] <= seen[1] and seen[1] <= seen[2] and (seen[0] < seen[2]), "%s gana cosas al mejorar: %s" % [id, seen])


## Mejorar una mesa da decoración, pide nivel y se recupera una parte al venderla.
func _test_better_tables() -> void:
	var state := GameState.new(GameRules.from_file())
	state.money = 1000.0
	var table := state.building.items.filter(func(i: PlacedItem) -> bool: return i.kind == "furniture_1")[0] as PlacedItem
	_check(not state.can_upgrade(table) and not state.buy_upgrade(table) and state.money == 1000.0, "al empezar no se puede")
	state.level = 4
	var before := state.building.decoration(4)
	var price := state.sell_price(table)
	var cost := state.building.upgrade_cost(table)
	var expected := before + 1.2 / float(state.rules.levels[3]["decor"])
	_check(state.buy_upgrade(table) and state.money == 1000.0 - cost, "cuesta lo que pone")
	_check(state.building.decoration(4) > before and is_equal_approx(state.building.decoration(4), expected), "decora lo que dicen las reglas")
	_check(state.building.seats(table).size() == 2 and state.sell_price(table) > price, "los asientos son los mismos y se vende por más")
	_check(not state.buy_upgrade(table), "solo hay una mejora")
	var loaded := GameState.new(state.rules)
	loaded.restore(JSON.parse_string(JSON.stringify(state.to_data())))
	_check(is_equal_approx(loaded.building.decoration(4), expected), "se guarda")
	for data: Dictionary in state.rules.levels.slice(3):
		# Una mesa por cada diez clientes, más o menos.
		_check(float(data["decor"]) > 1.2 * float(data["customers"]) / 10.0, "con las mesas solo no basta")


## Con gente esperando no se sale a llenar la caja, y a quien va hacia el mostrador ya se le prepara lo suyo.
func _test_crate_waits() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var day := Day.new(_with_kitchen(), rng, 0.5, 5, [_employee("job_2", 5)], 0.0, {"id": "x", "product": "product_1", "count": 50, "reward": 50, "reputation": 0.05})
	var worker := day.workers[0]
	var was_early := false
	for i in 6000:
		var was_going := worker.task == day.crate
		day.step(0.02)
		if worker.task == day.crate and not was_going:
			_check(not day.queue.any(func(c: Customer) -> bool: return c.product == "product_1"), "con cola no se va a la caja")
		was_early = was_early or (worker.customer != null and worker.customer.state == Customer.State.ENTERING)
		if day.is_finished:
			break
	_check(was_early and day.request_left < 50, "se adelanta al que llega, y en los ratos libres llena la caja")
	day.clear()


## Antes del nivel de la despensa también se va a ella, pero no se acaba ni se gasta. Lo que sobra, para mañana.
func _test_free_pantry() -> void:
	var state := GameState.new(GameRules.from_file())
	var keg := state.building.station_of("product_1")
	var day := Day.new(state.building, RandomNumberGenerator.new(), 0.5, 1, [], 0.0, {}, state.day_pantry())
	_check(state.active_pantry() == null and day.stocks[keg].left == day.stocks[keg].most, "el primer día el barril está lleno")
	day.stocks[keg].left = 0
	_check(not day.is_useless(keg) and day.send_to_item(keg) and day.player.fetching, "para cambiarlo se pasa por la despensa")
	for i in 1500:
		day._step_player(0.02)
		if not day.needs_refill(keg):
			break
	_check(not day.needs_refill(keg) and day.pantry.can_fill("station_1"), "se cambia, y sigue habiendo")
	day.stocks[keg].left = 5
	day._finish()
	day.clear()
	day = Day.new(state.building, RandomNumberGenerator.new(), 0.5, 1, [], 0.0, {}, state.day_pantry())
	_check(day.stocks[keg].left == 5, "mañana queda lo de hoy")
	day.clear()


## Desde que un producto se puede desbloquear, lo piden: sin su puesto, se van. Antes, no.
func _test_missing_product() -> void:
	var rules := GameRules.from_file()
	for product in rules.products:
		var station := rules.kind(product["station"])
		if station.has("area"):
			var needed := maxi(int(Building.new(rules).area(station["area"]).get("level", 0)), int(station.get("level", 1)) if station.has("place") else 0)
			_check(int(product["level"]) >= needed, "%s no se pide antes de poder tenerlo" % product["id"])
	for level: int in [1, 2]:
		var rng := RandomNumberGenerator.new()
		rng.seed = 4
		var day := Day.new(Building.new(rules), rng, 1.0, level)
		var seen := false
		for i in 20000:
			day.step(0.02)
			for customer in day.customers:
				if customer.missing == "product_2":
					seen = true
					_check(customer.spot == null and customer.counter == null, "no ocupa sitio")
			if day.is_finished:
				break
		_check(day.is_finished and seen == (level == 2), "nivel %d: piden comida solo si se puede tener" % level)
		_check(day.missing.has("product_2") == (level == 2) and day.lost >= day.missing.get("product_2", 0), "nivel %d: cuentan como perdidos" % level)
		day.clear()
	var full := Day.new(_with_kitchen(), RandomNumberGenerator.new(), 1.0, 2)
	for i in 8000:
		full.step(0.02)
	_check(full.missing.is_empty(), "con cocina nadie se va por eso")
	full.clear()


## Quien no encuentra mesa se va enfadado: con más mesas hay más fama y mejor nota.
func _test_no_seat() -> void:
	var results: Array[Day] = []
	for tables: int in [0, 4]:
		var building := _with_kitchen()
		building.add_area("area_3")
		building.add_area("area_4")
		for i in tables:
			_check(building.place_new("furniture_1", Vector2(14, 6)) != null, "caben más mesas")
		_check(building.seat_count() == 4 + tables * 2, "cuenta los asientos")
		var rng := RandomNumberGenerator.new()
		rng.seed = 3
		var day := Day.new(building, rng, 0.8, 5, [_employee("job_2", 10), _employee("job_3", 10), _employee("job_1", 10)] as Array[Employee])
		for i in 40000:
			day.step(0.02)
			if day.is_finished:
				break
		_check(day.is_finished and day.without_seat <= day.turned_away, "los que se van sin mesa salen en «Sin sitio»")
		results.append(day)
		day.clear()
	_check(results[0].without_seat > results[1].without_seat, "con más mesas se van menos: %d y %d" % [results[0].without_seat, results[1].without_seat])
	_check(results[0].reputation < results[1].reputation and results[0].grade() < results[1].grade(), "y hay más fama y mejor nota")


## Más habilidad da más calidad, sin pasar del máximo. El jugador no suma.
func _test_skill_quality() -> void:
	var qualities: Array[float] = []
	for skill: int in [1, 10]:
		var day := _day_with([_employee("job_3", skill)], 1)
		var station := day.building.station_of("product_2")
		var cook := day.workers[0]
		cook.start_job(day.rules)
		cook.task = station
		day.stocks[station].left = 1
		day.prepare(cook, "product_2", 100.0)
		qualities.append(cook.quality)
		day.clear()
	var base: float = GameRules.from_file().kind("station_2")["levels"][0]["quality"]
	_check(base < qualities[0] and qualities[0] < qualities[1] and qualities[1] <= 1.0, "la habilidad sube la calidad %s" % [qualities])


## Cada hueco es otra partida, y elegir uno no toca los demás.
func _test_slots() -> void:
	var base := "user://test_slots/game.json"
	for file: String in ["game.json", "game_2.json", "game_3.json", "game_slot.json"]:
		SaveFile.delete("user://test_slots/" + file)
	var slots := SaveSlots.new(base)
	_check(slots.current == 1 and slots.path() == base, "se empieza en el primero, con el archivo de siempre")
	SaveFile.write(slots.path(), {"day": 30})
	slots.choose(2)
	_check(slots.read(2).is_empty(), "el otro está vacío")
	SaveFile.write(slots.path(), {"day": 1})
	var again := SaveSlots.new(base)
	_check(again.current == 2 and again.read(1)["day"] == 30 and again.read(2)["day"] == 1, "se recuerda cuál es y no se mezclan")
	SaveFile.delete(again.path())
	_check(again.read(2).is_empty() and again.read(1)["day"] == 30, "borrar uno no toca los demás")
	for file: String in ["game.json", "game_slot.json"]:
		SaveFile.delete("user://test_slots/" + file)


## Vender devuelve una parte, y cancelar lo recién comprado, todo. Siempre queda una mesa.
func _test_sell() -> void:
	var state := GameState.new(GameRules.from_file())
	state.money = 1000.0
	state.level = 4
	var decor := state.buy_item("decor_1", Vector2(9, 9))
	_check(state.sell(decor, true) and state.money == 1000.0 and not state.building.items.has(decor), "cancelar devuelve todo")
	decor = state.buy_item("decor_1", Vector2(9, 9))
	_check(state.sell(decor) and state.money == 1000.0 - 40.0 * (1.0 - state.rules.resale), "vender devuelve una parte")
	_check(not state.sell(state.building.station_of("product_1")), "el barril no se vende")
	var tables := state.building.items.filter(func(i: PlacedItem) -> bool: return i.kind == "furniture_1")
	_check(state.sell(tables[0]) and not state.sell(tables[1]), "se queda la última mesa")
	state.buy_item("station_2", Vector2(3, 5))
	var first := state.building.station_of("product_2")
	_check(not state.sell(first), "el único caldero no se vende")
	_check(not state.is_for_sale("station_2"), "solo hay un caldero por plato")
	state.rules.kind("station_2")["most"] = 2
	var second := state.buy_item("station_2", Vector2(3, 5))
	state.buy_upgrade(second)
	_check(state.sell_price(second) == roundf((30.0 + 80.0) * state.rules.resale) and state.sell(first), "con dos, sí, y las mejoras cuentan")
	var loaded := GameState.new(state.rules)
	loaded.restore(JSON.parse_string(JSON.stringify(state.to_data())))
	_check(JSON.stringify(loaded.to_data()) == JSON.stringify(state.to_data()), "sin una de las mesas del principio, se carga igual")


## La velocidad hace andar más deprisa, sin tocar el trabajo, y no se confunde con uno.
func _test_speed_skill() -> void:
	var rules := GameRules.from_file()
	var walkers: Array[Worker] = []
	for speed: int in [1, 10]:
		var employee := Employee.from_data(rules, {"skills": {"job_1": 3, "speed": speed}, "job": "speed"})
		_check(employee.job == "job_1" and not employee.jobs().has("speed") and employee.best_job() == "job_1", "la velocidad no es un trabajo")
		var worker := Worker.new(rules.staff, Vector2.ZERO)
		worker.employee = employee
		worker.start_job(rules)
		worker.finish_task()
		_check(employee.experience["speed"] == 1 and employee.experience["job_1"] == 1, "se practica con cualquier tarea")
		walkers.append(worker)
	_check(walkers[1].speed > walkers[0].speed * 1.5 and walkers[0].pace == walkers[1].pace, "solo cambia lo que tarda en andar")
	_check(Employee.from_data(rules, {"skills": {"job_1": 2, "job_3": 4}}).skills["speed"] == 4, "quien ya estaba no se vuelve lento")


## La despensa viene de serie, también en partidas de antes, y la cocina se amplía sin mover nada.
func _test_bigger_kitchen() -> void:
	var state := GameState.new(GameRules.from_file())
	state.money = 5000.0
	state.level = 6
	_check(state.building.items.any(func(i: PlacedItem) -> bool: return i.kind == "storage_1") and state.building.is_usable(), "la despensa está desde el principio")
	state.buy_item("station_2", Vector2(3, 5))
	var old: Dictionary = JSON.parse_string(JSON.stringify(state.to_data()))
	old["areas"].erase("area_7")
	old["items"] = old["items"].filter(func(i: Dictionary) -> bool: return i["kind"] != "storage_1")
	var loaded := GameState.new(state.rules)
	loaded.restore(old)
	_check(JSON.stringify(loaded.building.areas.size()) == JSON.stringify(state.building.areas.size()) and loaded.building.can_do("job_3") and loaded.money == state.money, "una partida sin despensa la gana y conserva lo demás")
	_check(loaded.building.items.filter(func(i: PlacedItem) -> bool: return i.kind == "storage_1").size() == 1, "una sola despensa")
	_check(state.buy_area("area_8") and state.buy_area("area_9"), "la cocina se amplía por dos lados")
	state.rules.kind("station_2")["most"] = 5
	var most := int(state.rules.kind("station_2")["most"])
	while state.building.stations_of("product_2").size() < most:
		if state.buy_item("station_2", Vector2(-2, 1)) == null:
			break
	var pots := state.building.stations_of("product_2")
	_check(pots.size() == most and pots.any(func(i: PlacedItem) -> bool: return i.position.x < 0.0), "los calderos caben en lo ampliado")
	_check(state.building.is_usable(), "se llega a todos")
	loaded = GameState.new(state.rules)
	loaded.restore(JSON.parse_string(JSON.stringify(state.to_data())))
	_check(JSON.stringify(loaded.to_data()) == JSON.stringify(state.to_data()), "la cocina ampliada se guarda")


## Las bebidas se piden en la barra y las comidas, en la mesa. Cada cosa tiene un trabajo que la sirve.
func _test_deliveries() -> void:
	var rules := GameRules.from_file()
	for product in rules.products:
		var jobs := rules.jobs.filter(func(j: Dictionary) -> bool: return rules.products_of(j["id"]).has(product["id"]))
		_check(jobs.size() == 1, "%s: lo sirve un solo trabajo" % product["id"])
		for other: String in rules.products_of(jobs[0]["id"]):
			_check(rules.product(other)["delivery"] == product["delivery"], "un trabajo entrega todo en el mismo sitio")


## Lo bien hecho se paga más, venga del puesto, de los adornos o de la habilidad.
func _test_quality_price() -> void:
	var rules := GameRules.from_file()
	_check(Opinion.price(rules, 12, 0.4) == 12.0, "lo sencillo se cobra a su precio")
	_check(Opinion.price(rules, 12, 1.2) > Opinion.price(rules, 12, 0.9) and Opinion.price(rules, 12, 0.9) > 12.0, "cuanto mejor, más caro, aunque pase del 100 %")
	_check(Opinion.price(rules, 12, 9.0) == roundf(12.0 * 1.4), "tiene un tope")
	var paid: Array[float] = []
	for skill: int in [1, 9]:
		var day := _day_with([_employee("job_3", skill)], 1)
		var station := day.building.station_of("product_2")
		station.level = 3
		var cook := day.workers[0]
		cook.start_job(day.rules)
		cook.task = station
		day.stocks[station].left = 1
		day.prepare(cook, "product_2", 100.0)
		var customer := Customer.new()
		customer.product = "product_2"
		customer.quality = cook.quality
		customer.scores = {"quality": minf(cook.quality, 1.0)}
		day._pay(customer)
		paid.append(day.earned - day.tips)
		day.clear()
	_check(paid[1] > paid[0], "con un cocinero de 9 se cobra más que con uno de 1 %s" % [paid])


## Los adornos de cocina suben la calidad de su trabajo, solo caben en la zona de empleados y cada nivel espera más.
func _test_improvers() -> void:
	var state := GameState.new(GameRules.from_file())
	state.money = 5000.0
	state.level = 6
	var drinks := state.building.station_of("product_1")
	var base := state.building.quality(drinks, 6)
	_check(not state.is_for_sale("improver_1") and state.is_for_sale("improver_2"), "sin cocina no se venden los de comidas")
	state.buy_item("station_2", Vector2(3, 5))
	var food := state.building.station_of("product_2")
	var food_base := state.building.quality(food, 6)
	var item := state.buy_item("improver_2", Vector2(10, 14))
	_check(item != null and state.building.staff_cells().has(Vector2i((item.position / 4.0).floor())), "van en la zona de empleados")
	var one := state.building.quality(drinks, 6)
	_check(one > base and state.building.quality(food, 6) == food_base, "el botellero solo mejora las bebidas")
	_check(state.building.improvement("job_2", 4) > state.building.improvement("job_2", 6), "cada nivel espera más")
	_check(state.buy_item("improver_1", Vector2(3, 5)) != null and state.building.quality(food, 6) > food_base, "las especias mejoran las comidas")
	for i in 2:
		_check(state.buy_item("improver_3", Vector2(3, 5)) != null and state.buy_item("improver_4", Vector2(3, 5)) != null, "caben sin ampliar la cocina")
	_check(is_equal_approx(state.building.improvement("job_3", 6), state.rules.improvement), "no se pasa del máximo")
	var day := Day.new(state.building, RandomNumberGenerator.new(), 0.5, 6)
	var cook := Worker.new(day.rules.player, Vector2.ZERO)
	cook.task = drinks
	day.stocks[drinks].left = 1
	day.prepare(cook, "product_1", 100.0)
	_check(is_equal_approx(cook.quality, state.building.quality(drinks, 6)) and cook.quality > base, "lo servido sale con esa calidad")
	day.clear()
	var loaded := GameState.new(state.rules)
	loaded.restore(JSON.parse_string(JSON.stringify(state.to_data())))
	_check(is_equal_approx(loaded.building.quality(drinks, 6), state.building.quality(drinks, 6)), "se guardan")
	_check(state.sell(item, true), "se pueden quitar")


## La despensa: se regala llena al llegar, se compra, se devuelve y se guarda.
func _test_pantry() -> void:
	var state := GameState.new(GameRules.from_file())
	state.level = 6
	_check(state.active_pantry() == null, "hasta el nivel 7 todo es gratis")
	state.end_day(0.0, 1.0, 1.0)
	_check(state.level == 7 and state.active_pantry() != null, "la despensa se abre en el nivel 7")
	var most := state.building.storage()
	_check(most > 0 and state.pantry.units["supply_1"] == most, "el primer día está llena")
	state.money = 100.0
	_check(not state.buy_supply("supply_1") and state.money == 100.0, "no se compra lo que no cabe")
	state.pantry.units["supply_1"] = 0
	state.pantry.used["supply_1"] = 2
	var cost: float = state.rules.supply("supply_1")["cost"]
	_check(state.buy_supply("supply_1") and state.money == 100.0 - cost, "se compra una unidad")
	_check(state.return_supply("supply_1") and state.money == 100.0 and not state.return_supply("supply_1"), "se devuelve lo comprado hoy, y nada más")
	_check(state.fill_cost() == cost * most, "llenar cuesta todo lo que falta, y solo de lo que aquí se usa")
	state.money = 5000.0
	state.fill_pantry()
	_check(state.pantry.units["supply_1"] == most and state.fill_cost() == 0.0 and state.fill_order().is_empty(), "se llena entera")
	_check(state.money == 5000.0 - cost * most, "y se paga lo justo")
	# Con cocina y poco dinero, se reparte: primero lo que menos queda.
	state.buy_item("station_2", Vector2(3, 5))
	state.pantry.units["supply_1"] = 2
	state.pantry.units["supply_2"] = 0
	state.money = float(state.rules.supply("supply_2")["cost"]) * 2.0
	state.fill_pantry()
	_check(state.pantry.units["supply_2"] == 2 and state.pantry.units["supply_1"] == 2 and state.money == 0.0, "sin dinero para todo, primero lo que falta")
	state.money = 0.0
	_check(not state.buy_supply("supply_1"), "sin dinero no se compra")
	state.building.station_of("product_1").servings_left = 5
	var loaded := GameState.new(state.rules)
	loaded.restore(JSON.parse_string(JSON.stringify(state.to_data())))
	_check(loaded.pantry.units == state.pantry.units and loaded.pantry.used == state.pantry.used, "se guarda")
	_check(loaded.building.station_of("product_1").servings_left == 5, "se guardan las raciones del barril")
	loaded.restore({"pantry": {"units": {"supply_1": 999.0, "supply_2": "x"}}, "level": 7.0})
	_check(loaded.pantry.units["supply_1"] == most and loaded.pantry.units["supply_2"] == 0, "lo imposible se corrige")
	state.money = 5000.0
	_check(state.buy_area("area_10") and state.building.storage() > most and state.building.is_usable(), "ampliar la despensa da sitio")


## Solo recibe el regalo quien no tiene nada que servir ni con qué comprarlo.
func _test_gift() -> void:
	var state := GameState.new(GameRules.from_file())
	state.money = 5000.0
	state.level = 7
	state.buy_item("station_2", Vector2(3, 5))
	var stations: Array = state.rules.supplies.map(func(s: Dictionary) -> PlacedItem: return state.building.items.filter(func(i: PlacedItem) -> bool: return i.kind == s["station"]).pop_back())
	state.money = 0.0
	state.pantry.fill(0)
	_check(not state.is_ruined(), "con el barril lleno aún se puede vender")
	for station: PlacedItem in stations:
		if station != null:
			station.servings_left = 0
	_check(state.is_ruined(), "sin oro, sin raciones y sin despensa no se puede seguir")
	state.money = 36.0
	_check(not state.is_ruined(), "con oro para un barril, sí")
	state.money = 35.0
	state.take_gift()
	_check(not state.is_ruined() and state.pantry.units["supply_1"] == 1 and state.pantry.units["supply_2"] == 1, "se regala cerveza y comida")
	_check(state.pantry.units["supply_3"] == 0 and state.money == 35.0 and not state.return_supply("supply_1"), "ni oro, ni deudas, ni se puede vender")
	_check(not state.has_too_many_employees(), "sin empleados no se avisa")
	for i in 6:
		state.employees.append(_employee("job_2", 10))
	_check(state.has_too_many_employees(), "con sueldos mayores que el regalo, sí")
	state.pantry.fill(0)
	state.level = 6
	_check(not state.is_ruined(), "antes de la despensa no hace falta")


## La flecha del frente gira con el mueble, y las paredes bajas llevan un poste en cada esquina que sobresale.
func _test_front() -> void:
	var building := _with_kitchen()
	var pot := building.station_of("product_2")
	pot.turn = 0
	_check(building.front(pot) == Vector2.DOWN, "sin girar mira hacia abajo")
	var seen := [building.front(pot)]
	for i in 3:
		pot.turn += 1
		if not seen.has(building.front(pot)):
			seen.append(building.front(pot))
	_check(seen.size() == 4, "al girarlo cambia de frente")
	_check(building.front(building.station_of("product_1")) == Vector2.ZERO, "lo fijo no lleva flecha")
	_check(building.front(building.items.filter(func(i: PlacedItem) -> bool: return i.kind == "furniture_1")[0]) == Vector2.ZERO, "las mesas tampoco")
	var room := Room.new(building)
	var corners := room.posts()
	_check(corners.any(func(p: Dictionary) -> bool: return p["low"]) and corners.any(func(p: Dictionary) -> bool: return not p["low"]), "hay postes altos y bajos")
	for corner in corners:
		_check(not room.is_inside(corner["point"] + Vector2(corner["out"]) * 0.1) or room.is_inside(corner["point"] - Vector2(corner["out"]) * 0.1), "el poste va por fuera")
		_check(corners.count(corner) == 1, "un poste por esquina")


## El paisaje no tapa el local ni la calle, no se mete dentro y siempre sale igual.
func _test_scenery() -> void:
	var skin := GameSkin.from_folder("res://skins/tavern")
	var rules := GameRules.from_file()
	for site in range(1, rules.sites.size() + 1):
		var building := Building.new(rules, rules.sites[site - 1].get("level", 1))
		_check(building.site_number() == site, "el local %d" % site)
		var room := Room.new(building)
		var scenery := Scenery.new(skin, room, site)
		var count := 0
		for id in scenery._places:
			var height := scenery._height(id)
			for place: Transform3D in scenery._places[id]:
				count += 1
				var at := Vector2(place.origin.x, place.origin.z)
				_check(not room.is_inside(at), "%s no está dentro" % id)
				if not room.plot_area().has_point(at):
					_check(not scenery._hides(at, height * place.basis.get_scale().y), "%s no tapa nada" % id)
		_check(count > 200, "hay paisaje en el local %d" % site)
		_check(scenery.add_street("street", room.cell_size), "hay calle")
		var again := Scenery.new(skin, room, site)
		_check(again._places == scenery._places, "siempre igual")
		scenery.free()
		again.free()
		for number in 12:
			for id: String in ["wall", "wall_2"]:
				_check(not skin.model(skin.variant(id, number)).is_empty(), "pared %s %d" % [id, number])
	var other := GameSkin.from_folder("res://tests/skins/other")
	_check(other.scenery().is_empty() and other.variant("wall", 3) == "wall", "sin paisaje ni variantes no falla")


## Sin despensa, lo guisado también queda para mañana, y el barril amanece lleno.
func _test_kept_stew() -> void:
	var building := _with_kitchen()
	var keg := building.station_of("product_1")
	var pot := building.station_of("product_2")
	var day := Day.new(building, RandomNumberGenerator.new(), 1.0, 4)
	_check(day.stocks[pot].left == 0, "el primer día el caldero está vacío")
	day.stocks[pot].left = 3
	day.stocks[keg].left = 2
	day._finish()
	day.clear()
	day = Day.new(building, RandomNumberGenerator.new(), 1.0, 4)
	_check(day.stocks[pot].left == 3, "el caldero guarda lo de ayer")
	_check(day.stocks[keg].left == 2, "y el barril también")
	day.clear()


## En la jornada se gasta una unidad al llenar un puesto. Sin nada, se van; lo que sobra queda para mañana.
func _test_pantry_day() -> void:
	var building := _with_kitchen()
	var pantry := Pantry.new(building.rules)
	pantry.units["supply_1"] = 1
	pantry.units["supply_2"] = 1
	var keg := building.station_of("product_1")
	var pot := building.station_of("product_2")
	keg.servings_left = 3
	var rng := RandomNumberGenerator.new()
	rng.seed = 2
	var day := Day.new(building, rng, 1.0, 5, [_employee("job_2", 6), _employee("job_3", 6)], 0.0, {}, pantry)
	_check(day.stocks[keg].left == 3, "el barril no amanece lleno")
	var seconds := 0.0
	while not day.is_finished and seconds < 1200.0:
		day.step(0.02)
		seconds += 0.02
	_check(day.is_finished, "la jornada acaba aunque falte de todo")
	_check(pantry.units["supply_1"] == 0 and pantry.used["supply_1"] == 1 and pantry.used["supply_2"] == 1, "cada llenado gasta una unidad")
	var most := 3 + day.stocks[keg].most + day.stocks[pot].most
	_check(day.served > 0 and day.served <= most, "no se sirve más de lo que había: %d de %d" % [day.served, most])
	_check(day.missing.has("product_1") and day.missing.has("product_2"), "cuando no queda, se van")
	_check(keg.servings_left == 0 and pot.servings_left == 0, "se apunta lo que queda")
	day.clear()
	pantry.units["supply_2"] = 1
	day = Day.new(building, rng, 1.0, 5, [], 0.0, {}, pantry)
	var told: Array[PlacedItem] = []
	day.sold_out.connect(func(s: PlacedItem) -> void: told.append(s))
	day.send_to_item(keg)
	for i in 600:
		day.step(0.02)
	_check(told.size() == 1 and told[0] == keg and day.player.task == null, "al jugador se le avisa una vez")
	day.send_to_item(pot)
	_check(day.player.fetching and pantry.units["supply_2"] == 1, "para guisar se pasa antes por la despensa")
	_step_until(day, func() -> bool: return day.player.supply == "supply_2")
	_check(pantry.units["supply_2"] == 0 and not day.is_useless(pot), "coge los ingredientes, y aún cuentan")
	day.send_to_point(day.room.entrance())
	_step_until(day, func() -> bool: return not day.player.is_walking())
	_check(day.player.supply == "supply_2", "si se desvía, los lleva encima")
	day.send_to_item(pot)
	_check(not day.player.fetching, "con ellos ya no vuelve a la despensa")
	_step_until(day, func() -> bool: return day.stocks[pot].progress > 0.1)
	_check(day.player.supply.is_empty() and day.stocks[pot].is_supplied, "los echa al caldero")
	day.clear()
	day._finish()
	_check(pantry.units["supply_2"] == 1 and pantry.used["supply_2"] == 0, "lo que no se llegó a guisar vuelve")
	# Dos empleados: solo uno va a por el barril, y el otro no se lleva una segunda unidad.
	pantry.units["supply_1"] = 2
	day = Day.new(building, rng, 1.0, 5, [_employee("job_2", 6), _employee("job_2", 6)], 0.0, {}, pantry)
	_step_until(day, func() -> bool: return day.stocks[keg].left > 0)
	_check(day.stocks[keg].left > 0 and pantry.units["supply_1"] == 1, "dos empleados no traen dos barriles")
	day.clear()
	day._finish()
	_check(pantry.units["supply_1"] == 1 and pantry.used["supply_1"] == 1, "y no se pierde ninguno")


func _step_until(day: Day, is_done: Callable) -> void:
	for i in 1500:
		if is_done.call():
			return
		day.step(0.02)


func _guest_day(id: String, employees: Array[Employee], seed_number := 5) -> Day:
	var building := _with_kitchen()
	var pantry := Pantry.new(building.rules)
	pantry.fill(3)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_number
	return Day.new(building, rng, 0.6, 5, employees, 0.0, {}, pantry, building.rules.guest(id))


## El cliente especial, cuando ya ha entrado, o null si no llega.
func _wait_guest(day: Day, is_ready: Callable) -> Customer:
	for i in 20000:
		for customer in day.customers:
			if not customer.guest.is_empty() and is_ready.call(customer):
				return customer
		if day.is_finished:
			return null
		day.step(0.02)
	return null


## Los clientes especiales: cada uno hace lo suyo, como mucho uno al día.
func _test_guests() -> void:
	var team: Array[Employee] = [_employee("job_2", 8), _employee("job_3", 8), _employee("job_1", 8)]
	var results: Array[String] = []
	var note := func(_c: Customer, result: String) -> void: results.append(result)
	for has_tapped: bool in [true, false]:
		for id: String in ["guest_2", "guest_3", "guest_4"]:
			results.clear()
			var day := _guest_day(id, team)
			day.purse = 500.0
			day.guest_done.connect(note)
			var customer := _wait_guest(day, Guest.needs_player)
			_check(customer != null, "%s viene y se le puede tocar" % id)
			if customer == null:
				continue
			var owed := customer.owes
			var before := day.earned
			if has_tapped:
				day.send_to_guest(customer)
				_step_until(day, func() -> bool: return not results.is_empty())
			else:
				for i in 6000:
					if not results.is_empty():
						break
					day.step(0.02)
			_check(results == (["good"] if has_tapped else ["bad"]), "%s: %s" % [id, results])
			if id == "guest_3":
				_check(is_equal_approx(day.crowd_change, 0.0 if has_tapped else -0.25), "sin pagarle, mañana viene menos gente")
			if id == "guest_4":
				_check(owed > 0.0 and (customer.owes == 0.0) == has_tapped and (not has_tapped or day.earned >= before + owed), "paga solo si se le alcanza")
			day.clear()
			day._finish()
	# El matón, sin dinero con que pagarle.
	results.clear()
	var poor := _guest_day("guest_3", [])
	poor.purse = -1000.0
	poor.guest_done.connect(note)
	poor.send_to_guest(_wait_guest(poor, Guest.needs_player))
	_step_until(poor, func() -> bool: return not results.is_empty())
	_check(results == ["poor"], "sin dinero no se le paga: %s" % [results])
	poor.clear()
	# El crítico pesa más que uno cualquiera, para bien y para mal.
	for value: float in [1.0, 0.0]:
		var day := _guest_day("guest_1", [])
		var critic := Customer.new()
		critic.guest = day.guest
		var before := day.reputation
		Guest.opine(day, critic, value)
		var normal := absf(Opinion.new_reputation(day.rules, before, value) - before)
		_check(absf(day.reputation - before) > normal * 3.0 and is_equal_approx(day.crowd_change, 0.2 if value > 0.5 else -0.2), "el crítico cuenta mucho (%s)" % value)
		day.clear()
	for id: String in ["guest_1", "guest_5"]:
		results.clear()
		var day := _guest_day(id, team)
		day.guest_done.connect(note)
		while not day.is_finished:
			day.step(0.02)
		_check(results.size() == 1, "%s da su opinión una vez: %s" % [id, results])
		day.clear()
	var gift := _guest_day("guest_5", [])
	gift.pantry.units["supply_2"] = 1
	var farmer := Customer.new()
	farmer.guest = gift.guest
	Guest.opine(gift, farmer, 1.0)
	_check(gift.pantry.units["supply_2"] == 2, "el regalo es de lo que menos queda")
	gift.clear()
	var state := GameState.new(GameRules.from_file())
	for i in 20:
		state.end_day(0.0, 0.5, 0.5)
	_check(state.guest.is_empty(), "antes de su nivel no vienen")
	state.level = 9
	var last := ""
	var came := 0
	for i in 60:
		state.end_day(0.0, 0.5, 0.5)
		_check(state.guest.is_empty() or state.guest != last, "no repite el de ayer")
		last = state.guest
		came += 0 if last.is_empty() else 1
	_check(came > 25 and came < 58, "vienen casi todos los días: %d de 60" % came)
	state.crowd_change = -0.25
	var loaded := GameState.new(state.rules)
	loaded.restore(JSON.parse_string(JSON.stringify(state.to_data())))
	_check(loaded.guest == state.guest and loaded.crowd_change == -0.25 and loaded.expected_customers() == state.expected_customers(), "se guarda quién viene y cuánta gente")
	state.crowd_change = 0.0
	_check(loaded.expected_customers() < state.expected_customers(), "el matón quita clientes")


## El segundo plato tiene su propio caldero y su propia carne, y lo lleva el mismo cocinero.
func _test_meat() -> void:
	var state := GameState.new(GameRules.from_file())
	state.money = 5000.0
	state.level = 9
	state.buy_item("station_2", Vector2(3, 5))
	_check(state.buy_item("station_4", Vector2(5, 5)) == null, "pide su nivel")
	state.level = 10
	_check(state.used_supplies().size() == 2, "la despensa solo enseña lo que se usa")
	var pot := state.buy_item("station_4", Vector2(5, 5))
	_check(pot != null and state.building.is_usable() and not state.is_for_sale("station_4"), "cabe uno, y solo uno")
	state.pantry.fill(4)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	var cook := _employee("job_3", 8)
	var day := Day.new(state.building, rng, 0.7, 10, [cook, _employee("job_2", 8)], 0.0, {}, state.active_pantry())
	while not day.is_finished:
		day.step(0.02)
	_check(state.pantry.used["supply_2"] > 0 and state.pantry.used["supply_4"] > 0, "cada caldero gasta lo suyo")
	day.clear()


## Mudarse es empezar en un local más grande, sin lo de antes, con el oro justo y todo desbloqueado.
func _test_move() -> void:
	var state := GameState.new(GameRules.from_file())
	_check(not state.move() and state.level == 1, "sin la carta nadie se muda")
	state.level = FIRST_SITE_LEVELS
	state.money = 9000.0
	state.buy_item("station_2", Vector2(3, 5))
	state.hire(state.candidates[0])
	state.pantry.fill(3)
	state.is_accepted = true
	_check(not state.end_day(0.0, state.next_reputation() / 100.0, 1.0) and state.can_move, "con la fama llega la carta, y el nivel no sube solo")
	state.end_day(0.0, 0.1, 0.1)
	_check(state.can_move and state.level == FIRST_SITE_LEVELS, "la carta no caduca")
	var first_plot := Room.new(state.building).plot.get_area()
	var stayed := GameState.new(state.rules)
	stayed.restore(JSON.parse_string(JSON.stringify(state.to_data())))
	_check(stayed.can_move and stayed.employees.size() == 1 and stayed.building.can_do("job_3"), "la carta se guarda, y quien se queda no pierde nada")
	_check(state.move() and state.level == 11 and not state.can_move, "al aceptar se pasa al 11")
	_check(state.money == float(state.building.site["money"]) and state.employees.is_empty() and state.last_day.is_empty() and not state.is_accepted, "no se lleva nada")
	_check(state.pantry.units.values().all(func(n: int) -> bool: return n == 0), "la despensa está vacía")
	_check(state.active_pantry() != null and state.has_unlocked("guests") and state.max_employees() == 2, "todo sigue desbloqueado")
	_check(state.building.is_usable() and Room.new(state.building).plot.get_area() > first_plot, "el local es otro y más grande")
	_check(state.expected_customers() <= state.rules.levels[1]["customers"], "viene tan poca gente como en el nivel 2")
	_check(not state.is_ruined(), "se puede abrir desde el primer día")
	_check(state.building.base_price("product_1") > Building.new(state.rules).base_price("product_1"), "aquí se cobra más")
	# Ninguna compra deja una sala sin entrada, ni huecos en la cocina.
	_check(not state.building.available_areas().has("area_6") and not state.building.available_areas().has("area_9"), "el salón de atrás pide antes el de delante")
	# Todo el terreno se puede comprar, y se sigue llegando a todo.
	state.money = 90000.0
	while not state.building.available_areas().is_empty():
		_check(state.buy_area(state.building.available_areas()[0]), "se puede comprar")
	_check(state.building.areas.size() == state.building.site["areas"].size() and state.building.is_usable(), "la parcela se compra entera")
	_check(Room.new(state.building).cells.size() == Room.new(state.building).plot.get_area(), "y no quedan huecos: es un rectángulo")
	state.level = state.rules.levels.size()
	for kind: String in ["station_3", "station_4", "station_5", "station_6", "improver_3", "decor_5"]:
		_check(state.buy_item(kind, Vector2(5, 3)) != null, "%s cabe en el local nuevo" % kind)
	var loaded := GameState.new(state.rules)
	loaded.restore(JSON.parse_string(JSON.stringify(state.to_data())))
	_check(loaded.building.items.size() == state.building.items.size() and loaded.money == state.money and loaded.building.site == state.building.site, "el local nuevo se guarda")
	# La barra está cerrada por los lados y abierta por delante.
	var bar := Room.new(state.building).walls().filter(func(w: Dictionary) -> bool: return state.building.area_rect("area_2").has_point(Vector2(w["cell"]) * 4.0))
	_check(bar.size() == 2 and bar.all(func(w: Dictionary) -> bool: return w["side"].y == 0), "a la barra se entra de frente")
	# El barril, en medio: desde él se alcanza a casi todos los que piden.
	var keg := state.building.station_of("product_1")
	var near := state.building.counter_spots(keg).filter(func(spot: Dictionary) -> bool: return spot["position"].distance_to(keg.to_room(Vector2(-1.5, 0))) <= Day.COUNTER_REACH)
	_check(near.size() >= 3 and state.building.counter_spots(keg).size() == 4, "se sirve sin andar: %d" % near.size())
	# Una partida de cuando la barra era más corta: se alarga, y lo que estorba se aparta.
	var short: Dictionary = JSON.parse_string(JSON.stringify(state.to_data()))
	var bars: Array = short["items"].filter(func(i: Dictionary) -> bool: return i["kind"] == "counter_1")
	short["items"].erase(bars[0])
	short["items"].append({"kind": "decor_1", "position": [14.5, 12.5], "turn": 0.0, "level": 1.0})
	loaded = GameState.new(state.rules)
	loaded.restore(short)
	_check(loaded.building.items.size() == state.building.items.size() + 1 and loaded.money == state.money, "se conserva todo")


## En el último nivel: mantener la fama, aceptar el encargo final y entregarlo entero el mismo día.
func _test_final() -> void:
	var state := GameState.new(GameRules.from_file())
	var goal := 0.0
	var final_id: String = state.rules.final_request()["id"]
	for level in range(1, state.rules.levels.size()):
		state.level = level
		state.streak = 0
		state.end_day(0.0, 0.0, 0.5)
		_check(state.offer != final_id, "antes del último nivel no sale")
	state.level = state.rules.levels.size()
	state.building = Building.new(state.rules, state.level)
	goal = state.next_reputation() / 100.0
	state.end_day(0.0, goal, 0.5)
	_check(state.streak == 1 and state.offer != final_id, "un día no basta")
	state.end_day(0.0, goal - 0.01, 0.5)
	_check(state.streak == 0, "sin la fama se vuelve a empezar")
	for i in 5:
		state.end_day(0.0, goal, 0.5)
	_check(state.is_final_ready() and state.offer == final_id and not state.is_complete, "espera en el tablón hasta que se acepte")
	var loaded := GameState.new(state.rules)
	loaded.restore(JSON.parse_string(JSON.stringify(state.to_data())))
	_check(loaded.offer == final_id and loaded.is_final_ready(), "se guarda")
	state.is_accepted = true
	state.end_day(0.0, goal, 0.5, false)
	_check(not state.is_complete and state.streak == 0 and state.offer != final_id, "sin entregarlo entero hay que volver a ganárselo")
	for result: Array in [[goal, false, false], [goal - 0.01, true, true]]:
		state.end_day(0.0, goal, 0.5)
		state.end_day(0.0, goal, 0.5)
		state.is_accepted = true
		state.end_day(0.0, result[0], 0.5, result[1])
		_check(state.is_complete == result[2], "basta con entregarlo: la fama ya se ha ganado")
	for i in 5:
		state.end_day(0.0, goal, 0.5)
		_check(state.offer != final_id, "cumplido, no vuelve a salir")
	loaded.restore(JSON.parse_string(JSON.stringify(state.to_data())))
	_check(loaded.is_complete, "cumplirlo se guarda")
	# Donde se cobra más, los encargos también se pagan más.
	state.offer = "request_1"
	_check(state.offered_request()["reward"] > state.rules.request("request_1")["reward"], "el encargo se paga según el local")


## El trono se puede comprar tras el final: para un noble, que paga más, o para que descanse el jugador.
func _test_throne() -> void:
	var state := GameState.new(GameRules.from_file())
	state.level = state.rules.levels.size()
	state.building = Building.new(state.rules, state.level)
	var building := state.building
	_check(not state.is_for_sale("seat_1"), "antes del final no se ofrece")
	state.is_complete = true
	_check(state.is_for_sale("seat_1") and building.can_have_more("seat_1"), "después, sí")
	var seats := building.seat_count()
	var throne := building.place_new("seat_1", Vector2(8, 8))
	_check(throne != null and building.is_noble(throne) and not building.can_have_more("seat_1"), "cabe, y solo hay uno")
	_check(building.seat_count() == seats and building.is_usable(), "no cuenta como asiento para los demás")
	_check(building.can_sell(throne), "se puede vender")
	building.place_new("station_2", Vector2(15, 1.5))
	state.rules.nobles["chance"] = 1.0
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var day := Day.new(building, rng, 1.0)
	var spot := day.free_noble_spot(throne)
	_check(day.send_to_seat(spot), "el jugador puede ir")
	_step_until(day, func() -> bool: return day.player.is_seated)
	_check(day.player.is_seated and day.player.position == spot.position, "se sienta")
	for i in 400:
		day.step(0.05)
	_check(not day.customers.any(func(c: Customer) -> bool: return c.is_noble), "mientras descansa no viene ningún noble")
	day.send_to_point(spot.position + Vector2(4, 3))
	for i in 60:
		day.step(0.05)
	_check(not day.player.is_seated and day.player.position.distance_to(spot.position) > 2.0, "con cualquier orden se levanta")
	var nobles := func() -> Array: return day.customers.filter(func(c: Customer) -> bool: return c.is_noble)
	_step_until(day, func() -> bool: return not nobles.call().is_empty())
	_check(nobles.call().size() == 1 and day.free_noble_spot(throne) == null, "viene uno y el trono es suyo")
	day.clear()
	# Paga el triple que otro al que se le sirva lo mismo.
	var paid: Array[float] = []
	for is_noble: bool in [false, true]:
		var other := Day.new(building, rng, 1.0)
		var customer := Customer.new()
		customer.product = "product_2"
		customer.is_noble = is_noble
		for id: String in ["quality", "speed", "ambience"]:
			customer.scores[id] = 1.0
		other.money_earned.connect(func(price: float, _tip: float, _satisfaction: float, _at: Vector2) -> void: paid.append(price))
		other._pay(customer)
		other.clear()
	_check(is_equal_approx(paid[1], paid[0] * float(state.rules.nobles["pays"])), "un noble paga más: %s" % [paid])


## El principio, la mudanza y el final no nombran a nadie ni nada que no exista, y salen enteros con los empleados que haya.
func _test_stories() -> void:
	var skin := GameSkin.from_folder("res://skins/tavern")
	for id: String in ["intro", "move", "ending"]:
		_check_story(skin, id)
	_check(skin.story("ending").get("card", false) and not skin.story("intro").get("card", false), "solo el final acaba con el «Fin»")
	_check(skin.story("ending")["people"].filter(func(p: Dictionary) -> bool: return p.get("file", "") == "king.gltf").size() == 1, "solo hay un rey")
	for file: String in skin.characters()["nobles"]:
		_check(file != "king.gltf" and file != "queen.gltf", "los reyes no vienen de clientes")
	var state := GameState.new(GameRules.from_file())
	_check(not state.is_intro_seen and not state.is_move_seen and not state.is_ending_seen, "una partida nueva no ha visto nada")
	state.is_intro_seen = true
	state.is_move_seen = true
	state.is_ending_seen = true
	var loaded := GameState.new(state.rules)
	loaded.restore(JSON.parse_string(JSON.stringify(state.to_data())))
	_check(loaded.is_intro_seen and loaded.is_move_seen and loaded.is_ending_seen, "haberlos visto se guarda")


func _check_story(skin: GameSkin, story: String) -> void:
	var data := skin.story(story)
	_check(skin.story_parts(story).size() == data["pieces"].size(), "no falta ninguna pieza")
	var ids: Array = data["people"].map(func(p: Dictionary) -> String: return "worker_%d" % p["worker"] if p.has("worker") else p.get("id", ""))
	for person: Dictionary in data["people"]:
		_check(not person.has("file") or skin.scene(person["file"]) != null, "existe %s" % person.get("file"))
	for language: String in ["", "en"]:
		var translated := GameSkin.from_folder("res://skins/tavern", language)
		for scene: Dictionary in data["scenes"]:
			_check(translated.text(scene["text"]) != scene["text"], "%s tiene texto en %s" % [scene["text"], language])
	var used: Dictionary[String, bool] = {}
	for scene: Dictionary in data["scenes"]:
		for id: String in scene["sets"]:
			used[id] = true
			_check(data["sets"].has(id) and skin.story_set(story, id).size() == data["sets"][id].size(), "está entero el grupo %s" % id)
		for id: String in scene["people"]:
			_check(ids.has(id), "%s está en la escena" % id)
	_check(used.size() == data["sets"].size(), "no sobra ningún grupo")
	var state := GameState.new(GameRules.from_file())
	for count: int in [0, 3]:
		while state.employees.size() < count:
			state.employees.append(_employee("job_1", 3))
		var stage := StoryStage.new()
		root.add_child(stage)
		stage.setup(skin, state, story)
		_check(stage._people.has("worker_3") == (count == 3 and ids.has("worker_3")) and not stage._people.has("worker_4"), "salen los contratados")
		for i in stage.scene_count():
			stage.play(i)
			for step in 200:
				stage._process(0.05)
		_check(stage._walks.is_empty(), "todos llegan a su sitio")
		if story != "ending":
			var left := stage._people.keys().filter(func(id: String) -> bool: return stage._people[id].visible)
			_check(left == ["player"], "%s acaba con el jugador a solas: %s" % [story, left])
		stage.free()
	_check(GameSkin.from_folder("res://tests/skins/other").story(story).is_empty(), "una skin puede no traerlo")


## Un encargo de varias cosas: cada una se cuenta aparte, y lo que ya sobra no entra en la caja.
func _test_many_goods() -> void:
	var rng := RandomNumberGenerator.new()
	var day := Day.new(_with_kitchen(), rng, 0.5, 1, [], 0.0, {"id": "x", "goods": {"product_1": 1, "product_2": 1}, "reward": 50, "reputation": 0.05})
	for product: String in ["product_1", "product_1", "product_2"]:
		_check(not day.request_left == 0, "falta algo")
		day.player.carrying.assign([product])
		day.fill_crate(day.player)
	_check(day.request_left == 0 and day.earned == 50.0, "con todo dentro se cobra, una vez")
	day.clear()


## Cada tarea pasa por tres estados, siempre hay una principal, y lo prohibido no se hace ni para ayudar.
func _test_forbidden() -> void:
	var all := ["job_1", "job_2", "job_3"]
	var employee := _employee("job_2", 5)
	employee.cycle_job("job_1", all)
	_check(employee.job == "job_1" and employee.forbidden.is_empty(), "un toque la hace principal")
	employee.cycle_job("job_1", all)
	_check(employee.job == "job_2" and employee.forbidden.has("job_1"), "otro la prohíbe y vuelve la de antes")
	employee.cycle_job("job_3", all)
	employee.cycle_job("job_3", all)
	employee.cycle_job("job_2", all)
	_check(employee.job == "job_2" and employee.forbidden.size() == 2, "la única que queda no se puede prohibir")
	var state := GameState.new(GameRules.from_file())
	state.level = 5
	state.employees.append(employee)
	_check(state.uncovered_jobs() == ["job_1"], "avisa de lo que nadie hace, si ya se puede hacer")
	var loaded := GameState.new(state.rules)
	loaded.restore(JSON.parse_string(JSON.stringify(state.to_data())))
	_check(loaded.employees[0].forbidden == employee.forbidden and loaded.employees[0].job == "job_2", "se guarda")
	for is_banned: bool in [false, true]:
		var worker := _employee("job_2", 5)
		if is_banned:
			worker.forbidden = ["job_1", "job_3"]
		var building := _with_kitchen()
		var rng := RandomNumberGenerator.new()
		rng.seed = 3
		var day := Day.new(building, rng, 0.5, 3, [worker], 0.0, building.rules.requests[1])
		while not day.is_finished:
			day.step(0.02)
		_check((worker.experience["job_1"] + worker.experience["job_3"] == 0) == is_banned, "ayuda solo si no lo tiene prohibido (%s)" % is_banned)
		_check(worker.experience["job_2"] > 0 and (not is_banned or day.request_left == 10), "lo suyo sí, y el encargo prohibido no")
		day.clear()
	employee.cycle_job("job_1", all)
	_check(not employee.forbidden.has("job_1") and employee.job == "job_2", "otro toque deja que ayude")


## Seis empleados trabajan a la vez: todos hacen algo y ninguno se queda atascado.
func _test_big_team() -> void:
	var rules := GameRules.from_file()
	_check(int(rules.levels[7]["workers"]) == 6, "en el nivel 8 caben seis")
	var team: Array[Employee] = []
	for job: String in ["job_1", "job_1", "job_2", "job_2", "job_3", "job_3"]:
		team.append(_employee(job, 5))
	var day := _day_with(team, 1, 8)
	var still: Dictionary[Worker, float] = {}
	var worst := 0.0
	var busy: Dictionary[Worker, bool] = {}
	while not day.is_finished:
		day.step(0.02)
		var is_needed := day.customers.any(func(c: Customer) -> bool:
			return c.state == Customer.State.WAITING and not day.workers.any(func(w: Worker) -> bool: return w.customer == c))
		for worker in day.workers:
			still[worker] = still.get(worker, 0.0) + 0.02 if is_needed and not worker.is_walking() and not worker.working else 0.0
			worst = maxf(worst, still[worker])
			if worker.working:
				busy[worker] = true
	_check(busy.size() == 6, "los seis hacen algo")
	_check(worst < 4.0, "nadie se queda parado con gente esperando: %.1f s" % worst)
	day.clear()


## Los puestos ocupan más que antes: los de una partida guardada se apartan lo justo, y no se pierde nada.
func _test_wider_stations() -> void:
	var state := GameState.new(GameRules.from_file())
	state.level = FIRST_SITE_LEVELS
	state.money = 5000.0
	_add_pot(state.building)
	var old: Dictionary = JSON.parse_string(JSON.stringify(state.to_data()))
	# Dos calderos pegados, como cabían antes, con adornos alrededor.
	for data: Array in [["station_4", 5.5, 1.5], ["improver_3", 3.0, 3.5], ["improver_3", 5.5, 3.5], ["improver_1", 1.0, 1.0]]:
		old["items"].append({"kind": data[0], "position": [data[1], data[2]], "turn": 0.0, "level": 2.0 if data[0] == "station_4" else 1.0, "left": 3.0})
	var loaded := GameState.new(state.rules)
	loaded.restore(old)
	_check(loaded.building.items.size() == old["items"].size() and loaded.money == 5000.0, "todo sigue ahí")
	var pot := loaded.building.station_of("product_4")
	_check(pot != null and pot.level == 2 and pot.servings_left == 3, "con su nivel y su guiso")
	_check(loaded.building.items.all(loaded.building.fits) and loaded.building.is_usable(), "cabe y se llega a todo")
	# Con la cocina llena no cabe todo: lo que se quita se devuelve.
	for i in 8:
		old["items"].append({"kind": "improver_3", "position": [1.0 + 2.0 * (i % 4), 5.0 + 2.0 * (i / 4)], "turn": 0.0, "level": 1.0})
	loaded = GameState.new(state.rules)
	loaded.restore(old)
	var gone: int = old["items"].size() - loaded.building.items.size()
	_check(gone > 0 and loaded.money == 5000.0 + gone * 220.0 and loaded.building.station_of("product_4") != null, "los adornos que no caben se devuelven: %d" % gone)
	_check(loaded.building.look_from(Vector2(1.5, 3.0), PlacedItem.new("station_2", Vector2(3, 1.5))).is_equal_approx(Vector2(0.316228, -0.948683)), "se mira a lo que se tiene delante")


## Una alfombra se pisa y va debajo de las mesas, pero no de otra alfombra.
func _test_rugs() -> void:
	var state := GameState.new(GameRules.from_file())
	state.level = FIRST_SITE_LEVELS
	state.money = 5000.0
	var table: PlacedItem = state.building.items.filter(func(i: PlacedItem) -> bool: return not state.building.seats(i).is_empty())[0]
	var rug := state.buy_item("decor_9", table.position)
	_check(rug != null and rug.position == table.position and state.building.is_usable(), "cabe bajo la mesa")
	_check(state.building.fits(table) and not Room.new(state.building).obstacles.has(state.building.body(rug)), "y no estorba")
	var second := state.buy_item("decor_9", table.position)
	_check(second == null or not state.building.body(second).grow(-0.1).intersects(state.building.body(rug)), "dos no se pisan")
	_check(not state.building.fits(PlacedItem.new("decor_9", Vector2(2, 14))), "no va tras la barra")


## La segunda bebida: su puesto se compra, lejos del primero, y quien lleva la barra sirve las dos.
func _test_second_drink() -> void:
	var state := GameState.new(GameRules.from_file())
	state.money = 1000.0
	_add_pot(state.building)
	_check(state.buy_item("station_3", Vector2(10, 14)) == null, "pide su nivel")
	state.level = 6
	var station := state.buy_item("station_3", Vector2(10, 14))
	_check(station != null and station.position == Vector2(1, 17) and state.building.front(station) == Vector2.RIGHT, "va a su sitio, de frente a la barra")
	_check(station.position.distance_to(state.building.station_of("product_1").position) > 4.0, "lejos del otro, para no tocar mal")
	_check(state.sell(station, true) and state.money == 1000.0, "se puede cancelar aunque sea el único")
	station = state.buy_item("station_3", Vector2(10, 14))
	_check(not state.sell(station), "después no se vende el único")
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	var team: Array[Employee] = [_employee("job_2", 6), _employee("job_2", 6), _employee("job_3", 6)]
	var day := Day.new(state.building, rng, 0.7, 6, team)
	var served := {}
	day.customer_served.connect(func(c: Customer, _by_player: bool) -> void: served[c.product] = served.get(c.product, 0) + 1)
	while not day.is_finished:
		day.step(0.02)
	_check(served.size() == 3 and served["product_3"] > 3, "los empleados sirven de todo: %s" % served)
	day.clear()


## Tocar una mesa sirve a quien quiera lo que se lleva o, si no, al que más prisa tenga.
func _test_waiting_spot() -> void:
	var day := _day_with([], 1)
	var table := day.building.items.filter(func(i: PlacedItem) -> bool: return i.kind == "furniture_1")[0] as PlacedItem
	_check(day.waiting_spot(table) == null, "una mesa vacía no manda a nadie")
	var seats := day.building.seats(table)
	for i in 2:
		var customer := Customer.new()
		customer.state = Customer.State.WAITING
		customer.product = ["product_1", "product_2"][i]
		customer.time_left = [5.0, 20.0][i]
		for spot in day.spots:
			if spot.position == seats[i]["position"]:
				customer.spot = spot
				spot.customer = customer
		day.customers.append(customer)
	_check(day.waiting_spot(table) == day.customers[0].spot, "con las manos vacías, al que más prisa tiene")
	day.player.carrying.assign(["product_2"])
	_check(day.waiting_spot(table) == day.customers[1].spot, "llevando algo, a quien lo quiere")
	day.clear()


## La hoja del último día se guarda, para volver a verla en el tablón.
func _test_last_day() -> void:
	var rules := GameRules.from_file()
	var state := GameState.new(rules)
	var day := _day_with([], 1)
	while not day.is_finished:
		day.step(0.05)
	state.close_day(day)
	_check(state.last_day["day"] == 1 and state.day_number == 2 and state.last_day["lost"] == day.lost, "la hoja apunta el día que acaba")
	var loaded := GameState.new(rules)
	loaded.restore(JSON.parse_string(JSON.stringify(state.to_data())))
	_check(loaded.last_day.size() == GameState.LAST_DAY.size() and is_equal_approx(loaded.last_day["reputation"], state.last_day["reputation"]), "la hoja del día se guarda")
	loaded.restore({"last_day": {"day": "x"}})
	_check(loaded.last_day.is_empty(), "una hoja estropeada no se enseña")
	day.clear()


## La publicidad se paga una vez, trae más gente en el mismo tiempo y solo vale para una jornada.
func _test_publicity() -> void:
	var rules := GameRules.from_file()
	var state := GameState.new(rules)
	state.money = 1000.0
	_check(not state.buy_publicity(rules.publicity["options"][0]), "la publicidad pide más nivel")
	state.level = FIRST_SITE_LEVELS
	var most: float = rules.publicity["options"].max()
	var usual := state.expected_customers()
	state.money = 0.0
	_check(not state.buy_publicity(most) and state.publicity == 0.0, "sin dinero no hay publicidad")
	state.money = 1000.0
	_check(not state.buy_publicity(9.0), "solo valen las opciones de las reglas")
	var cost := state.publicity_cost(most)
	_check(cost > 0.0 and state.buy_publicity(most) and state.money == 1000.0 - cost, "la publicidad se paga")
	_check(state.expected_customers() > usual and not state.buy_publicity(most), "trae más gente y no se paga dos veces")
	var loaded := GameState.new(rules)
	loaded.restore(JSON.parse_string(JSON.stringify(state.to_data())))
	_check(loaded.publicity == most, "la publicidad pagada se guarda")
	loaded.restore({"publicity": 50})
	_check(loaded.publicity == 0.0, "una publicidad inventada no vale")
	var seconds: Array[float] = []
	for extra: float in [0.0, most]:
		var rng := RandomNumberGenerator.new()
		rng.seed = 3
		var day := Day.new(_with_kitchen(), rng, 0.3, 1, [], extra)
		var time := 0.0
		while day.is_open:
			day.step(0.05)
			time += 0.05
		seconds.append(time / day.total_customers)
		day.clear()
	_check(seconds[1] < seconds[0], "con publicidad llegan más seguidos")
	state.end_day(0.0, 0.3, 0.0)
	_check(state.publicity == 0.0, "solo vale para una jornada")


## Quien está parado ayuda en lo que haga falta, pero lo suyo va primero.
func _test_help() -> void:
	var day := _day_with([_employee("job_3", 5)], 1)
	var worker := day.workers[0]
	for i in 6000:
		day.step(0.02)
	var done := worker.employee.experience
	_check(done["job_1"] > 0 and done["job_2"] > 0 and done["job_3"] > 0, "con ratos libres hace de todo: %s" % done)
	_check(worker.employee.job == "job_3", "ayudar no cambia su trabajo")
	day.clear()
	# Con una mancha y alguien que espera, cada uno va a lo suyo.
	day = _day_with([_employee("job_1", 5), _employee("job_2", 5)], 1)
	while not day.customers.any(func(c: Customer) -> bool: return c.state == Customer.State.WAITING and c.product == "product_1"):
		day.step(0.02)
	for other in day.workers:
		other.drop_task()
		other.carrying.clear()
	day.stains.append(Stain.new(Vector2(10, 14), 0))
	day.step(0.02)
	_check(day.workers[0].stain != null and day.workers[1].customer != null, "lo suyo va primero")
	day.clear()


func _test_employees() -> void:
	var state := GameState.new(GameRules.from_file())
	state.level = 3
	_check(state.candidates.size() == int(state.rules.staff["candidates"]), "hay candidatos")
	_check(not state.hire(state.candidates[0]), "sin dinero no se contrata")
	state.money = 1000.0
	var employee := state.candidates[0]
	_check(state.hire(employee) and state.money == 1000.0 - state.hire_cost(employee) and not state.candidates.has(employee), "contratar cuesta")
	# En el nivel 1 aún no hay plazas, pero quien ya estaba no se pierde al cargar.
	state.level = 1
	_check(not state.hire(state.candidates[0]), "sin plazas no se contrata")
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


## Los empleados entran por la puerta, no se ponen uno encima de otro y no esperan a un jugador parado.
func _test_staff_idle() -> void:
	var day := _day_with([_employee("job_2", 3), _employee("job_2", 3), _employee("job_1", 3)], 3, 5)
	_check(day.workers.all(func(w: Worker) -> bool: return not day.room.is_inside(w.position)), "vienen de la calle")
	day.workers[2].employee.job = "job_2"
	var idle := 0.0
	var together := 0.0
	while not day.is_finished:
		if day.player.carrying.is_empty():
			day.player.carrying.append("product_1")
		day.step(0.02)
		var alone := day.customers.any(func(c: Customer) -> bool:
			return c.state == Customer.State.WAITING and not day.workers.any(func(w: Worker) -> bool: return w.customer == c))
		for i in day.workers.size():
			var worker := day.workers[i]
			var is_still := not worker.is_walking() and not worker.working
			if alone and is_still:
				idle += 0.02
			for j in i:
				var other := day.workers[j]
				if is_still and not other.is_walking() and other.position.distance_to(worker.position) < 0.4:
					together += 0.02
	_check(idle < 5.0, "nadie se queda parado con clientes esperando: %.1f" % idle)
	_check(together < 5.0, "no esperan uno encima de otro: %.1f" % together)
	day.clear()


## Las órdenes que da el jugador con un toque.
func _test_orders() -> void:
	var day := Day.new(_with_kitchen(), RandomNumberGenerator.new(), 0.3)
	_check(day.send_to_item(day.building.station_of("product_2")), "va a un puesto")
	for i in 1200:
		day.step(0.02)
	_check(", ".join(day.player.carrying) == "product_2", "prepara lo del puesto tocado y para")
	_check(day.send_to_point(Vector2(10, 11)), "tocar encima de una mesa acerca al jugador")
	_check(not day.send_to_point(Vector2(18, 1)), "tocar lejos del local no hace nada")
	var keg := day.building.station_of("product_1")
	var left := day.stocks[keg].left
	day.customers.clear()
	for i in 2:
		day.send_to_item(keg)
		for step in 200:
			day._step_player(0.02)
	_check(", ".join(day.player.carrying) == "product_1" and day.player.task == null, "coger otra cosa sustituye lo que se llevaba")
	_check(day.stocks[keg].left == left - 1, "con lo mismo en las manos no se prepara otra")
	day.clear()


func _test_day() -> void:
	# Sin hacer nada no se gana: todos se van enfadados y la jornada termina.
	var idle := _play(1, false, Building.new(GameRules.from_file()))
	_check(idle.is_finished and idle.earned == 0.0 and idle.served == 0 and idle.lost > 0, "sin jugar no hay dinero")
	for building: Building in [Building.new(GameRules.from_file()), _with_kitchen()]:
		var total := Vector3.ZERO
		for i in 8:
			var day := _play(i, true, building)
			_check(day.is_finished and day.served > 0, "la jornada %d termina con clientes atendidos" % i)
			_check(day.spots.all(func(s: Spot) -> bool: return s.is_free()), "todo recogido al cerrar")
			total += Vector3(day.earned, day.served, day.lost) / 8.0
		_check(total.y > total.z * 4.0, "jugando bien se atiende a casi todos")
		print("Media del bot con %d zonas: %.0f de dinero, %.1f atendidos, %.1f perdidos" % [building.areas.size(), total.x, total.y, total.z])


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


func _play(rng_seed: int, with_bot: bool, building: Building) -> Day:
	var rng := RandomNumberGenerator.new()
	rng.seed = rng_seed
	var day := Day.new(building, rng, 0.3)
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
