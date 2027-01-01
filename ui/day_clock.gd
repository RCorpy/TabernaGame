class_name DayClock
extends Control
## El paso del día: un disco que gira, con el día en una mitad y la noche en la otra. Arriba, la flecha señala el momento.
## Empieza en el amanecer; con la puerta ya cerrada da la vuelta hasta la luna.

const RIM := 11.0
const BANDS := 28
const NAILS := 8
const STARS := 16
const SUN := 15.0
const RAYS := 10
## Lo que se separan el sol y la luna del centro, de 0 a 1.
const ORBIT := 0.56
## Lo rápido que alcanza el disco el momento de ahora.
const FOLLOW := 2.5

var skin: GameSkin
## De 0, al abrir, a 1, cuando ya no viene nadie más.
var progress := 0.0
var is_night := false

## Lo que ha girado. En 0 el sol está arriba.
var _turn := -PI / 2.0


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		_turn = -PI / 2.0
		return
	var goal := PI if is_night else lerpf(-PI / 2.0, PI / 2.0, progress)
	_turn = lerpf(_turn, goal, 1.0 - exp(-FOLLOW * delta))
	queue_redraw()


func _draw() -> void:
	if skin == null:
		return
	var center := size / 2.0
	var outside := minf(size.x, size.y) / 2.0 - 4.0
	var radius := outside - RIM
	draw_circle(center + Vector2(2, 5), outside, Color(0, 0, 0, 0.35))
	draw_set_transform(center, _turn)
	_draw_sky(radius + 2.0)
	_draw_stars(radius)
	_draw_cloud(Vector2(-0.5, -0.3) * radius, radius * 0.1)
	_draw_cloud(Vector2(0.52, -0.42) * radius, radius * 0.085)
	_draw_sun(Vector2(0, -ORBIT * radius))
	var moon := Vector2(0, ORBIT * radius)
	draw_circle(moon, SUN, skin.color("moon"))
	draw_circle(moon + Vector2(SUN * 0.5, SUN * 0.25), SUN * 0.85, skin.color("sky_night"))
	# El aro gira con el disco: los clavos ayudan a verlo.
	var wood := skin.color("board")
	draw_arc(Vector2.ZERO, radius + RIM / 2.0, 0.0, TAU, 64, wood.darkened(0.55), RIM + 4.0, true)
	draw_arc(Vector2.ZERO, radius + RIM / 2.0, 0.0, TAU, 64, wood, RIM, true)
	for i in NAILS:
		PlanksBox.nail(get_canvas_item(), Vector2.from_angle(TAU * i / NAILS) * (radius + RIM / 2.0), 3.0)
	draw_set_transform(center)
	_draw_pointer(outside)


## Franjas de color, del día a la noche, con el sol poniéndose en medio.
func _draw_sky(radius: float) -> void:
	for i in BANDS:
		var top := lerpf(-radius, radius, i / float(BANDS))
		var bottom := lerpf(-radius, radius, (i + 1) / float(BANDS))
		var wide := _half_width(top, radius)
		var narrow := _half_width(bottom, radius)
		var above := _sky(top / radius)
		var below := _sky(bottom / radius)
		draw_primitive(PackedVector2Array([Vector2(-wide, top), Vector2(wide, top), Vector2(narrow, bottom), Vector2(-narrow, bottom)]),
			PackedColorArray([above, above, below, below]), PackedVector2Array())


## La mitad de lo que mide el disco a lo ancho, a esa altura.
func _half_width(y: float, radius: float) -> float:
	return sqrt(maxf(radius * radius - y * y, 0.0))


## height va de -1, la mitad del día, a 1, la de la noche.
func _sky(height: float) -> Color:
	if height < 0.0:
		return skin.color("sky_day").lerp(skin.color("sky_evening"), smoothstep(-0.4, 0.0, height))
	return skin.color("sky_evening").lerp(skin.color("sky_night"), smoothstep(0.0, 0.3, height))


func _draw_stars(radius: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for i in STARS:
		var at := Vector2.from_angle(rng.randf_range(0.12, 0.88) * PI) * radius * sqrt(rng.randf_range(0.2, 0.85))
		if at.y > radius * 0.25:
			draw_circle(at, rng.randf_range(0.9, 2.0), Color(1, 1, 1, 0.85))


func _draw_cloud(at: Vector2, puff: float) -> void:
	for part: Vector3 in [Vector3(-1.1, 0.2, 0.8), Vector3(0, -0.2, 1.1), Vector3(1.1, 0.2, 0.75)]:
		draw_circle(at + Vector2(part.x, part.y) * puff, part.z * puff, Color(1, 1, 1, 0.85))


func _draw_sun(at: Vector2) -> void:
	var color := skin.color("sun")
	for i in RAYS:
		var way := Vector2.from_angle(TAU * i / RAYS)
		var side := way.orthogonal() * 4.0
		draw_colored_polygon(PackedVector2Array([at + way * SUN + side, at + way * (SUN + 8.0), at + way * SUN - side]), color)
	draw_circle(at, SUN, color)


## Fija, arriba. Lo que tiene debajo es el momento de ahora.
func _draw_pointer(outside: float) -> void:
	var tip := Vector2(0, -outside + RIM + 11.0)
	var shape := PackedVector2Array([tip, Vector2(-12, -outside - 4.0), Vector2(12, -outside - 4.0)])
	draw_colored_polygon(shape, skin.color("accent"))
	shape.append(tip)
	draw_polyline(shape, skin.color("background"), 3.0, true)
