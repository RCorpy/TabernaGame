extends Control
## Pantalla de juego: une la jornada, el local en 3D y los marcadores.

const MENU_SCENE := "res://ui/menu_screen.tscn"
const FLOAT_TIME := 0.9
## Las velocidades de la jornada. Cada toque pasa a la siguiente.
const SPEEDS: Array[float] = [1.0, 1.5, 2.0]
## Lo más que avanza la jornada de una vez.
const LONGEST_STEP := 0.05
## Cada cuánto se oye un paso del jugador, en segundos.
const STEP_EVERY := 0.33
## Con cuántos clientes se oye del todo el murmullo.
const CROWD := 15.0
## Lo que se oye trabajar a un empleado, si el jugador es 1.
const STAFF_NOISE := 0.35

var _rules: GameRules
var _state: GameState
var _skin: GameSkin
var _day: Day
var _photos := Photos.new()
var _slots: SaveSlots
## Lo que hay que explicar porque acaba de desbloquearse, o "".
var _unlock := ""
## Quién es el cliente especial que acaba de entrar, y qué hacer con él.
var _guest_note: GuestNote
var _pause: PausePanel
var _colors: ColorsPanel
## El principio, la mudanza o el final, mientras se ven.
var _story: Story
## El oro que había, para que suene al gastarlo.
var _last_money := 0.0
var _next_step := 0.0

@onready var _world: WorldView = %World
@onready var _touch: TouchArea = %TouchArea
@onready var _rings: Rings = %Rings
@onready var _money_label: Label = %Money
@onready var _closing_label: Label = %Closing
@onready var _money_panel: PanelContainer = %MoneyPanel
@onready var _day_panel: VBoxContainer = %DayPanel
@onready var _clock: DayClock = %Clock
@onready var _page: DayPage = %Panel
@onready var _board: BoardPanel = %BoardPanel
@onready var _notice: NoticePanel = %NoticePanel
@onready var _pause_button: Button = %PauseButton
@onready var _speed_button: Button = %SpeedButton
@onready var _staff: StaffPanel = %StaffPanel
@onready var _build: BuildMode = %BuildMode


func _ready() -> void:
	_rules = GameRules.from_file()
	_skin = GameSkin.current(Settings.language())
	_slots = SaveSlots.new(_save_path())
	_state = _load_state()
	_last_money = _state.money
	GameAudio.setup(_skin, get_tree())
	GameAudio.music("board")
	_apply_colors()
	add_child(_photos)
	_photos.setup(_skin, _rules)
	_world.setup(_skin, _state.building)
	_world.dye_player(_state.manager_color)
	_rings.world = _world
	_rings.skin = _skin
	_rings.photos = _photos
	_page.setup(_skin)
	_guest_note = GuestNote.new(_skin, _photos)
	_money_panel.get_parent().add_child(_guest_note)
	# El primer día no hay nada que mirar en el tablón: se abre directamente.
	_page.closed.connect(func() -> void:
		if _state.day_number == 1:
			_open_day()
		elif not _unlock.is_empty():
			_show_unlock()
		else:
			_open_board())
	_touch.tapped.connect(_on_tapped)
	_touch.drag_started.connect(func(at: Vector2) -> void:
		if _build.visible:
			_build.start_drag(at))
	_touch.dragged.connect(func(from: Vector2, to: Vector2) -> void:
		if _build.visible:
			_build.drag(from, to)
		else:
			_world.drag(from, to))
	_touch.drag_ended.connect(_build.end_drag)
	_touch.zoomed.connect(_world.zoom)
	_build.setup(_skin, _world, _state)
	_build.bought.connect(_hear_money)
	_build.bought.connect(_save)
	_build.bought.connect(_update_labels)
	_build.finished.connect(_save)
	_build.finished.connect(_open_board)
	var arrow := GuideArrow.new(_skin, _shop_target)
	add_child(arrow)
	arrow.set_anchors_preset(Control.PRESET_FULL_RECT)
	_staff.setup(_skin, _state, _photos)
	_staff.changed.connect(_hear_money)
	_staff.changed.connect(_save)
	_staff.changed.connect(_update_labels)
	_staff.finished.connect(_open_board)
	_colors = ColorsPanel.new(_skin, _photos)
	add_child(_colors)
	_staff.color_wanted.connect(func() -> void:
		_colors.open(_skin.player_file(_state.building.site_number()), _skin.player_color(_state.manager_color)))
	_colors.color_chosen.connect(func(id: String) -> void:
		_staff.set_color(id)
		_world.dye_player(id))
	_pause = PausePanel.new(_skin, Settings.language())
	add_child(_pause)
	_pause.door_chosen.connect(func() -> void: _day.close_early())
	_pause.left.connect(_go_to_menu)
	_pause.language_chosen.connect(_change_language)
	_speed_button.hide()
	_speed_button.pressed.connect(_change_speed)
	_pause_button.hide()
	_pause_button.pressed.connect(_open_pause)
	_board.settings_chosen.connect(_open_pause)
	_board.setup(_skin, _state, _photos)
	_board.open_chosen.connect(_open_day)
	_board.hire_chosen.connect(_open_staff)
	_board.team_chosen.connect(_open_staff.bind(null))
	_board.build_chosen.connect(func() -> void:
		_board.hide()
		_build.open())
	_board.page_chosen.connect(func() -> void:
		_board.hide()
		_show_page(_page_title(), _level_text(false)))
	_board.publicity_chosen.connect(func() -> void:
		_board.hide()
		_notice.open_publicity())
	_board.request_chosen.connect(func() -> void:
		_board.hide()
		_notice.open_request())
	_board.pantry_chosen.connect(func() -> void:
		_board.hide()
		_money_panel.hide()
		_notice.open_pantry())
	_board.move_chosen.connect(func() -> void:
		_board.hide()
		_notice.open_move())
	_notice.moved.connect(func() -> void:
		_save()
		get_tree().reload_current_scene())
	_notice.setup(_skin, _state, _photos)
	_notice.changed.connect(_hear_money)
	_notice.changed.connect(_save)
	_notice.changed.connect(_update_labels)
	_notice.finished.connect(_open_board)
	# Las instrucciones, solo el primer día.
	if _state.day_number == 1 and not _state.is_intro_seen:
		_tell("intro", _close_intro)
	elif _state.day_number == 1:
		_show_start()
	elif _state.last_day.is_empty() and not _state.is_move_seen:
		_tell("move", _close_move)
	elif _state.last_day.is_empty():
		_show_moved()
	else:
		_open_board()
	_update_labels()


