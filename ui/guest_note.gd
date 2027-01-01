class_name GuestNote
extends PanelContainer
## Un aviso arriba, en medio, con el cliente especial que acaba de entrar y qué se puede hacer, o cómo ha acabado.
## No para el juego ni se come los toques.

const WIDTH := 640.0
const PHOTO := Vector2(84, 84)
const SECONDS := 7.0

var _skin: GameSkin
var _photos: Photos
var _picture := Photos.frame(null, PHOTO)
var _label := Label.new()
var _tween: Tween


func _init(skin: GameSkin, photos: Photos) -> void:
	_skin = skin
	_photos = photos
	hide()
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	theme = GameTheme.paper(skin)
	add_theme_stylebox_override("panel", GameTheme.paper_box(skin, 14))
	var line := HBoxContainer.new()
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.add_theme_constant_override("separation", 12)
	add_child(line)
	line.add_child(_picture)
	_label.custom_minimum_size.x = WIDTH - PHOTO.x
	_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_label.add_theme_font_size_override("font_size", 23)
	line.add_child(_label)


## what es "info", al entrar, o cómo ha acabado: ver Day.guest_done.
func open(data: Dictionary, what: String) -> void:
	_picture.texture = _photos.guest(data["id"])
	_label.text = "%s. %s" % [_skin.name_of(data["id"]), _skin.text("%s_%s" % [data["id"], what], {"cost": roundi(float(data.get("cost", 0.0)))})]
	reset_size()
	modulate.a = 1.0
	show()
	if _tween != null:
		_tween.kill()
	# Hay que poder leerlo, aunque la jornada vaya más rápida.
	_tween = create_tween().set_ignore_time_scale()
	_tween.tween_interval(SECONDS)
	_tween.tween_property(self, "modulate:a", 0.0, 0.4)
	_tween.tween_callback(hide)
