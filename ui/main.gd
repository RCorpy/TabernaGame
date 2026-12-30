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
@onready var _panel: PanelContainer = %Panel
@onready var _panel_title: Label = %PanelTitle
@onready var _panel_text: Label = %PanelText
@onready var _panel_button: Button = %PanelButton
@onready var _build_button: Button = %BuildButton
@onready var _staff_button: Button = %StaffButton
@onready var _staff: StaffPanel = %StaffPanel
@onready var _staff_bar: StaffBar = %StaffBar
@onready var _build: BuildMode = %BuildMode


func _ready() -> void:
	_rules = GameRules.from_file()
	_skin = GameSkin.current(OS.get_locale_language())
	_state = _load_state()
	_apply_colors()
	_world.setup(_skin, _state.building)
	_rings.world = _world
	_rings.skin = _skin
	_panel_button.pressed.connect(_open_day)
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
	_build.finished.connect(_panel.show)
	add_child(_photos)
	_photos.setup(_skin, _rules)
	_staff_bar.setup(_skin, _photos)
	_staff.setup(_skin, _state, _photos)
	_staff.changed.connect(_save)
	_staff.changed.connect(_update_labels)
	_staff.finished.connect(func() -> void:
		_panel.show()
		_show_corners(true))
	_staff_button.text = _skin.text("staff")
	_staff_button.pressed.connect(func() -> void:
		_panel.hide()
		_show_corners(false)
		_staff.open())
	_build_button.text = _skin.text("build")
	_build_button.pressed.connect(func() -> void:
		_panel.hide()
		_build.open())
	_show_panel(_skin.name, _skin.text("start_info"), _skin.text("start"))
	_update_labels()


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
	_day = Day.new(_state.building, rng, _state.reputation, _state.level, _state.employees)
	_day.money_earned.connect(_show_gain)
	_day.finished.connect(_close_day)
	_world.show_day(_day)
	_rings.day = _day
	_staff_bar.show_day(_day)
	_panel.hide()


func _close_day() -> void:
	_staff_bar.show_day(null)
	var finished_day := _state.day_number
	var before := _state.reputation
	var wages := _state.wages()
	var is_level_up := _state.end_day(_day.earned, _day.reputation, _day.grade())
	_save()
	_update_labels()
	var text := _skin.text("summary", {
		"earned": _money_text(_day.earned),
		"tips": roundi(_day.tips),
		"wages": roundi(wages),
		"served": _day.served,
		"lost": _day.lost,
		"away": _day.turned_away,
		"speed": _percent(_day.average_score("speed")),
		"quality": _percent(_day.average_score("quality")),
		"ambience": _percent(_day.average_score("ambience")),
		"grade": _percent(_day.grade()),
		"before": _percent(before),
		"after": _percent(_day.reputation),
	})
	var title := _skin.text("level_up" if is_level_up else "summary_title", {"day": finished_day, "level": _state.level})
	_show_panel(title, "%s\n\n%s" % [text, _level_text(is_level_up)], _skin.text("next_day"))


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


func _show_panel(title: String, text: String, button: String) -> void:
	_panel_title.text = title
	_panel_text.text = text
	_panel_button.text = button
	_panel.show()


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
	theme = Theme.new()
	theme.set_type_variation("SmallButton", "Button")
	theme.set_type_variation("PhotoButton", "Button")
	theme.set_type_variation("ChosenButton", "PhotoButton")
	theme.set_color("font_color", "Label", _skin.color("text"))
	_money_label.add_theme_color_override("font_color", _skin.color("accent"))
	_panel_title.add_theme_color_override("font_color", _skin.color("accent"))
	_panel.add_theme_stylebox_override("panel", _box(_skin.color("panel"), 32))
	for corner: PanelContainer in [_money_panel, _day_panel]:
		corner.add_theme_stylebox_override("panel", _box(_skin.color("panel"), 16))
	theme.set_stylebox("background", "ProgressBar", _box(_skin.color("background"), 0))
	theme.set_stylebox("fill", "ProgressBar", _box(_skin.color("accent"), 0))
	_staff.add_theme_stylebox_override("panel", _box(_skin.color("panel"), 32))
	_build.add_theme_stylebox_override("panel", _box(_skin.color("panel"), 20))
	for state: String in ["normal", "hover", "pressed", "focus", "disabled"]:
		var color := _skin.color("accent").darkened(0.15 if state == "pressed" else 0.0)
		if state == "disabled":
			color.a = 0.35
		theme.set_stylebox(state, "Button", _box(color, 16))
		theme.set_stylebox(state, "SmallButton", _box(color, 10))
		theme.set_stylebox(state, "PhotoButton", _box(Color(_skin.color("text").darkened(0.15 if state == "pressed" else 0.0), color.a), 8))
	for state: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_disabled_color"]:
		theme.set_color(state, "Button", _skin.color("background"))
	for state: String in ["normal", "hover", "pressed", "focus", "disabled"]:
		var alpha := 0.4 if state == "disabled" else 1.0
		theme.set_color("icon_%s_color" % state, "Button", Color(_skin.color("background"), alpha))
		theme.set_stylebox(state, "ChosenButton", _box(_skin.color("accent"), 8))
		# Las fotos, sin teñir.
		theme.set_color("icon_%s_color" % state, "PhotoButton", Color(1, 1, 1, alpha))


func _exit_tree() -> void:
	if _day != null:
		_day.clear()


func _box(color: Color, margin: float) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.set_corner_radius_all(16)
	box.set_content_margin_all(margin)
	return box


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		get_tree().quit()