## Las instrucciones. El botón de pausa ya se ve, por si hay que cambiar el idioma.
func _show_start() -> void:
	_page.show_text(_skin.name, _skin.text("start_info"), _skin.text("start"))
	_pause_button.show()


func _is_playing() -> bool:
	return _day != null and not _day.is_finished


func _go_to_menu() -> void:
	get_tree().change_scene_to_file(MENU_SCENE)


func _change_speed() -> void:
	Settings.set_speed(SPEEDS[(SPEEDS.find(Settings.speed()) + 1) % SPEEDS.size()])
	_apply_speed()


## Acelera el reloj del juego entero: así las animaciones van a la par. Solo durante la jornada.
func _apply_speed() -> void:
	var speed := Settings.speed()
	if not SPEEDS.has(speed):
		speed = SPEEDS[0]
	Engine.time_scale = speed
	_speed_button.text = _skin.text("speed", {"speed": String.num(speed).trim_suffix(".0")})


## La pantalla solo se queda encendida mientras el local trabaja solo, o mientras se cuenta una historia. En el tablón, las compras o la pausa, el móvil descansa.
func _keep_awake(is_awake: bool) -> void:
	if DisplayServer.screen_is_kept_on() != is_awake:
		DisplayServer.screen_set_keep_on(is_awake)


func _open_pause() -> void:
	_keep_awake(false)
	_pause.open(_is_playing(), _is_playing() and _day.is_open)


## Los textos que están a la vista se escriben otra vez. Los demás se escriben al abrirse.
func _change_language(id: String) -> void:
	Settings.set_language(id)
	_skin.set_language(id)
	_guest_note.hide()
	_update_labels()
	if _board.visible:
		_board.open()
	elif _page.visible and _day == null:
		_show_start()


## El dinero se sigue viendo, porque aquí se gasta.
func _open_board() -> void:
	if _state.is_complete and not _state.is_ending_seen:
		_show_ending()
		return
	if _state.is_ruined():
		_show_gift()
		return
	_page.hide()
	_money_panel.show()
	_board.open()
	GameAudio.music("board")


## La fiesta y, al volver, el papel que explica el trono. Si se cierra el juego a medias, sale otra vez.
func _show_ending() -> void:
	GameAudio.music("final")
	_tell("ending", _close_ending)


