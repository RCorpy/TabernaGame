class_name PausePanel
extends SignMenu
## La pausa: seguir, cerrar la puerta, los volúmenes, la vibración, el idioma y salir al menú. Fuera de la jornada son los ajustes.

## Cerrar la puerta: no entra nadie más.
signal door_chosen
signal language_chosen(id: String)
## Salir al menú inicial.
signal left
## Ver los créditos: solo desde el menú inicial.
signal credits_chosen

const ICON_PLAY := preload("res://ui/icons/play.svg")
const ICON_BACK := preload("res://ui/icons/back.svg")
const ICON_DOOR := preload("res://ui/icons/door.svg")
const ICON_HOME := preload("res://ui/icons/home.svg")
const ICON_CREDITS := preload("res://ui/icons/scroll.svg")
const ICON_MUSIC := preload("res://ui/icons/music.svg")
const ICON_SOUND := preload("res://ui/icons/sound.svg")
const ICON_VIBRATION := preload("res://ui/icons/vibration.svg")
const ICON_VIBRATION_OFF := preload("res://ui/icons/vibration_off.svg")
## Las banderas, por el id de su idioma. Sin ella, solo se ve el nombre.
const FLAGS := "res://ui/icons/flags"
const OTHER := Color(0.62, 0.62, 0.62)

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
	_add_title(_skin.text("pause" if _in_day else "settings"))
	_add_button(_lines, ICON_PLAY if _in_day else ICON_BACK, _skin.text("pause_go" if _in_day else "back"), close)
	if _can_close_door:
		_add_button(_lines, ICON_DOOR, _skin.text("close_door"), func() -> void:
			door_chosen.emit()
			close())
		_add_note(_skin.text("close_door_info"))
	_add_volumes()
	if _skin.languages.size() > 1:
		_add_languages()
	if _can_leave:
		var button := _add_button(_lines, ICON_HOME, _skin.text("to_menu_sure" if _leaving else "to_menu"), _leave)
		if _leaving:
			button.theme_type_variation = "DangerPlank"
	else:
		_add_button(_lines, ICON_CREDITS, _skin.text("credits"), func() -> void:
			close()
			credits_chosen.emit())


## El de la música se oye al moverlo; el de los efectos, al soltarlo, con uno de muestra.
func _add_volumes() -> void:
	var row := _add_row()
	_add_volume(row, ICON_MUSIC, "music", GameAudio.MUSIC)
	_add_volume(row, ICON_SOUND, "effects", GameAudio.EFFECTS).drag_ended.connect(func(_is_changed: bool) -> void: GameAudio.play("coin"))
	_add_vibration(row)


## Una tabla cuadrada, solo con su dibujo. Al encenderla vibra, para notar cómo es.
func _add_vibration(row: Control) -> void:
	var is_on := Settings.vibrates()
	var button := _add_button(row, ICON_VIBRATION if is_on else ICON_VIBRATION_OFF, "", func() -> void:
		Settings.set_vibrates(not is_on)
		Vibration.play("level_up")
		_refresh())
	button.size_flags_horizontal = Control.SIZE_SHRINK_END
	button.custom_minimum_size.x = BUTTON_HEIGHT
	button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if not is_on:
		button.modulate = OTHER


## Se guarda al soltarlo, no a cada paso.
func _add_volume(row: Control, picture: Texture2D, text: String, bus: String) -> HSlider:
	var slider := _add_slider(row, picture, _skin.text(text), Settings.volume(bus), func(value: float) -> void: GameAudio.set_volume(bus, value))
	slider.drag_ended.connect(func(_is_changed: bool) -> void: Settings.set_volume(bus, slider.value))
	return slider


## Una tabla por idioma, con su bandera. La del que está puesto se lee en dorado, y las demás quedan en sombra.
func _add_languages() -> void:
	var row := _add_row()
	for id: String in _skin.languages:
		var file := FLAGS.path_join(id + ".svg")
		var flag: Texture2D = load(file) if ResourceLoader.exists(file) else null
		var button := _add_button(row, flag, str(_skin.languages[id]), func() -> void:
			_language = id
			language_chosen.emit(id)
			_refresh())
		if id == _language:
			button.mouse_filter = Control.MOUSE_FILTER_IGNORE
			button.add_theme_color_override("font_color", _skin.color("accent"))
		else:
			button.modulate = OTHER


## A mitad de la jornada se pierde lo de hoy: pide un segundo toque.
func _leave() -> void:
	if _in_day and not _leaving:
		_leaving = true
		_refresh()
	else:
		left.emit()
