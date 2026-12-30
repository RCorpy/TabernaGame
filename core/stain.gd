class_name Stain
extends RefCounted
## Una mancha en el suelo. Las dejan los clientes al pasar.

var position: Vector2
## Número para elegir su aspecto. El motor no sabe cuál es.
var variant: int


func _init(at: Vector2, new_variant: int) -> void:
	position = at
	variant = new_variant
