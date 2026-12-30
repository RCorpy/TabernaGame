class_name JobButton
extends Button
## Un trabajo que se puede asignar. El elegido se ve resaltado.


func _init(picture: Texture2D, is_chosen: bool, side: float) -> void:
	icon = picture
	expand_icon = true
	icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	custom_minimum_size = Vector2(side, side)
	theme_type_variation = "ChosenButton" if is_chosen else "PhotoButton"
