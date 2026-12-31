class_name Stock
extends RefCounted
## Las raciones que quedan en un puesto. Al acabarse hay que llenarlo otra vez: guisar o cambiar el barril.

var left: int
var most: int
## Segundos que cuesta llenarlo y cuánto va hecho, de 0 a 1. Si se deja a medias, no se pierde.
var seconds: float
var progress: float = 0.0
## True si ya se ha sacado de la despensa lo que hace falta para llenarlo.
var is_supplied := false


## Con kept, lo que quedó del día anterior. -1 si no se guarda.
func _init(data: Dictionary, servings: int, kept: int = -1) -> void:
	most = servings
	seconds = data["seconds"]
	left = most if data.get("starts_full", false) else 0
	if kept >= 0:
		left = mini(kept, most)


func is_empty() -> bool:
	return left == 0


func fill(amount: float) -> void:
	progress += amount
	if progress >= 1.0:
		progress = 0.0
		is_supplied = false
		left = most
