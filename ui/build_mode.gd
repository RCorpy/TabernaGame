class_name BuildMode
extends PanelContainer
## Reformar el local entre jornadas: mover, girar y vender muebles, comprar mesas y zonas, y mejorar puestos.

signal finished
## Se ha gastado dinero.
signal bought

## Margen de los carteles de precio con los marcadores de arriba y la barra de abajo.
const TAG_MARGIN := Vector2(20, 20)
const BAR_HEIGHT := 246.0
## Metros de alto que se ven al elegir una zona: la parcela entera.
const AREA_VIEW := 24.0
## Ancho de la foto en el cartel de una zona que trae algo.
const TAG_PHOTO := 72
## Lo que se oscurece el cartel de una zona que pide más nivel.
const LOCKED := Color(0.72, 0.72, 0.72)
const ICON_TURN := preload("res://ui/icons/turn.svg")
const ICON_DONE := preload("res://ui/icons/done.svg")
const ICON_BACK := preload("res://ui/icons/back.svg")
const ICON_UPGRADE := preload("res://ui/icons/upgrade.svg")
const ICON_SELL := preload("res://ui/icons/sell.svg")
const ICON_CANCEL := preload("res://ui/icons/dismiss.svg")
const ICON_EXPAND := preload("res://ui/icons/expand.svg")

var _skin: GameSkin
var _world: WorldView
var _state: GameState
var _selected: PlacedItem
## Lo que se acaba de comprar, mientras sigue elegido: se puede cancelar sin perder dinero.
var _new_item: PlacedItem
## True si se ha tocado vender una vez. A la segunda se vende.
var _selling := false
## True mientras se elige qué zona comprar. Solo entonces hay carteles, para no tapar los muebles.
var _expanding := false
var _expand_button: Button
## Zona elegida para comprar, o "".
var _area := ""
## Zona -> su cartel con el precio.
var _tags: Dictionary[String, Button] = {}
## Zona -> la foto de lo que trae puesto.
var _area_photos: Dictionary[String, Thumbnail] = {}
## Mueble en venta -> su botón.
var _shop_buttons: Dictionary[String, Button] = {}
## Los puestos que se pueden mejorar: sus botones y sus fotos.
var _upgrade_buttons: Array[Button] = []
var _station_photos: Dictionary[String, Thumbnail] = {}
## La vista de antes de reformar.
var _old_view := Vector3.ZERO
var _moving := false
## De dónde se ha cogido el mueble, para que no salte al centro del dedo.
var _grab := Vector2.ZERO
## Si no cabe donde está, se queda ahí en rojo. Al soltarlo vuelve a su último sitio bueno.
var _is_bad := false
var _good_position := Vector2.ZERO
var _good_turn: int = 0

@onready var _label: Label = %BuildLabel
@onready var _turn_button: Button = %TurnButton
@onready var _sell_button: Button = %SellButton
@onready var _done_button: Button = %DoneButton
@onready var _buy_button: Button = %BuyButton
@onready var _shop: ScrollContainer = %Shop
@onready var _shop_items: HBoxContainer = %ShopItems
@onready var _tag_root: Control = %Tags


func setup(skin: GameSkin, world: WorldView, state: GameState) -> void:
	_skin = skin
	_world = world
	_state = state
	_turn_button.icon = ICON_TURN
	_turn_button.pressed.connect(_turn)
	_sell_button.pressed.connect(_sell)
	_done_button.pressed.connect(_go_back)
	_buy_button.pressed.connect(_buy)
	_make_shop()


func open() -> void:
	_expanding = false
	_select(null)
	# Sube el local para que la barra no lo tape.
	_old_view = _world.view()
	_world.drag(Vector2(0, BAR_HEIGHT / 2.0), Vector2.ZERO)
	show()


func _process(_delta: float) -> void:
	if not visible:
		return
	# Los carteles siguen a su zona, pero sin salirse de la pantalla.
	for id in _tags:
		var tag := _tags[id]
		var center := _world.ground_to_screen(_state.building.area_rect(id).get_center())
		var limit := _tag_root.size - tag.size - Vector2(TAG_MARGIN.x, BAR_HEIGHT)
		tag.position = (center - tag.size / 2.0).clamp(TAG_MARGIN, limit.max(TAG_MARGIN))