## Cuenta el principio, la mudanza o el final y luego llama a next. Si la skin no lo trae, sigue sin más.
func _tell(id: String, next: Callable) -> void:
	_page.hide()
	if _skin.story(id).is_empty():
		next.call()
		return
	_money_panel.hide()
	_story = Story.new(_skin, _state, id)
	_story.finished.connect(func() -> void:
		_story.queue_free()
		_story = null
		_world.show()
		next.call())
	_world.hide()
	add_child(_story)


func _close_intro() -> void:
	_state.is_intro_seen = true
	_save()
	_money_panel.show()
	_show_start()


func _close_move() -> void:
	_state.is_move_seen = true
	_save()
	_money_panel.show()
	_show_moved()


## Recién mudado, hasta que abra por primera vez.
func _show_moved() -> void:
	_page.show_text(_skin.text("move_done_title"), _skin.text("move_done", {"money": _money_text(_state.money)}), _skin.text("to_board"), _photos.thing("move"))


func _close_ending() -> void:
	_money_panel.hide()
	_state.is_ending_seen = true
	_save()
	_page.show_text(_skin.text("final_done_title"), _skin.text("final_done"), _skin.text("to_board"), _trophy())


## Lo que se consigue al acabar.
func _trophy() -> Texture2D:
	for data in _rules.furniture:
		if data.get("final", false):
			return _photos.model(data["id"])
	return _photos.thing("final")


## Quien se queda sin oro y sin nada que servir recibe algo para volver a empezar.
func _show_gift() -> void:
	_state.take_gift()
	_save()
	var text := _skin.text("gift")
	if _state.has_too_many_employees():
		text += "\n" + _skin.text("gift_staff")
	_page.show_text(_skin.text("gift_title"), text, _skin.text("to_board"), _gift_picture())


## Lo trae el cliente especial que hace regalos.
func _gift_picture() -> Texture2D:
	for data in _rules.guests:
		if data["task"] == "gift":
			return _photos.guest(data["id"])
	return _photos.thing(_rules.supplies[0]["id"])


## Con un candidato enseña su currículum; con null, los que ya están, que ocupan todo el ancho.
func _open_staff(candidate: Employee) -> void:
	_board.hide()
	_money_panel.visible = candidate != null
	_staff.open(candidate)


## «Fin del día 7 · Nivel 3».
func _page_title() -> String:
	return _skin.text("summary_page", {"day": roundi(_state.last_day["day"]), "level": _state.level})


func _show_page(title: String, note: String) -> void:
	var button: String = {"": "to_board", "move": "to_move", "final": "to_ending"}.get(_unlock, "to_unlock")
	_page.show_day(title, _state.last_day, note, _skin.text(button))


## Un papiro que explica lo nuevo del nivel.
func _show_unlock() -> void:
	var id := _unlock
	_unlock = ""
	if id == "move":
		_page.hide()
		_notice.open_move()
		return
	if id == "final":
		_show_ending()
		return
	var picture: Texture2D
	match id:
		"staff", "team":
			picture = _photos.person(_state.candidates[0])
		"request":
			picture = _photos.thing("crate")
		"pantry":
			picture = _photos.model("storage_1")
		"guests":
			picture = _photos.guest(_rules.guests[0]["id"])
		"publicity":
			picture = _photos.crier()
		_:
			# Un puesto.
			picture = _photos.thing(id)
	_page.show_text(_skin.text("unlock_%s_title" % id), _skin.text("unlock_" + id), _skin.text("to_board"), picture)


## Lo que solo está a la vista durante la jornada.
func _show_day_signs(is_shown: bool) -> void:
	_day_panel.visible = is_shown
	_speed_button.visible = is_shown
	_pause_button.visible = is_shown


func _process(delta: float) -> void:
	# En pausa no se pasa por aquí: al volver de ella se enciende otra vez.
	_keep_awake(_is_playing() or (_story != null and _story.is_telling()))
	if not _is_playing():
		return
	# Si el móvil se atasca un momento, la jornada va más lenta en vez de dar un salto.
	# A más velocidad, varios pasos cortos en vez de uno largo.
	var left := minf(delta, LONGEST_STEP * Engine.time_scale)
	while left > 0.0:
		_day.step(minf(left, LONGEST_STEP))
		left -= LONGEST_STEP
	_world.update(delta)
	_update_labels()
	_hear_day(delta)


