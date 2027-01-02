class_name GameTheme
## Los colores y las cajas de la interfaz, con los colores de la skin.

const STATES: Array[String] = ["normal", "hover", "pressed", "focus", "disabled"]
## Lo que se inclina la letra de los papeles.
const SLANT := 0.18
const TITLE := "TitleLabel"
const KNOB := preload("res://ui/icons/knob.svg")


## El de toda la pantalla: botones, barras y texto sobre fondo oscuro.
static func screen(skin: GameSkin) -> Theme:
	var theme := Theme.new()
	theme.set_type_variation("SmallButton", "Button")
	theme.set_type_variation("DarkButton", "Button")
	theme.set_type_variation("DangerButton", "Button")
	theme.set_type_variation("DangerSmall", "Button")
	theme.set_type_variation("PhotoButton", "Button")
	theme.set_type_variation("ChosenButton", "PhotoButton")
	theme.set_type_variation("SignButton", "Button")
	theme.set_type_variation("PlankButton", "SignButton")
	theme.set_type_variation("DangerPlank", "SignButton")
	theme.set_color("font_color", "Label", skin.color("text"))
	_set_title_font(theme, skin)
	theme.set_font("font", "Button", skin.title_font())
	theme.set_stylebox("background", "ProgressBar", box(skin.color("background"), 0))
	theme.set_stylebox("fill", "ProgressBar", box(skin.color("accent"), 0))
	for state in STATES:
		var dark := 0.15 if state == "pressed" else 0.0
		var alpha := 0.35 if state == "disabled" else 1.0
		var wood := skin.color("board").darkened(0.5 if state == "disabled" else dark)
		var red := skin.color("danger").darkened(0.6 if state == "disabled" else 0.35 + dark)
		theme.set_stylebox(state, "Button", PlanksBox.new(wood, 1, 0.0, Vector2(46, 14)))
		theme.set_stylebox(state, "DarkButton", PlanksBox.new(wood.darkened(0.38), 1, 0.0, Vector2(46, 14)))
		theme.set_stylebox(state, "SmallButton", PlanksBox.new(wood, 1, 0.0, Vector2(10, 10)))
		theme.set_stylebox(state, "DangerButton", PlanksBox.new(red, 1, 0.0, Vector2(46, 14)))
		theme.set_stylebox(state, "DangerSmall", PlanksBox.new(red, 1, 0.0, Vector2(10, 10)))
		theme.set_stylebox(state, "PhotoButton", box(Color(skin.color("text").darkened(dark), alpha), 8))
		theme.set_stylebox(state, "ChosenButton", box(skin.color("accent"), 8))
		theme.set_stylebox(state, "SignButton", PlanksBox.new(skin.color("board").darkened(dark), 2, 0.0, Vector2(26, 6)))
		theme.set_stylebox(state, "PlankButton", PlanksBox.new(skin.color("board").darkened(dark), 1, 0.0, Vector2(46, 6)))
		theme.set_stylebox(state, "DangerPlank", PlanksBox.new(red, 1, 0.0, Vector2(46, 6)))
		var icon_alpha := 0.4 if state == "disabled" else 1.0
		theme.set_color("icon_%s_color" % state, "Button", Color(skin.color("text"), icon_alpha))
		# Las fotos, sin teñir.
		theme.set_color("icon_%s_color" % state, "PhotoButton", Color(1, 1, 1, icon_alpha))
		theme.set_color("icon_%s_color" % state, "SignButton", Color(1, 1, 1, icon_alpha))
	# La barra de los volúmenes: dorada hasta donde está puesta.
	theme.set_stylebox("slider", "HSlider", box(skin.color("background"), 5))
	for id: String in ["grabber_area", "grabber_area_highlight"]:
		theme.set_stylebox(id, "HSlider", box(skin.color("accent"), 5))
	for id: String in ["grabber", "grabber_highlight", "grabber_disabled"]:
		theme.set_icon(id, "HSlider", KNOB)
	for id: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_disabled_color"]:
		theme.set_color(id, "Button", Color(skin.color("text"), 0.45 if id == "font_disabled_color" else 1.0))
		theme.set_color(id, "PhotoButton", Color(skin.color("background"), 0.5 if id == "font_disabled_color" else 1.0))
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
	_set_title_font(theme, skin)
	return theme


## Un título lleva la letra de la skin, también en los papeles, y sin inclinar.
static func make_title(label: Label) -> Label:
	label.theme_type_variation = TITLE
	return label


static func _set_title_font(theme: Theme, skin: GameSkin) -> void:
	theme.set_type_variation(TITLE, "Label")
	theme.set_font("font", TITLE, skin.title_font())


## Una tabla oscura donde se lee algo: el oro y los avisos.
static func plank(skin: GameSkin, planks: int, margin: Vector2) -> PlanksBox:
	return PlanksBox.new(skin.color("board").darkened(0.38), planks, 0.0, margin)


static func box(color: Color, margin: float) -> StyleBoxFlat:
	var result := StyleBoxFlat.new()
	result.bg_color = color
	result.set_corner_radius_all(16)
	result.set_content_margin_all(margin)
	return result



## Una hoja vieja. variant cambia sus bordes y manchas.
static func paper_box(skin: GameSkin, margin: float, variant := 0, dark := 0.0) -> PaperBox:
	return PaperBox.new(skin.color("paper").darkened(dark), margin, variant)
