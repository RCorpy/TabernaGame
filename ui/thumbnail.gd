class_name Thumbnail
extends SubViewport
## La foto de un objeto de la skin, para un botón. Solo se dibuja al crearse.

const SIZE := 160
const WARM_UP := 3


## image() da la foto. El nodo tiene que seguir en la escena mientras se use.
## distance mayor que 1 la hace desde más lejos: lo ancho y plano no cabría.
func _init(model: Node3D, distance := 1.0) -> void:
	size = Vector2i(SIZE, SIZE)
	own_world_3d = true
	transparent_bg = true
	render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(model)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 20, 0)
	add_child(sun)
	var environment := WorldEnvironment.new()
	environment.environment = Environment.new()
	environment.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.environment.ambient_light_color = Color.WHITE
	environment.environment.ambient_light_energy = 0.55
	add_child(environment)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.rotation_degrees = WorldView.CAMERA_ANGLES
	var box := _box(model, Transform3D.IDENTITY)
	camera.size = box.size.length() * 0.78 * distance
	camera.position = box.get_center() + camera.basis.z * 20.0
	add_child(camera)


# Se repite unos fotogramas: en el primero, el esqueleto aún puede estar con los brazos en cruz.
func _ready() -> void:
	for i in WARM_UP:
		await get_tree().process_frame
		render_target_update_mode = SubViewport.UPDATE_ONCE


func image() -> Texture2D:
	return get_texture()


## Lo que ocupa todo el modelo.
static func _box(node: Node3D, parent: Transform3D) -> AABB:
	var place := parent * node.transform
	var result := AABB()
	if node is MeshInstance3D:
		result = place * (node as MeshInstance3D).get_aabb()
	for child in node.get_children():
		if child is Node3D:
			var inner := _box(child, place)
			if inner.has_volume():
				result = result.merge(inner) if result.has_volume() else inner
	return result
