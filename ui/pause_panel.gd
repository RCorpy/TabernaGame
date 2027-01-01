class_name PausePanel
extends ColorRect
## El menú de pausa: seguir, cerrar la puerta y el idioma. Fuera de la jornada son los ajustes.
## Mientras está abierto, el juego se para.

signal closed
## Cerrar la puerta: no entra nadie más.
signal door_chosen
signal language_chosen(id: String)

const WIDTH := 560.0
const SHADE := 0.55
const BUTTON_HEIGHT := 92.0

var _skin: GameSkin
var _language: String
var _in_day := false
var _can_close_door := false
var _paper := PanelContainer.new()
var _lines := VBoxContainer.new()


func _init(skin: GameSkin, language: String) -> void:
	_skin = skin
	_language = language if skin.languages.has(language) else str(skin.languages.keys()[0]) if not skin.languages.is_empty() else ""
	process_mode = Node.PROCESS_MODE_ALWAYS
	hide()
	color = Color(0, 0, 0, SHADE)
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	_paper.custom_minimum_size.x = WIDTH
	_paper.theme = GameTheme.paper(skin)
	_paper.add_theme_stylebox_override("panel", GameTheme.paper_box(skin, 38))
	center.add_child(_paper)
	_lines.add_theme_constant_override("separation", 18)
	_paper.add_child(_lines)


## in_day dice si se está a mitad de una jornada, y can_close_door, si la puerta sigue abierta.
func open(in_day: bool, can_close_door: bool) -> void:
	_in_day = in_day
	_can_close_door = can_close_door
	_refresh()
	show()
	get_tree().paused = true


func close() -> void:
	hide()
	get_tree().paused = false
	closed.emit()


func _exit_tree() -> void:
	get_tree().paused = false


func _refresh() -> void:
	for child in _lines.get_children():
		_lines.remove_child(child)
		child.queue_free()
	_add_label(_skin.text("pause" if _in_day else "settings"), 40)
	_add_button(_lines, _skin.text("pause_go" if _in_day else "back"), close)
	if _can_close_door:
		_add_button(_lines, _skin.text("close_door"), func() -> void:
			door_chosen.emit()
			close())
		_add_label(_skin.text("close_door_info"), 23)
	if _skin.languages.size() > 1:
		_add_languages()


## Un botón por idioma. El de ahora, apagado.
func _add_languages() -> void:
	_add_label(_skin.text("language"), 28)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	_lines.add_child(row)
	for id: String in _skin.languages:
		var button := _add_button(row, str(_skin.languages[id]), func() -> void:
			_language = id
			language_chosen.emit(id)
			_refresh())
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.disabled = id == _language


func _add_button(parent: Control, text: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size.y = BUTTON_HEIGHT
	button.add_theme_font_size_override("font_size", 30)
	button.pressed.connect(action)
	parent.add_child(button)
	return button


func _add_label(text: String, font_size: int) -> void:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", font_size)
	_lines.add_child(label)
