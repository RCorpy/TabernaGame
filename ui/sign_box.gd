class_name SignBox
extends StyleBox
## Un cartel de madera pintada, con las esquinas recortadas hacia dentro y un filete de color.

const CORNER := 26.0
const CORNER_STEPS := 8
const OUTLINE := 5.0
const TRIM := 5.0
## Lo que se mete el filete desde el borde.
const INSET := 11.0
const VEINS := 9

var wood: Color
var trim: Color


func _init(new_wood := Color.WHITE, new_trim := Color.WHITE, margin := 24.0) -> void:
	wood = new_wood
	trim = new_trim
	for side: Side in [SIDE_LEFT, SIDE_RIGHT, SIDE_TOP, SIDE_BOTTOM]:
		set_content_margin(side, margin)


func _draw(item: RID, rect: Rect2) -> void:
	_fill(item, _shape(Rect2(rect.position + Vector2(5, 9), rect.size), CORNER), Color(0, 0, 0, 0.4))
	_fill(item, _shape(rect, CORNER), wood.darkened(0.55))
	_fill(item, _shape(rect.grow(-OUTLINE), CORNER), wood)
	var rng := RandomNumberGenerator.new()
	rng.seed = int(rect.size.x)
	for i in VEINS:
		var y := rect.position.y + rect.size.y * (i + 1.0) / (VEINS + 1.0)
		var from := rect.position.x + CORNER + rect.size.x * rng.randf_range(0.0, 0.5)
		var to := minf(from + rect.size.x * rng.randf_range(0.2, 0.5), rect.end.x - CORNER)
		RenderingServer.canvas_item_add_line(item, Vector2(from, y), Vector2(to, y + rng.randf_range(-2, 2)), wood.darkened(0.18), 2.0)
	var line := _shape(rect.grow(-INSET), CORNER)
	line.append(line[0])
	RenderingServer.canvas_item_add_polyline(item, line, PackedColorArray([trim]), TRIM, true)


func _fill(item: RID, points: PackedVector2Array, color: Color) -> void:
	RenderingServer.canvas_item_add_polygon(item, points, PackedColorArray([color]))


## Un rectángulo al que le falta un cuarto de círculo en cada esquina.
func _shape(rect: Rect2, corner: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	var corners: Array[Vector2] = [rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y)]
	for i in corners.size():
		# Cada arco va del lado anterior al siguiente, en el sentido del reloj.
		for step in CORNER_STEPS + 1:
			var angle := PI / 2.0 * (i + 1) - PI / 2.0 * step / CORNER_STEPS
			points.append(corners[i] + Vector2.from_angle(angle) * corner)
	return points
