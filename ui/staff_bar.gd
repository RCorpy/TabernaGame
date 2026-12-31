class_name StaffBar
extends VBoxContainer
## Los empleados durante la jornada. Tocar a uno enseña los trabajos para cambiárselo.

const SIDE := 92.0
const PERSON_HEIGHT := 112.0
const JOB_SIDE := 40.0

var _skin: GameSkin
var _photos: Photos
var _day: Day
var _open: Worker


func setup(skin: GameSkin, photos: Photos) -> void:
	_skin = skin
	_photos = photos


## Con null, la vacía.
func show_day(day: Day) -> void:
	_day = day
	_open = null
	_refresh()


func _refresh() -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	if _day == null:
		return
	for worker in _day.workers:
		var line := HBoxContainer.new()
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		line.add_theme_constant_override("separation", 10)
		add_child(line)
		line.add_child(_person_button(worker))
		if worker == _open:
			for data in _day.rules.jobs:
				line.add_child(_job_button(worker, data["id"]))


## Su cara, con su nombre y su trabajo de ahora.
func _person_button(worker: Worker) -> Button:
	var button := JobButton.new(_photos.person(worker.employee), worker == _open, SIDE)
	button.text = _skin.worker_name(worker.employee.variant)
	button.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
	button.add_theme_font_size_override("font_size", 18)
	button.custom_minimum_size.y = PERSON_HEIGHT
	var job := TextureRect.new()
	job.texture = _photos.job(worker.employee.job)
	job.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	job.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(job)
	job.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	job.offset_left = -JOB_SIDE
	job.offset_bottom = JOB_SIDE
	button.pressed.connect(func() -> void:
		_open = null if _open == worker else worker
		_refresh())
	return button


func _job_button(worker: Worker, id: String) -> Button:
	var button := JobButton.new(_photos.job(id), worker.employee.job == id, SIDE)
	button.text = _skin.name_of(id)
	button.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
	button.add_theme_font_size_override("font_size", 18)
	button.custom_minimum_size.y = PERSON_HEIGHT
	button.disabled = not _day.building.can_do(id)
	button.pressed.connect(func() -> void:
		_day.set_job(worker, id)
		_open = null
		_refresh())
	return button
