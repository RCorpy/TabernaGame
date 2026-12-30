class_name BuildMode
extends PanelContainer
## Reformar el local entre jornadas: mover y girar muebles, comprar mesas y zonas, y mejorar puestos.

signal finished
## Se ha gastado dinero.
signal bought

## Margen de los carteles de precio con los marcadores de arriba y la barra de abajo.
const TAG_MARGIN := Vector2(20, 110)
const BAR_HEIGHT := 246.0
## Metros de alto que se ven al elegir una zona: la parcela entera.
const AREA_VIEW := 24.0
const ICON_TURN := preload("res://ui/icons/turn.svg")
const ICON_DONE := preload("res://ui/icons/done.svg")
const ICON_BACK := preload("res://ui/icons/back.svg")
const ICON_UPGRADE := preload("res://ui/icons/upgrade.svg")
const ICON_EXPAND := preload("res://ui/icons/expand.svg")

var _skin: GameSkin
var _world: WorldView
var _state: GameState
var _selected: PlacedItem
## True mientras se elige qué zona comprar. Solo entonces hay carteles, para no tapar los muebles.
var _expanding := false
var _expand_button: Button
## Zona elegida para comprar, o "".
var _area := ""
## Zona -> su cartel con el precio.
var _tags: Dictionary[String, Button] = {}
## Mueble en venta -> su botón.
var _shop_buttons: Dictionary[String, Button] = {}
## La vista de antes de reformar.
var _old_view := Vector3.ZERO
var _moving := false
## De dónde se ha cogido el mueble, para que no salte al centro del dedo.
var _grab := Vector2.ZERO
## Dónde estaba, por si no cabe en el sitio nuevo.
var _old_position := Vector2.ZERO

@onready var _label: Label = %BuildLabel
@onready var _turn_button: Button = %TurnButton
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
	_select(_world.pick_item(at))


func start_drag(at: Vector2) -> void:
	var item: PlacedItem = null if _expanding else _world.pick_item(at)
	if item == null:
		return
	_select(item)
	if _state.building.is_fixed(item):
		return
	_moving = true
	_old_position = item.position
	_grab = item.position - _world.ground_at(at)


func drag(from: Vector2, to: Vector2) -> void:
	if not _moving:
		_world.drag(from, to)
		return
	_selected.position = (_world.ground_at(to) + _grab).snapped(Vector2.ONE * Building.SNAP)
	_world.update_item(_selected)
	_world.highlight(_state.building.blocks(_selected), _state.building.fits(_selected))


func end_drag() -> void:
	if not _moving:
		return
	_moving = false
	var problem := _problem()
	if not problem.is_empty():
		_selected.position = _old_position
	_refresh(problem)


func _turn() -> void:
	if _selected == null:
		return
	_selected.turn = (_selected.turn + 1) % 4
	var problem := _problem()
	if not problem.is_empty():
		_selected.turn = (_selected.turn + 3) % 4
	_refresh(problem)


## El texto de lo que impide dejarlo así, o vacío si está bien.
func _problem() -> String:
	if not _state.building.fits(_selected):
		return _skin.text("build_no_room")
	if not _state.building.leaves_queue_free(_selected):
		return _skin.text("build_queue")
	return "" if _state.building.is_usable() else _skin.text("build_blocked")


func _select(item: PlacedItem) -> void:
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
	_buy_button.visible = can_buy
	_turn_button.visible = _selected != null and not _state.building.is_fixed(_selected)
	var text := _skin.text("build_info", {"decoration": roundi(_state.building.decoration() * 100.0)})
	if not _area.is_empty():
		_world.highlight([_state.building.area_rect(_area).grow(-0.4)] as Array[Rect2])
		text = _skin.text("build_area")
	elif _selected != null:
		_world.update_item(_selected)
		# Lo fijo está encima del mostrador: en el suelo no se vería la marca.
		var height := WorldView.TABLE_HEIGHT + 0.05 if _state.building.is_fixed(_selected) else 0.08
		_world.highlight(_state.building.blocks(_selected), true, height)
		text = _skin.name_of(_selected.kind)
		if _is_upgrade():
			text = _skin.text("build_level", {"name": text, "level": _selected.level})
	else:
		_world.highlight([])
		if _expanding:
			text = _skin.text("build_choose_area")
	_label.text = text if problem.is_empty() else problem
	for kind in _shop_buttons:
		_shop_buttons[kind].disabled = _state.money < float(_state.rules.kind(kind)["cost"])
	_expand_button.disabled = _state.building.available_areas().is_empty()
	if can_buy:
		_refresh_price()


## True si lo elegido es un puesto: se puede mejorar.
func _is_upgrade() -> bool:
	return _selected != null and not _state.building.levels(_selected).is_empty()


## El botón de comprar la zona elegida o mejorar el puesto elegido.
func _refresh_price() -> void:
	var cost: float = _state.building.upgrade_cost(_selected) if _is_upgrade() else _state.building.area(_area)["cost"]
	_buy_button.icon = ICON_UPGRADE if _is_upgrade() else ICON_EXPAND
	_buy_button.disabled = _state.money < cost
	_buy_button.text = _skin.text("build_max") if cost == INF else _price(cost)


func _buy() -> void:
	if _is_upgrade():
		_state.buy_upgrade(_selected)
		_refresh("")
	elif _state.buy_area(_area):
		_world.rebuild()
		_stop_expanding()
	bought.emit()


## Lo comprado aparece cerca de donde se mira y queda elegido, para moverlo.
func _buy_item(kind: String) -> void:
	var item := _state.buy_item(kind, _world.looking_at())
	if item == null:
		_refresh(_skin.text("build_full"))
		return
	_world.add_item(item)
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
		tag.text = _price(_state.building.area(id)["cost"])
		tag.add_theme_font_size_override("font_size", 30)
		tag.theme_type_variation = "SmallButton"
		tag.pressed.connect(_select_area.bind(id))
		_tag_root.add_child(tag)
		_tags[id] = tag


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
