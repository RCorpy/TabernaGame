class_name SafeMargin
extends MarginContainer
## Margen de una pantalla. En móviles crece si hace falta, para que la cámara o las
## esquinas no tapen nada. Los márgenes normales son los que tenga puestos en la escena.

## Hueco entre la cámara y lo primero que se ve.
const GAP := 12.0

@onready var _top := get_theme_constant("margin_top")
@onready var _bottom := get_theme_constant("margin_bottom")
@onready var _left := get_theme_constant("margin_left")
@onready var _right := get_theme_constant("margin_right")


func _ready() -> void:
	if OS.has_feature("mobile"):
		get_viewport().size_changed.connect(_update)
		_update()


func _update() -> void:
	var window := Vector2(DisplayServer.window_get_size())
	var safe := Rect2(DisplayServer.get_display_safe_area())
	if window.y <= 0.0 or not safe.has_area():
		return
	# De píxeles del móvil a unidades del juego.
	var unit := get_viewport_rect().size.y / window.y
	_grow("margin_top", _top, safe.position.y * unit)
	_grow("margin_bottom", _bottom, (window.y - safe.end.y) * unit)
	_grow("margin_left", _left, safe.position.x * unit)
	_grow("margin_right", _right, (window.x - safe.end.x) * unit)


func _grow(side: String, normal: int, covered: float) -> void:
	var margin := maxi(normal, ceili(covered + GAP)) if covered > 0.0 else normal
	add_theme_constant_override(side, margin)
