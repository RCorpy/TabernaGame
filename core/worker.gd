class_name Worker
extends Walker
## Alguien que trabaja en el local: prepara productos y los lleva.
## Ahora solo lo usa el jugador. Los empleados serán lo mismo, pero decidiendo solos.

var speed: float
var capacity: int
## ids de los productos que lleva encima.
var carrying: Array[String] = []
## El puesto donde ha ido a preparar, o la papelera si va a tirar lo que lleva. null si nada.
var task: PlacedItem
## La mancha que va a limpiar, o null.
var stain: Stain
## True si está preparando o limpiando algo, y cuánto lleva hecho, de 0 a 1.
var working := false
var progress: float = 0.0


func _init(data: Dictionary, start: Vector2) -> void:
	speed = data["speed"]
	capacity = int(data["capacity"])
	position = start


func is_full() -> bool:
	return carrying.size() >= capacity
