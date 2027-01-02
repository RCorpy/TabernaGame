class_name BoardPanel
extends VBoxContainer
## El tablón de anuncios, entre jornadas: unas tablas viejas con papeles clavados. Cada papel lleva a una cosa.

signal hire_chosen(candidate: Employee)
signal build_chosen
signal page_chosen
signal publicity_chosen
signal team_chosen
signal request_chosen
signal open_chosen
signal settings_chosen
signal pantry_chosen
signal move_chosen

const PAPER := Vector2(300, 224)
## Los de abajo, cuando son cuatro.
const NARROW_PAPER := Vector2(268, 224)
const RESUME := Vector2(156, 214)
const PHOTO := Vector2(110, 110)
const SMALL_PHOTO := Vector2(76, 96)
## Lo que ocupan juntas las cosas de la despensa.
const SUPPLIES_WIDTH := 208.0
## Los empleados que salen en una fila, y las cosas de la despensa.
const TEAM_ROW := 6
const SUPPLIES_ROW := 4
const NAIL := 8.0
const PLANKS := 6
const BATTEN := 34.0
const APPEAR_TIME := 0.18
## Lo que se deja libre a los lados del nombre de un encargo.
const TITLE_GAP := 34.0
const SMALLEST := 14

## El papel de Reformas.
var build_paper: Control

var _skin: GameSkin
var _state: GameState
var _photos: Photos
var _fame: FameSign

@onready var _surface: Panel = %BoardSurface
@onready var _open_button: Button = %BoardOpen
@onready var _settings_button: Button = %BoardSettings


func setup(skin: GameSkin, state: GameState, photos: Photos) -> void:
	_skin = skin
	_state = state
	_photos = photos
	_surface.add_theme_stylebox_override("panel", PlanksBox.new(skin.color("board"), PLANKS, BATTEN))
	_open_button.icon = photos.thing(skin.sign_model())
	_fame = FameSign.new(skin, state)
	_settings_button.add_sibling(_fame)
	_fame.get_parent().move_child(_fame, 0)
	_settings_button.pressed.connect(func() -> void: settings_chosen.emit())
	_open_button.pressed.connect(func() -> void: open_chosen.emit())


func open() -> void:
	_open_button.text = _skin.text("start")
	_settings_button.text = _skin.text("settings")
	for paper in _surface.get_children():
		_surface.remove_child(paper)
		paper.queue_free()
	if _state.max_employees() > 0:
		_add_resumes()
	_add_renovations()
	if not _state.last_day.is_empty():
		_add_day_page()
	if _state.can_move:
		_add_move()
	if not _state.offer.is_empty():
		_add_request()
	if _state.has_unlocked("publicity"):
		_add_publicity()
	if _state.active_pantry() != null:
		_add_pantry()
	if _state.max_employees() > 0 or not _state.employees.is_empty():
		_add_team()
	_fame.open()
	show()
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, APPEAR_TIME)


## Los que se ofrecen hoy, cada uno en su hoja.
func _add_resumes() -> void:
	var count := _state.candidates.size()
	for i in count:
		var from_center := i - (count - 1) / 2.0
		var lines := _add_paper(Vector2(0.19 + from_center * 0.105, 0.26 + absf(from_center) * 0.02), RESUME, from_center * 5.0, hire_chosen.emit.bind(_state.candidates[i]))
		GameTheme.make_title(_add_label(lines, _skin.text("resume"), 20))
		lines.add_child(Photos.frame(_photos.person(_state.candidates[i]), PHOTO))
		_add_label(lines, _skin.worker_name(_state.candidates[i].variant), 24)


## La carta que ofrece mudarse. Los otros dos papeles se aprietan para hacerle sitio.
func _add_move() -> void:
	var lines := _add_paper(Vector2(0.435, 0.26), RESUME, -3.0, move_chosen.emit)
	GameTheme.make_title(_add_label(lines, _skin.text("move_title"), 24))
	lines.add_child(Photos.frame(_photos.thing("move"), PHOTO))


func _add_renovations() -> void:
	var lines := _add_paper(Vector2(0.628 if _state.can_move else 0.53, 0.27), NARROW_PAPER if _state.can_move else PAPER, 1.5, build_chosen.emit)
	build_paper = lines.get_parent()
	GameTheme.make_title(_add_label(lines, _skin.text("build"), 32))
	var photos := _add_line(lines)
	var things := _state.rules.for_sale().filter(func(f: Dictionary) -> bool: return _state.level_of(f["id"]) <= _state.level)
	for item: Dictionary in things.slice(0, 3):
		photos.add_child(Photos.frame(_photos.model(item["id"]), SMALL_PHOTO))


func _add_day_page() -> void:
	var data := _state.last_day
	var lines := _add_paper(Vector2(0.868 if _state.can_move else 0.83, 0.26), NARROW_PAPER if _state.can_move else PAPER, -2.0, page_chosen.emit)
	GameTheme.make_title(_add_label(lines, _skin.text("summary_title", {"day": roundi(data["day"])}), 30))
	_add_label(lines, "%s: %d" % [_skin.text("day_earned"), roundi(data["earned"])], 24)
	_add_label(lines, "%s: %s" % [_skin.text("day_grade"), _skin.text("percent", {"value": roundi(data["grade"] * 100.0)})], 24)


