class_name Settings
## Lo que elige el jugador y vale para todas sus partidas. El idioma, la velocidad, los volúmenes y la vibración.

const PATH := "user://settings.json"
const DEFAULT_VOLUME := 0.8


## El idioma elegido. Si aún no se ha elegido ninguno, el del móvil.
static func language() -> String:
	return str(SaveFile.read(PATH).get("language", OS.get_locale_language()))


static func set_language(id: String) -> void:
	_save("language", id)


## A qué velocidad va la jornada: 1 es la normal.
static func speed() -> float:
	var saved: Variant = SaveFile.read(PATH).get("speed")
	return saved if saved is float else 1.0


static func set_speed(value: float) -> void:
	_save("speed", value)


## De 0 a 1. id es "Music" o "Effects".
static func volume(id: String) -> float:
	var saved: Variant = SaveFile.read(PATH).get("volume_" + id)
	return clampf(saved, 0.0, 1.0) if saved is float else DEFAULT_VOLUME


static func set_volume(id: String, value: float) -> void:
	_save("volume_" + id, value)


## Si el móvil vibra. Al principio, sí.
static func vibrates() -> bool:
	return SaveFile.read(PATH).get("vibration") != false


static func set_vibrates(value: bool) -> void:
	_save("vibration", value)


static func _save(id: String, value: Variant) -> void:
	var data := SaveFile.read(PATH)
	data[id] = value
	SaveFile.write(PATH, data)
