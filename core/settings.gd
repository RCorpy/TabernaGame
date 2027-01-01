class_name Settings
## Lo que elige el jugador y vale para todas sus partidas. El idioma y la velocidad.

const PATH := "user://settings.json"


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


static func _save(id: String, value: Variant) -> void:
	var data := SaveFile.read(PATH)
	data[id] = value
	SaveFile.write(PATH, data)
