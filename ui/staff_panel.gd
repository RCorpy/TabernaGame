class_name StaffPanel
extends PanelContainer
## Los empleados, entre jornadas. Dos papeles del tablón: el currículum de alguien que se ofrece,
## para contratarlo, y los que ya están, uno por fila, para repartir trabajos, mejorar y despedir.
## El trabajo de cada uno dura toda la jornada: aquí es donde se elige.

signal finished
## Ha cambiado algo que hay que guardar.
signal changed
## Ha tocado su propia foto: quiere cambiar de color.
signal color_wanted

const RESUME_WIDTH := 380.0
const PHOTO := 92.0
const JOB_SIDE := 56.0
## Con más empleados de los que caben, la lista se desliza.
const LIST_HEIGHT := 450.0
## Anchos de una fila: el nombre y lo que hay a la derecha de cada número.
const NAME_WIDTH := 110.0
const TRAIN_WIDTH := 118.0
const NUMBER_WIDTH := 34.0
const GAP := 6
## Lo que ocupa una habilidad: el dibujo, el número y lo de su derecha.
const COLUMN_WIDTH := JOB_SIDE + NUMBER_WIDTH + TRAIN_WIDTH + GAP * 2
const DISMISS_SIDE := 52.0
const COLUMN_GAP := 14
## En el currículum no se tocan: pueden ser más pequeños.
const RESUME_SIDE := 42.0
const ICON_UPGRADE := preload("res://ui/icons/upgrade.svg")
const ICON_SPEED := preload("res://ui/icons/speed.svg")
const ICON_HIRE := preload("res://ui/icons/hire.svg")
const ICON_BRUSH := preload("res://ui/icons/brush.svg")
## El pincel, en la esquina de la foto.
const BRUSH_SIDE := 26.0
const ICON_DISMISS := preload("res://ui/icons/dismiss.svg")

var _skin: GameSkin
var _state: GameState
var _photos: Photos
## De quién se mira el currículum, o null si se ven los que ya están.
var _candidate: Employee
## A quién se despide si se vuelve a tocar su botón.
var _dismissing: Employee

@onready var _title: Label = %StaffTitle
@onready var _scroll: ScrollContainer = %StaffScroll
@onready var _cards: VBoxContainer = %StaffCards
@onready var _info: Label = %StaffInfo
@onready var _done_button: Button = %StaffDone


func setup(skin: GameSkin, state: GameState, photos: Photos) -> void:
	_skin = skin
	GameTheme.make_title(_title)
	_state = state
	_photos = photos
	_done_button.pressed.connect(func() -> void:
		hide()
		finished.emit())


## Sin candidato, enseña los que ya están.
func open(candidate: Employee = null) -> void:
	_candidate = candidate
	_dismissing = null
	_refresh()
	_scroll.scroll_vertical = 0
	show()


func _refresh() -> void:
	for card in _cards.get_children():
		_cards.remove_child(card)
		card.queue_free()
	if _candidate != null:
		_add_card(_candidate)
	else:
		_add_titles()
		_add_row(_state.manager)
		for employee in _state.employees:
			_add_row(employee)
	_fit_list()
	var is_full := _state.employees.size() >= _state.max_employees()
	_title.text = _skin.text("resume") if _candidate != null else _skin.text("staff_title", {
		"count": _state.employees.size(), "max": _state.max_employees(), "gold": roundi(_state.money),
	})
	if _candidate != null:
		_info.text = _skin.text("staff_full" if is_full else "staff_candidates")
	else:
		_info.text = _skin.text("staff_empty" if _state.employees.is_empty() else "staff_info")
		var uncovered := _state.uncovered_jobs()
		if not uncovered.is_empty():
			_info.text = _skin.text("staff_uncovered", {"jobs": ", ".join(uncovered.map(_skin.name_of))})


## Ojo: los botones de la lista avisan con CONNECT_DEFERRED. Si la rehicieran en el mismo toque, no se enteraría de que se ha
## levantado el dedo y se quedaría deslizando.
## La lista ocupa lo suyo, hasta donde cabe. Los botones dejan pasar el dedo que la desliza.
func _fit_list() -> void:
	for button: Button in _cards.find_children("*", "Button", true, false):
		if button.mouse_filter == Control.MOUSE_FILTER_STOP:
			button.mouse_filter = Control.MOUSE_FILTER_PASS
	var needed := _cards.get_combined_minimum_size().y
	_scroll.custom_minimum_size.y = needed if _candidate != null else minf(needed, LIST_HEIGHT)