func tap(at: Vector2) -> void:
	if _expanding:
		_select(null)
		return
	var item := _world.pick_item(at)
	if not _is_bad or item != _selected:
		_select(item)


func start_drag(at: Vector2) -> void:
	var item: PlacedItem = null if _expanding else _world.pick_item(at)
	if item == null:
		return
	if item != _selected:
		_select(item)
	if _state.building.is_fixed(item):
		return
	_selling = false
	_moving = true
	_grab = item.position - _world.ground_at(at)


func drag(from: Vector2, to: Vector2) -> void:
	if not _moving:
		_world.drag(from, to)
		return
	_selected.position = (_world.ground_at(to) + _grab).snapped(Vector2.ONE * Building.SNAP)
	_world.update_item(_selected)
	# Aquí no se mira si se llega a todo: es lento para hacerlo en cada paso.
	_show_place(not _state.building.fits(_selected) or not _state.building.leaves_queue_free(_selected))


func end_drag() -> void:
	if not _moving:
		return
	_moving = false
	_check_place()


func _turn() -> void:
	if _selected == null:
		return
	_selling = false
	_selected.turn = (_selected.turn + 1) % 4
	_check_place()


## Si cabe, ese es su sitio nuevo. Si no, se queda en rojo hasta que se mueva o se suelte.
func _check_place() -> void:
	var problem := _problem()
	_is_bad = not problem.is_empty()
	if not _is_bad:
		_good_position = _selected.position
		_good_turn = _selected.turn
	_refresh(problem + " " + _skin.text("build_undo") if _is_bad else "")


## Devuelve lo que no cabía a su último sitio bueno.
func _settle() -> void:
	if not _is_bad:
		return
	_is_bad = false
	_selected.position = _good_position
	_selected.turn = _good_turn
	_world.update_item(_selected)
	_world.mark_bad(_selected, false)


func _show_place(is_bad: bool) -> void:
	# Lo fijo está encima del mostrador: en el suelo no se vería la marca.
	var height := WorldView.TABLE_HEIGHT + 0.05 if _state.building.is_fixed(_selected) else 0.08
	_world.highlight(_state.building.blocks(_selected), not is_bad, height)
	_world.mark_bad(_selected, is_bad)


## El texto de lo que impide dejarlo así, o vacío si está bien.
func _problem() -> String:
	if not _state.building.fits(_selected):
		return _skin.text("build_no_room")
	if not _state.building.leaves_queue_free(_selected):
		return _skin.text("build_queue")
	return "" if _state.building.is_usable() else _skin.text("build_blocked")


func _select(item: PlacedItem) -> void:
	_settle()
	if item != null:
		_good_position = item.position
		_good_turn = item.turn
	if item != _new_item:
		_new_item = null
	_selling = false
	_selected = item
	_area = ""
	_refresh("")


func _select_area(id: String) -> void:
	_selected = null
	_area = id
	_refresh("")


## Sin nada elegido se ve la tienda. Con algo elegido, lo que se puede hacer con ello.
func _refresh(problem: String) -> void:
	var can_buy := _is_upgrade() or not _area.is_empty()
	_shop.visible = _selected == null and not _expanding
	_done_button.icon = ICON_BACK if _expanding else ICON_DONE
	_done_button.disabled = _is_bad
	_buy_button.visible = can_buy
	_turn_button.visible = _selected != null and not _state.building.is_fixed(_selected)
	_refresh_sell()
	var text := _skin.text("build_info", {
		"decoration": roundi(_state.building.decoration() * 100.0), "seats": _state.building.seat_count(),
	})
	if not _area.is_empty():
		_world.highlight([_state.building.area_rect(_area).grow(-0.4)] as Array[Rect2])
		text = _area_text()
	elif _selected != null:
		_world.update_item(_selected)
		_show_place(_is_bad)
		text = _skin.name_of(_selected.kind)
		if _is_upgrade():
			var data := _state.building.level_data(_selected)
			text = _skin.text("build_level", {"name": text, "level": _selected.level, "servings": int(data.get("servings", 0)),
				"quality": roundi(float(data["quality"]) * 100.0)})
	else:
		_world.highlight([])
		if _expanding:
			text = _skin.text("build_choose_area")
	_label.text = text if problem.is_empty() else problem
	for kind in _shop_buttons:
		_shop_buttons[kind].visible = _state.is_for_sale(kind)
		_shop_buttons[kind].disabled = _state.money < float(_state.rules.kind(kind)["cost"])
	_make_upgrades()
	_expand_button.disabled = _state.building.available_areas().is_empty()
	if can_buy:
		_refresh_price()


