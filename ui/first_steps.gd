class_name FirstSteps
extends GuideArrow
## La guía para servir algo por primera vez: señala el puesto donde se prepara lo que quiere un cliente y luego
## a ese cliente. Cuando el jugador ya ha servido uno de cada, no hace falta.

## Lo que se deja libre encima de las raciones de un puesto.
const STATION_GAP := 16.0

## Los productos que aún hay que enseñar.
var products: Array[String]

var _day: Day
var _world: WorldView


func _init(day: Day, world: WorldView, skin: GameSkin, new_products: Array[String]) -> void:
	super(skin)
	_day = day
	_world = world
	products = new_products.duplicate()
	_day.customer_served.connect(func(customer: Customer, by_player: bool) -> void:
		if by_player:
			products.erase(customer.product)
			if products.is_empty():
				queue_free())
	_day.finished.connect(queue_free)


## Qué hay que tocar ahora: un PlacedItem, un Customer, o null si toca esperar.
func goal() -> Variant:
	var player := _day.player
	if player.working:
		return null
	var first: Customer = null
	var is_hand_needed := false
	for customer in _day.customers:
		if customer.state != Customer.State.WAITING:
			continue
		var is_mine := player.carrying.has(customer.product)
		is_hand_needed = is_hand_needed or is_mine
		if not products.has(customer.product):
			continue
		if is_mine:
			return customer
		if first == null or customer.time_left < first.time_left:
			first = customer
	if first == null:
		return null
	var station := _day.station_for(player, first.product)
	# Coger otra cosa sería perder lo que ya espera alguien. Llenar un puesto vacío, no.
	return null if station != null and is_hand_needed and not _day.needs_refill(station) else station


func _draw() -> void:
	var target: Variant = goal()
	if target == null:
		return
	var zoom := _world.zoom_level()
	if target is Customer:
		_draw_arrow(_world.order_position(target) - Vector2(0, Rings.RADIUS + Rings.WIDTH * 2.0) * zoom)
	else:
		_draw_arrow(_world.station_position(target) - Vector2(0, STATION_GAP) * zoom)