## El currículum de quien se ofrece.
func _add_card(employee: Employee) -> void:
	var card := VBoxContainer.new()
	card.custom_minimum_size.x = RESUME_WIDTH
	card.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	card.add_theme_constant_override("separation", 8)
	_cards.add_child(card)
	card.add_child(Photos.frame(_photos.person(employee), Vector2(0, PHOTO)))
	_add_label(card, _skin.worker_name(employee.variant), 28)
	for id in _skills():
		_add_skill(card, employee, id)
	_add_label(card, _skin.text("staff_wage", {"amount": roundi(_state.wage(employee))}), 22)
	_add_hire_button(card, employee)


## Los trabajos y la velocidad, en el orden en que se ven.
func _skills() -> Array[String]:
	var result: Array[String] = []
	for data in _state.rules.jobs:
		result.append(data["id"])
	result.append(Employee.SPEED)
	return result


## El nombre de cada trabajo, encima de su columna.
func _add_titles() -> void:
	var row := _add_line(_cards, COLUMN_GAP)
	_add_space(row, JOB_SIDE + COLUMN_GAP + NAME_WIDTH)
	for data in _state.rules.jobs:
		var title := _add_label(row, _skin.name_of(data["id"]), 20)
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		title.custom_minimum_size.x = COLUMN_WIDTH


## Un empleado: quién es, lo que cobra, sus habilidades y el botón de despedirlo.
## El jugador va el primero: ni cobra, ni limpia, ni se le despide.
func _add_row(employee: Employee) -> void:
	var row := _add_line(_cards, COLUMN_GAP)
	var is_manager := employee == _state.manager
	if is_manager:
		_add_own_photo(row)
	else:
		row.add_child(Photos.frame(_photos.person(employee), Vector2(JOB_SIDE, JOB_SIDE)))
	var who := VBoxContainer.new()
	who.custom_minimum_size.x = NAME_WIDTH
	who.alignment = BoxContainer.ALIGNMENT_CENTER
	who.add_theme_constant_override("separation", -4)
	row.add_child(who)
	_add_label(who, _skin.text("staff_manager") if is_manager else _skin.worker_name(employee.variant), 24).horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	if not is_manager:
		_add_label(who, _skin.text("staff_wage", {"amount": roundi(_state.wage(employee))}), 18).horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	for id in _skills():
		if employee.skills.has(id):
			_add_skill(row, employee, id)
		else:
			_add_space(row, COLUMN_WIDTH)
	if is_manager:
		_add_space(row, DISMISS_SIDE)
	else:
		_add_dismiss_button(row, employee)


## La foto del jugador. Si la skin trae colores para él, es un botón, y el pincel lo dice.
func _add_own_photo(row: Control) -> void:
	var photo := _photos.character(_skin.player_file(_state.building.site_number()), _skin.player_color(_state.manager_color))
	if _skin.player_colors().size() < 2:
		row.add_child(Photos.frame(photo, Vector2(JOB_SIDE, JOB_SIDE)))
		return
	var button := JobButton.new(photo, false, JOB_SIDE)
	button.pressed.connect(color_wanted.emit, CONNECT_DEFERRED)
	row.add_child(button)
	var brush := Photos.frame(ICON_BRUSH, Vector2(BRUSH_SIDE, BRUSH_SIDE))
	brush.modulate = _skin.color("board").darkened(0.5)
	brush.position = Vector2.ONE * (JOB_SIDE - BRUSH_SIDE)
	button.add_child(brush)


## El jugador ha elegido color.
func set_color(id: String) -> void:
	_state.manager_color = id
	_after_change()


