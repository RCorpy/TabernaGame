class_name PaperBox
extends StyleBox
## Una hoja vieja: bordes gastados y oscuros, manchas y un doblez. Se dibuja sola, a cualquier tamaño.

const STEP := 26.0
const RAGGED := 4.5
## Lo que entra cada capa hacia el centro, y lo oscura que es.
const LAYERS: Array[Vector2] = [Vector2(0, 0.42), Vector2(3, 0.2), Vector2(9, 0.07), Vector2(18, 0.0)]
const SHADOW := Vector2(4, 7)

var color: Color
## Cambia la forma de los bordes y las manchas.
var variant: int


func _init(new_color := Color.WHITE, margin := 0.0, new_variant := 0) -> void:
	color = new_color
	variant = new_variant
	set_content_margin_all(margin)


func _draw(item: RID, rect: Rect2) -> void:
	# Antes de colocarse aún no tiene tamaño, y las capas se cruzarían.
	if minf(rect.size.x, rect.size.y) < STEP * 3.0:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = variant * 1000 + int(rect.size.x)
	var edge := _edge(rect, rng)
	var shadow := PackedVector2Array()
	for point in edge:
		shadow.append(point + SHADOW)
	RenderingServer.canvas_item_add_polygon(item, shadow, [Color(0, 0, 0, 0.35)])
	var center := rect.get_center()
	for layer in LAYERS:
		# Encoger hacia el centro no deja que los bordes se crucen.
		var shrink := Vector2.ONE - Vector2.ONE * layer.x * 2.0 / rect.size
		var points := PackedVector2Array()
		for point in edge:
			points.append(center + (point - center) * shrink)
		RenderingServer.canvas_item_add_polygon(item, points, [color.darkened(layer.y)])
	var brown := Color(color.darkened(0.5), 0.1)
	for i in 3:
		var radius := rng.randf_range(0.08, 0.2) * minf(rect.size.x, rect.size.y)
		var at := rect.position + Vector2(rng.randf_range(0.2, 0.8), rng.randf_range(0.2, 0.8)) * rect.size
		RenderingServer.canvas_item_add_circle(item, at, radius, brown)
	var fold := rect.position.y + rect.size.y * 0.52
	RenderingServer.canvas_item_add_line(item, Vector2(rect.position.x + 6, fold), Vector2(rect.end.x - 6, fold + 2), Color(brown, 0.22), 2.0)


## El contorno, con mordiscos hacia dentro.
func _edge(rect: Rect2, rng: RandomNumberGenerator) -> PackedVector2Array:
	var corners := [rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y)]
	var points := PackedVector2Array()
	for i in 4:
		var from: Vector2 = corners[i]
		var to: Vector2 = corners[(i + 1) % 4]
		var inside := (to - from).normalized().orthogonal() * -1.0
		var count := maxi(int(from.distance_to(to) / STEP), 1)
		for step in range(1, count):
			points.append(from.lerp(to, step / float(count)) + inside * rng.randf_range(0.0, RAGGED))
		# La esquina, un poco comida.
		points.append(to + (rect.get_center() - to).sign() * rng.randf_range(1.0, RAGGED * 1.6))
	return points
