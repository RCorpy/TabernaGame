class_name BuildMode
extends PanelContainer
## Reformar el local entre jornadas: mover y girar muebles, comprar mesas y zonas, y mejorar puestos.

signal finished
## Se ha gastado dinero.
signal bought

## Lo que se puede comprar aquí, además de las zonas.
const ITEM_FOR_SALE := "furniture_1"
## Margen de los carteles de precio con los marcadores de arriba y la barra de abajo.
const TAG_MARGIN := Vector2(20, 110)
const BAR_HEIGHT := 180.0

var _skin: GameSkin
var _world: WorldView
var _state: GameState
var _selected: PlacedItem
## Zona elegida para comprar, o "".
var _area := ""
## Zona -> su cartel con el precio.
var _tags: Dictionary[String, Button] = {}
var _moving := false
## De dónde se ha cogido el mueble, para que no salte al centro del dedo.
var _grab := Vector2.ZERO
## Dónde estaba, por si no cabe en el sitio nuevo.
var _old_position := Vector2.ZERO

@onready var _label: Label = %BuildLabel
@onready var _turn_button: Button = %TurnButton
@onready var _done_button: Button = %DoneButton
@onready var _buy_button: Button = %BuyButton
@onready var _tag_root: Control = %Tags


func setup(skin: GameSkin, world: WorldView, state: GameState) -> void:
	_skin = skin
	_world = world
	_state = state
	_turn_button.text = skin.text("build_turn")
	_done_button.text = skin.text("build_done")
	_turn_button.pressed.connect(_turn)
	_done_button.pressed.connect(_finish)
	_buy_button.pressed.connect(_buy)


func open() -> void:
	_select(null)
	_make_tags()
	# Sube el local para que la barra no tape la entrada.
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
	_select(_world.pick_item(at))


func start_drag(at: Vector2) -> void:
	var item := _world.pick_item(at)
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


func _refresh(problem: String) -> void:
	_turn_button.visible = _area.is_empty()
	_turn_button.disabled = _selected == null or _state.building.is_fixed(_selected)
	var text := _skin.text("build_info")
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
	_label.text = text if problem.is_empty() else problem
	_refresh_price()


## True si lo elegido es un puesto: se ofrece mejorarlo en vez de comprar una mesa.
func _is_upgrade() -> bool:
	return _selected != null and not _state.building.levels(_selected).is_empty()


## El botón de comprar: la zona elegida, mejorar el puesto elegido o, si no, una mesa.
func _refresh_price() -> void:
	var cost := _cost()
	if cost == INF:
		_buy_button.disabled = true
		_buy_button.text = _skin.text("build_max")
		return
	var missing := cost - _state.money
	_buy_button.disabled = missing > 0.0
	if missing > 0.0:
		_buy_button.text = _skin.text("build_missing", {"money": _money(missing)})
	else:
		_buy_button.text = _skin.text("build_buy", {"money": _money(cost)})
	if _area.is_empty():
		var title := _skin.text("build_upgrade") if _is_upgrade() else _skin.name_of(ITEM_FOR_SALE)
		_buy_button.text = "%s\n%s" % [title, _buy_button.text]


func _cost() -> float:
	if _is_upgrade():
		return _state.building.upgrade_cost(_selected)
	var data := _state.rules.kind(ITEM_FOR_SALE) if _area.is_empty() else _state.building.area(_area)
	return data["cost"]


func _buy() -> void:
	if _is_upgrade():
		_state.buy_upgrade(_selected)
		_refresh("")
	elif _area.is_empty():
		var item := _state.buy_item(ITEM_FOR_SALE, _world.looking_at())
		if item == null:
			_refresh(_skin.text("build_full"))
			return
		_world.add_item(item)
		_select(item)
	elif _state.buy_area(_area):
		_world.rebuild()
		_make_tags()
		_select(null)
	bought.emit()


func _make_tags() -> void:
	for tag: Button in _tags.values():
		tag.queue_free()
	_tags.clear()
	for id in _state.building.available_areas():
		var tag := Button.new()
		tag.text = _skin.text("build_tag", {"amount": roundi(_state.building.area(id)["cost"])})
		tag.add_theme_font_size_override("font_size", 24)
		tag.theme_type_variation = "SmallButton"
		tag.pressed.connect(_select_area.bind(id))
		_tag_root.add_child(tag)
		_tags[id] = tag


func _money(amount: float) -> String:
	return _skin.text("money", {"amount": ceili(amount)})


func _finish() -> void:
	end_drag()
	_select(null)
	for tag: Button in _tags.values():
		tag.queue_free()
	_tags.clear()
	_world.drag(Vector2.ZERO, Vector2(0, BAR_HEIGHT / 2.0))
	hide()
	finished.emit()
