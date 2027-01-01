class_name BuildMode
extends PanelContainer
## Reformar el local entre jornadas: mover, girar y vender muebles, comprar mesas y zonas, y mejorar puestos.

signal finished
## Se ha gastado dinero.
signal bought

## Las secciones, en orden. Cada una tiene su nombre en la skin: "section_<id>".
const STATIONS := "stations"
const FURNITURE := "furniture"
const LAND := "land"
const UPGRADES := "upgrades"
## Margen de los carteles de precio con los marcadores de arriba y la barra de abajo.
const TAG_MARGIN := Vector2(20, 20)
const BAR_HEIGHT := 246.0
## Metros de alto que se ven al elegir una zona: la parcela entera.
## Ancho de la foto en el cartel de una zona que trae algo.
const TAG_PHOTO := 72
const SECTION_WIDTH := 200.0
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
## La sección abierta, o "" si se está eligiendo.
var _section := ""
var _section_buttons: Dictionary[String, Button] = {}
## Zona elegida para comprar, o "".
var _area := ""
## Zona -> su cartel con el precio.
var _tags: Dictionary[String, Button] = {}
## Zona -> la foto de lo que trae puesto.
var _area_photos: Dictionary[String, Texture2D] = {}
## Mueble en venta -> su botón.
var _shop_buttons: Dictionary[String, Button] = {}
## Las habitaciones que traen un puesto: también se venden con los puestos.
var _room_buttons: Dictionary[String, Button] = {}
## Los puestos que se pueden mejorar: sus botones y sus fotos.
var _upgrade_buttons: Array[Button] = []
var _photos: Dictionary[String, Thumbnail] = {}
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
	_done_button.pressed.connect(go_back)
	_buy_button.pressed.connect(_buy)
	_make_shop()


func open() -> void:
	_expanding = false
	_section = ""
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
	_show_place(not _state.building.fits(_selected) or not _state.building.leaves_queue_free(_selected) or not _state.building.leaves_seats_free(_selected))


func end_drag() -> void:
	if not _moving:
		return
	_moving = false
	GameAudio.play("place")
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
	if not _state.building.leaves_seats_free(_selected):
		return _skin.text("build_seats")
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


func _open_section(id: String) -> void:
	_section = id
	_shop.scroll_horizontal = 0
	if id == LAND:
		_start_expanding()
	else:
		_select(null)


