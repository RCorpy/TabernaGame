class_name CreditsPanel
extends SignMenu
## Quién ha hecho cada cosa, en una hoja que se desliza, y las licencias completas.
## Los nombres y las licencias de la skin van en `credits` y `licenses`, de skin.json. Las del motor las da Godot.

const PAPER_HEIGHT := 440.0
const PAPER_MARGIN := 30.0
const TITLE_SIZE := 28
const LINE_SIZE := 21
## Las licencias son largas: letra más pequeña.
const SMALL_SIZE := 15
## Cuántas etiquetas se escriben de una vez.
const PER_FRAME := 8
const ICON_BACK := preload("res://ui/icons/back.svg")
const ICON_LICENSES := preload("res://ui/icons/scroll.svg")

var _is_licenses := false


func open() -> void:
	_is_licenses = false
	_show()


## Atrás desde las licencias es volver a los créditos.
func back() -> void:
	if not _is_licenses:
		close()
		return
	_is_licenses = false
	_refresh()


func _fill() -> void:
	_add_title(_skin.text("licenses" if _is_licenses else "credits"))
	var page := _add_page()
	if _is_licenses:
		_write_licenses(page)
	else:
		_write_credits(page)
	var row := _add_row()
	_add_button(row, ICON_BACK, _skin.text("back"), back)
	if not _is_licenses:
		_add_button(row, ICON_LICENSES, _skin.text("licenses"), func() -> void:
			_is_licenses = true
			_refresh())


## La hoja. Devuelve la columna donde se escribe.
func _add_page() -> VBoxContainer:
	var paper := PanelContainer.new()
	paper.theme = GameTheme.paper(_skin)
	paper.add_theme_stylebox_override("panel", GameTheme.paper_box(_skin, PAPER_MARGIN))
	paper.custom_minimum_size.y = PAPER_HEIGHT
	_lines.add_child(paper)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	paper.add_child(scroll)
	var page := VBoxContainer.new()
	page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	page.add_theme_constant_override("separation", 4)
	scroll.add_child(page)
	return page


func _write_credits(page: VBoxContainer) -> void:
	for section in _skin.credits():
		_write_title(page, _skin.text(str(section.get("title", ""))))
		for line: Variant in section.get("lines", []):
			_write(page, str(line), LINE_SIZE, HORIZONTAL_ALIGNMENT_CENTER)


## Cada licencia va en su propia etiqueta: solo se dibujan las que se ven.
## Son unas 60 pantallas de texto: se escriben poco a poco, para que el móvil no se pare.
func _write_licenses(page: VBoxContainer) -> void:
	for entry in _skin.licenses():
		_write_title(page, entry["title"])
		_write(page, FileAccess.get_file_as_string(entry["file"]), SMALL_SIZE)
	_write_title(page, "Godot Engine")
	_write(page, Engine.get_license_text(), SMALL_SIZE)
	for component: Dictionary in Engine.get_copyright_info():
		var text := str(component["name"])
		for part: Dictionary in component["parts"]:
			for owner_name: String in part["copyright"]:
				text += "\n© " + owner_name
			text += "\n" + str(part["license"])
		_write(page, text + "\n", SMALL_SIZE)
		if page.get_child_count() % PER_FRAME == 0 and not await _is_still_open(page):
			return
	var texts := Engine.get_license_info()
	for id: String in texts:
		if not await _is_still_open(page):
			return
		_write_title(page, id)
		_write(page, str(texts[id]), SMALL_SIZE)


## Espera un momento. False si entretanto se ha quitado esa hoja.
func _is_still_open(page: VBoxContainer) -> bool:
	await get_tree().process_frame
	return is_instance_valid(page) and page.is_inside_tree()


func _write_title(page: VBoxContainer, text: String) -> void:
	if page.get_child_count() > 0:
		var gap := Control.new()
		gap.custom_minimum_size.y = GAP
		page.add_child(gap)
	GameTheme.make_title(_write(page, text, TITLE_SIZE, HORIZONTAL_ALIGNMENT_CENTER))


func _write(page: VBoxContainer, text: String, font_size: int, side := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = side
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", font_size)
	page.add_child(label)
	return label