## Lo que se oye mientras dura la jornada: la gente, los puestos donde se trabaja, quien limpia y los pasos del jugador.
func _hear_day(delta: float) -> void:
	if _day.is_finished:
		return
	var heard: Dictionary[String, float] = {"crowd": clampf(_day.customers.size() / CROWD, 0.0, 1.0)}
	for person: Worker in _day.workers + [_day.player]:
		if not person.working or (person.stain == null and person.task == null):
			continue
		var id := "clean" if person.stain != null else "work_" + person.task.kind
		heard[id] = maxf(heard.get(id, 0.0), 1.0 if person == _day.player else STAFF_NOISE)
	GameAudio.loops(heard)
	_next_step -= delta
	if _day.player.is_walking() and _next_step <= 0.0:
		_next_step = STEP_EVERY
		GameAudio.play("step")


## Comprar, vender, contratar... lo que mueva el oro suena a monedas.
func _hear_money() -> void:
	if _state.money != _last_money:
		GameAudio.play("buy")
	_last_money = _state.money


func _load_state() -> GameState:
	var state := GameState.new(_rules)
	state.restore(SaveFile.read(_slots.path()))
	return state


func _save() -> void:
	SaveFile.write(_slots.path(), _state.to_data())


## La primera partida; las otras salen de su nombre.
func _save_path() -> String:
	return SaveSlots.base_path(_skin)


func _on_tapped(at: Vector2) -> void:
	if _build.visible:
		_build.tap(at)
		return
	if _day == null or _day.is_finished:
		return
	var target := _world.pick(at)
	var point := _world.ground_at(at)
	var sent: bool
	if target.has("item"):
		sent = _day.send_to_item(target["item"])
		point = target["item"].position
	elif target.has("guest"):
		_day.send_to_guest(target["guest"])
		point = target["guest"].position
		sent = true
	elif target.has("seat"):
		sent = _day.send_to_seat(target["seat"])
		point = target["seat"].position
	elif target.has("spot"):
		sent = _day.send_to_spot(target["spot"])
		point = target["spot"].position
	else:
		sent = _day.send_to_point(point)
	if sent:
		_world.mark(point)


func _open_day() -> void:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	_day = Day.new(_state.building, rng, _state.reputation, _state.level, _state.employees, _state.publicity, _state.accepted_request(), _state.day_pantry(), _rules.guest(_state.guest), _state.crowd_change, _state.manager)
	_day.purse = _state.money
	_day.guest_came.connect(func(customer: Customer) -> void: _guest_note.open(customer.guest, "info"))
	_day.guest_done.connect(func(customer: Customer, result: String) -> void: _guest_note.open(customer.guest, result))
	_day.sold_out.connect(func(station: PlacedItem) -> void:
		_float_text(_skin.text("sold_out"), _skin.color("danger"), station.position))
	_day.money_earned.connect(_show_gain)
	_day.finished.connect(_close_day)
	_day.guest_came.connect(func(_customer: Customer) -> void:
		GameAudio.play("guest")
		Vibration.play("guest"))
	_day.guest_done.connect(func(_customer: Customer, result: String) -> void: GameAudio.play("good" if result == "good" else "bad"))
	_day.sold_out.connect(func(_station: PlacedItem) -> void: GameAudio.play("no"))
	# Solo lo que sirve el jugador: con muchos empleados sería un ruido continuo.
	_day.customer_served.connect(func(customer: Customer, by_player: bool) -> void:
		if by_player:
			_state.learn(customer.product)
			GameAudio.play("serve_" + _rules.job_of_station(_rules.product(customer.product)["station"])))
	_day.customer_lost.connect(func(_customer: Customer) -> void: GameAudio.play("lost"))
	_day.money_earned.connect(func(_price: float, _tip: float, _satisfaction: float, _at: Vector2) -> void: GameAudio.play("coin"))
	_day.request_done.connect(func() -> void: GameAudio.play("good"))
	_day.closed.connect(func() -> void: GameAudio.play("close"))
	_world.show_day(_day)
	_rings.day = _day
	if not _state.products_to_teach().is_empty():
		_show_first_steps()
	_page.hide()
	_board.hide()
	_money_panel.show()
	_show_day_signs(true)
	_apply_speed()
	GameAudio.play("open")
	GameAudio.music("day")


