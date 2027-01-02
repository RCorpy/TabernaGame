class_name SignMenu
extends ColorRect
## Un menú de tablas de madera que cuelga de dos cadenas, con lo de detrás oscurecido. Mientras está abierto, el juego se para.
## La pausa y las partidas son dos de ellos.

signal closed

const WIDTH := 640.0
const SHADE := 0.55
const BUTTON_HEIGHT := 76.0
const GAP := 14
const ICON := 42
## A qué parte del ancho va cada cadena.
const CHAIN_AT: Array[float] = [0.24, 0.76]
## Lo que tarda en caer al abrirse, y desde qué altura.
const DROP_TIME := 0.35
const DROP := 500.0

var _skin: GameSkin
var _lines := VBoxContainer.new()
## Lo que cae: las cadenas y las tablas.
var _hanger := Control.new()
var _chains := Control.new()


func _init(skin: GameSkin) -> void:
	_skin = skin
	process_mode = Node.PROCESS_MODE_ALWAYS
	hide()
	color = Color(0, 0, 0, SHADE)
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_hanger.set_anchors_preset(Control.PRESET_FULL_RECT)
	_hanger.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_hanger)
	_chains.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_chains.draw.connect(_draw_chains)
	_hanger.add_child(_chains)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hanger.add_child(center)
	_lines.custom_minimum_size.x = WIDTH
	_lines.add_theme_constant_override("separation", GAP)
	_lines.item_rect_changed.connect(_chains.queue_redraw)
	center.add_child(_lines)


func close() -> void:
	hide()
	get_tree().paused = false
	closed.emit()


func _show() -> void:
	_refresh()
	show()
	get_tree().paused = true
	_hanger.position.y = -DROP
	create_tween().tween_property(_hanger, "position:y", 0.0, DROP_TIME).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _exit_tree() -> void:
	get_tree().paused = false


## Cada menú escribe aquí lo suyo.
func _fill() -> void:
	pass


func _refresh() -> void:
	for child in _lines.get_children():
		_lines.remove_child(child)
		child.queue_free()
	_fill()


## Vienen de más arriba de la pantalla y pasan por detrás de las tablas.
func _draw_chains() -> void:
	for at in CHAIN_AT:
		Chain.draw(_chains, Vector2(_lines.position.x + WIDTH * at, -DROP), _lines.position.y + _lines.size.y - BUTTON_HEIGHT / 2.0)


func _add_row() -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", GAP)
	_lines.add_child(row)
	return row


## El cartel de arriba, con su filete dorado.
func _add_title(text: String) -> void:
	var title := _add_sign(SignBox.new(_skin.color("board").darkened(0.38), _skin.color("accent"), 16.0), text, 38)
	title.custom_minimum_size.x = WIDTH * 0.62
	title.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	GameTheme.make_title(title.get_child(0) as Label).add_theme_color_override("font_color", _skin.color("accent"))


## Una tabla más oscura, que solo se lee.
func _add_note(text: String) -> void:
	_add_sign(PlanksBox.new(_skin.color("board").darkened(0.45), 1, 0.0, Vector2(30, 8)), text, 20)


func _add_sign(box: StyleBox, text: String, font_size: int) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", box)
	_lines.add_child(panel)
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	panel.add_child(label)
	return panel


## Una tabla con un dibujo y una barra para arrastrar, de 0 a 1.
func _add_slider(parent: Control, picture: Texture2D, text: String, value: float, changed: Callable) -> HSlider:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", PlanksBox.new(_skin.color("board"), 1, 0.0, Vector2(40, 6)))
	panel.custom_minimum_size.y = BUTTON_HEIGHT
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(panel)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", GAP)
	panel.add_child(row)
	var icon := TextureRect.new()
	icon.texture = picture
	icon.custom_minimum_size = Vector2(ICON, ICON)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	row.add_child(icon)
	var column := VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", 0)
	row.add_child(column)
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", 18)
	column.add_child(label)
	var slider := HSlider.new()
	slider.max_value = 1.0
	slider.step = 0.05
	slider.value = value
	slider.scrollable = false
	slider.custom_minimum_size.y = 36
	slider.value_changed.connect(changed)
	column.add_child(slider)
	return slider


func _add_button(parent: Control, picture: Texture2D, text: String, action: Callable) -> Button:
	var button := Button.new()
	button.theme_type_variation = "PlankButton"
	button.icon = picture
	button.text = text
	button.custom_minimum_size.y = BUTTON_HEIGHT
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.add_theme_constant_override("icon_max_width", ICON)
	button.add_theme_font_size_override("font_size", 28)
	button.pressed.connect(action)
	parent.add_child(button)
	return button
