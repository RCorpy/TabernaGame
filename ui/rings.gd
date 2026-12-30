class_name Rings
extends Control
## Aros sobre el local: cuánta paciencia le queda a cada cliente y cuánto falta para preparar algo.

const RADIUS := 36.0
const WIDTH := 8.0
## Los de la cola son más pequeños: no se les puede servir y así no tapan las comandas.
const QUEUE_SCALE := 0.45
const WORKER_SCALE := 0.6

var day: Day
var world: WorldView
var skin: GameSkin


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
	for worker in day.workers:
		if worker.working:
			_ring(world.head_position(worker.position), worker.progress, skin.color("accent"), WORKER_SCALE)
	if day.player.working:
		_ring(world.head_position(day.player.position), day.player.progress, skin.color("accent"))


func _ring(center: Vector2, amount: float, color: Color, scale_factor := 1.0) -> void:
	var size := world.zoom_level() * scale_factor
	draw_arc(center, RADIUS * size, 0, TAU, 40, Color(0, 0, 0, 0.45), WIDTH * size + 4.0, true)
	draw_arc(center, RADIUS * size, -PI / 2.0, -PI / 2.0 + TAU * amount, 40, color, WIDTH * size, true)
