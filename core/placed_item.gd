class_name PlacedItem
extends RefCounted
## Un mueble o puesto colocado en el local.

## id de lo que es: "station_1", "furniture_1", "bin"...
var kind: String
## Su centro.
var position: Vector2
## Cuartos de vuelta, de 0 a 3.
var turn: int = 0
## Nivel de mejora, desde 1. Solo cambia en los puestos.
var level: int = 1


func _init(new_kind: String, at: Vector2, new_turn: int = 0) -> void:
	kind = new_kind
	position = at
	turn = posmod(new_turn, 4)


## De su propio dibujo, sin girar, al local.
func to_room(local: Vector2) -> Vector2:
	return position + turned(local)


func turned(local: Vector2) -> Vector2:
	return local.rotated(turn * PI / 2.0).snapped(Vector2(0.001, 0.001))
