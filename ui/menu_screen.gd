extends Control
## El menú inicial: la portada, jugar, las partidas y los ajustes.

const GAME_SCENE := "res://ui/main.tscn"

var _skin: GameSkin
var _rules: GameRules
var _slots: SaveSlots
var _settings: PausePanel
var _slots_panel: SlotsPanel
var _photos := Photos.new()

@onready var _stage: MenuStage = %Stage
@onready var _title: Label = %Title
@onready var _sign: PanelContainer = %Sign
@onready var _play_button: HangingButton = %PlayButton
@onready var _slot_label: Label = %SlotLabel
@onready var _slot_panel: PanelContainer = %SlotPanel
@onready var _slots_button: Button = %SlotsButton
@onready var _settings_button: Button = %SettingsButton


func _ready() -> void:
	_rules = GameRules.from_file()
	_skin = GameSkin.current(Settings.language())
	_slots = SaveSlots.new(SaveSlots.base_path(_skin))
	theme = GameTheme.screen(_skin)
	GameAudio.setup(_skin, get_tree())
	GameAudio.music("menu")
	_sign.add_theme_stylebox_override("panel", PlanksBox.new(_skin.color("board"), 2, 0.0, Vector2(40, 14)))
	_slot_panel.add_theme_stylebox_override("panel", GameTheme.plank(_skin, 1, Vector2(36, 8)))
	_stage.setup(_skin, _site())
	add_child(_photos)
	_photos.setup(_skin, _rules)
	_play_button.setup(_skin, _photos.thing(_skin.sign_model()))
	_slots_panel = SlotsPanel.new(_skin, _rules, _slots)
	_settings = PausePanel.new(_skin, Settings.language())
	add_child(_slots_panel)
	add_child(_settings)
	_play_button.pressed.connect(_play)
	_slots_button.pressed.connect(_slots_panel.open)
	_settings_button.pressed.connect(_settings.open.bind(false, false, false))
	# Puede haberse borrado la partida que dice el cartel.
	_slots_panel.closed.connect(_update_texts)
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
	_play_button.text = _skin.text("play")
	_slots_button.text = _skin.text("slots")
	_settings_button.text = _skin.text("settings")
	_slot_label.text = SlotsPanel.describe(_skin, _rules, _slots, _slots.current)


## En qué local va la partida elegida.
func _site() -> int:
	var saved := GameState.new(_rules)
	saved.restore(_slots.read(_slots.current))
	return saved.building.site_number()


func _play() -> void:
	get_tree().change_scene_to_file(GAME_SCENE)


## Botón «atrás» de Android: cierra lo que esté abierto y, si no, sale del juego.
func _notification(what: int) -> void:
	if what != NOTIFICATION_WM_GO_BACK_REQUEST:
		return
	for panel: SignMenu in [_settings, _slots_panel]:
		if panel.visible:
			panel.close()
			return
	get_tree().quit()
