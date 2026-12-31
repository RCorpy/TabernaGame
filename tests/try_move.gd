extends "res://ui/main.gd"
## El juego empezando en el nivel 10, con la carta de la mudanza en el tablón. Para probarla sin jugar diez niveles.
## Guarda en su propio archivo: no toca las partidas del jugador.


func _load_state() -> GameState:
	if FileAccess.file_exists(_slots.path()):
		return super()
	var state := GameState.new(_rules)
	state.level = 10
	state.day_number = 40
	state.money = 900.0
	state.reputation = 0.8
	state.can_move = true
	for id in GameState.LAST_DAY:
		state.last_day[id] = 0.0
	state.building.add_area("area_5")
	state.pantry.fill(state.building.storage())
	return state


func _save_path() -> String:
	return "user://try_move/%s.json" % _skin.path.get_file()
