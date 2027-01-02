extends "res://ui/main.gd"
## La pantalla de verdad, jugada por el bot. La usa tests/capture.tscn.

var _bot: TestBot


func _ready() -> void:
	super()
	await get_tree().create_timer(0.5).timeout
	_open_day()
	_bot = TestBot.new(_day)
	_day.finished.connect(print.bind("Jornada terminada"))


## Con «-- big» enseña la taberna ampliada.
func _load_state() -> GameState:
	var state := GameState.new(_rules)
	state.is_intro_seen = true
	if "big" in OS.get_cmdline_user_args():
		for id: String in ["area_3", "area_4"]:
			state.building.add_area(id)
		state.building.place_new("station_2", Vector2(3, 1.5))
		for i in 2:
			state.building.place_new("furniture_1", Vector2(14, 6))
	return state


## Las capturas no tocan la partida del jugador.
func _save() -> void:
	pass


func _process(delta: float) -> void:
	if _bot != null and not _day.is_finished:
		_bot.think()
	super(delta)
