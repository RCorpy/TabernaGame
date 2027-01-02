class_name ShopCard
extends Button
## Una tarjeta de Reformas: un papel clavado con una foto, un nombre y, si se compra, su precio.

const HEIGHT := 156.0
## Lo mínimo. Con un nombre largo es más ancha.
const WIDTH := 164.0
const MARGIN := 10
const NAIL := 5.0
const NAME_SIZE := 20
const PRICE_SIZE := 27
## Una sección no tiene precio: su nombre va más grande.
const SECTION_SIZE := 27
const BADGE := Vector2(46, 46)
## Lo que se oscurece si no se puede tocar.
const OFF := Color(0.66, 0.64, 0.62)

var _skin: GameSkin
var _lines := VBoxContainer.new()
## Solo lo tienen las que se compran.
var _price: Label


func _init(skin: GameSkin, picture: Texture2D, title: String, has_price: bool, variant: int) -> void:
	_skin = skin
	theme = GameTheme.paper(skin)
	for state in GameTheme.STATES:
		add_theme_stylebox_override(state, GameTheme.paper_box(skin, MARGIN, variant, 0.12 if state == "pressed" else 0.0))
	# Deja que al deslizar sobre las tarjetas se mueva la lista.
	mouse_filter = Control.MOUSE_FILTER_PASS
	_lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lines.add_theme_constant_override("separation", -2)
	var photo := Photos.frame(picture, Vector2.ZERO)
	photo.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_lines.add_child(photo)
	var label := _add_label(title, NAME_SIZE if has_price else SECTION_SIZE)
	if not has_price:
		GameTheme.make_title(label)
	else:
		_price = _add_label("", PRICE_SIZE)
	add_child(_lines)
	_lines.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, MARGIN)
	custom_minimum_size = Vector2(WIDTH, HEIGHT)


## Hasta que no está en la pantalla no se sabe lo que mide su letra.
func _ready() -> void:
	custom_minimum_size.x = maxf(WIDTH, _lines.get_combined_minimum_size().x + MARGIN * 2.2)


func _draw() -> void:
	PlanksBox.nail(get_canvas_item(), Vector2(size.x / 2.0, NAIL + 3.0), NAIL)


## Una señal en la esquina, como la flecha de mejorar.
func add_badge(picture: Texture2D) -> void:
	var badge := Photos.frame(picture, BADGE)
	badge.modulate = _skin.color("good").darkened(0.5)
	badge.position = Vector2(MARGIN, MARGIN)
	add_child(badge)


## Lo que cuesta, o lo que falta para poder comprarlo. En rojo, si es que no llega el dinero.
func set_price(text: String, can_buy: bool, is_expensive: bool) -> void:
	_price.text = text
	_price.add_theme_color_override("font_color", _skin.color("danger").darkened(0.35) if is_expensive else _skin.color("background"))
	set_available(can_buy)


func set_available(is_available: bool) -> void:
	disabled = not is_available
	self_modulate = Color.WHITE if is_available else OFF


func _add_label(content: String, font_size: int) -> Label:
	var label := Label.new()
	label.text = content
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	_lines.add_child(label)
	return label
