class_name NoticePanel
extends PanelContainer
## Un papel del tablón visto de cerca, con algo que aceptar: el pregonero, la despensa, un encargo, la mudanza o las partidas.

signal finished
## Se ha pagado o aceptado algo: hay que guardar.
signal changed
signal slot_chosen(slot: int)
## Borrar la partida de ahora y empezarla otra vez.
signal restart_chosen
## Se ha mudado: el local es otro.
signal moved

const PHOTO := 130.0
## Las filas de la despensa.
const SUPPLY_PHOTO := 66.0
const SUPPLY_WIDTH := 250.0
## Con más cosas que estas van en dos columnas, más estrechas.
const ONE_COLUMN := 4
const SHORT_WIDTH := 130.0
const GOODS_PHOTO := 84.0
const STEP_BUTTON := Vector2(76, 66)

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
	_add_label(_skin.text("publicity_seats", {"count": _state.building.seat_count()}))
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


## La despensa: lo que queda, lo que se gastó y botones para comprar. Lo comprado hoy se puede devolver.
func open_pantry() -> void:
	_start(_skin.text("pantry"))
	var most := _state.building.storage()
	var supplies := _state.used_supplies()
	var is_long := supplies.size() > ONE_COLUMN
	var rows := GridContainer.new()
	rows.columns = 2 if is_long else 1
	rows.add_theme_constant_override("h_separation", 40)
	rows.add_theme_constant_override("v_separation", 16)
	_lines.add_child(rows)
	for data in supplies:
		_add_supply(rows, data["id"], most, SHORT_WIDTH if is_long else SUPPLY_WIDTH)
	var cost := _state.restock_cost()
	var button := _add_button(_skin.text("pantry_restock", {"cost": _money(cost)}), func() -> void:
		_state.restock()
		open_pantry()
		changed.emit())
	button.disabled = cost == 0.0 or _state.money < cost
	# Con cuatro filas no cabe todo.
	if supplies.size() != ONE_COLUMN:
		_add_label(_skin.text("pantry_info"), 22)


func _add_supply(rows: Control, id: String, most: int, width: float) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	rows.add_child(row)
	row.add_child(Photos.frame(_photos.thing(id), Vector2(SUPPLY_PHOTO, SUPPLY_PHOTO)))
	var about := _make_label("%s\n%s" % [_skin.name_of(id), _skin.text("pantry_used", {"count": _state.pantry.used[id]})], 23)
	about.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	about.custom_minimum_size.x = width
	row.add_child(about)
	var less := _step_button(row, "−", _state.return_supply.bind(id))
	less.disabled = _state.pantry.bought[id] == 0
	var count := _make_label("%d/%d" % [_state.pantry.units[id], most], 34)
	count.custom_minimum_size.x = 76
	if _state.pantry.units[id] == 0:
		count.add_theme_color_override("font_color", _skin.color("danger").darkened(0.2))
	row.add_child(count)
	var cost: float = _state.rules.supply(id)["cost"]
	var more := _step_button(row, "+ " + _skin.text("price", {"amount": roundi(cost)}), _state.buy_supply.bind(id))
	more.custom_minimum_size.x = 120
	more.disabled = _state.pantry.units[id] >= most or _state.money < cost


func _step_button(row: Control, text: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = STEP_BUTTON
	button.add_theme_font_size_override("font_size", 28)
	button.pressed.connect(func() -> void:
		action.call()
		open_pantry()
		changed.emit())
	row.add_child(button)
	return button


## Un encargo: qué piden, qué dan y qué se pierde si no llega.
func open_request() -> void:
	var data := _state.offered_request()
	var goods := GameRules.goods_of(data)
	if goods.size() == 1:
		var id: String = goods.keys()[0]
		_start(_skin.name_of(_state.offer), _photos.thing(id))
		_add_label(_skin.text("request_goods", {"count": goods[id], "product": _skin.name_of(id)}))
	else:
		_start(_skin.name_of(_state.offer))
		_add_goods(goods)
	if data.get("final", false):
		_add_label(_skin.text("final_letter"), 24)
		_add_label(_skin.text("final_rule", {"reputation": _state.next_reputation(), "fame": roundi(_state.rules.requests_fail * 100.0)}), 22)
	_add_label(_skin.text("request_reward", {"money": _money(data["reward"]), "fame": roundi(data["reputation"] * 100.0)}))
	# En el final, lo que se arriesga ya está dicho, y no cabría.
	if not data.get("final", false):
		_add_label(_skin.text("request_risk", {"fame": roundi(_state.rules.requests_fail * 100.0)}))
	if _state.is_accepted:
		_add_label(_skin.text("request_accepted"))
		return
	_add_button(_skin.text("request_accept"), func() -> void:
		_state.is_accepted = true
		open_request()
		changed.emit())


## Todo lo que piden, en una fila.
func _add_goods(goods: Dictionary[String, int]) -> void:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 18)
	_lines.add_child(row)
	for id in goods:
		var column := VBoxContainer.new()
		row.add_child(column)
		column.add_child(Photos.frame(_photos.thing(id), Vector2(GOODS_PHOTO, GOODS_PHOTO)))
		column.add_child(_make_label("× %d" % goods[id], 28))


## La carta que ofrece un local mejor. Aceptar pide un segundo toque: se pierde lo de ahora.
func open_move(is_sure := false) -> void:
	_start(_skin.text("move_title"))
	_add_label(_skin.text("move_letter"))
	_add_label(_skin.text("move_terms", {"money": _money(_state.move_money())}), 22)
	var button := _add_button(_skin.text("move_sure" if is_sure else "move_accept"), func() -> void:
		if not is_sure:
			open_move(true)
		elif _state.move():
			moved.emit())
	if is_sure:
		button.modulate = _skin.color("danger")


## Los huecos de partida. Empezar de nuevo pide un segundo toque, porque borra.
func open_slots(slots: SaveSlots, is_sure := false) -> void:
	_start(_skin.text("slots"))
	for slot in range(1, SaveSlots.COUNT + 1):
		var saved := GameState.new(_state.rules)
		var data := slots.read(slot)
		saved.restore(data)
		var is_current := slot == slots.current
		var text := _skin.text("slot_empty" if data.is_empty() and not is_current else "slot", {
			"slot": slot, "level": saved.level, "day": saved.day_number,
		})
		var button := _add_button(text, slot_chosen.emit.bind(slot))
		button.disabled = is_current
	_add_label(_skin.text("slot_current", {"slot": slots.current}))
	var restart := _add_button(_skin.text("slot_restart_sure" if is_sure else "slot_restart", {"slot": slots.current}), func() -> void:
		if is_sure:
			restart_chosen.emit()
		else:
			open_slots(slots, true))
	if is_sure:
		restart.modulate = _skin.color("danger")


func _start(title: String, picture: Texture2D = null) -> void:
	for child in _lines.get_children():
		_lines.remove_child(child)
		child.queue_free()
	_add_label(title, 38)
	if picture != null:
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
	_lines.add_child(_make_label(text, font_size))


func _make_label(text: String, font_size: int) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	return label
