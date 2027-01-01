class_name SlotsPanel
extends SignMenu
## Los huecos de partida: tocar uno es jugarlo. Borrar pide un segundo toque.

signal slot_chosen(slot: int)

const ICON_DELETE := preload("res://ui/icons/dismiss.svg")
const ICON_PLAY := preload("res://ui/icons/play.svg")
const ICON_NEW := preload("res://ui/icons/add.svg")
const ICON_BACK := preload("res://ui/icons/back.svg")
const DELETE_WIDTH := 130.0

var _rules: GameRules
var _slots: SaveSlots
## El hueco que se ha tocado borrar una vez, o 0.
var _deleting: int = 0


func _init(skin: GameSkin, rules: GameRules, slots: SaveSlots) -> void:
	super(skin)
	_rules = rules
	_slots = slots


func open() -> void:
	_deleting = 0
	_show()


## «Partida 1: nivel 5, día 39».
static func describe(skin: GameSkin, rules: GameRules, slots: SaveSlots, slot: int) -> String:
	var data := slots.read(slot)
	if data.is_empty():
		return skin.text("slot_empty", {"slot": slot})
	var saved := GameState.new(rules)
	saved.restore(data)
	return skin.text("slot", {"slot": slot, "level": saved.level, "day": saved.day_number})


func _fill() -> void:
	_add_title(_skin.text("slots"))
	for slot in range(1, SaveSlots.COUNT + 1):
		_add_slot(slot)
	_add_button(_lines, ICON_BACK, _skin.text("back"), close)


func _add_slot(slot: int) -> void:
	var row := _add_row()
	if _deleting == slot:
		_add_button(row, ICON_DELETE, _skin.text("slot_delete_sure", {"slot": slot}), func() -> void:
			SaveFile.delete(_slots.path(slot))
			_deleting = 0
			_refresh()).theme_type_variation = "DangerPlank"
		return
	var is_empty := _slots.read(slot).is_empty()
	_add_button(row, ICON_NEW if is_empty else ICON_PLAY, describe(_skin, _rules, _slots, slot), slot_chosen.emit.bind(slot))
	if is_empty:
		return
	var delete := _add_button(row, ICON_DELETE, "", func() -> void:
		_deleting = slot
		_refresh())
	delete.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	delete.custom_minimum_size.x = DELETE_WIDTH
	delete.size_flags_horizontal = Control.SIZE_FILL
