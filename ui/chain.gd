class_name Chain
## Una cadena de hierro, para los carteles que cuelgan.

const LINK := Vector2(5, 8)


## La dibuja hacia abajo, desde un punto hasta esa altura.
static func draw(canvas: CanvasItem, from: Vector2, to_y: float) -> void:
	var y := from.y
	var is_side := false
	while y < to_y:
		# Un eslabón de frente y otro de canto.
		canvas.draw_set_transform(Vector2(from.x, y), 0.0, Vector2(LINK.x * (0.35 if is_side else 1.0), LINK.y))
		canvas.draw_arc(Vector2.ZERO, 1.0, 0.0, TAU, 14, Color(0.16, 0.15, 0.15), 0.75)
		canvas.draw_arc(Vector2.ZERO, 1.0, 0.0, TAU, 14, Color(0.56, 0.56, 0.58), 0.35)
		y += LINK.y * 1.45
		is_side = not is_side
	canvas.draw_set_transform(Vector2.ZERO)
