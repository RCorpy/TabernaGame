class_name PaperMenu
extends ColorRect
## Un papel con botones en mitad de la pantalla, con lo de detrás oscurecido. Mientras está abierto, el juego se para.
## La pausa y las partidas son dos de ellos.

signal closed

const WIDTH := 640.0
const SHADE := 0.55
const BUTTON_HEIGHT := 80.0

var _skin: GameSkin
var _lines := VBoxContainer.new()


func _init(skin: GameSkin) -> void:
	_skin = skin
	process_mode = Node.PROCESS_MODE_ALWAYS
	hide()
	color = Color(0, 0, 0, SHADE)
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var paper := PanelContainer.new()
	paper.custom_minimum_size.x = WIDTH
	paper.theme = GameTheme.paper(skin)
	paper.add_theme_stylebox_override("panel", GameTheme.paper_box(skin, 38))
	center.add_child(paper)
	_lines.add_theme_constant_override("separation", 16)
	paper.add_child(_lines)


func close() -> void:
	hide()
	get_tree().paused = false
	closed.emit()


func _show() -> void:
	_refresh()
	show()
	get_tree().paused = true


func _exit_tree() -> void:
	get_tree().paused = false


## Cada papel escribe aquí lo suyo.
func _fill() -> void:
	pass


func _refresh() -> void:
	for child in _lines.get_children():
		_lines.remove_child(child)
		child.queue_free()
	_fill()


func _add_row() -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	_lines.add_child(row)
	return row


func _add_button(parent: Control, text: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size.y = BUTTON_HEIGHT
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.add_theme_font_size_override("font_size", 28)
	button.pressed.connect(action)
	parent.add_child(button)
	return button


func _add_label(parent: Control, text: String, font_size: int) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.add_theme_font_size_override("font_size", font_size)
	parent.add_child(label)
	return label
