class_name ColorsPanel
extends SignMenu
## De qué color viste el jugador. Cada opción es su foto con ese color: un toque lo elige.

signal color_chosen(id: String)

const COLUMNS := 3
const PHOTO_HEIGHT := 170.0
const ICON_BACK := preload("res://ui/icons/back.svg")

var _photos: Photos
var _file := ""
var _chosen := ""


func _init(skin: GameSkin, photos: Photos) -> void:
	super(skin)
	_photos = photos


## file es el personaje, y chosen, el color que lleva ahora.
func open(file: String, chosen: String) -> void:
	_file = file
	_chosen = chosen
	_show()


func _fill() -> void:
	_add_title(_skin.text("player_color"))
	var grid := GridContainer.new()
	grid.columns = COLUMNS
	grid.add_theme_constant_override("h_separation", GAP)
	grid.add_theme_constant_override("v_separation", GAP)
	_lines.add_child(grid)
	for id in _skin.player_colors():
		var button := JobButton.new(_photos.character(_file, id), id == _chosen, PHOTO_HEIGHT)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.pressed.connect(func() -> void:
			color_chosen.emit(id)
			close())
		grid.add_child(button)
	_add_button(_lines, ICON_BACK, _skin.text("back"), close)
