class_name CharacterView
extends Node3D
## Un personaje en 3D con sus animaciones. Todos los de una skin comparten esqueleto,
## así que cualquier animación sirve para cualquiera.

const TURN_SPEED := 12.0
const BLEND := 0.15
const HANDS := Vector3(0, 0.95, 0.75)
const HELD_GAP := 0.5
## Un barril o una caja son más grandes que un plato.
const SUPPLY_SCALE := 0.45

## Las animaciones ya preparadas se guardan en la skin, para hacerlo una sola vez.
const CACHE := "animation_library"

var _skin: GameSkin
var _player: AnimationPlayer
var _held: Array[String] = []
var _held_root := Node3D.new()


## tint le da un color encima, para reconocerlo entre los que comparten personaje.
func _init(skin: GameSkin, file: String, tint := Color.TRANSPARENT) -> void:
	_skin = skin
	add_child(_held_root)
	var scene := skin.scene(file)
	if scene == null:
		add_child(ModelBuilder.build(skin, "", Vector3(0.7, 1.8, 0.7)))
		return
	var body := scene.instantiate()
	add_child(body)
	if tint.a > 0.0:
		_paint(body, tint)
	_player = AnimationPlayer.new()
	body.add_child(_player)
	_player.add_animation_library("", _library(skin))


func _paint(body: Node, tint: Color) -> void:
	var material := StandardMaterial3D.new()
	material.albedo_color = tint
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	for mesh: MeshInstance3D in body.find_children("*", "MeshInstance3D", true, false):
		mesh.material_overlay = material


# Desde el primer momento en su postura, y no con los brazos en cruz.
func _ready() -> void:
	if _player != null:
		_player.advance(0.0)


## Nombres: los de "animations" en la skin, y los mismos con "_carry" para ir cargado.
func play(id: String) -> void:
	if not _held.is_empty() and _player != null and _player.has_animation(id + "_carry"):
		id += "_carry"
	if _player != null and _player.has_animation(id) and _player.assigned_animation != id:
		_player.play(id, BLEND)


func turn_to(look: Vector2, delta: float) -> void:
	rotation.y = lerp_angle(rotation.y, ModelBuilder.angle(look), minf(TURN_SPEED * delta, 1.0))


## Enseña en las manos lo que lleva. Lo de la despensa ocupa las dos: tapa lo demás.
func hold(products: Array[String], supply := "") -> void:
	var things := products.duplicate()
	if not supply.is_empty():
		things.assign([supply])
	if things == _held:
		return
	_held = things
	for child in _held_root.get_children():
		child.queue_free()
	for i in _held.size():
		var item := ModelBuilder.build(_skin, _held[i])
		item.position = HANDS + Vector3((i - (_held.size() - 1) / 2.0) * HELD_GAP, 0, 0)
		if not supply.is_empty():
			item.scale = Vector3.ONE * SUPPLY_SCALE
		_held_root.add_child(item)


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
	var arms: Array = data.get("arm_bones", [])
	var carry: Animation = found.get(names.get("carry", ""))
	for id: String in names:
		var original: Animation = found.get(names[id])
		if original == null:
			continue
		var animation: Animation = original.duplicate(true)
		animation.loop_mode = Animation.LOOP_LINEAR
		library.add_animation(id, animation)
		if carry != null and id != "carry":
			library.add_animation(id + "_carry", _with_arms(animation, carry, arms))
	skin.set_meta(CACHE, library)
	return library


## La misma animación, pero con los brazos quietos sujetando algo.
static func _with_arms(base: Animation, carry: Animation, arms: Array) -> Animation:
	var result: Animation = base.duplicate(true)
	for track in range(result.get_track_count() - 1, -1, -1):
		if arms.has(result.track_get_path(track).get_concatenated_subnames()):
			result.remove_track(track)
	for track in carry.get_track_count():
		var is_arm := arms.has(carry.track_get_path(track).get_concatenated_subnames())
		if not is_arm or carry.track_get_type(track) != Animation.TYPE_ROTATION_3D:
			continue
		var added := result.add_track(Animation.TYPE_ROTATION_3D)
		result.track_set_path(added, carry.track_get_path(track))
		result.rotation_track_insert_key(added, 0.0, carry.track_get_key_value(track, 0))
	return result
