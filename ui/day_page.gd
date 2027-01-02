class_name DayPage
extends PanelContainer
## La hoja con lo que ha pasado en el día. Se va escribiendo sola; al tocarla sale entera.

signal closed

const LETTER_TIME := 0.012
const FONT_SIZE := 26

var _skin: GameSkin
var _writing: Tween

@onready var _title: Label = %PanelTitle
@onready var _photo: TextureRect = %PanelPhoto
@onready var _rows: GridContainer = %PanelRows
@onready var _text: Label = %PanelText
@onready var _button: Button = %PanelButton


func setup(skin: GameSkin) -> void:
	_skin = skin
	GameTheme.make_title(_title)
	_button.pressed.connect(func() -> void: closed.emit())


## Una hoja solo con texto, como las instrucciones, y un dibujo si hace falta.
func show_text(title: String, text: String, button: String, picture: Texture2D = null) -> void:
	_photo.texture = picture
	_fill(title, [], text, button)


## data es GameState.last_day. note es lo que va debajo de los números.
func show_day(title: String, data: Dictionary, note: String, button: String) -> void:
	_photo.texture = null
	var rows: Array = []
	for id: String in ["earned", "tips", "wages", "served", "lost", "away"]:
		rows.append([_skin.text("day_" + id), str(roundi(data[id]))])
	var notes: Array = []
	for id: String in ["speed", "quality", "ambience", "grade"]:
		notes.append([_skin.text("day_" + id), _skin.text("percent", {"value": _percent(data[id])})])
	notes.append([_skin.text("day_reputation"), _skin.text("change", {"before": _percent(data["before"]), "after": _percent(data["reputation"])})])
	# En dos columnas: a la izquierda las cuentas y a la derecha las notas.
	var cells: Array = []
	for i in rows.size():
		cells.append_array(rows[i])
		cells.append_array(notes[i] if i < notes.size() else ["", ""])
	_fill(title, cells, note, button)


func _percent(value: float) -> int:
	return roundi(value * 100.0)


func _fill(title: String, cells: Array, text: String, button: String) -> void:
	for cell in _rows.get_children():
		_rows.remove_child(cell)
		cell.queue_free()
	_title.text = title
	_text.text = text
	_button.text = button
	_photo.visible = _photo.texture != null
	_rows.visible = not cells.is_empty()
	for i in cells.size():
		var label := Label.new()
		label.text = cells[i]
		label.add_theme_font_size_override("font_size", FONT_SIZE)
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if i % 2 == 1:
			label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		_rows.add_child(label)
	show()
	_write()


## Escribe una línea detrás de otra. El botón vale desde el principio, para no hacer esperar.
func _write() -> void:
	if _writing != null:
		_writing.kill()
	_writing = create_tween()
	for label: Label in _rows.get_children() + [_text]:
		label.visible_ratio = 0.0
		if not label.text.is_empty():
			_writing.tween_property(label, "visible_ratio", 1.0, label.text.length() * LETTER_TIME)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and _writing != null and _writing.is_running():
		_writing.custom_step(1000.0)
