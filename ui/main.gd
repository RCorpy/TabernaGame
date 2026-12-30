extends Control
## Pantalla de juego: une la jornada, el local en 3D y los marcadores.

const FLOAT_TIME := 0.9

var _rules: GameRules
var _state: GameState
var _skin: GameSkin
var _day: Day
var _photos := Photos.new()

@onready var _world: WorldView = %World
@onready var _touch: TouchArea = %TouchArea
@onready var _rings: Rings = %Rings
@onready var _money_label: Label = %Money
@onready var _day_label: Label = %Day
@onready var _money_panel: PanelContainer = %MoneyPanel
@onready var _day_panel: PanelContainer = %DayPanel
@onready var _clock: ProgressBar = %Clock
@onready var _page: DayPage = %Panel
@onready var _board: BoardPanel = %BoardPanel
@onready var _publicity: PublicityPanel = %PublicityPanel
@onready var _staff: StaffPanel = %StaffPanel
@onready var _staff_bar: StaffBar = %StaffBar
@onready var _build: BuildMode = %BuildMode


func _ready() -> void:
	_rules = GameRules.from_file()
	_skin = GameSkin.current(OS.get_locale_language())
	_state = _load_state()
	_apply_colors()
	add_child(_photos)
	_photos.setup(_skin, _rules)
	_world.setup(_skin, _state.building)
	_rings.world = _world
	_rings.skin = _skin
	_page.setup(_skin)
	# El primer día no hay nada que mirar en el tablón: se abre directamente.
	_page.closed.connect(func() -> void:
		if _state.last_day.is_empty():
			_open_day()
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
	_build.bought.connect(_save)
	_build.bought.connect(_update_labels)
	_build.finished.connect(_save)
	_build.finished.connect(_open_board)
	_staff_bar.setup(_skin, _photos)
	_staff.setup(_skin, _state, _photos)
	_staff.changed.connect(_save)
	_staff.changed.connect(_update_labels)
	_staff.finished.connect(_open_board)
	_board.setup(_skin, _state, _photos)
	_board.open_chosen.connect(_open_day)
	_board.hire_chosen.connect(_open_staff)
	_board.team_chosen.connect(_open_staff.bind(null))
	_board.build_chosen.connect(func() -> void:
		_board.hide()
		_show_corners(true)
		_build.open())
	_board.page_chosen.connect(func() -> void:
		_board.hide()
		_show_page(_skin.text("summary_title", {"day": roundi(_state.last_day["day"])}), _level_text(false)))
	_board.publicity_chosen.connect(func() -> void:
		_board.hide()
		_publicity.open())
	_publicity.setup(_skin, _state, _photos)
	_publicity.changed.connect(_save)
	_publicity.changed.connect(_update_labels)
	_publicity.finished.connect(_open_board)
	# Las instrucciones, solo el primer día.
	if _state.day_number == 1:
		_page.show_text(_skin.name, _skin.text("start_info"), _skin.text("start"))
	else:
		_open_board()
	_update_labels()


## El dinero se sigue viendo, porque aquí se gasta.
func _open_board() -> void:
	_page.hide()
	_money_panel.show()
	_day_panel.hide()
	_board.open()


## Con un candidato enseña su currículum; con null, los que ya están, que ocupan todo el ancho.
func _open_staff(candidate: Employee) -> void:
	_board.hide()
	_money_panel.visible = candidate != null
	_staff.open(candidate)


func _show_page(title: String, note: String) -> void:
	_day_panel.hide()
	_page.show_day(title, _state.last_day, note)


## El panel de empleados es ancho y necesita el sitio de los marcadores.
func _show_corners(is_shown: bool) -> void:
	_money_panel.visible = is_shown
	_day_panel.visible = is_shown


func _process(delta: float) -> void:
	if _day == null or _day.is_finished:
		return
	# Si el móvil se atasca un momento, la jornada va más lenta en vez de dar un salto.
	_day.step(minf(delta, 0.05))
	_world.update(delta)
	_update_labels()


func _load_state() -> GameState:
	var state := GameState.new(_rules)
	state.restore(SaveFile.read(_save_path()))
	return state


func _save() -> void:
	SaveFile.write(_save_path(), _state.to_data())


## Cada skin tiene su partida.
func _save_path() -> String:
	return "user://saves/%s.json" % _skin.path.get_file()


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
	_day = Day.new(_state.building, rng, _state.reputation, _state.level, _state.employees, _state.publicity)
	_day.money_earned.connect(_show_gain)
	_day.finished.connect(_close_day)
	_world.show_day(_day)
	_rings.day = _day
	_staff_bar.show_day(_day)
	_page.hide()
	_board.hide()
	_show_corners(true)


func _close_day() -> void:
	_staff_bar.show_day(null)
	var is_level_up := _state.close_day(_day)
	_save()
	_update_labels()
	var title := _skin.text("level_up" if is_level_up else "summary_title", {"day": roundi(_state.last_day["day"]), "level": _state.level})
	_show_page(title, _level_text(is_level_up))


## Lo que falta para subir de nivel, o lo que trae el nuevo.
func _level_text(is_level_up: bool) -> String:
	if is_level_up:
		var text := _skin.text("level_up_info")
		for area in _state.new_areas():
			for item: Dictionary in area.get("items", []):
				text += "\n" + _skin.text("level_up_room", {"name": _skin.name_of(item["kind"])})
		return text
	if _state.is_top_level():
		return _skin.text("level_top")
	if _state.next_reputation() > 0:
		return _skin.text("level_reputation", {"next": _state.level + 1, "reputation": _state.next_reputation()})
	return _skin.text("level_progress", {
		"next": _state.level + 1,
		"streak": _state.streak,
		"days": _rules.level_days,
		"grade": _state.next_grade(),
	})


func _update_labels() -> void:
	var playing := _day != null and not _day.is_finished
	var amount := roundi(_state.money + (_day.earned if playing else 0.0))
	_money_label.text = _skin.text("hud_money", {"amount": amount, "money": _money_text(amount)})
	var closing := playing and not _day.is_open
	_day_label.text = _skin.text("closing") if closing else _skin.text("day", {
		"day": _state.day_number,
		"level": _state.level,
		"reputation": _percent(_day.reputation if playing else _state.reputation),
	})
	_clock.value = _day.remaining() if playing else 1.0


func _percent(value: float) -> int:
	return roundi(value * 100.0)


func _money_text(amount: float) -> String:
	return _skin.text("money", {"amount": roundi(amount)})


## Un «+5» que sube desde el cliente, de rojo a verde según lo contento que esté.
func _show_gain(price: float, tip: float, satisfaction: float, at: Vector2) -> void:
	var label := Label.new()
	label.text = _skin.text("gain_tip" if tip > 0.0 else "gain", {"price": roundi(price), "tip": roundi(tip)})
	label.add_theme_font_size_override("font_size", 44)
	label.add_theme_color_override("font_color", _skin.color("danger").lerp(_skin.color("good"), satisfaction))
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
	_money_label.add_theme_color_override("font_color", _skin.color("accent"))
	for corner: PanelContainer in [_money_panel, _day_panel]:
		corner.add_theme_stylebox_override("panel", GameTheme.box(_skin.color("panel"), 16))
	_build.add_theme_stylebox_override("panel", GameTheme.box(_skin.color("panel"), 20))
	for paper: PanelContainer in [_page, _staff, _publicity]:
		paper.theme = GameTheme.paper(_skin)
		paper.add_theme_stylebox_override("panel", GameTheme.paper_box(_skin, 38))


func _exit_tree() -> void:
	if _day != null:
		_day.clear()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		get_tree().quit()
