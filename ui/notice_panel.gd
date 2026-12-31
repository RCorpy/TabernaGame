class_name NoticePanel
extends PanelContainer
## Un papel del tablón visto de cerca, con algo que aceptar: el pregonero o un encargo.

signal finished
## Se ha pagado o aceptado algo: hay que guardar.
signal changed

const PHOTO := 130.0

var _skin: GameSkin
var _state: GameState
var _photos: Photos

@onready var _lines: VBoxContainer = %NoticeLines
@onready var _done_button: Button = %NoticeDone


func setup(skin: GameSkin, state: GameState, photos: Photos) -> void:
	_skin = skin
	_state = state
	_photos = photos
	_done_button.pressed.connect(func() -> void:
		hide()
		finished.emit())


## El pregonero: cuánta gente se espera y cuánta más puede traer.
func open_publicity() -> void:
	_start(_skin.text("publicity"), _photos.character(_skin.crier_file()))
	_add_label(_skin.text("publicity_expected", {"count": _state.expected_customers()}))
	if _state.publicity > 0.0:
		_add_label(_skin.text("publicity_done"))
		return
	for extra: float in _state.rules.publicity["options"]:
		var cost := _state.publicity_cost(extra)
		var text := _skin.text("publicity_option", {"count": _state.publicity_customers(extra), "cost": _money(cost)})
		var button := _add_button(text, func() -> void:
			if _state.buy_publicity(extra):
				open_publicity()
				changed.emit())
		button.disabled = _state.money < cost


## Un encargo: qué piden, qué dan y qué se pierde si no llega.
func open_request() -> void:
	var data := _state.rules.request(_state.offer)
	_start(_skin.name_of(_state.offer), _photos.thing(data["product"]))
	_add_label(_skin.text("request_goods", {"count": int(data["count"]), "product": _skin.name_of(data["product"])}))
	_add_label(_skin.text("request_reward", {"money": _money(data["reward"]), "fame": roundi(data["reputation"] * 100.0)}))
	_add_label(_skin.text("request_risk", {"fame": roundi(_state.rules.requests_fail * 100.0)}))
	if _state.is_accepted:
		_add_label(_skin.text("request_accepted"))
		return
	_add_button(_skin.text("request_accept"), func() -> void:
		_state.is_accepted = true
		open_request()
		changed.emit())


func _start(title: String, picture: Texture2D) -> void:
	for child in _lines.get_children():
		_lines.remove_child(child)
		child.queue_free()
	_add_label(title, 38)
	_lines.add_child(Photos.frame(picture, Vector2(PHOTO, PHOTO)))
	show()


func _money(amount: float) -> String:
	return _skin.text("money", {"amount": roundi(amount)})


func _add_button(text: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size.y = 80
	button.add_theme_font_size_override("font_size", 26)
	button.pressed.connect(action)
	_lines.add_child(button)
	return button


func _add_label(text: String, font_size := 26) -> void:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	_lines.add_child(label)
