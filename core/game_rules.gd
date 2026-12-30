class_name GameRules
extends RefCounted
## Los números del juego: precios, tiempos, qué se produce dónde y cómo es el local.
## Usa ids neutros (product_1, station_1). Cómo se llaman y se ven lo dice la skin.
## Las posiciones son [x, y] vistas desde arriba: la calle está donde acaba la y.

const PATH := "res://rules/rules.json"
## Listas con cosas que la skin nombra. Cada elemento tiene un "id" único en todo el juego.
const LISTS: Array[String] = ["products", "stations", "furniture", "workers"]

var start_money: float = 0.0
var products: Array[Dictionary] = []
var stations: Array[Dictionary] = []
## Muebles. "spots" son sus asientos, contados desde su centro.
var furniture: Array[Dictionary] = []
var workers: Array[Dictionary] = []
var day: Dictionary = {}
var customer: Dictionary = {}
## Cuánto pesa cada cosa en lo que opina un cliente, y qué consigue eso.
var opinion: Dictionary = {}
## Cada cuántos segundos andando deja un cliente una mancha, y con cuántas la limpieza es 0.
var stains: Dictionary = {}
var player: Dictionary = {}
var room: Dictionary = {}
## Lo que está mal en el archivo. Las pruebas exigen que esté vacío.
var errors: Array[String] = []


static func from_file(path: String = PATH) -> GameRules:
	return from_data(JsonFile.read(path))


static func from_data(data: Dictionary) -> GameRules:
	var rules := GameRules.new()
	rules.start_money = float(data.get("start_money", 0.0))
	for section: String in ["day", "customer", "opinion", "stains", "player", "room"]:
		rules.set(section, data.get(section, {}))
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
	for list: Array[Dictionary] in [products, stations, furniture, workers]:
		for item in list:
			result.append(item["id"])
	return result


func product(id: String) -> Dictionary:
	for item in products:
		if item["id"] == id:
			return item
	return {}


## Los datos de algo que se coloca en el local: un puesto o un mueble.
func kind(id: String) -> Dictionary:
	for item in stations + furniture:
		if item["id"] == id:
			return item
	return {}


## [x, y] del archivo -> Vector2.
static func point(value: Variant) -> Vector2:
	if value is Array and value.size() == 2:
		return Vector2(value[0], value[1])
	return Vector2.ZERO