## La flecha que enseña a servir. Va sobre los aros y debajo de los botones.
func _show_first_steps() -> void:
	var steps := FirstSteps.new(_day, _world, _skin, _state.products_to_teach())
	_rings.add_sibling(steps)
	steps.set_anchors_preset(Control.PRESET_FULL_RECT)


## Lo siguiente que hay que tocar para comprar el puesto que se enseña, o null.
func _shop_target() -> Control:
	var station := _state.station_to_teach() if _board.visible or _build.visible else ""
	if station.is_empty() or _pause.visible or _notice.visible or _staff.visible:
		return null
	return _board.build_paper if _board.visible else _build.step_to(station)


func _close_day() -> void:
	Engine.time_scale = 1.0
	_show_day_signs(false)
	_guest_note.hide()
	var was_complete := _state.is_complete
	var is_level_up := _state.close_day(_day)
	_unlock = _state.new_unlock() if is_level_up else ""
	# La carta se enseña cada día, hasta que se acepte.
	if _state.can_move:
		_unlock = "move"
	if _state.is_complete and not was_complete:
		_unlock = "final"
	_last_money = _state.money
	GameAudio.loops({})
	# Subir de nivel se celebra con su propia música; un día normal, con una melodía corta y alegre.
	GameAudio.music("final" if _unlock == "final" else "level_up" if is_level_up else "")
	if not is_level_up and _unlock != "final":
		GameAudio.play("day_end")
	if is_level_up or _unlock == "final":
		Vibration.play("level_up")
	_save()
	_update_labels()
	var title := _skin.text("level_up", {"level": _state.level}) if is_level_up else _page_title()
	_show_page(title, _problem_text() + _request_text() + _crowd_text() + _cut_text() + _level_text(is_level_up))
	# Para quitar de la vista lo que solo está durante la jornada.
	_world.update(0.0)


## Lo que ha ido mal: gente que no ha encontrado lo que quería y, si no, lo que más baja la nota.
func _problem_text() -> String:
	var text := _missing_text()
	return text if not text.is_empty() else _hint_text()


## Los que se han ido porque aquí aún no se hace lo que querían.
func _missing_text() -> String:
	var text := ""
	for product in _day.missing:
		text += _skin.text("day_missing", {"count": _day.missing[product], "product": _skin.name_of(product)}) + "\n"
	if _day.without_seat > 0:
		text += _skin.text("day_no_seat", {"count": _day.without_seat}) + "\n"
	return text


## Cómo ha acabado el encargo, si lo había.
func _request_text() -> String:
	if _day.request.is_empty():
		return ""
	var count: int = GameRules.goods_of(_day.request).values().reduce(func(a: int, b: int) -> int: return a + b)
	var done := "final_delivered" if _day.request.get("final", false) else "request_done"
	return _skin.text(done if _day.request_left == 0 else "request_missed", {
		"name": _skin.name_of(_day.request["id"]), "money": _money_text(_day.request["reward"]),
		"made": count - _day.request_left, "count": count,
	}) + "\n"


## Si un cliente especial ha cambiado los clientes de mañana.
func _crowd_text() -> String:
	if _state.crowd_change == 0.0:
		return ""
	return _skin.text("crowd_more" if _state.crowd_change > 0.0 else "crowd_less", {"percent": roundi(absf(_state.crowd_change) * 100.0)}) + "\n"


## Que el día no cuenta para subir, si se ha cerrado antes de tiempo.
func _cut_text() -> String:
	return _skin.text("day_cut") + "\n" if _day.is_cut and not _state.is_complete else ""


## Lo que falta para subir de nivel, o lo que cambia en el nuevo.
func _level_text(is_level_up: bool) -> String:
	if is_level_up:
		var workers := _state.max_employees()
		var is_team_bigger := not _unlock in ["staff", "team"] and workers > int(_rules.levels[_state.level - 2]["workers"])
		return (_skin.text("level_up_workers", {"count": workers}) + "\n" if is_team_bigger else "") + _skin.text("level_up_info")
	if _state.can_move:
		return _skin.text("move_waiting")
	if _state.is_top_level():
		if _state.is_complete:
			return _skin.text("final_complete")
		if _state.is_final_ready():
			return _skin.text("final_ready")
		if _state.has_final():
			return _skin.text("final_progress", {"streak": _state.streak, "days": _state.level_days() - 1, "reputation": _state.next_reputation()})
		return _skin.text("level_top")
	if _state.level_days() == 1:
		return _skin.text("level_reputation", {"next": _state.level + 1, "reputation": _state.next_reputation()})
	return _skin.text("level_progress", {
		"next": _state.level + 1,
		"streak": _state.streak,
		"days": _state.level_days(),
		"reputation": _state.next_reputation(),
	})


