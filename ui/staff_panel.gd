class_name StaffPanel
extends PanelContainer
## Los empleados, entre jornadas. Dos papeles del tablón: el currículum de alguien que se ofrece,
## para contratarlo, y los que ya están, para repartir trabajos, mejorar y despedir.

signal finished
## Ha cambiado algo que hay que guardar.
signal changed

const CARD_WIDTH := 236.0
const RESUME_WIDTH := 380.0
const PHOTO := 92.0
const JOB_SIDE := 56.0
## En el currículum no se tocan: pueden ser más pequeños.
const RESUME_SIDE := 42.0
const ICON_UPGRADE := preload("res://ui/icons/upgrade.svg")
const ICON_SPEED := preload("res://ui/icons/speed.svg")
const ICON_HIRE := preload("res://ui/icons/hire.svg")
const ICON_DISMISS := preload("res://ui/icons/dismiss.svg")

var _skin: GameSkin
var _state: GameState
var _photos: Photos
## De quién se mira el currículum, o null si se ven los que ya están.
var _candidate: Employee
## A quién se despide si se vuelve a tocar su botón.
var _dismissing: Employee

@onready var _title: Label = %StaffTitle
@onready var _cards: HBoxContainer = %StaffCards
@onready var _info: Label = %StaffInfo
@onready var _done_button: Button = %StaffDone


func setup(skin: GameSkin, state: GameState, photos: Photos) -> void:
	_skin = skin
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
	show()


func _refresh() -> void:
	for card in _cards.get_children():
		_cards.remove_child(card)
		card.queue_free()
	var shown: Array[Employee] = _state.employees
	if _candidate != null:
		shown = [_candidate]
	for employee in shown:
		_add_card(employee)
	var is_full := _state.employees.size() >= _state.max_employees()
	_title.text = _skin.text("resume") if _candidate != null else _skin.text("staff_title", {
		"count": _state.employees.size(), "max": _state.max_employees(), "gold": roundi(_state.money),
	})
	if _candidate != null:
		_info.text = _skin.text("staff_full" if is_full else "staff_candidates")
	else:
		_info.text = _skin.text("staff_empty" if _state.employees.is_empty() else "staff_info")


func _add_card(employee: Employee) -> void:
	var card := VBoxContainer.new()
	card.custom_minimum_size.x = CARD_WIDTH if _candidate == null else RESUME_WIDTH
	card.add_theme_constant_override("separation", 8)
	_cards.add_child(card)
	var photo := TextureRect.new()
	photo.texture = _photos.person(employee)
	photo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	photo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	photo.custom_minimum_size.y = PHOTO
	card.add_child(photo)
	_add_label(card, _skin.worker_name(employee.variant), 28)
	for data in _state.rules.jobs:
		_add_skill(card, employee, data["id"])
	_add_skill(card, employee, Employee.SPEED)
	_add_label(card, _skin.text("staff_wage", {"amount": roundi(_state.wage(employee))}), 22)
	if _candidate != null:
		_add_hire_button(card, employee)
	else:
		_add_dismiss_button(photo, employee)


## Una habilidad: el trabajo, lo bien que se le da y, si está contratado, su experiencia o el botón de mejorar.
func _add_skill(card: Control, employee: Employee, job: String) -> void:
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 10)
	card.add_child(line)
	var side := JOB_SIDE if _candidate == null else RESUME_SIDE
	var button: JobButton = null
	if job == Employee.SPEED:
		# No es un trabajo: se enseña, pero no se elige.
		var icon := Photos.frame(ICON_SPEED, Vector2(side, side))
		icon.modulate = _skin.color("accent").darkened(0.25)
		line.add_child(icon)
	else:
		button = JobButton.new(_photos.job(job), _candidate == null and employee.job == job, side)
		line.add_child(button)
	var number := _add_label(line, str(employee.skills[job]), 30)
	number.custom_minimum_size.x = 38
	if _candidate != null:
		if button != null:
			button.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_add_bar(line, employee.skills[job], int(_state.rules.staff["skill_max"]))
		return
	if button != null:
		button.disabled = not _state.building.can_do(job)
		button.pressed.connect(func() -> void:
			employee.job = job
			_after_change())
	if not _state.is_ready_to_train(employee, job):
		_add_bar(line, employee.experience.get(job, 0), _state.experience_needed(employee, job))
		return
	var cost := _state.training_cost(employee, job)
	var train := _action_button(line, ICON_UPGRADE, cost, 28)
	train.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	train.pressed.connect(func() -> void:
		if _state.train(employee, job):
			_after_change())


func _add_hire_button(card: Control, employee: Employee) -> void:
	var button := _action_button(card, ICON_HIRE, _state.hire_cost(employee), 40)
	button.custom_minimum_size.y = 76
	button.disabled = button.disabled or _state.employees.size() >= _state.max_employees()
	button.pressed.connect(func() -> void:
		if _state.hire(employee):
			# De vuelta al tablón, donde ya sale entre los empleados.
			changed.emit()
			hide()
			finished.emit())


## Hay que tocarlo dos veces: a la primera se pone rojo.
func _add_dismiss_button(photo: Control, employee: Employee) -> void:
	var button := Button.new()
	button.icon = ICON_DISMISS
	button.expand_icon = true
	button.custom_minimum_size = Vector2(52, 52)
	button.theme_type_variation = "SmallButton"
	if employee == _dismissing:
		button.modulate = _skin.color("danger")
	photo.add_child(button)
	button.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	button.offset_left = -button.custom_minimum_size.x
	button.pressed.connect(func() -> void:
		if employee != _dismissing:
			_dismissing = employee
			_refresh()
			return
		_dismissing = null
		_state.dismiss(employee)
		_after_change())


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


func _add_bar(parent: Control, value: int, most: int) -> void:
	var bar := ProgressBar.new()
	bar.custom_minimum_size.y = 14
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar.show_percentage = false
	bar.max_value = most
	bar.value = value
	parent.add_child(bar)


func _add_label(parent: Control, text: String, font_size: int) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	parent.add_child(label)
	return label
