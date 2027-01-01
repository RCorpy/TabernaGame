class_name SaveSlots
extends RefCounted
## Los huecos de partida. Se juega en uno, y los demás se quedan como estaban.

const COUNT := 3

## El hueco en el que se juega, desde 1.
var current: int = 1

## La partida del hueco 1. Las demás llevan el número detrás.
var _base: String


func _init(base: String) -> void:
	_base = base
	var saved: Variant = SaveFile.read(_choice_path()).get("slot")
	if saved is float or saved is int:
		current = clampi(int(saved), 1, COUNT)


## Cada skin tiene sus partidas.
static func base_path(skin: GameSkin) -> String:
	return "user://saves/%s.json" % skin.path.get_file()


func path(slot: int = current) -> String:
	return _base if slot == 1 else "%s_%d.json" % [_base.get_basename(), slot]


## Lo guardado en un hueco. Vacío si no hay partida.
func read(slot: int) -> Dictionary:
	return SaveFile.read(path(slot))


func choose(slot: int) -> void:
	current = clampi(slot, 1, COUNT)
	SaveFile.write(_choice_path(), {"slot": current})


func _choice_path() -> String:
	return _base.get_basename() + "_slot.json"
