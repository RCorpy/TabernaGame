extends Control
## Pantalla del estudio, al abrir el juego. Es la misma en todos los juegos: "INSERT COIN"
## parpadea, la ranura rechaza la moneda y queda "INSERT NOTHING". Un toque la salta.

const MENU_SCENE := "res://ui/menu_screen.tscn"
const BLINK_TIME := 0.22
const STRIKE_TIME := 0.18
## La moneda cae hasta la boca, rebota y se va por la derecha.
const FALL_TIME := 0.4
const BOUNCE_TIME := 0.55
const BOUNCE_HEIGHT := 170.0
const BOUNCE_END := Vector2(620, 1100)
const SWAP_TIME := 0.25
## Lo que se queda quieto el nombre, para poder leerlo.
const HOLD_TIME := 0.9
const FADE_TIME := 0.2

var _tween: Tween

@onready var _content: Control = %Content
@onready var _face: TextureRect = %Face
@onready var _happy_face: TextureRect = %HappyFace
@onready var _coin: TextureRect = %Coin
@onready var _words: Control = %Words
@onready var _coin_label: Label = %CoinLabel
@onready var _strike: ColorRect = %Strike
@onready var _nothing_label: Label = %NothingLabel


func _ready() -> void:
	var skin := GameSkin.current(Settings.language())
	RenderingServer.set_default_clear_color(skin.color("background"))
	theme = GameTheme.screen(skin)
	_strike.color = skin.color("accent")
	_nothing_label.add_theme_color_override("font_color", skin.color("accent"))
	_strike.scale.x = 0.0
	_nothing_label.modulate.a = 0.0
	_nothing_label.scale = Vector2.ONE * 1.4
	_play()


## Botón "atrás" de Android: sale del juego.
func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		get_tree().quit()


func _gui_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		_tween.kill()
		_open_menu()


func _play() -> void:
	var mouth := _coin.position
	_coin.position.y = -size.y
	_tween = create_tween()
	for alpha: float in [0.0, 1.0]:
		_tween.tween_interval(BLINK_TIME)
		_tween.tween_property(_words, "modulate:a", alpha, 0.0)
	_tween.tween_property(_coin, "position", mouth, FALL_TIME) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)

	# El golpe: la moneda sale rebotada, la cara se aplasta y se tacha "COIN".
	_tween.tween_method(_move_coin.bind(mouth), 0.0, 1.0, BOUNCE_TIME)
	_tween.parallel().tween_property(_strike, "scale:x", 1.0, STRIKE_TIME)
	_tween.parallel().tween_property(_face, "scale", Vector2(1.08, 0.9), 0.08)
	_tween.parallel().tween_property(_face, "scale", Vector2.ONE, 0.12).set_delay(0.08)

	_tween.tween_callback(_laugh)
	_tween.tween_property(_happy_face, "scale", Vector2.ONE, SWAP_TIME) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween.parallel().tween_property(_nothing_label, "modulate:a", 1.0, SWAP_TIME)
	_tween.parallel().tween_property(_nothing_label, "scale", Vector2.ONE, SWAP_TIME) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween.tween_interval(HOLD_TIME)
	_tween.tween_property(_content, "modulate:a", 0.0, FADE_TIME)
	_tween.tween_callback(_open_menu)


## "step" va de 0 (en la boca) a 1 (fuera de la pantalla).
func _move_coin(step: float, mouth: Vector2) -> void:
	_coin.position = mouth + BOUNCE_END * Vector2(step, step * step)
	_coin.position.y -= sin(step * PI) * BOUNCE_HEIGHT
	_coin.rotation = step * TAU


func _laugh() -> void:
	_face.hide()
	_coin_label.hide()
	_happy_face.show()
	_happy_face.scale = Vector2.ONE * 1.15


func _open_menu() -> void:
	get_tree().change_scene_to_file(MENU_SCENE)