## Una zona vacía, o una habitación con su puesto y lo que se podrá servir.
func _area_text() -> String:
	var items: Array = _state.building.area(_area).get("items", [])
	if items.is_empty():
		return _skin.text("build_area")
	var kind: String = items[0]["kind"]
	var product := ""
	for data in _state.rules.products:
		if data["station"] == kind:
			product = _skin.name_of(data["id"])
	return _skin.text("build_room", {"name": _skin.name_of(kind), "product": product})


## True si lo elegido es un puesto: se puede mejorar.
func _is_upgrade() -> bool:
	return _selected != null and not _state.building.levels(_selected).is_empty()


## El botón de comprar la zona elegida o mejorar el puesto elegido.
func _refresh_price() -> void:
	if not _is_upgrade():
		_buy_button.icon = ICON_EXPAND
		_buy_button.disabled = not _state.is_unlocked(_area) or _state.money < float(_state.building.area(_area)["cost"])
		_buy_button.text = _area_price(_area)
		return
	var cost := _state.building.upgrade_cost(_selected)
	_buy_button.icon = ICON_UPGRADE
	_buy_button.disabled = _is_bad or _state.money < cost
	_buy_button.text = _skin.text("build_max") if cost == INF else _price(cost)


func _refresh_sell() -> void:
	_sell_button.visible = _selected != null and _state.building.can_sell(_selected)
	if not _sell_button.visible:
		return
	var is_new := _selected == _new_item
	_sell_button.icon = ICON_CANCEL if is_new else ICON_SELL
	_sell_button.text = _skin.text("sell_sure" if _selling else "sell_price", {"amount": roundi(_state.sell_price(_selected, is_new))})


## Lo recién comprado se cancela al momento. Lo demás se vende por menos, y pide un segundo toque.
func _sell() -> void:
	var is_new := _selected == _new_item
	if not is_new and not _selling:
		_selling = true
		_refresh(_skin.text("build_sell_sure", {"name": _skin.name_of(_selected.kind)}))
		return
	var item := _selected
	_is_bad = false
	if _state.sell(item, is_new):
		_world.remove_item(item)
	_select(null)
	bought.emit()


func _buy() -> void:
	if _is_upgrade():
		# Lo mejorado ya es definitivo.
		_new_item = null
		_selling = false
		_state.buy_upgrade(_selected)
		_refresh("")
	elif _state.buy_area(_area):
		var center := _state.building.area_rect(_area).get_center()
		_world.rebuild()
		# Al terminar, a la vista cabe también lo nuevo. Ahora se mira lo que se acaba de comprar.
		_old_view = Vector3(_world.room_center().x, _world.room_center().y, _old_view.z)
		_stop_expanding()
		_world.look_at_ground(center)
		_world.drag(Vector2(0, BAR_HEIGHT / 2.0), Vector2.ZERO)
	bought.emit()


## Lo comprado aparece cerca de donde se mira y queda elegido, para moverlo. Lo que solo cabe en
## una zona puede caer lejos: entonces va la cámara.
func _buy_item(kind: String) -> void:
	var item := _state.buy_item(kind, _world.looking_at())
	if item == null:
		_refresh(_skin.text("build_full"))
		return
	_world.add_item(item)
	_new_item = item
	if _state.rules.kind(kind).has("area"):
		_show_station(item)
	else:
		_select(item)
	bought.emit()


## Cada cosa en venta: su foto y su precio.
func _make_shop() -> void:
	_expand_button = _shop_button(ICON_EXPAND, "")
	for state: String in ["normal", "hover", "pressed", "focus"]:
		_expand_button.add_theme_color_override("icon_%s_color" % state, _skin.color("background"))
	_expand_button.pressed.connect(_start_expanding)
	for data in _state.rules.for_sale():
		var kind: String = data["id"]
		var photo := Thumbnail.new(ModelBuilder.build_item(_skin, data))
		add_child(photo)
		var button := _shop_button(photo.image(), _price(data["cost"]))
		button.pressed.connect(_buy_item.bind(kind))
		_shop_buttons[kind] = button
	for data: Dictionary in _state.rules.room["areas"]:
		for item: Dictionary in data.get("items", []):
			_area_photos[data["id"]] = Thumbnail.new(ModelBuilder.build_item(_skin, _state.rules.kind(item["kind"])))
			add_child(_area_photos[data["id"]])


