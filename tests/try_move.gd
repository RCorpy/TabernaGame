extends "res://ui/main.gd"
## El juego empezando en el nivel 10, con la carta de la mudanza en el tablón. Para probarla sin jugar diez niveles.
## Con «-- 15», en ese nivel del segundo local, ya montado. Con «-- 20», con el encargo final en el tablón.
## Guarda en su propio archivo, uno por nivel: no toca las partidas del jugador.

const ZONES: Array[String] = ["area_8", "area_9", "area_10", "area_3", "area_4", "area_6"]
const TABLES := 6
const MONEY := 3000.0
const SKILL := 6


func _level() -> int:
	for argument in OS.get_cmdline_user_args():
		if argument.is_valid_int():
			return clampi(int(argument), 11, _rules.levels.size())
	return 10


func _load_state() -> GameState:
	if FileAccess.file_exists(_slots.path()):
		return super()
	var state := GameState.new(_rules)
	state.level = 10
	state.day_number = 40
	state.money = 900.0
	state.reputation = 0.8
	state.can_move = true
	if _level() == 10:
		state.building.place_new("station_2", Vector2(3, 1.5))
		state.pantry.fill(state.building.storage())
	else:
		state.move()
		_furnish(state)
	for id in GameState.LAST_DAY:
		state.last_day[id] = 0.0
	return state


## Un local a medio crecer: lo de los niveles anteriores comprado, y lo nuevo por comprar.
func _furnish(state: GameState) -> void:
	state.level = _level()
	state.reputation = 0.7
	state.money = 1000000.0
	for id in ZONES:
		state.buy_area(id)
	for data in _rules.stations:
		if state.level_of(data["id"]) < state.level:
			state.buy_item(data["id"], Vector2(20, 4))
	for i in TABLES:
		state.buy_item("furniture_1", Vector2(22, 18))
	while state.building.decoration(state.level) < 0.8 and state.buy_item("decor_5", Vector2(34, 14)) != null:
		pass
	for id: String in ["improver_3", "improver_4", "improver_3", "improver_4"]:
		state.buy_item(id, Vector2(20, -4))
	for item in state.building.items:
		state.buy_upgrade(item)
	var team := int(_rules.levels[state.level - 2]["workers"])
	for i in team:
		state.candidates = [Employee.random(_rules, RandomNumberGenerator.new(), i)]
		var employee := state.candidates[0]
		employee.job = _rules.jobs[i % _rules.jobs.size()]["id"]
		employee.skills[employee.job] = SKILL
		state.hire(employee)
		employee.job = _rules.jobs[i % _rules.jobs.size()]["id"]
	state.end_day(0.0, state.reputation, GameState.NO_GRADE)
	state.pantry.fill(state.building.storage())
	state.money = MONEY
	if state.is_top_level():
		state.reputation = 0.85
		state.streak = state.level_days() - 1
		state.offer = _rules.final_request()["id"]


func _save_path() -> String:
	return "user://try_move/%s%s.json" % [_skin.path.get_file(), "" if _level() == 10 else "_%d" % _level()]
