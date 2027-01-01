class_name PausePanel
extends PaperMenu
## La pausa: seguir, cerrar la puerta, el idioma y salir al menú. Fuera de la jornada son los ajustes.

## Cerrar la puerta: no entra nadie más.
signal door_chosen
signal language_chosen(id: String)
## Salir al menú inicial.
signal left

var _language: String
var _in_day := false
var _can_close_door := false
var _can_leave := false
## True si se ha tocado salir una vez a mitad de la jornada. A la segunda se sale.
var _leaving := false


func _init(skin: GameSkin, language: String) -> void:
	super(skin)
	_language = language if skin.languages.has(language) else str(skin.languages.keys()[0]) if not skin.languages.is_empty() else ""


## in_day dice si se está a mitad de una jornada; can_close_door, si la puerta sigue abierta, y can_leave, si hay un menú al que volver.
func open(in_day: bool, can_close_door: bool, can_leave := true) -> void:
	_in_day = in_day
	_can_close_door = can_close_door
	_can_leave = can_leave
	_leaving = false
	_show()


func _fill() -> void:
	_add_label(_lines, _skin.text("pause" if _in_day else "settings"), 40)
	_add_button(_lines, _skin.text("pause_go" if _in_day else "back"), close)
	if _can_close_door:
		_add_button(_lines, _skin.text("close_door"), func() -> void:
			door_chosen.emit()
			close())
		_add_label(_lines, _skin.text("close_door_info"), 22)
	if _skin.languages.size() > 1:
		_add_languages()
	if _can_leave:
		var button := _add_button(_lines, _skin.text("to_menu_sure" if _leaving else "to_menu"), _leave)
		if _leaving:
			button.theme_type_variation = "DangerButton"


## Un botón por idioma. El de ahora, apagado.
func _add_languages() -> void:
	var row := _add_row()
	_add_label(row, _skin.text("language"), 28).size_flags_vertical = Control.SIZE_SHRINK_CENTER
	for id: String in _skin.languages:
		var button := _add_button(row, str(_skin.languages[id]), func() -> void:
			_language = id
			language_chosen.emit(id)
			_refresh())
		button.disabled = id == _language


## A mitad de la jornada se pierde lo de hoy: pide un segundo toque.
func _leave() -> void:
	if _in_day and not _leaving:
		_leaving = true
		_refresh()
	else:
		left.emit()