## Las mejoras de los puestos, con una flecha, delante de lo que se compra.
func _make_upgrades() -> void:
	for button in _upgrade_buttons:
		button.queue_free()
	_upgrade_buttons.clear()
	for item in _state.building.items:
		var cost := _state.building.upgrade_cost(item)
		if cost == INF:
			continue
		if not _station_photos.has(item.kind):
			_station_photos[item.kind] = Thumbnail.new(ModelBuilder.build_item(_skin, _state.rules.kind(item.kind)))
			add_child(_station_photos[item.kind])
		var button := _shop_button(_station_photos[item.kind].image(), _price(cost))
		button.pressed.connect(_show_station.bind(item))
		var arrow := Photos.frame(ICON_UPGRADE, Vector2(40, 40))
		arrow.modulate = _skin.color("accent").darkened(0.25)
		button.add_child(arrow)
		_upgrade_buttons.append(button)
		_shop_items.move_child(button, _upgrade_buttons.size())


## Lleva la cámara a un puesto y lo deja elegido, para ver qué se gana al mejorarlo.
func _show_station(item: PlacedItem) -> void:
	_world.look_at_ground(item.position)
	_world.drag(Vector2(0, BAR_HEIGHT / 2.0), Vector2.ZERO)
	_select(item)


func _shop_button(picture: Texture2D, text: String) -> Button:
	var button := Button.new()
	button.icon = picture
	button.text = text
	button.expand_icon = true
	button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	button.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
	button.custom_minimum_size = Vector2(124, 124)
	button.add_theme_font_size_override("font_size", 26)
	button.theme_type_variation = "PhotoButton"
	# Deja que al deslizar sobre los botones se mueva la lista.
	button.mouse_filter = Control.MOUSE_FILTER_PASS
	_shop_items.add_child(button)
	return button


## Enseña la parcela entera, con el precio de cada zona.
func _start_expanding() -> void:
	_expanding = true
	var center := GameRules.point(_state.rules.room["plot"]) * float(_state.rules.room["cell"]) / 2.0
	_world.set_view(Vector3(center.x, center.y, AREA_VIEW))
	_world.drag(Vector2(0, BAR_HEIGHT / 2.0), Vector2.ZERO)
	_make_tags()
	_select(null)


func _stop_expanding() -> void:
	_expanding = false
	_clear_tags()
	_world.set_view(_old_view)
	_world.drag(Vector2(0, BAR_HEIGHT / 2.0), Vector2.ZERO)
	_select(null)


func _make_tags() -> void:
	for id in _state.building.available_areas():
		var tag := Button.new()
		tag.text = _area_price(id)
		if not _state.is_unlocked(id):
			tag.modulate = LOCKED
		if _area_photos.has(id):
			tag.icon = _area_photos[id].image()
			tag.add_theme_constant_override("icon_max_width", TAG_PHOTO)
		tag.add_theme_font_size_override("font_size", 30)
		tag.theme_type_variation = "PhotoButton" if _area_photos.has(id) else "SmallButton"
		tag.pressed.connect(_select_area.bind(id))
		_tag_root.add_child(tag)
		_tags[id] = tag


## Lo que cuesta una zona, o el nivel que pide si aún no se puede comprar.
func _area_price(id: String) -> String:
	var data := _state.building.area(id)
	if not _state.is_unlocked(id):
		return _skin.text("build_needs_level", {"level": int(data["level"])})
	return _price(data["cost"])


func _price(amount: float) -> String:
	return _skin.text("price", {"amount": roundi(amount)})


func _clear_tags() -> void:
	for tag: Button in _tags.values():
		tag.queue_free()
	_tags.clear()


func _go_back() -> void:
	if _expanding:
		_stop_expanding()
	else:
		_finish()


func _finish() -> void:
	end_drag()
	_select(null)
	_world.set_view(_old_view)
	hide()
	finished.emit()
