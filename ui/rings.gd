class_name Rings
extends Control
## Marcas sobre el local: la paciencia de cada cliente, cuánto falta para preparar algo
## y las raciones que quedan en cada puesto.

const RADIUS := 36.0
const WIDTH := 8.0
## Los de la cola son más pequeños: no se les puede servir y así no tapan las comandas.
const QUEUE_SCALE := 0.45
const WORKER_SCALE := 0.6
## La barra de raciones de un puesto. Con más de estas raciones no se pintan las divisiones.
const STOCK_SIZE := Vector2(64, 12)
const STOCK_LOW := 0.25
const COUNT_SIZE := 26
## El hueco de cada cosa de un encargo con varias.
const GOODS_CELL := Vector2(124, 38)
const GOODS_COLUMNS := 2

var day: Day
var world: WorldView
var skin: GameSkin
var photos: Photos


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	if day == null or day.is_finished:
		return
	var patience: float = day.rules.customer["patience"]
	for customer in day.customers:
		if customer.state in [Customer.State.WAITING, Customer.State.QUEUING]:
			var left := customer.time_left / patience
			var scale_factor := QUEUE_SCALE if customer.state == Customer.State.QUEUING else 1.0
			_ring(world.order_position(customer), left, skin.color("danger").lerp(skin.color("good"), left), scale_factor)
		elif Guest.needs_player(customer):
			# El tiempo que queda para hacer algo con él. Quien se escapa, hasta la puerta.
			var left := 1.0 if customer.owes > 0.0 else customer.time_left / float(customer.guest["seconds"])
			_ring(world.order_position(customer), left, skin.color("accent"))
		elif world.is_missing_order(customer):
			_ring(world.order_position(customer), 1.0, skin.color("danger"))
	for station in day.stocks:
		# Mientras alguien lo llena, ya lo dice el aro de su cabeza.
		if not day.stocks[station].is_empty() or not _is_busy(station):
			_stock(world.station_position(station), day.stocks[station])
	if day.crate != null:
		_goods(world.station_position(day.crate), GameRules.goods_of(day.request))
	for worker in day.workers:
		if worker.working:
			_ring(world.head_position(worker.position), worker.progress, _work_color(worker), WORKER_SCALE)
	if day.player.working:
		_ring(world.head_position(day.player.position), day.player.progress, _work_color(day.player))


func _ring(center: Vector2, amount: float, color: Color, scale_factor := 1.0) -> void:
	var size := world.zoom_level() * scale_factor
	draw_arc(center, RADIUS * size, 0, TAU, 40, Color(0, 0, 0, 0.45), WIDTH * size + 4.0, true)
	draw_arc(center, RADIUS * size, -PI / 2.0, -PI / 2.0 + TAU * amount, 40, color, WIDTH * size, true)


func _is_busy(station: PlacedItem) -> bool:
	return (day.workers + [day.player]).any(func(w: Worker) -> bool: return w.working and w.task == station)


## Lo que lleva la caja del encargo. Si piden varias cosas, cada una con su foto.
func _goods(center: Vector2, goods: Dictionary[String, int]) -> void:
	if goods.size() == 1:
		var id: String = goods.keys()[0]
		_count(center, goods[id] - day.goods_left[id], goods[id])
		return
	var cell := GOODS_CELL * world.zoom_level()
	var rows := ceili(goods.size() / float(GOODS_COLUMNS))
	var corner := center - Vector2(cell.x * GOODS_COLUMNS / 2.0, cell.y * rows)
	var i := 0
	for id in goods:
		var at := corner + cell * Vector2(i % GOODS_COLUMNS, i / GOODS_COLUMNS)
		_count(at + Vector2(cell.x * 0.62, cell.y / 2.0), goods[id] - day.goods_left[id], goods[id])
		draw_texture_rect(photos.thing(id), Rect2(at, Vector2.ONE * cell.y), false)
		i += 1


## «7/20».
func _count(center: Vector2, amount: int, most: int) -> void:
	var text := "%d/%d" % [amount, most]
	var font := ThemeDB.fallback_font
	var font_size := roundi(COUNT_SIZE * world.zoom_level())
	var size := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
	var box := Rect2(center - size / 2.0, size).grow_individual(8, 0, 8, 0)
	draw_rect(box, Color(0, 0, 0, 0.55))
	var color := skin.color("good" if amount == most else "text")
	draw_string(font, center + Vector2(-size.x / 2.0, -size.y / 2.0 + font.get_ascent(font_size)), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)


## Llenar un puesto se ve de otro color que preparar una ración.
func _work_color(worker: Worker) -> Color:
	return skin.color("text" if worker.task != null and day.needs_refill(worker.task) else "accent")


## Las raciones que quedan. Vacío se ve vacío, aunque esté a medio llenar.
func _stock(center: Vector2, stock: Stock) -> void:
	var size := STOCK_SIZE * world.zoom_level()
	var box := Rect2(center - size / 2.0, size)
	draw_rect(box.grow(3.0), Color(0, 0, 0, 0.55))
	var amount := stock.left / float(stock.most)
	var color := skin.color("danger" if amount <= STOCK_LOW else "good")
	if stock.is_empty():
		draw_rect(box.grow(3.0), color, false, 3.0)
	draw_rect(Rect2(box.position, Vector2(box.size.x * amount, box.size.y)), color)