## Sin nada elegido se ven las secciones, o lo que hay en la que esté abierta. Con algo elegido, lo que se puede hacer con ello.
func _refresh(problem: String) -> void:
	var can_buy := _is_upgrade() or not _area.is_empty()
	_shop.visible = _selected == null and not _expanding and _area.is_empty()
	_done_button.icon = ICON_DONE if _section.is_empty() or _selected != null else ICON_BACK
	_done_button.disabled = _is_bad
	_buy_button.visible = can_buy
	_turn_button.visible = _selected != null and not _state.building.is_fixed(_selected)
	_refresh_sell()
	var text := _skin.text("build_info" if _section.is_empty() else "build_" + _section, {
		"decoration": roundi(_state.building.decoration(_state.level) * 100.0), "seats": _state.building.seat_count(), "level": _state.level,
		"quality": _qualities(),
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
			var quality := _state.building.quality(_selected, _state.level)
			var product := _state.rules.product_of(_selected.kind)
			text = _skin.text("build_level", {"name": text, "level": _selected.level, "servings": int(data.get("servings", 0)),
				"quality": roundi(quality * 100.0), "price": roundi(Opinion.price(_state.rules, _state.building.base_price(product["id"]), quality))})
		elif _state.rules.kind(_selected.kind).has("improves"):
			text = _improver_text()
	else:
		_world.highlight([])
	_label.text = text if problem.is_empty() else problem
	_refresh_shop()
	if can_buy:
		_refresh_price()


## Enseña las secciones o lo que hay en la abierta. Una sección sin nada que ofrecer sale apagada.
func _refresh_shop() -> void:
	_make_upgrades()
	var is_full := {STATIONS: false, FURNITURE: false, LAND: not _state.building.available_areas().is_empty(), UPGRADES: not _upgrade_buttons.is_empty()}
	for kind in _shop_buttons:
		var button := _shop_buttons[kind]
		var section := _section_of(kind)
		# Lo de un local que aún no se tiene no se enseña.
		var can_have := _state.building.can_have_more(kind) and _state.rules.site_index(_state.level_of(kind)) <= _state.rules.site_index(_state.level)
		is_full[section] = is_full[section] or can_have
		button.visible = _section == section and can_have
		var cost := float(_state.rules.kind(kind)["cost"])
		button.disabled = not _state.is_for_sale(kind) or _state.money < cost
		button.text = _price(cost) if _state.is_for_sale(kind) else _skin.text("build_needs_level", {"level": _state.level_of(kind)})
	for id in _room_buttons:
		var is_available := _state.building.available_areas().has(id)
		is_full[STATIONS] = is_full[STATIONS] or is_available
		_room_buttons[id].visible = _section == STATIONS and is_available
		_room_buttons[id].disabled = not _state.is_unlocked(id) or _state.money < _state.building.area_cost(id)
		_room_buttons[id].text = _area_price(id)
	for id in _section_buttons:
		_section_buttons[id].text = _skin.text("section_" + id)
		_section_buttons[id].visible = _section.is_empty()
		_section_buttons[id].disabled = not is_full[id]


## Lo que va en la zona de empleados se vende con los puestos. Lo demás, con las mesas.
func _section_of(kind: String) -> String:
	return STATIONS if _state.rules.kind(kind).get("staff", false) else FURNITURE


## Lo que suben los adornos la calidad de cada trabajo que ya se puede hacer.
func _qualities() -> String:
	var parts: PackedStringArray = []
	for job in _state.rules.jobs:
		var id: String = job["id"]
		if not _state.rules.products_of(id).is_empty() and _state.building.can_do(id):
			parts.append(_skin.text("build_quality", {"job": _skin.name_of(id), "amount": roundi(_state.building.improvement(id, _state.level) * 100.0)}))
	return " · ".join(parts)


func _improver_text() -> String:
	var job: String = _state.rules.kind(_selected.kind)["improves"]
	return _skin.text("build_improves", {"name": _skin.name_of(_selected.kind), "job": _skin.name_of(job), "most": roundi(_state.rules.improvement * 100.0),
		"amount": roundi(_state.building.improvement(job, _state.level) * 100.0)})


## Una zona vacía, o una habitación con su puesto y lo que se podrá servir.
func _area_text() -> String:
	var items: Array = _state.building.area(_area).get("items", [])
	if _state.building.area(_area).has("part_of"):
		var room := 0
		for item: Dictionary in items:
			room += int(_state.rules.kind(item["kind"]).get("storage", 0))
		return _skin.text("build_bigger") if room == 0 else _skin.text("build_storage", {"count": room})
	if items.is_empty():
		return _skin.text("build_area")
	var kind: String = items[0]["kind"]
	var product := _skin.name_of(_state.rules.product_of(kind)["id"])
	return _skin.text("build_room", {"name": _skin.name_of(kind), "product": product})


## True si lo elegido es un puesto: se puede mejorar.
func _is_upgrade() -> bool:
	return _selected != null and not _state.building.levels(_selected).is_empty()


## El botón de comprar la zona elegida o mejorar el puesto elegido.
func _refresh_price() -> void:
	if not _is_upgrade():
		_buy_button.icon = ICON_EXPAND
		_buy_button.disabled = not _state.is_unlocked(_area) or _state.money < _state.building.area_cost(_area)
		_buy_button.text = _area_price(_area)
		return
	var cost := _state.building.upgrade_cost(_selected)
	_buy_button.icon = ICON_UPGRADE
	_buy_button.disabled = _is_bad or _state.money < cost
	_buy_button.text = _skin.text("build_max") if cost == INF else _price(cost)


func _refresh_sell() -> void:
	_sell_button.visible = _selected != null and _state.building.can_sell(_selected, _selected == _new_item)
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
		var id := _area
		_world.rebuild()
		# Al terminar, a la vista cabe también lo nuevo. Ahora se mira lo que se acaba de comprar.
		_old_view = Vector3(_world.room_center().x, _world.room_center().y, _old_view.z)
		if _expanding:
			_stop_expanding()
		else:
			_select(null)
		_look_at_area(id)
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
	if _section_of(kind) == STATIONS:
		_show_station(item)
	else:
		_select(item)
	bought.emit()


## Cada cosa en venta: su foto y su precio.
func _make_shop() -> void:
	_make_sections()
	for data: Dictionary in _state.building.site["areas"]:
		for item: Dictionary in data.get("items", []):
			_area_photos[data["id"]] = _photo(item["kind"])
			if _state.rules.is_station(item["kind"]):
				var room := _shop_button(_photo(item["kind"]), "")
				room.pressed.connect(_show_room.bind(data["id"]))
				_room_buttons[data["id"]] = room
	for data in _state.rules.for_sale():
		var kind: String = data["id"]
		var button := _shop_button(_photo(kind), _price(data["cost"]))
		button.pressed.connect(_buy_item.bind(kind))
		_shop_buttons[kind] = button


## Lleva la cámara a una habitación en venta, para ver dónde irá antes de pagarla.
func _show_room(id: String) -> void:
	_look_at_area(id)
	_select_area(id)


func _look_at_area(id: String) -> void:
	_world.look_at_ground(_state.building.area_rect(id).get_center())
	_world.drag(Vector2(0, BAR_HEIGHT / 2.0), Vector2.ZERO)


## Un botón por sección, con la foto de lo primero que hay en ella.
func _make_sections() -> void:
	var station := ""
	var piece := ""
	for data in _state.rules.for_sale():
		if _state.rules.is_station(data["id"]):
			station = data["id"] if station.is_empty() else station
		else:
			piece = data["id"] if piece.is_empty() else piece
	var pictures := {STATIONS: _photo(station), FURNITURE: _photo(piece), LAND: ICON_EXPAND, UPGRADES: _photo(_state.rules.stations[0]["id"])}
	for id: String in pictures:
		var button := _shop_button(pictures[id], _skin.text("section_" + id))
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.custom_minimum_size.x = SECTION_WIDTH
		button.pressed.connect(_open_section.bind(id))
		_section_buttons[id] = button
	for state: String in ["normal", "hover", "pressed", "focus"]:
		_section_buttons[LAND].add_theme_color_override("icon_%s_color" % state, _skin.color("background"))
	_add_arrow(_section_buttons[UPGRADES])


## La foto de algo que se coloca. Se hace una sola vez.
func _photo(kind: String) -> Texture2D:
	if not _photos.has(kind):
		_photos[kind] = Thumbnail.new(ModelBuilder.build_item(_skin, _state.rules.kind(kind)))
		add_child(_photos[kind])
	return _photos[kind].image()


func _add_arrow(button: Button) -> void:
	var arrow := Photos.frame(ICON_UPGRADE, Vector2(40, 40))
	arrow.modulate = _skin.color("accent").darkened(0.25)
	button.add_child(arrow)


## Las mejoras de los puestos, con una flecha.
func _make_upgrades() -> void:
	for button in _upgrade_buttons:
		button.queue_free()
	_upgrade_buttons.clear()
	for item in _state.building.items:
		var cost := _state.building.upgrade_cost(item)
		if cost == INF:
			continue
		var button := _shop_button(_photo(item.kind), _price(cost))
		button.visible = _section == UPGRADES
		button.pressed.connect(_show_station.bind(item))
		_add_arrow(button)
		_upgrade_buttons.append(button)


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
	var center := _world.plot_center()
	_world.set_view(Vector3(center.x, center.y, _world.farthest()))
	_world.drag(Vector2(0, BAR_HEIGHT / 2.0), Vector2.ZERO)
	_make_tags()
	_select(null)


func _stop_expanding() -> void:
	_expanding = false
	_section = ""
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
			tag.icon = _area_photos[id]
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
	return _price(_state.building.area_cost(id))


func _price(amount: float) -> String:
	return _skin.text("price", {"amount": roundi(amount)})


func _clear_tags() -> void:
	for tag: Button in _tags.values():
		tag.queue_free()
	_tags.clear()


## De lo elegido a su sección, de la sección a la lista y de ahí, fuera.
func go_back() -> void:
	if _expanding:
		_stop_expanding()
	elif _selected != null or not _area.is_empty():
		_select(null)
	elif not _section.is_empty():
		_open_section("")
	else:
		_finish()


func _finish() -> void:
	end_drag()
	_select(null)
	_world.set_view(_old_view)
	hide()
	finished.emit()
