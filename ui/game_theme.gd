class_name GameTheme
## Los colores y las cajas de la interfaz, con los colores de la skin.

const STATES: Array[String] = ["normal", "hover", "pressed", "focus", "disabled"]
## Lo que se inclina la letra de los papeles.
const SLANT := 0.18


## El de toda la pantalla: botones, barras y texto sobre fondo oscuro.
static func screen(skin: GameSkin) -> Theme:
	var theme := Theme.new()
	theme.set_type_variation("SmallButton", "Button")
	theme.set_type_variation("DangerButton", "Button")
	theme.set_type_variation("PhotoButton", "Button")
	theme.set_type_variation("ChosenButton", "PhotoButton")
	theme.set_type_variation("SignButton", "Button")
	theme.set_color("font_color", "Label", skin.color("text"))
	theme.set_stylebox("background", "ProgressBar", box(skin.color("background"), 0))
	theme.set_stylebox("fill", "ProgressBar", box(skin.color("accent"), 0))
	for state in STATES:
		var dark := 0.15 if state == "pressed" else 0.0
		var alpha := 0.35 if state == "disabled" else 1.0
		var accent := Color(skin.color("accent").darkened(dark), alpha)
		theme.set_stylebox(state, "Button", box(accent, 16))
		theme.set_stylebox(state, "DangerButton", box(Color(skin.color("danger").darkened(dark), alpha), 16))
		theme.set_stylebox(state, "SmallButton", box(accent, 10))
		theme.set_stylebox(state, "PhotoButton", box(Color(skin.color("text").darkened(dark), alpha), 8))
		theme.set_stylebox(state, "ChosenButton", box(skin.color("accent"), 8))
		theme.set_stylebox(state, "SignButton", PlanksBox.new(skin.color("board").darkened(dark), 2, 0.0, Vector2(26, 6)))
		var icon_alpha := 0.4 if state == "disabled" else 1.0
		theme.set_color("icon_%s_color" % state, "Button", Color(skin.color("background"), icon_alpha))
		# Las fotos, sin teñir.
		theme.set_color("icon_%s_color" % state, "PhotoButton", Color(1, 1, 1, icon_alpha))
		theme.set_color("icon_%s_color" % state, "SignButton", Color(1, 1, 1, icon_alpha))
	for id: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_disabled_color"]:
		theme.set_color(id, "Button", skin.color("background"))
		theme.set_color(id, "SignButton", skin.color("text"))
	return theme


## El de los papeles: tinta oscura y letra inclinada. Lo demás sigue como en la pantalla.
static func paper(skin: GameSkin) -> Theme:
	var theme := Theme.new()
	theme.set_color("font_color", "Label", skin.color("background"))
	var font := FontVariation.new()
	font.base_font = ThemeDB.fallback_font
	font.variation_transform = Transform2D(Vector2(1, SLANT), Vector2(0, 1), Vector2.ZERO)
	theme.set_font("font", "Label", font)
	return theme


static func box(color: Color, margin: float) -> StyleBoxFlat:
	var result := StyleBoxFlat.new()
	result.bg_color = color
	result.set_corner_radius_all(16)
	result.set_content_margin_all(margin)
	return result



## Una hoja vieja. variant cambia sus bordes y manchas.
static func paper_box(skin: GameSkin, margin: float, variant := 0, dark := 0.0) -> PaperBox:
	return PaperBox.new(skin.color("paper").darkened(dark), margin, variant)
