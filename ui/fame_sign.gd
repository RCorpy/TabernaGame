class_name FameSign
extends PanelContainer
## La tabla del tablón con el nivel, la fama y la que pide el nivel siguiente.

const WIDTH := 320.0
const FONT_SIZE := 22
const BAR := 20.0
const DAY_SIZE := 9.0
const DAY_GAP := 28.0
const FILL_TIME := 0.7

var _skin: GameSkin
var _state: GameState
var _level := Label.new()
var _fame := Label.new()
var _bar := Control.new()
## Lo llena que se ve la barra, de 0 a 1.
var _shown := 0.0


func _init(skin: GameSkin, state: GameState) -> void:
	_skin = skin
	_state = state
	custom_minimum_size.x = WIDTH
	mouse_filter = MOUSE_FILTER_IGNORE
	add_theme_stylebox_override("panel", GameTheme.plank(skin, 2, Vector2(26, 8)))
	var lines := VBoxContainer.new()
	lines.alignment = BoxContainer.ALIGNMENT_CENTER
	add_child(lines)
	var texts := HBoxContainer.new()
	lines.add_child(texts)
	for label: Label in [_level, _fame]:
		label.add_theme_font_size_override("font_size", FONT_SIZE)
		texts.add_child(label)
	_level.size_flags_horizontal = SIZE_EXPAND_FILL
	_level.add_theme_color_override("font_color", skin.color("accent"))
	_bar.custom_minimum_size.y = BAR
	_bar.draw.connect(_draw_bar)
	lines.add_child(_bar)


## Escribe lo de ahora. La barra llega a su sitio poco a poco, desde donde estaba.
func open() -> void:
	var fame := roundi(_state.reputation * 100.0)
	var goal := _goal()
	_level.text = _skin.text("fame_level", {"level": _state.level})
	_fame.text = _skin.text("fame_goal", {"fame": fame, "goal": goal}) if goal > 0 else _skin.text("fame", {"fame": fame})
	var full := clampf(fame / float(goal if goal > 0 else 100), 0.0, 1.0)
	create_tween().tween_method(_fill, _shown, full, FILL_TIME).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


## La fama que hace falta. 0 si ya no hay a dónde subir.
func _goal() -> int:
	return 0 if _state.is_top_level() and not _state.has_final() else _state.next_reputation()


## Los días seguidos que hay que mantenerla. Si basta con uno, no se pintan.
func _days() -> int:
	if _goal() == 0 or _state.level_days() == 1:
		return 0
	# El último es el del encargo final.
	return _state.level_days() - (1 if _state.has_final() else 0)


func _fill(amount: float) -> void:
	_shown = amount
	_bar.queue_redraw()


func _draw_bar() -> void:
	var days := _days()
	var box := Rect2(0, 2, _bar.size.x - days * DAY_GAP, BAR - 4.0)
	_bar.draw_rect(box, _skin.color("background"))
	_bar.draw_rect(Rect2(box.position, Vector2(box.size.x * _shown, box.size.y)), _skin.color("accent"))
	for i in days:
		var center := Vector2(box.end.x + DAY_GAP * (i + 0.6), BAR / 2.0)
		_bar.draw_circle(center, DAY_SIZE, _skin.color("accent" if i < _state.streak else "background"))
