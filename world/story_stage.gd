class_name StoryStage
extends Node3D
## Lo que se ve al empezar el juego, al mudarse y al acabar. Todo lo dicen "intro", "move" y "ending", en skin.json: las piezas, los grupos de piezas
## ("sets") que salen en cada escena, quién hay y lo que hace.
## El jugador y sus empleados son los de la partida.

const CAMERA_FOV := 30.0
const WALK_SPEED := 2.2
## Los de la partida: "player" y "worker_1", "worker_2"...
const PLAYER := "player"
const WORKER := "worker_%d"
const CONFETTI := 260
const CONFETTI_AREA := Vector3(8, 0.5, 4)
## Dónde cae, lejos de la cámara.
const CONFETTI_AT := Vector3(0, 6.5, -4.5)

var _skin: GameSkin
## Cuál se cuenta: "intro", "move" o "ending".
var _id := ""
var _scenes: Array = []
var _people: Dictionary[String, CharacterView] = {}
## A dónde va cada uno de los que andan, y lo que hará al llegar.
var _walks: Dictionary[String, Dictionary] = {}
var _camera := Camera3D.new()
var _camera_way: Dictionary = {}
## Por dónde va la escena, de 0 a 1, y cuántos segundos dura.
var _progress := 0.0
var _seconds := 1.0
var _sets: Dictionary[String, Node3D] = {}
## Las luces y su fuerza normal. Con "light", una escena las baja.
var _lights: Dictionary[Node, float] = {}
var _environment: Environment
var _confetti := CPUParticles3D.new()


func setup(skin: GameSkin, state: GameState, id: String) -> void:
	_skin = skin
	_id = id
	var data := skin.story(id)
	_scenes = data.get("scenes", [])
	ModelBuilder.add_light(self, skin)
	for node in get_children():
		if node is DirectionalLight3D:
			_lights[node] = node.light_energy
		elif node is WorldEnvironment:
			_environment = node.environment
			_lights[node] = _environment.ambient_light_energy
	_camera.fov = CAMERA_FOV
	add_child(_camera)
	_camera.make_current()
	add_child(ModelBuilder.build_parts(skin.story_parts(id)))
	for person: Dictionary in data.get("people", []):
		var who := str(person.get("id", "person_%d" % _people.size()))
		var file := str(person.get("file", ""))
		if who == PLAYER:
			file = skin.player_file(state.building.site_number())
		elif person.has("site"):
			# El jugador, como vestía en otro local.
			file = skin.player_file(int(person["site"]))
		elif person.has("worker"):
			# Salen los que haya contratados.
			var number := int(person["worker"])
			if number > state.employees.size():
				continue
			file = skin.worker_file(state.employees[number - 1].variant)
			who = WORKER % number
		var view := CharacterView.new(skin, file)
		add_child(view)
		if who == PLAYER or person.has("site"):
			view.dye(state.manager_color)
		_people[who] = view
		_act(who, person)
	_add_confetti()


func scene_count() -> int:
	return _scenes.size()


func seconds() -> float:
	return _seconds


## Empieza una escena. Quien aún iba andando en la anterior ya ha llegado.
func play(number: int) -> void:
	for id: String in _walks.keys():
		_arrive(id)
	var data: Dictionary = _scenes[number]
	_seconds = float(data.get("seconds", 6.0))
	_progress = 0.0
	_camera_way = data.get("camera", {})
	var acts: Dictionary = data.get("people", {})
	for id: String in acts:
		if _people.has(id):
			_act(id, acts[id])
	_show_sets(data.get("sets", []))
	_dim(float(data.get("light", 1.0)))
	# Fuera se ve el cielo. Dentro, lo oscuro.
	_environment.background_color = _skin.color(str(data.get("background", "background")))
	_confetti.visible = data.get("confetti", false)
	_confetti.emitting = _confetti.visible
	_move_camera()


## Cada grupo se monta la primera vez que sale.
func _show_sets(ids: Array) -> void:
	for id: String in ids:
		if not _sets.has(id):
			_sets[id] = ModelBuilder.build_parts(_skin.story_set(_id, id))
			add_child(_sets[id])
	for id in _sets:
		_sets[id].visible = ids.has(id)