## Una habilidad: el trabajo, lo bien que se le da y, si está contratado, su experiencia o el botón de mejorar.
func _add_skill(card: Control, employee: Employee, job: String) -> void:
	var line := _add_line(card, 10 if _candidate != null else GAP)
	var side := JOB_SIDE if _candidate == null else RESUME_SIDE
	var button: JobButton = null
	if job == Employee.SPEED or employee == _state.manager:
		# La velocidad no es un trabajo, y el jugador hace lo que quiera: se enseña, pero no se elige.
		var icon := Photos.frame(ICON_SPEED if job == Employee.SPEED else _photos.job(job), Vector2(side, side))
		if job == Employee.SPEED:
			icon.modulate = _skin.color("accent").darkened(0.25)
		line.add_child(icon)
	else:
		button = JobButton.new(_photos.job(job), _candidate == null and employee.job == job, side)
		line.add_child(button)
	var number := _add_label(line, str(employee.skills[job]), 30)
	number.custom_minimum_size.x = NUMBER_WIDTH
	if _candidate != null:
		if button != null:
			button.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_add_bar(line, employee.skills[job], int(_state.rules.staff["skill_max"]))
		return
	if button != null:
		button.disabled = not _state.building.can_do(job)
		button.pressed.connect(func() -> void:
			employee.cycle_job(job, _state.possible_jobs())
			_after_change(), CONNECT_DEFERRED)
		if employee.forbidden.has(job):
			button.forbid(_skin.color("danger"))
	if not _state.is_ready_to_train(employee, job):
		# Al máximo ya no hay nada que aprender: la barra se queda llena.
		var needed := _state.experience_needed(employee, job)
		var done: int = needed if employee.skills[job] >= int(_state.rules.staff["skill_max"]) else employee.experience.get(job, 0)
		_add_bar(line, done, needed).custom_minimum_size.x = TRAIN_WIDTH
		return
	var cost := _state.training_cost(employee, job)
	var train := _action_button(line, ICON_UPGRADE, cost, 26)
	train.custom_minimum_size.x = TRAIN_WIDTH
	train.pressed.connect(func() -> void:
		if _state.train(employee, job):
			_after_change(), CONNECT_DEFERRED)


func _add_hire_button(card: Control, employee: Employee) -> void:
	var button := _action_button(card, ICON_HIRE, _state.hire_cost(employee), 40)
	button.custom_minimum_size.y = 76
	button.disabled = button.disabled or _state.employees.size() >= _state.max_employees()
	button.pressed.connect(func() -> void:
		if _state.hire(employee):
			# De vuelta al tablón, donde ya sale entre los empleados.
			changed.emit()
			hide()
			finished.emit(), CONNECT_DEFERRED)


## Hay que tocarlo dos veces: a la primera se pone rojo.
func _add_dismiss_button(row: Control, employee: Employee) -> void:
	var button := Button.new()
	button.icon = ICON_DISMISS
	button.expand_icon = true
	button.custom_minimum_size = Vector2(DISMISS_SIDE, DISMISS_SIDE)
	button.theme_type_variation = "SmallButton"
	if employee == _dismissing:
		button.theme_type_variation = "DangerSmall"
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(button)
	button.pressed.connect(func() -> void:
		if employee != _dismissing:
			_dismissing = employee
			_refresh()
			return
		_dismissing = null
		_state.dismiss(employee)
		_after_change(), CONNECT_DEFERRED)


func _after_change() -> void:
	_dismissing = null
	_refresh()
	changed.emit()


func _action_button(parent: Control, picture: Texture2D, cost: float, picture_size: int) -> Button:
	var button := Button.new()
	button.icon = picture
	button.text = _skin.text("price", {"amount": roundi(cost)})
	button.disabled = _state.money < cost
	button.theme_type_variation = "SmallButton"
	button.add_theme_constant_override("icon_max_width", picture_size)
	button.add_theme_font_size_override("font_size", 26)
	parent.add_child(button)
	return button


func _add_bar(parent: Control, value: int, most: int) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.custom_minimum_size.y = 14
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar.show_percentage = false
	bar.max_value = most
	bar.value = value
	parent.add_child(bar)
	return bar


func _add_space(parent: Control, width: float) -> void:
	var space := Control.new()
	space.custom_minimum_size.x = width
	parent.add_child(space)


func _add_line(parent: Control, gap: int) -> HBoxContainer:
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", gap)
	parent.add_child(line)
	return line


func _add_label(parent: Control, text: String, font_size: int) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	parent.add_child(label)
	return label
