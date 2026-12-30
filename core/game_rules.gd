class_name GameRules
extends RefCounted
## Los números del juego: precios, tiempos y qué se produce dónde.
## Usa ids neutros (product_1, station_1). Cómo se llaman y se ven lo dice la skin.

const PATH := "res://rules/rules.json"
## Listas que hay en el archivo. Cada elemento tiene un "id" único en todo el juego.
const LISTS: Array[String] = ["products", "stations", "workers"]

var start_money: float = 0.0
var products: Array[Dictionary] = []
var stations: Array[Dictionary] = []
var workers: Array[Dictionary] = []
## Lo que está mal en el archivo. Las pruebas exigen que esté vacío.
var errors: Array[String] = []


static func from_file(path: String = PATH) -> GameRules:
	return from_data(JsonFile.read(path))


static func from_data(data: Dictionary) -> GameRules:
	var rules := GameRules.new()
	rules.start_money = float(data.get("start_money", 0.0))
	var used: Dictionary[String, bool] = {}
	for list in LISTS:
		var items: Array[Dictionary] = []
		for item: Variant in data.get(list, []):
			var id: String = str(item.get("id", "")) if item is Dictionary else ""
			if id.is_empty() or used.has(id):
				rules.errors.append("%s: id vacío o repetido «%s»" % [list, id])
				continue
			used[id] = true
			items.append(item)
		rules.set(list, items)
	for product in rules.products:
		if not rules.stations.any(func(s: Dictionary) -> bool: return s["id"] == product.get("station")):
			rules.errors.append("%s: su puesto no existe" % product["id"])
	return rules


## Todo lo que una skin tiene que nombrar.
func ids() -> Array[String]:
	var result: Array[String] = []
	for list: Array[Dictionary] in [products, stations, workers]:
		for item in list:
			result.append(item["id"])
	return result
