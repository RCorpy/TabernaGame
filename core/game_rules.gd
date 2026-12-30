class_name GameRules
extends RefCounted
## Los números del juego: precios, tiempos, qué se produce dónde y cómo es el local.
## Usa ids neutros (product_1, station_1). Cómo se llaman y se ven lo dice la skin.
## Las posiciones son [x, y] vistas desde arriba: la calle está donde acaba la y.

const PATH := "res://rules/rules.json"
## Listas con cosas que la skin nombra. Cada elemento tiene un "id" único en todo el juego.
const LISTS: Array[String] = ["products", "stations", "furniture", "jobs"]

var start_money: float = 0.0
var products: Array[Dictionary] = []
var stations: Array[Dictionary] = []
## Muebles. "spots" son sus asientos, contados desde su centro.
var furniture: Array[Dictionary] = []
## Trabajos que se pueden asignar a un empleado. "task" dice lo que hacen (ver Job).
var jobs: Array[Dictionary] = []
## Lo común a todos los empleados: lo que cuestan y cuánto influyen sus habilidades.
var staff: Dictionary = {}
var day: Dictionary = {}
var customer: Dictionary = {}
## Cuánto pesa cada cosa en lo que opina un cliente, y qué consigue eso.
var opinion: Dictionary = {}
## Nota sin decorar, puntos de "decor" para el máximo y lo que resta la suciedad.
var ambience: Dictionary = {}
## Los niveles del local. "customers" y "stains" multiplican la gente y las manchas,
## y "workers" es a cuántos empleados se puede tener.
## "next_grade" es la nota que hay que sacar "level_days" días seguidos para subir. El último no la tiene.
var levels: Array = []
var level_days: int = 1
## Cada cuántos segundos andando deja un cliente una mancha, y con cuántas está todo sucio.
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
	for section: String in ["day", "customer", "opinion", "ambience", "stains", "staff", "player", "room"]:
		rules.set(section, data.get(section, {}))
	rules.levels = data.get("levels", [{"customers": 1.0, "stains": 1.0, "workers": 0}])
	rules.level_days = int(data.get("level_days", 1))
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
	for job in rules.jobs:
		if job.get("task") == "serve" and rules.product(str(job.get("product"))).is_empty():
			rules.errors.append("%s: su producto no existe" % job["id"])
	for product in rules.products:
		if not rules.stations.any(func(s: Dictionary) -> bool: return s["id"] == product.get("station")):
			rules.errors.append("%s: su puesto no existe" % product["id"])
	return rules


func job(id: String) -> Dictionary:
	for item in jobs:
		if item["id"] == id:
			return item
	return {}


## Los muebles que se pueden comprar.
func for_sale() -> Array[Dictionary]:
	return furniture.filter(func(f: Dictionary) -> bool: return f.has("cost"))


## Todo lo que una skin tiene que nombrar.
func ids() -> Array[String]:
	var result: Array[String] = []
	for list: Array[Dictionary] in [products, stations, furniture, jobs]:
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
