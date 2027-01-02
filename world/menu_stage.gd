class_name MenuStage
extends Node3D
## La escena de la portada. Todo lo dice "menu", en skin.json: las piezas, quién hay y el que no para de correr.

const CAMERA_FOV := 30.0

var _skin: GameSkin
var _runner: CharacterView
var _stops: Array = []
## Los metros que corre por segundo.
var _speed := 4.0
var _next: int = 0
var _wait := 0.0


## site es el local de la partida elegida: el que corre es el jugador, vestido como allí y del color elegido.
func setup(skin: GameSkin, site: int, color: String) -> void:
	_skin = skin
	var data := skin.menu()
	ModelBuilder.add_light(self, skin)
	_add_camera(data.get("camera", {}))
	add_child(ModelBuilder.build_parts(skin.menu_parts()))
	for person: Dictionary in data.get("people", []):
		var view := _add_person(skin, person)
		view.play(str(person.get("animation", "idle")))
	var runner: Dictionary = data.get("runner", {})
	_stops = runner.get("stops", [])
	if not _stops.is_empty():
		_speed = float(runner.get("speed", _speed))
		_runner = _add_person(skin, runner.merged({"file": skin.player_file(site)}))
		_runner.dye(color)
		_runner.position = _place(_stops[0])
		_arrive()


## Cambia de traje al que corre, sin que se pare.
func dress(site: int, color: String) -> void:
	if _runner == null:
		return
	var old := _runner
	_runner = CharacterView.new(_skin, _skin.player_file(site))
	add_child(_runner)
	_runner.dye(color)
	_runner.transform = old.transform
	_runner.hold(old.held())
	old.queue_free()


## Va de una parada a la siguiente, sin acabar nunca.
func _process(delta: float) -> void:
	if _runner == null:
		return
	var target := _place(_stops[_next])
	var way := target - _runner.position
	if _wait > 0.0:
		_wait -= delta
		_runner.play(str(_stops[_last()].get("animation", "work")))
		_turn(_stops[_last()], delta)
		return
	_runner.play("walk")
	_runner.turn_to(Vector2(way.x, way.z), delta)
	_runner.position = _runner.position.move_toward(target, _speed * delta)
	if _runner.position.is_equal_approx(target):
		_arrive()


## En cada parada coge o deja lo que diga, y espera un poco.
func _arrive() -> void:
	var stop: Dictionary = _stops[_next]
	var things: Array[String] = []
	things.assign(stop.get("hold", []))
	_runner.hold(things)
	_wait = float(stop.get("wait", 0.0))
	_next = (_next + 1) % _stops.size()


func _last() -> int:
	return posmod(_next - 1, _stops.size())


## Mientras está parado mira hacia "turn", si lo dice.
func _turn(stop: Dictionary, delta: float) -> void:
	if stop.has("turn"):
		_runner.turn_to(Vector2.DOWN.rotated(-deg_to_rad(float(stop["turn"]))), delta)


func _add_person(skin: GameSkin, data: Dictionary) -> CharacterView:
	var view := CharacterView.new(skin, str(data.get("file", "")))
	add_child(view)
	view.position = _place(data)
	view.rotation_degrees.y = float(data.get("turn", 0.0))
	var things: Array[String] = []
	things.assign(data.get("hold", []))
	view.hold(things)
	return view


func _add_camera(data: Dictionary) -> void:
	var camera := Camera3D.new()
	camera.fov = CAMERA_FOV
	add_child(camera)
	var from: Array = data.get("position", [0, 4, 14])
	var to: Array = data.get("look_at", [0, 1, 0])
	camera.look_at_from_position(Vector3(from[0], from[1], from[2]), Vector3(to[0], to[1], to[2]))
	camera.make_current()


func _place(data: Dictionary) -> Vector3:
	var at: Array = data.get("position", [0, 0, 0])
	return Vector3(at[0], at[1], at[2])
