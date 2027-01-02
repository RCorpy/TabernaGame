class_name UpgradePaper
extends PanelContainer
## El papel de mejorar un puesto: cómo es ahora, cómo quedará y lo que se gana. En el último nivel, solo cómo es.

const HEIGHT := 172.0
const MARGIN := 12
const PHOTO := Vector2(106, 106)
## Con el botón de vender al lado hay menos sitio.
const SMALL_PHOTO := Vector2(84, 84)
const ARROW := Vector2(26, 26)
const SMALL_ARROW := Vector2(18, 18)
const TITLE_SIZE := 26
const TEXT_SIZE := 20
const ICON_ARROW := preload("res://ui/icons/back.svg")

var _skin: GameSkin
## El color de lo que mejora.
var _better: Color
var _line := HBoxContainer.new()


func _init(skin: GameSkin) -> void:
	_skin = skin
	_better = skin.color("good").darkened(0.5)
	theme = GameTheme.paper(skin)
	add_theme_stylebox_override("panel", GameTheme.paper_box(skin, MARGIN, 2))
	custom_minimum_size.y = HEIGHT
	_line.add_theme_constant_override("separation", 6)
	_line.alignment = BoxContainer.ALIGNMENT_CENTER
	add_child(_line)


## pictures son las fotos de ahora y de después, y rows, lo que cambia: [nombre, ahora, después]. En el último nivel no hay después.
## Estrecho, el nombre de cada cosa va encima de sus números.
func open(title: String, level: int, pictures: Array[Texture2D], rows: Array[Array], is_narrow := false) -> void:
	for child in _line.get_children():
		_line.remove_child(child)
		child.queue_free()
	for i in pictures.size():
		if i > 0:
			_line.add_child(_arrow(ARROW))
		_line.add_child(_picture(pictures[i], level + i, i > 0, SMALL_PHOTO if is_narrow else PHOTO))
	var column := VBoxContainer.new()
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_child(GameTheme.make_title(_label(title, TITLE_SIZE)))
	var grid := GridContainer.new()
	grid.columns = 3 if is_narrow else 4
	grid.add_theme_constant_override("h_separation", 7)
	grid.add_theme_constant_override("v_separation", 0)
	for row in rows:
		var is_better: bool = row.size() > 2 and row[1] != row[2]
		(column if is_narrow else grid).add_child(_label(row[0], TEXT_SIZE))
		grid.add_child(_label(row[1], TEXT_SIZE))
		grid.add_child(_arrow(SMALL_ARROW) if is_better else Control.new())
		grid.add_child(_label(row[2] if is_better else "", TEXT_SIZE, true))
	column.add_child(grid)
	_line.add_child(column)


func _picture(picture: Texture2D, level: int, is_next: bool, size_wanted: Vector2) -> Control:
	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", -4)
	box.add_child(Photos.frame(picture, size_wanted))
	var label := _label(_skin.text("upgrade_level", {"level": level}), TEXT_SIZE, is_next)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(label)
	return box


func _arrow(size_wanted: Vector2) -> TextureRect:
	var arrow := Photos.frame(ICON_ARROW, size_wanted)
	arrow.flip_h = true
	arrow.modulate = _better
	arrow.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return arrow


func _label(content: String, font_size: int, is_better := false) -> Label:
	var label := Label.new()
	label.text = content
	label.add_theme_font_size_override("font_size", font_size)
	if is_better:
		label.add_theme_color_override("font_color", _better)
	return label