## Si la nota no llega para el nivel siguiente, qué es lo que más la baja.
func _hint_text() -> String:
	var page := _state.last_day
	if page["served"] == 0 or roundi(page["grade"] * 100.0) >= _state.next_reputation():
		return ""
	var worst := ""
	var most := 0.0
	for id: String in _rules.opinion["weights"]:
		var cost := float(_rules.opinion["weights"][id]) * (1.0 - float(page[id]))
		if cost > most:
			most = cost
			worst = id
	return "" if worst.is_empty() else _skin.text("hint_" + worst) + "\n"


func _update_labels() -> void:
	_world.show_pantry(_state.active_pantry())
	var playing := _day != null and not _day.is_finished
	var amount := roundi(_state.money + (_day.earned if playing else 0.0))
	_money_label.text = _skin.text("hud_money", {"amount": amount, "money": _money_text(amount)})
	var closing := playing and not _day.is_open
	_closing_label.text = _skin.text("closing")
	# Su sitio se guarda siempre: así el reloj no se mueve cuando sale.
	_closing_label.self_modulate.a = 1.0 if closing else 0.0
	_clock.progress = 1.0 - _day.remaining() if playing else 0.0
	_clock.is_night = closing


func _money_text(amount: float) -> String:
	return _skin.text("money", {"amount": roundi(amount)})


## Un «+5» que sube desde el cliente, de rojo a verde según lo contento que esté.
func _show_gain(price: float, tip: float, satisfaction: float, at: Vector2) -> void:
	var text := _skin.text("gain_tip" if tip > 0.0 else "gain", {"price": roundi(price), "tip": roundi(tip)})
	_float_text(text, _skin.color("danger").lerp(_skin.color("good"), satisfaction), at)


## Un texto que sube desde un punto del local y desaparece.
func _float_text(text: String, color: Color, at: Vector2) -> void:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", 44)
	label.add_theme_color_override("font_color", color)
	label.add_theme_constant_override("outline_size", 12)
	label.add_theme_color_override("font_outline_color", _skin.color("background"))
	label.position = _world.head_position(at)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_rings.add_child(label)
	label.position.x -= label.get_minimum_size().x / 2.0
	var tween := label.create_tween().set_parallel()
	tween.tween_property(label, "position:y", label.position.y - 80.0, FLOAT_TIME)
	tween.tween_property(label, "modulate:a", 0.0, FLOAT_TIME).set_ease(Tween.EASE_IN)
	tween.chain().tween_callback(label.queue_free)


func _apply_colors() -> void:
	theme = GameTheme.screen(_skin)
	GameTheme.make_title(_money_label)
	_money_label.add_theme_color_override("font_color", _skin.color("accent"))
	_clock.skin = _skin
	_money_panel.add_theme_stylebox_override("panel", GameTheme.plank(_skin, 2, Vector2(40, 16)))
	_closing_label.add_theme_stylebox_override("normal", GameTheme.plank(_skin, 1, Vector2(36, 10)))
	for paper: PanelContainer in [_page, _staff, _notice]:
		paper.theme = GameTheme.paper(_skin)
		paper.add_theme_stylebox_override("panel", GameTheme.paper_box(_skin, 38))


func _exit_tree() -> void:
	GameAudio.loops({})
	_keep_awake(false)
	Engine.time_scale = 1.0
	if _day != null:
		_day.clear()


func _notification(what: int) -> void:
	# Al irse a otra app en mitad de la jornada, a la vuelta espera en pausa.
	if what == NOTIFICATION_APPLICATION_PAUSED and _is_playing() and not _pause.visible:
		_open_pause()
	if what != NOTIFICATION_WM_GO_BACK_REQUEST:
		return
	# El botón «atrás» de Android: un paso atrás, hasta el menú.
	if _story != null:
		_story.skip()
	elif _colors.visible:
		_colors.close()
	elif _pause.visible:
		_pause.close()
	elif _is_playing():
		_open_pause()
	elif _build.visible:
		_build.go_back()
	elif _staff.visible or _notice.visible:
		_staff.hide()
		_notice.hide()
		_open_board()
	else:
		_go_to_menu()
