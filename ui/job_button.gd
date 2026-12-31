class_name JobButton
extends Button
## Un trabajo que se puede asignar. El elegido se ve resaltado, y el prohibido, apagado y tachado.

const ICON_FORBIDDEN := preload("res://ui/icons/sell.svg")
## Lo que se apaga la foto de un trabajo prohibido.
const DIM := Color(1, 1, 1, 0.45)


func _init(picture: Texture2D, is_chosen: bool, side: float) -> void:
	icon = picture
	expand_icon = true
	icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	custom_minimum_size = Vector2(side, side)
	theme_type_variation = "ChosenButton" if is_chosen else "PhotoButton"


func forbid(color: Color) -> void:
	for state: String in ["normal", "hover", "pressed", "focus"]:
		add_theme_color_override("icon_%s_color" % state, DIM)
	var mark := TextureRect.new()
	mark.texture = ICON_FORBIDDEN
	mark.modulate = color
	mark.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	mark.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mark.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(mark)
