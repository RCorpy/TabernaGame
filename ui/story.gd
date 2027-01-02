class_name Story
extends Control
## El principio, la mudanza o el final del juego, contados en varias escenas. Un toque pasa a la siguiente.
## Con "card", en la skin, la última espera al jugador con el «Fin». Si no, se puede saltar entero y, al acabar, sigue el juego.

signal finished

const BAR := 76.0
## Lo que se separan los letreros del borde.
const MARGIN := 20.0
const FADE := 0.35
## Lo mínimo que se ve una escena: un toque sin querer no se la salta.
const LEAST := 0.5
const END_SIZE := 84

var _skin: GameSkin
var _values: Dictionary
var _stage := StoryStage.new()
var _view := SubViewport.new()
var _picture := TextureRect.new()
var _caption := PanelContainer.new()
var _caption_label := Label.new()
var _curtain := ColorRect.new()
var _card := VBoxContainer.new()
var _has_card := false
var _scene := -1
var _shown := 0.0
var _is_changing := false
var _is_finished := false


func _init(skin: GameSkin, state: GameState, id: String) -> void:
	_skin = skin
	_has_card = skin.story(id).get("card", false)
	_values = {"days": state.day_number - 1}
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	# Tiene su propio mundo: el local sigue detrás, sin mezclarse.
	_view.own_world_3d = true
	_view.msaa_3d = Viewport.MSAA_2X
	_view.add_child(_stage)
	add_child(_view)
	_stage.setup(skin, state, id)
	_picture.texture = _view.get_texture()
	_picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_fill_screen(_picture)
	for preset: LayoutPreset in [Control.PRESET_TOP_WIDE, Control.PRESET_BOTTOM_WIDE]:
		var bar := ColorRect.new()
		bar.color = Color.BLACK
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(bar)
		bar.set_anchors_and_offsets_preset(preset)
		bar.offset_top = 0.0 if preset == Control.PRESET_TOP_WIDE else -BAR
		bar.offset_bottom = BAR if preset == Control.PRESET_TOP_WIDE else 0.0
	_add_caption()
	_add_card()
	_curtain.color = Color.BLACK
	_fill_screen(_curtain)
	if not _has_card:
		_add_skip_button()


func _ready() -> void:
	# A la resolución de la pantalla, no a la de los botones.
	get_window().size_changed.connect(_fit_view)
	_fit_view()
	_go_on()


func _fit_view() -> void:
	_view.size = get_window().size


func _fill_screen(node: Control) -> void:
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(node)
	node.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _add_caption() -> void:
	_caption.add_theme_stylebox_override("panel", GameTheme.plank(_skin, 1, Vector2(44, 12)))
	_caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_caption_label.add_theme_font_size_override("font_size", 28)
	_caption_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_caption.add_child(_caption_label)
	_add_centered(_caption, Control.PRESET_BOTTOM_WIDE)


## Algo centrado arriba o abajo, mida lo que mida.
func _add_centered(node: Control, preset: LayoutPreset) -> void:
	var row := CenterContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(node)
	add_child(row)
	row.set_anchors_and_offsets_preset(preset)
	row.grow_vertical = Control.GROW_DIRECTION_BEGIN if preset == Control.PRESET_BOTTOM_WIDE else Control.GROW_DIRECTION_END
	row.offset_bottom = -MARGIN if preset == Control.PRESET_BOTTOM_WIDE else MARGIN
	row.offset_top = row.offset_bottom


func _add_skip_button() -> void:
	var button := Button.new()
	button.text = _skin.text("story_skip")
	button.custom_minimum_size = Vector2(150, 64)
	button.pressed.connect(_finish)
	add_child(button)
	button.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, MARGIN)
	button.grow_horizontal = Control.GROW_DIRECTION_BEGIN


## Lo que sale al acabar, sobre la fiesta.
func _add_card() -> void:
	_card.alignment = BoxContainer.ALIGNMENT_CENTER
	_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card.hide()
	_add_centered(_card, Control.PRESET_TOP_WIDE)
	for line: Array in [[_skin.text("ending_end"), END_SIZE, "accent"], [_skin.text("ending_thanks"), 34, "text"]]:
		var label := GameTheme.make_title(Label.new())
		label.text = line[0]
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.add_theme_font_size_override("font_size", line[1])
		label.add_theme_color_override("font_color", _skin.color(line[2]))
		label.add_theme_color_override("font_outline_color", _skin.color("background"))
		label.add_theme_constant_override("outline_size", 16)
		_card.add_child(label)


## True mientras las escenas pasan solas.
func is_telling() -> bool:
	return not _card.visible


func _process(delta: float) -> void:
	if not is_telling() or _is_changing:
		return
	_shown += delta
	if _shown >= _stage.seconds():
		_go_on()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		skip()


## Pasa a la escena siguiente, si esta ya se ha visto un poco.
func skip() -> void:
	if is_telling() and not _is_changing and _shown >= LEAST:
		_go_on()


## Entre escena y escena, un fundido.
func _go_on() -> void:
	if _scene + 1 >= _stage.scene_count():
		if _has_card:
			_show_end()
		else:
			_finish()
		return
	_is_changing = true
	var tween := create_tween()
	if _scene >= 0:
		tween.tween_property(_curtain, "modulate:a", 1.0, FADE)
	tween.tween_callback(_open_scene)
	tween.tween_property(_curtain, "modulate:a", 0.0, FADE)


## Se acaba con un fundido, y una sola vez.
func _finish() -> void:
	if _is_finished:
		return
	_is_finished = true
	_is_changing = true
	var tween := create_tween()
	tween.tween_property(_curtain, "modulate:a", 1.0, FADE)
	tween.tween_callback(func() -> void: finished.emit())


func _open_scene() -> void:
	if _is_finished:
		return
	_scene += 1
	_shown = 0.0
	_is_changing = false
	_stage.play(_scene)
	_caption_label.text = _skin.text(_stage.text(_scene), _values)
	_caption.visible = not _caption_label.text.is_empty()
	GameAudio.play(_stage.sound(_scene))


## La última escena se queda de fondo, con un botón para volver al juego.
func _show_end() -> void:
	_caption.hide()
	_card.show()
	_card.modulate.a = 0.0
	var button := Button.new()
	button.text = _skin.text("ending_go")
	button.add_theme_font_size_override("font_size", 32)
	button.custom_minimum_size = Vector2(320, 84)
	button.pressed.connect(func() -> void: finished.emit())
	_add_centered(button, Control.PRESET_BOTTOM_WIDE)
	button.modulate.a = 0.0
	var tween := create_tween().set_parallel()
	tween.tween_property(_card, "modulate:a", 1.0, FADE * 2.0)
	tween.tween_property(button, "modulate:a", 1.0, FADE * 2.0)
	Vibration.play("level_up")
