class_name Photos
extends Node
## Las fotos de los empleados y de sus trabajos. Cada una se hace una sola vez.

var _skin: GameSkin
var _rules: GameRules
var _made: Dictionary[String, Thumbnail] = {}


func setup(skin: GameSkin, rules: GameRules) -> void:
	_skin = skin
	_rules = rules


func person(employee: Employee) -> Texture2D:
	var file := _skin.worker_file(employee.variant)
	if not _made.has(file):
		var view := CharacterView.new(_skin, file)
		view.play("idle")
		view.rotation.y = PI / 4.0
		_add(file, view)
	return _made[file].image()


## Un trabajo se enseña con lo que sirve o, si es limpiar, con una mancha.
func job(id: String) -> Texture2D:
	if not _made.has(id):
		var product: String = _rules.job(id).get("product", "")
		_add(id, ModelBuilder.build_stain(_skin, 3) if product.is_empty() else ModelBuilder.build(_skin, product))
	return _made[id].image()


func _add(id: String, model: Node3D) -> void:
	_made[id] = Thumbnail.new(model)
	add_child(_made[id])
