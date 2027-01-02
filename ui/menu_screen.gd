extends Control
## El menú inicial: la portada, jugar, las partidas y los ajustes.

const ICON_BRUSH := preload("res://ui/icons/brush.svg")
## Lo más ancho que puede ser el título: uno largo lleva la letra más pequeña.
const TITLE_WIDTH := 440.0
const TITLE_SIZE := 72
const GAME_SCENE := "res://ui/main.tscn"

var _skin: GameSkin
var _rules: GameRules
var _slots: SaveSlots
var _settings: PausePanel
var _slots_panel: SlotsPanel
var _credits: CreditsPanel
var _colors: ColorsPanel
var _photos := Photos.new()

@onready var _stage: MenuStage = %Stage
@onready var _title: Label = %Title
@onready var _sign: PanelContainer = %Sign
@onready var _play_button: HangingButton = %PlayButton
@onready var _slot_label: Label = %SlotLabel
@onready var _slot_panel: PanelContainer = %SlotPanel
@onready var _slots_button: Button = %SlotsButton
@onready var _settings_button: Button = %SettingsButton
@onready var _color_button: Button = %ColorButton


func _ready() -> void:
	_rules = GameRules.from_file()
	_skin = GameSkin.current(Settings.language())
	_slots = SaveSlots.new(SaveSlots.base_path(_skin))
	theme = GameTheme.screen(_skin)
	GameAudio.setup(_skin, get_tree())
	GameAudio.music("menu")
	_sign.add_theme_stylebox_override("panel", PlanksBox.new(_skin.color("board"), 2, 0.0, Vector2(40, 14)))
	_slot_panel.add_theme_stylebox_override("panel", GameTheme.plank(_skin, 1, Vector2(36, 8)))
	var saved := _saved()
	_stage.setup(_skin, saved.building.site_number(), saved.manager_color)
	add_child(_photos)
	_photos.setup(_skin, _rules)
	_play_button.setup(_skin, _photos.thing(_skin.sign_model()))
	_colors = ColorsPanel.new(_skin, _photos)
	_color_button.icon = ICON_BRUSH
	_color_button.visible = _skin.player_colors().size() > 1
	_slots_panel = SlotsPanel.new(_skin, _rules, _slots)
	_settings = PausePanel.new(_skin, Settings.language())
	_credits = CreditsPanel.new(_skin)
	add_child(_slots_panel)
	add_child(_settings)
	add_child(_colors)
	add_child(_credits)
	_play_button.pressed.connect(_play)
	_slots_button.pressed.connect(_slots_panel.open)
	_color_button.pressed.connect(func() -> void:
		var state := _saved()
		_colors.open(_skin.player_file(state.building.site_number()), _skin.player_color(state.manager_color)))
	_colors.color_chosen.connect(_set_color)
	_settings_button.pressed.connect(_settings.open.bind(false, false, false))
	_settings.credits_chosen.connect(_credits.open)
	# Puede haberse borrado la partida que dice el cartel.
	_slots_panel.closed.connect(func() -> void:
		_update_texts()
		_dress())
	_slots_panel.slot_chosen.connect(func(slot: int) -> void:
		_slots.choose(slot)
		_play())
	_settings.language_chosen.connect(func(id: String) -> void:
		Settings.set_language(id)
		_skin.set_language(id)
		_update_texts())
	_update_texts()


func _update_texts() -> void:
	_title.text = _skin.name
	GameTheme.make_title(_title)
	var width := _skin.title_font().get_string_size(_title.text, HORIZONTAL_ALIGNMENT_LEFT, -1, TITLE_SIZE).x
	_title.add_theme_font_size_override("font_size", floori(TITLE_SIZE * minf(1.0, TITLE_WIDTH / width)))
	_play_button.text = _skin.text("play")
	_slots_button.text = _skin.text("slots")
	_settings_button.text = _skin.text("settings")
	_slot_label.text = SlotsPanel.describe(_skin, _rules, _slots, _slots.current)


## Cambia el color en la partida elegida, sin tocar nada más de ella. Si aún no ha empezado, la deja empezada.
func _set_color(id: String) -> void:
	var data := _slots.read(_slots.current)
	if data.is_empty():
		data = _saved().to_data()
	data["manager_color"] = id
	SaveFile.write(_slots.path(), data)
	_update_texts()
	_dress()


## El que corre por la portada, como en la partida elegida.
func _dress() -> void:
	var state := _saved()
	_stage.dress(state.building.site_number(), state.manager_color)


## La partida elegida.
func _saved() -> GameState:
	var saved := GameState.new(_rules)
	saved.restore(_slots.read(_slots.current))
	return saved


func _play() -> void:
	get_tree().change_scene_to_file(GAME_SCENE)


## Botón «atrás» de Android: cierra lo que esté abierto y, si no, sale del juego.
func _notification(what: int) -> void:
	if what != NOTIFICATION_WM_GO_BACK_REQUEST:
		return
	if _credits.visible:
		_credits.back()
		return
	for panel: SignMenu in [_settings, _slots_panel, _colors]:
		if panel.visible:
			panel.close()
			return
	get_tree().quit()