func _add_request() -> void:
	var goods := GameRules.goods_of(_state.offered_request())
	var lines := _add_low_paper(0, 0.19, -2.5, request_chosen.emit)
	_fit(GameTheme.make_title(_add_label(lines, _skin.name_of(_state.offer), 25)), (PAPER if _state.active_pantry() == null else NARROW_PAPER).x - TITLE_GAP)
	var line := _add_line(lines)
	if goods.size() == 1:
		line.add_child(Photos.frame(_photos.thing(goods.keys()[0]), PHOTO))
		_add_label(line, "× %d" % goods.values()[0], 40)
	else:
		line.add_child(Photos.frame(_photos.thing("final"), PHOTO))
	if _state.is_accepted:
		_add_label(lines, _skin.text("request_taken"), 20)


func _add_publicity() -> void:
	var lines := _add_low_paper(2, 0.53, -1.5, publicity_chosen.emit)
	GameTheme.make_title(_add_label(lines, _skin.text("publicity"), 32))
	lines.add_child(Photos.frame(_photos.crier(), PHOTO))
	if _state.publicity > 0.0:
		_add_label(lines, _skin.text("publicity_done"), 20)


func _add_team() -> void:
	var lines := _add_low_paper(3, 0.83, 2.0, team_chosen.emit)
	GameTheme.make_title(_add_label(lines, _skin.text("staff"), 32))
	# Los que no caben en una fila van en otra.
	var count := _state.employees.size()
	var rows := ceili(count / float(TEAM_ROW))
	var in_row := ceili(count / float(maxi(rows, 1)))
	for row in rows:
		var photos := _add_line(lines, PHOTO.y / rows)
		for employee: Employee in _state.employees.slice(row * in_row, (row + 1) * in_row):
			photos.add_child(Photos.frame(_photos.person(employee), Vector2(minf(PHOTO.x, 230.0 / in_row), PHOTO.y / rows)))
	_add_label(lines, _skin.text("staff_count", {"count": _state.employees.size(), "max": _state.max_employees()}), 24)


## Lo que queda de cada cosa. En rojo lo que se ha acabado.
func _add_pantry() -> void:
	var lines := _add_low_paper(1, 0.0, 1.5, pantry_chosen.emit)
	GameTheme.make_title(_add_label(lines, _skin.text("pantry"), 32))
	var supplies := _state.used_supplies()
	var is_long := supplies.size() > SUPPLIES_ROW
	var in_row := ceili(supplies.size() / 2.0) if is_long else maxi(supplies.size(), 1)
	var side := 40.0 if is_long else minf(66.0, SUPPLIES_WIDTH / in_row)
	var line: HBoxContainer
	for i in supplies.size():
		var data := supplies[i]
		if i % in_row == 0:
			line = _add_line(lines, 0.0 if is_long else PHOTO.y)
			line.add_theme_constant_override("separation", 10)
		# En dos filas, el número va al lado para que quepan.
		var column: BoxContainer = HBoxContainer.new() if is_long else VBoxContainer.new()
		column.alignment = BoxContainer.ALIGNMENT_CENTER
		column.mouse_filter = Control.MOUSE_FILTER_IGNORE
		line.add_child(column)
		column.add_child(Photos.frame(_photos.thing(data["id"]), Vector2(side, 56 if is_long else 66)))
		var units := _state.pantry.units[data["id"]]
		var label := _add_label(column, str(units), 30)
		if units == 0:
			label.add_theme_color_override("font_color", _skin.color("danger").darkened(0.2))


## Un papel de la fila de abajo: en su sitio de siempre o, si hay despensa, en uno de cuatro huecos.
func _add_low_paper(place: int, x: float, angle: float, chosen: Callable) -> VBoxContainer:
	if _state.active_pantry() == null:
		return _add_paper(Vector2(x, 0.745), PAPER, angle, chosen)
	return _add_paper(Vector2(0.142 + place * 0.239, 0.745), NARROW_PAPER, angle, chosen)


## Un papel clavado, que se toca entero. at va de 0 a 1 en el tablón. Devuelve dónde poner lo que lleva.
func _add_paper(at: Vector2, paper_size: Vector2, angle: float, chosen: Callable) -> VBoxContainer:
	var paper := Button.new()
	for state in GameTheme.STATES:
		var dark := 0.12 if state == "pressed" else 0.0
		paper.add_theme_stylebox_override(state, GameTheme.paper_box(_skin, 14, _surface.get_child_count(), dark))
	paper.set_meta(GameAudio.SOUND, "paper")
	paper.theme = GameTheme.paper(_skin)
	paper.size = paper_size
	paper.pivot_offset = paper_size / 2.0
	paper.position = _surface.custom_minimum_size * at - paper_size / 2.0
	paper.rotation_degrees = angle
	paper.pressed.connect(chosen)
	_surface.add_child(paper)
	var lines := VBoxContainer.new()
	lines.alignment = BoxContainer.ALIGNMENT_CENTER
	lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	paper.add_child(lines)
	lines.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 10)
	var pin := Control.new()
	pin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pin.position = Vector2(paper_size.x / 2.0, NAIL)
	pin.draw.connect(func() -> void: PlanksBox.nail(pin.get_canvas_item(), Vector2.ZERO, NAIL))
	paper.add_child(pin)
	return lines


func _add_line(parent: Control, height := PHOTO.y) -> HBoxContainer:
	var line := HBoxContainer.new()
	line.alignment = BoxContainer.ALIGNMENT_CENTER
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.custom_minimum_size.y = height
	parent.add_child(line)
	return line


## Encoge la letra hasta que quepa en ese ancho.
func _fit(label: Label, width: float) -> void:
	var font_size := label.get_theme_font_size("font_size")
	while font_size > SMALLEST and label.get_minimum_size().x > width:
		font_size -= 1
		label.add_theme_font_size_override("font_size", font_size)


func _add_label(parent: Control, text: String, font_size: int) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	parent.add_child(label)
	return label
