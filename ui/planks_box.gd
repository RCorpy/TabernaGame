class_name PlanksBox
extends StyleBox
## Tablas de madera viejas, clavadas a dos listones. Sirve para el tablón y para los letreros.

const GAP := 4.0
const UNEVEN := 9.0
const NAIL := 5.0
## Una tabla suelta más corta que esto, o con el dibujo pegado al borde, es un botón pequeño: más recta y sin clavos, que taparían el dibujo.
const SHORT := 240.0
const SHORT_UNEVEN := 2.0

var color: Color
var planks: int
## Ancho de los listones de los lados.
var batten: float


func _init(new_color := Color.WHITE, new_planks := 1, new_batten := 0.0, margin := Vector2.ZERO) -> void:
	color = new_color
	planks = new_planks
	batten = new_batten
	for side: Side in [SIDE_LEFT, SIDE_RIGHT]:
		set_content_margin(side, margin.x)
	for side: Side in [SIDE_TOP, SIDE_BOTTOM]:
		set_content_margin(side, margin.y)


func _draw(item: RID, rect: Rect2) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = planks * 100 + int(rect.size.x)
	var height := rect.size.y / planks
	var is_short := planks == 1 and (rect.size.x < SHORT or get_content_margin(SIDE_LEFT) < UNEVEN + 14.0 + NAIL)
	var uneven := SHORT_UNEVEN if is_short else UNEVEN
	RenderingServer.canvas_item_add_rect(item, Rect2(rect.position + Vector2(uneven + 4, 5 if is_short else 8), rect.size - Vector2(uneven * 2 + 4, 0)), Color(0, 0, 0, 0.4))
	RenderingServer.canvas_item_add_rect(item, rect.grow_individual(-uneven, -3, -uneven, -3), color.darkened(0.6))
	for i in planks:
		var left := rect.position.x + rng.randf_range(0.0, uneven)
		var right := rect.end.x - rng.randf_range(0.0, uneven)
		_plank(item, Rect2(left, rect.position.y + i * height, right - left, height - GAP), color.darkened(rng.randf_range(0.0, 0.16)), rng)
	if is_short:
		return
	for x: float in [rect.position.x + UNEVEN + 14.0, rect.end.x - UNEVEN - 14.0 - batten]:
		if batten > 0.0:
			var post := Rect2(x, rect.position.y - 4.0, batten, rect.size.y + 6.0)
			RenderingServer.canvas_item_add_rect(item, Rect2(post.position + Vector2(3, 0), post.size), Color(0, 0, 0, 0.3))
			RenderingServer.canvas_item_add_rect(item, post, color.darkened(0.28))
		for i in planks:
			nail(item, Vector2(x + batten / 2.0, rect.position.y + (i + 0.5) * height), NAIL)


## Una tabla: canto claro arriba, oscuro abajo y vetas.
func _plank(item: RID, plank: Rect2, tone: Color, rng: RandomNumberGenerator) -> void:
	RenderingServer.canvas_item_add_rect(item, plank, tone)
	RenderingServer.canvas_item_add_rect(item, Rect2(plank.position, Vector2(plank.size.x, 3)), tone.lightened(0.14))
	RenderingServer.canvas_item_add_rect(item, Rect2(plank.position.x, plank.end.y - 4, plank.size.x, 4), tone.darkened(0.25))
	for i in 5:
		var y := plank.position.y + plank.size.y * rng.randf_range(0.15, 0.85)
		var from := plank.position.x + plank.size.x * rng.randf_range(0.0, 0.7)
		var to := minf(from + plank.size.x * rng.randf_range(0.15, 0.45), plank.end.x)
		RenderingServer.canvas_item_add_line(item, Vector2(from, y), Vector2(to, y + rng.randf_range(-3, 3)), tone.darkened(0.16), 2.0)


## Un clavo de hierro.
static func nail(item: RID, at: Vector2, radius: float) -> void:
	RenderingServer.canvas_item_add_circle(item, at + Vector2(1, 2), radius, Color(0, 0, 0, 0.45))
	RenderingServer.canvas_item_add_circle(item, at, radius, Color(0.2, 0.19, 0.19))
	RenderingServer.canvas_item_add_circle(item, at - Vector2(1, 1) * radius * 0.3, radius * 0.4, Color(0.5, 0.5, 0.52))
