class_name CharacterView
extends Node3D
## Un personaje en 3D con sus animaciones. Todos los de una skin comparten esqueleto,
## así que cualquier animación sirve para cualquiera.

const TURN_SPEED := 12.0
const BLEND := 0.15
const HELD_GAP := 0.5
## Donde quedan las cosas si la skin no dice cómo se llevan.
const HANDS := Vector3(0, 0.95, 0.75)
## Lo que se puede hacer llevando algo.
const MOVES: Array[String] = ["idle", "walk", "customer_walk"]

## Las animaciones ya preparadas se guardan en la skin, para hacerlo una sola vez.
const CACHE := "animation_library"

var _skin: GameSkin
var _player: AnimationPlayer
var _skeleton: Skeleton3D
var _held: Array[String] = []
## Las mallas del cuerpo, sin lo que lleva.
var _meshes: Array[Node] = []
## Cómo lo lleva: "tray", "arms" o "hand". Cada una, en "grips", de la skin.
var _grip := ""
## Va pegado a un hueso, así que se mueve con el cuerpo.
var _held_root: Node3D


## tint le da un color encima, para reconocerlo entre los que comparten personaje.
func _init(skin: GameSkin, file: String, tint := Color.TRANSPARENT) -> void:
	_skin = skin
	var scene := skin.scene(file)
	if scene == null:
		add_child(ModelBuilder.build(skin, "", Vector3(0.7, 1.8, 0.7)))
		return
	var body := scene.instantiate()
	add_child(body)
	_meshes = body.find_children("*", "MeshInstance3D", true, false)
	for skeleton: Skeleton3D in body.find_children("*", "Skeleton3D", true, false):
		_skeleton = skeleton
	if tint.a > 0.0:
		_paint(body, tint)
	_player = AnimationPlayer.new()
	# El hueso que una animación no mueve vuelve a su sitio. Si no, se queda como lo dejó la anterior:
	# la mano, doblada de andar, metía la jarra en la cara.
	_player.deterministic = true
	body.add_child(_player)
	_player.add_animation_library("", _library(skin))


func _paint(body: Node, tint: Color) -> void:
	var material := StandardMaterial3D.new()
	material.albedo_color = tint
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	for mesh: MeshInstance3D in body.find_children("*", "MeshInstance3D", true, false):
		mesh.material_overlay = material


## Viste al jugador de uno de los colores de la skin.
func dye(color: String) -> void:
	for mesh: MeshInstance3D in _meshes:
		for surface in mesh.mesh.get_surface_count():
			var material := mesh.mesh.surface_get_material(surface) as BaseMaterial3D
			if material == null:
				continue
			material = material.duplicate()
			material.albedo_texture = _skin.player_texture(material.albedo_texture, color)
			mesh.set_surface_override_material(surface, material)


# Desde el primer momento en su postura, y no con los brazos en cruz.
func _ready() -> void:
	if _player != null:
		_player.advance(0.0)


## Nombres: los de "animations" en la skin, y los de MOVES, además, con "_tray", "_arms"... para ir cargado.
func play(id: String) -> void:
	if not _held.is_empty() and _player != null and _player.has_animation("%s_%s" % [id, _grip]):
		id = "%s_%s" % [id, _grip]
	if _player != null and _player.has_animation(id) and _player.assigned_animation != id:
		_player.play(id, BLEND)


func turn_to(look: Vector2, delta: float) -> void:
	rotation.y = lerp_angle(rotation.y, ModelBuilder.angle(look), minf(TURN_SPEED * delta, 1.0))


## Enseña lo que lleva. La skin puede traer un modelo solo para eso, como "product_1_hand", ya en su sitio; si no, el de siempre.
func hold(things: Array[String], grip := "tray") -> void:
	if things == _held and (things.is_empty() or grip == _grip):
		return
	_held = things.duplicate()
	_grip = grip
	if _held_root != null:
		_held_root.queue_free()
		_held_root = null
	if _held.is_empty():
		return
	var data := _skin.grip(grip)
	_held_root = _new_holder(str(data.get("bone", "")))
	if data.has("model"):
		_held_root.add_child(ModelBuilder.build(_skin, str(data["model"])))
	for i in _held.size():
		var own := "%s_%s" % [_held[i], grip]
		var has_own := not _skin.model(own).is_empty()
		var item := ModelBuilder.build(_skin, own if has_own else _held[i])
		if not has_own:
			item.scale = Vector3.ONE * float(data.get("scale", 1.0))
			item.position = _vector(data.get("position", []), HANDS if _skeleton == null else Vector3.ZERO)
		item.position.x += (i - (_held.size() - 1) / 2.0) * HELD_GAP
		_held_root.add_child(item)


func held() -> Array[String]:
	return _held


func _new_holder(bone: String) -> Node3D:
	if _skeleton == null or _skeleton.find_bone(bone) < 0:
		var loose := Node3D.new()
		add_child(loose)
		return loose
	var holder := BoneAttachment3D.new()
	holder.bone_name = bone
	_skeleton.add_child(holder)
	return holder


static func _vector(value: Array, fallback: Vector3) -> Vector3:
	return Vector3(value[0], value[1], value[2]) if value.size() == 3 else fallback


static func _library(skin: GameSkin) -> AnimationLibrary:
	if skin.has_meta(CACHE):
		return skin.get_meta(CACHE)
	var data := skin.characters()
	var found: Dictionary[String, Animation] = {}
	for file: String in data.get("animation_files", []):
		var scene := skin.scene(file)
		if scene == null:
			continue
		var root := scene.instantiate()
		for source: AnimationPlayer in root.find_children("*", "AnimationPlayer", true, false):
			for id in source.get_animation_list():
				found[id] = source.get_animation(id)
		root.free()
	var library := AnimationLibrary.new()
	var names: Dictionary = data.get("animations", {})
	for id: String in names:
		var original: Animation = found.get(names[id])
		if original == null:
			continue
		var animation: Animation = original.duplicate(true)
		animation.loop_mode = Animation.LOOP_LINEAR
		library.add_animation(id, animation)
		if not MOVES.has(id):
			continue
		for grip: String in data.get("grips", {}):
			var pose: Animation = found.get(skin.grip(grip).get("animation", ""))
			if pose != null:
				library.add_animation("%s_%s" % [id, grip], _with_pose(animation, pose, skin.grip(grip).get("bones", [])))
	skin.set_meta(CACHE, library)
	return library


## La misma animación, pero con esos huesos, los brazos, quietos sujetando algo.
static func _with_pose(base: Animation, pose: Animation, bones: Array) -> Animation:
	var result: Animation = base.duplicate(true)
	for track in pose.get_track_count():
		var path := pose.track_get_path(track)
		if pose.track_get_type(track) != Animation.TYPE_ROTATION_3D or not bones.has(path.get_concatenated_subnames()):
			continue
		for old in range(result.get_track_count() - 1, -1, -1):
			if result.track_get_path(old) == path:
				result.remove_track(old)
		var added := result.add_track(Animation.TYPE_ROTATION_3D)
		result.track_set_path(added, path)
		result.rotation_track_insert_key(added, 0.0, pose.track_get_key_value(track, 0))
	return result
