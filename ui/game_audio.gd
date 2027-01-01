class_name GameAudio
extends Node
## La música y los efectos. Vive fuera de las pantallas, así la música no se corta al cambiar de una a otra.
## Se usa desde cualquier sitio: GameAudio.play("coin"). Lo que la skin no traiga, no suena.

const MUSIC := "Music"
const EFFECTS := "Effects"
## Lo que tarda una música en dejar paso a otra, en segundos.
const FADE := 1.5
## Lo que tarda en aparecer o irse un sonido continuo, como el del caldero.
const LOOP_FADE := 0.25
## Cuántas veces puede sonar a la vez el mismo efecto.
const VOICES := 3
## Lo que dice un botón que no suena como los demás: button.set_meta(GameAudio.SOUND, "paper").
const SOUND := &"sound"

static var _instance: GameAudio

var _skin: GameSkin
var _players: Dictionary[String, AudioStreamPlayer] = {}
var _played_at: Dictionary[String, int] = {}
## Los sonidos continuos: cuánto debe oírse cada uno, de 0 a 1.
var _loops: Dictionary[String, AudioStreamPlayer] = {}
var _wanted: Dictionary[String, float] = {}
var _music := ""
var _tracks: Array[AudioStream] = []
var _track := 0
## La que suena y la que se va apagando.
var _current: AudioStreamPlayer
var _old: AudioStreamPlayer


## Lo prepara la primera pantalla que se abre. Las demás solo cambian la skin.
static func setup(skin: GameSkin, tree: SceneTree) -> void:
	if not is_instance_valid(_instance):
		_instance = GameAudio.new()
		_instance._skin = skin
		tree.root.add_child.call_deferred(_instance)
	_instance._skin = skin


## Un efecto corto.
static func play(id: String) -> void:
	if is_instance_valid(_instance) and _instance.is_inside_tree():
		_instance._play(id)


## La música de una pantalla. Con "" se calla.
static func music(id: String) -> void:
	if is_instance_valid(_instance) and _instance._music != id:
		_instance._music = id
		if _instance.is_inside_tree():
			_instance._start_music()


## Los sonidos continuos que se oyen ahora, y cuánto, de 0 a 1. Los que no estén se apagan.
static func loops(wanted: Dictionary[String, float]) -> void:
	if is_instance_valid(_instance):
		_instance._wanted = wanted


## De 0 a 1.
static func set_volume(bus: String, value: float) -> void:
	var index := AudioServer.get_bus_index(bus)
	if index >= 0:
		AudioServer.set_bus_volume_linear(index, value)
		AudioServer.set_bus_mute(index, value <= 0.0)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for bus: String in [MUSIC, EFFECTS]:
		if AudioServer.get_bus_index(bus) < 0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, bus)
		set_volume(bus, Settings.volume(bus))
	_current = _new_player(MUSIC)
	_old = _new_player(MUSIC)
	# Todos los botones del juego suenan, sin tener que acordarse en cada uno.
	get_tree().node_added.connect(_listen)
	for button in get_tree().root.find_children("*", "BaseButton", true, false):
		_listen(button)
	_start_music()


func _listen(node: Node) -> void:
	var button := node as BaseButton
	# Uno que se quita y se vuelve a poner ya está escuchado.
	if button != null and not button.has_meta(&"is_heard"):
		button.set_meta(&"is_heard", true)
		button.pressed.connect(func() -> void: _play(str(button.get_meta(SOUND, "button"))))


func _process(delta: float) -> void:
	# El reloj del juego puede ir a otra velocidad; el sonido, no.
	var step := delta / maxf(Engine.time_scale, 0.01)
	if _current.playing:
		_current.volume_linear = move_toward(_current.volume_linear, 1.0, step / FADE)
		if _tracks.size() > 1 and _current.get_playback_position() > _current.stream.get_length() - FADE:
			_next_track()
	if _old.playing:
		_old.volume_linear = move_toward(_old.volume_linear, 0.0, step / FADE)
		if _old.volume_linear == 0.0:
			_old.stop()
	_step_loops(step)


func _start_music() -> void:
	_tracks = _skin.music(_music)
	_track = randi() % maxi(_tracks.size(), 1) - 1
	_next_track()


func _next_track() -> void:
	var last := _old
	_old = _current
	_current = last
	_current.stop()
	if _tracks.is_empty():
		return
	_track = (_track + 1) % _tracks.size()
	_current.stream = _tracks[_track]
	# Desde el silencio empieza de golpe; si no, se cruza con la anterior.
	_current.volume_linear = 0.0 if _old.playing else 1.0
	_current.play()


func _play(id: String) -> void:
	# El mismo efecto no se repite enseguida: con el local lleno sería una ametralladora.
	if _played_at.has(id) and Time.get_ticks_msec() - _played_at[id] < _skin.sound_gap(id) * 1000.0:
		return
	_played_at[id] = Time.get_ticks_msec()
	if not _players.has(id):
		_players[id] = _sound_player(id)
	if _players[id].stream != null:
		_players[id].play()


## En pausa se callan.
func _step_loops(step: float) -> void:
	for id in _wanted:
		if not _loops.has(id):
			_loops[id] = _sound_player(id)
			_loops[id].set_meta(&"full", _loops[id].volume_linear)
			_loops[id].volume_linear = 0.0
	for id in _loops:
		var player := _loops[id]
		if player.stream == null:
			continue
		var full: float = player.get_meta(&"full")
		var wanted: float = 0.0 if get_tree().paused else _wanted.get(id, 0.0) * full
		player.volume_linear = move_toward(player.volume_linear, wanted, full * step / LOOP_FADE)
		if player.volume_linear == 0.0:
			player.stop()
		elif not player.playing:
			player.play()


func _sound_player(id: String) -> AudioStreamPlayer:
	var player := _new_player(EFFECTS)
	player.max_polyphony = VOICES
	player.stream = _skin.sound(id)
	player.volume_db = _skin.sound_volume(id)
	return player


func _new_player(bus: String) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.bus = bus
	add_child(player)
	return player
