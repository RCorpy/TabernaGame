class_name Pantry
extends RefCounted
## Lo comprado para llenar los puestos. Cada vez que se llena uno se gasta una unidad de lo suyo.
## Lo que sobra queda para el día siguiente.

var rules: GameRules
## True mientras no hay que comprar nada: se va igual a por ello, pero no se acaba.
var is_free := false
## id de "supplies" -> lo que queda, lo que se gastó en la última jornada y lo que se ha comprado desde entonces.
var units: Dictionary[String, int] = {}
var used: Dictionary[String, int] = {}
var bought: Dictionary[String, int] = {}


func _init(new_rules: GameRules) -> void:
	rules = new_rules
	for data in rules.supplies:
		units[data["id"]] = 0
		used[data["id"]] = 0
		bought[data["id"]] = 0


## Pone la misma cantidad de todo.
func fill(amount: int) -> void:
	for id in units:
		units[id] = amount


## Al abrir se empieza a contar de nuevo, y lo comprado ya no se devuelve.
func start_day() -> void:
	for id in units:
		used[id] = 0
		bought[id] = 0


## True si queda con qué llenar ese puesto. Lo que no gasta nada se llena siempre.
func can_fill(station: String) -> bool:
	var id := rules.supply_of(station)
	return is_free or id.is_empty() or units[id] > 0


func take(station: String) -> void:
	_add(station, -1)


## Devuelve lo que se había sacado y no se ha llegado a usar.
func give_back(station: String) -> void:
	_add(station, 1)


func _add(station: String, amount: int) -> void:
	var id := rules.supply_of(station)
	if not is_free and not id.is_empty():
		units[id] += amount
		used[id] -= amount


func to_data() -> Dictionary:
	return {"units": units, "used": used}


func restore(data: Dictionary, most: int) -> void:
	for id in units:
		units[id] = clampi(_count(data.get("units"), id), 0, most)
		used[id] = maxi(_count(data.get("used"), id), 0)


static func _count(list: Variant, id: String) -> int:
	var value: Variant = list.get(id) if list is Dictionary else null
	return int(value) if value is float or value is int else 0
