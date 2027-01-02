class_name Photos
extends Node
## Las fotos de los empleados y de sus trabajos. Cada una se hace una sola vez.

## La del jugador se hace más de cerca, para que se vea bien el color.
const CLOSE := 0.72

var _skin: GameSkin
var _rules: GameRules
var _made: Dictionary[String, Thumbnail] = {}


func setup(skin: GameSkin, rules: GameRules) -> void:
	_skin = skin
	_rules = rules


func person(employee: Employee) -> Texture2D:
	return character(_skin.worker_file(employee.variant))


## color, solo para el jugador: el de su ropa.
func character(file: String, color := "") -> Texture2D:
	var id := file + color
	if not _made.has(id):
		var view := CharacterView.new(_skin, file)
		view.play("idle")
		view.rotation.y = PI / 4.0
		if not color.is_empty():
			view.dye(color)
		_add(id, view, 1.0 if color.is_empty() else CLOSE)
	return _made[id].image()


## Un cliente especial, con lo que lleva en las manos.
func guest(id: String) -> Texture2D:
	if not _made.has(id):
		var view := CharacterView.new(_skin, _skin.guest_file(id), _skin.guest_tint(id))
		view.hold([id] as Array[String], _skin.guest_grip(id))
		view.play("idle")
		view.rotation.y = PI / 4.0
		_add(id, view)
	return _made[id].image()


## Quien anuncia el local, con lo que lleva en la mano, si la skin lo trae: "crier_hand", en "models".
func crier() -> Texture2D:
	if not _made.has("crier"):
		var view := CharacterView.new(_skin, _skin.crier_file())
		if not _skin.model("crier_hand").is_empty():
			view.hold(["crier"] as Array[String], "hand")
		view.play("idle")
		view.rotation.y = PI / 4.0
		_add("crier", view)
	return _made["crier"].image()


## Un trabajo se enseña con su dibujo de la skin. Si no lo trae, con lo primero que sirve o, si es limpiar, con una mancha.
func job(id: String) -> Texture2D:
	if not _made.has(id):
		var products := _rules.products_of(id)
		if not _skin.model(id).is_empty():
			_add(id, ModelBuilder.build(_skin, id))
		else:
			_add(id, ModelBuilder.build_stain(_skin, 3) if products.is_empty() else ModelBuilder.build(_skin, products[0]))
	return _made[id].image()


## Cualquier modelo de la skin: un producto, el tablón...
func thing(id: String) -> Texture2D:
	if not _made.has(id):
		_add(id, ModelBuilder.build(_skin, id))
	return _made[id].image()


## Algo que se coloca en el local, con sus asientos.
func model(id: String) -> Texture2D:
	if not _made.has(id):
		_add(id, ModelBuilder.build_item(_skin, _rules.kind(id)))
	return _made[id].image()


## Una foto para poner entre otras cosas. Deja pasar los toques.
static func frame(picture: Texture2D, size: Vector2) -> TextureRect:
	var result := TextureRect.new()
	result.texture = picture
	result.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	result.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	result.custom_minimum_size = size
	result.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return result


func _add(id: String, model: Node3D, distance := 1.0) -> void:
	_made[id] = Thumbnail.new(model, distance)
	add_child(_made[id])
