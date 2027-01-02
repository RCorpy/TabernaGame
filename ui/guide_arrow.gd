class_name GuideArrow
extends Control
## Una flecha que bota señalando lo que hay que tocar. target devuelve el botón o el papel, o null si no toca señalar nada.

const SIZE := Vector2(60, 64)
const BOUNCE := 16.0
## Botes por segundo.
const SPEED := 1.3
const OUTLINE := 7.0
## Lo que la punta se mete en lo que señala.
const OVERLAP := 14.0

var _skin: GameSkin
var _target: Callable
var _time := 0.0


func _init(skin: GameSkin, target := Callable()) -> void:
	_skin = skin
	_target = target
	mouse_filter = MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	var control: Control = _target.call()
	if control == null or not control.is_visible_in_tree():
		return
	var box := control.get_global_rect()
	# A lo que está en la mitad de arriba de la pantalla se le señala desde abajo, para no tapar los botones.
	var is_up := box.get_center().y < get_viewport_rect().size.y / 2.0
	var tip := Vector2(box.get_center().x, box.end.y - OVERLAP if is_up else box.position.y + OVERLAP)
	_draw_arrow(get_global_transform().affine_inverse() * tip, is_up)


func _draw_arrow(tip: Vector2, is_up := false) -> void:
	# Hacia dónde queda la cola: por encima de la punta o por debajo.
	var back := 1.0 if is_up else -1.0
	tip.y += absf(sin(_time * PI * SPEED)) * BOUNCE * back
	var half := SIZE.x / 2.0
	var shape := PackedVector2Array()
	for point: Vector2 in [Vector2.ZERO, Vector2(-half, half), Vector2(-half * 0.42, half), Vector2(-half * 0.42, SIZE.y),
			Vector2(half * 0.42, SIZE.y), Vector2(half * 0.42, half), Vector2(half, half)]:
		shape.append(tip + point * Vector2(1, back))
	var border := shape.duplicate()
	border.append(shape[0])
	# El borde se pinta con líneas y se redondea en cada punta.
	var dark := _skin.color("background")
	draw_polyline(border, dark, OUTLINE * 2.0)
	for point in shape:
		draw_circle(point, OUTLINE, dark)
	draw_colored_polygon(shape, _skin.color("accent"))
