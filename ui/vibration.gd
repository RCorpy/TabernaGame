class_name Vibration
## Los toques del móvil, solo en los momentos especiales. Se quitan en los ajustes.

## Lo que dura cada uno, en milésimas de segundo, y su fuerza, de 0 a 1.
const KINDS: Dictionary[String, Array] = {
	"level_up": [350, 0.8],
	# Se ha ampliado el local.
	"expand": [180, 0.6],
	# Llega un cliente especial.
	"guest": [180, 0.6],
}


static func play(id: String) -> void:
	if Settings.vibrates():
		Input.vibrate_handheld(KINDS[id][0], KINDS[id][1])
