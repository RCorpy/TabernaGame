class_name HangingButton
extends Button
## Un cartel que cuelga de dos cadenas y se balancea un poco. Las cadenas se dibujan por encima de él.

const CHAIN := 46.0
## A qué parte del ancho va cada cadena.
const CHAIN_AT: Array[float] = [0.16, 0.84]
const SWING := 1.3
const SWING_TIME := 3.6

var _time := 0.0


func setup(skin: GameSkin, picture: Texture2D) -> void:
	icon = picture
	for state in GameTheme.STATES:
		var is_down := state == "pressed"
		add_theme_stylebox_override(state, SignBox.new(skin.color("board").darkened(0.5 if is_down else 0.38), skin.color("accent").darkened(0.2 if is_down else 0.0)))
		add_theme_color_override("icon_%s_color" % state, Color.WHITE)
	for id: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		add_theme_color_override(id, skin.color("accent"))
	add_theme_color_override("font_outline_color", skin.color("background"))
	add_theme_constant_override("outline_size", 12)


func _process(delta: float) -> void:
	_time += delta
	pivot_offset = Vector2(size.x / 2.0, -CHAIN)
	rotation_degrees = sin(_time * TAU / SWING_TIME) * SWING


func _draw() -> void:
	for at in CHAIN_AT:
		Chain.draw(self, Vector2(size.x * at, -CHAIN), SignBox.INSET)
