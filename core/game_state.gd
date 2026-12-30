class_name GameState
extends RefCounted
## La partida: dinero, reputación, día y lo construido. Aquí se compra, y esto es lo que se guarda.

var rules: GameRules
var money: float
## De 0 a 1. Decide cuántos clientes vienen.
var reputation: float
var day_number: int = 1
var building: Building


func _init(new_rules: GameRules) -> void:
	rules = new_rules
	money = rules.start_money
	reputation = rules.opinion["start_reputation"]
	building = Building.new(rules)


## Se cierra una jornada.
func end_day(earned: float, new_reputation: float) -> void:
	money += earned
	reputation = new_reputation
	day_number += 1


## Compra una zona entera. False si no llega el dinero o no toca al local.
func buy_area(id: String) -> bool:
	var cost: float = building.area(id).get("cost", INF)
	if money < cost or not building.available_areas().has(id):
		return false
	money -= cost
	building.areas.append(id)
	return true


## Compra un mueble y lo pone en el hueco libre más cercano a ese punto. null si no se puede.
func buy_item(kind: String, near: Vector2) -> PlacedItem:
	var cost: float = rules.kind(kind).get("cost", INF)
	if money < cost:
		return null
	var item := building.place_new(kind, near)
	if item != null:
		money -= cost
	return item


## Sube de nivel un puesto. False si no llega el dinero o ya está al máximo.
func buy_upgrade(item: PlacedItem) -> bool:
	var cost := building.upgrade_cost(item)
	if money < cost:
		return false
	money -= cost
	item.level += 1
	return true


func to_data() -> Dictionary:
	var items: Array[Dictionary] = []
	for item in building.items:
		items.append({"kind": item.kind, "position": [item.position.x, item.position.y], "turn": item.turn, "level": item.level})
	return {"money": money, "reputation": reputation, "day": day_number, "areas": building.areas, "items": items}


## Recupera una partida guardada. Si lo construido ya no vale con las reglas de ahora,
## se devuelve lo gastado y se vuelve al local del principio.
func restore(data: Dictionary) -> void:
	money = maxf(_number(data.get("money"), money), 0.0)
	reputation = clampf(_number(data.get("reputation"), reputation), 0.0, 1.0)
	day_number = maxi(int(_number(data.get("day"), day_number)), 1)
	var saved := Building.new(rules)
	if saved.restore(data.get("areas"), data.get("items")):
		building = saved
	else:
		money += building.refund(data.get("areas"), data.get("items"))


static func _number(value: Variant, fallback: float) -> float:
	return value if value is float or value is int else fallback