func _dim(light: float) -> void:
	for node in _lights:
		if node is DirectionalLight3D:
			node.light_energy = _lights[node] * light
		else:
			node.environment.ambient_light_energy = _lights[node] * light


func text(number: int) -> String:
	return str(_scenes[number].get("text", ""))


func sound(number: int) -> String:
	return str(_scenes[number].get("sound", ""))


func _process(delta: float) -> void:
	_progress = minf(_progress + delta / _seconds, 1.0)
	_move_camera()
	for id: String in _walks.keys():
		var view := _people[id]
		var target := _point(_walks[id]["to"])
		var way := target - view.position
		view.turn_to(Vector2(way.x, way.z), delta)
		view.position = view.position.move_toward(target, WALK_SPEED * delta)
		if view.position.is_equal_approx(target):
			_arrive(id)


## Coloca a alguien: "position", "turn", "hold", "grip" y "animation". Con "to", va hasta allí andando y hace lo demás al llegar.
## Con "gone", ya se ha ido.
func _act(id: String, data: Dictionary) -> void:
	var view := _people[id]
	view.visible = not data.get("gone", false)
	if data.has("position"):
		view.position = _point(data["position"])
	if data.has("hold"):
		var things: Array[String] = []
		things.assign(data["hold"])
		view.hold(things, str(data.get("grip", "hand")))
	if data.has("to"):
		_walks[id] = data
		view.play("customer_walk")
		var way := _point(data["to"]) - view.position
		view.rotation.y = ModelBuilder.angle(Vector2(way.x, way.z))
		return
	_settle(view, data)


func _arrive(id: String) -> void:
	_people[id].position = _point(_walks[id]["to"])
	_settle(_people[id], _walks[id])
	_walks.erase(id)


func _settle(view: CharacterView, data: Dictionary) -> void:
	view.rotation_degrees.y = float(data.get("turn", view.rotation_degrees.y))
	view.play(str(data.get("animation", "idle")))


## Despacio, de un sitio a otro.
func _move_camera() -> void:
	if _camera_way.is_empty():
		return
	var weight := smoothstep(0.0, 1.0, _progress)
	var from := _point(_camera_way["from"]).lerp(_point(_camera_way.get("to", _camera_way["from"])), weight)
	var look := _point(_camera_way["look_from"]).lerp(_point(_camera_way.get("look_to", _camera_way["look_from"])), weight)
	_camera.look_at_from_position(from, look)


func _add_confetti() -> void:
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.12, 0.08, 0.04)
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mesh.material = material
	_confetti.mesh = mesh
	_confetti.emitting = false
	# Cuando se ve, ya está cayendo.
	_confetti.preprocess = 3.0
	_confetti.amount = CONFETTI
	_confetti.lifetime = 5.0
	_confetti.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_confetti.emission_box_extents = CONFETTI_AREA
	_confetti.position = CONFETTI_AT
	_confetti.direction = Vector3.DOWN
	_confetti.spread = 40.0
	_confetti.gravity = Vector3(0, -0.5, 0)
	_confetti.initial_velocity_min = 0.7
	_confetti.initial_velocity_max = 1.4
	_confetti.particle_flag_rotate_y = true
	_confetti.angle_min = 0.0
	_confetti.angle_max = 360.0
	_confetti.angular_velocity_min = -220.0
	_confetti.angular_velocity_max = 220.0
	var colors := Gradient.new()
	colors.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	var list: Array[Color] = [_skin.color("accent"), _skin.color("danger"), _skin.color("good"), _skin.color("text"), _skin.color("sky_day")]
	colors.offsets = PackedFloat32Array(range(list.size()).map(func(i: int) -> float: return float(i) / list.size()))
	colors.colors = PackedColorArray(list)
	_confetti.color_initial_ramp = colors
	_confetti.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_confetti)


func _point(at: Array) -> Vector3:
	return Vector3(at[0], at[1], at[2])
