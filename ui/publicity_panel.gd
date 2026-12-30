class_name PublicityPanel
extends PanelContainer
## El cartel del pregonero, de cerca: cuánta gente se espera y cuánta más puede traer.

signal finished
## Se ha pagado: hay que guardar.
signal changed

const PHOTO := 130.0

var _skin: GameSkin
var _state: GameState
var _photos: Photos

@onready var _lines: VBoxContainer = %PublicityLines
@onready var _done_button: Button = %PublicityDone


func setup(skin: GameSkin, state: GameState, photos: Photos) -> void:
	_skin = skin
	_state = state
	_photos = photos
	_done_button.pressed.connect(func() -> void:
		hide()
		finished.emit())


func open() -> void:
	for child in _lines.get_children():
		_lines.remove_child(child)
		child.queue_free()
	_add_label(_skin.text("publicity"), 38)
	_lines.add_child(Photos.frame(_photos.character(_skin.crier_file()), Vector2(PHOTO, PHOTO)))
	_add_label(_skin.text("publicity_expected", {"count": _state.expected_customers()}), 26)
	if _state.publicity > 0.0:
		_add_label(_skin.text("publicity_done"), 26)
	else:
		for extra: float in _state.rules.publicity["options"]:
			_add_option(extra)
	show()


func _add_option(extra: float) -> void:
	var cost := _state.publicity_cost(extra)
	var button := Button.new()
	button.text = _skin.text("publicity_option", {
		"count": _state.publicity_customers(extra), "cost": _skin.text("money", {"amount": roundi(cost)}),
	})
	button.disabled = _state.money < cost
	button.custom_minimum_size.y = 80
	button.add_theme_font_size_override("font_size", 26)
	button.pressed.connect(func() -> void:
		if _state.buy_publicity(extra):
			open()
			changed.emit())
	_lines.add_child(button)


func _add_label(text: String, font_size: int) -> void:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	_lines.add_child(label)
