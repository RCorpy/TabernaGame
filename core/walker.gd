class_name Walker
extends RefCounted
## Alguien que anda por el local siguiendo un camino.

var position: Vector2
var look := Vector2.DOWN

var _path: PackedVector2Array = []


func go(path: PackedVector2Array) -> void:
	_path = path


func is_walking() -> bool:
	return not _path.is_empty()


## Donde acabará: el final de su camino, o donde está.
func destination() -> Vector2:
	return position if _path.is_empty() else _path[-1]


## Avanza por su camino. True al llegar.
func walk(distance: float) -> bool:
	while not _path.is_empty():
		var step := _path[0] - position
		if step.length() > distance:
			look = step.normalized()
			position += look * distance
			return false
		distance -= step.length()
		position = _path[0]
		_path.remove_at(0)
	return true
