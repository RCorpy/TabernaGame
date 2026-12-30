extends Control
## Pantalla de juego: une la jornada, el local en 3D y los marcadores.

const FLOAT_TIME := 0.9

var _rules: GameRules
var _state: GameState
var _skin: GameSkin
var _day: Day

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
	_build_button.text = _skin.text("build")
	_build_button.pressed.connect(func() -> void:
		_panel.hide()
		_build.open())
	_show_panel(_skin.name, _skin.text("start_info"), _skin.text("start"))
	_update_labels()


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
	elif target.has("stain"):
		sent = _day.send_to_stain(target["stain"])
		point = target["stain"].position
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
	_day = Day.new(_state.building, rng, _state.reputation)
	_day.money_earned.connect(_show_gain)
	_day.finished.connect(_close_day)
	_world.show_day(_day)
	_rings.day = _day
	_panel.hide()


func _close_day() -> void:
	_show_panel(
		_skin.text("summary_title", {"day": _state.day_number}),
		_skin.text("summary", {
			"earned": _money_text(_day.earned),
			"tips": roundi(_day.tips),
			"served": _day.served,
			"lost": _day.lost,
			"away": _day.turned_away,
			"speed": _percent(_day.average_score("speed")),
			"quality": _percent(_day.average_score("quality")),
			"clean": _percent(_day.average_score("clean")),
			"before": _percent(_state.reputation),
			"after": _percent(_day.reputation),
		}),
		_skin.text("next_day"),
	)
	_state.end_day(_day.earned, _day.reputation)
	_save()
	_update_labels()


func _show_panel(title: String, text: String, button: String) -> void:
	_panel_title.text = title
	_panel_text.text = text
	_panel_button.text = button
	_panel.show()


func _update_labels() -> void:
	var playing := _day != null and not _day.is_finished
	_money_label.text = _money_text(_state.money + (_day.earned if playing else 0.0))
	var closing := playing and not _day.is_open
	_day_label.text = _skin.text("closing") if closing else _skin.text("day", {
		"day": _state.day_number,
		"reputation": _percent(_day.reputation if playing else _state.reputation),
	})
	_clock.value = _day.time_left / float(_rules.day["seconds"]) if playing else 1.0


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
	theme.set_color("font_color", "Label", _skin.color("text"))
	_money_label.add_theme_color_override("font_color", _skin.color("accent"))
	_panel_title.add_theme_color_override("font_color", _skin.color("accent"))
	_panel.add_theme_stylebox_override("panel", _box(_skin.color("panel"), 32))
	for corner: PanelContainer in [_money_panel, _day_panel]:
		corner.add_theme_stylebox_override("panel", _box(_skin.color("panel"), 16))
	_clock.add_theme_stylebox_override("background", _box(_skin.color("background"), 0))
	_clock.add_theme_stylebox_override("fill", _box(_skin.color("accent"), 0))
	_build.add_theme_stylebox_override("panel", _box(_skin.color("panel"), 20))
	for state: String in ["normal", "hover", "pressed", "focus", "disabled"]:
		var color := _skin.color("accent").darkened(0.15 if state == "pressed" else 0.0)
		if state == "disabled":
			color.a = 0.35
		theme.set_stylebox(state, "Button", _box(color, 16))
		theme.set_stylebox(state, "SmallButton", _box(color, 10))
	for state: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_disabled_color"]:
		theme.set_color(state, "Button", _skin.color("background"))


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
