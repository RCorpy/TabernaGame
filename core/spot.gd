class_name Spot
extends RefCounted
## Un sitio donde se atiende a un cliente: un asiento o un hueco del mostrador.

var position: Vector2
## Hacia dónde mira quien lo ocupa.
var look: Vector2
var customer: Customer
## Desde qué distancia se le puede servir.
var reach: float


func _init(data: Dictionary, new_reach: float) -> void:
	reach = new_reach
	position = data["position"]
	look = data["look"]


func is_free() -> bool:
	return customer == null
