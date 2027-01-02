class_name GameRules
extends RefCounted
## Los números del juego: precios, tiempos, qué se produce dónde y cómo es el local.
## Usa ids neutros (product_1, station_1). Cómo se llaman y se ven lo dice la skin.
## Las posiciones son [x, y] vistas desde arriba: la calle está donde acaba la y.

const PATH := "res://rules/rules.json"
## Listas con cosas que la skin nombra. Cada elemento tiene un "id" único en todo el juego.
const LISTS: Array[String] = ["products", "stations", "furniture", "jobs", "requests", "supplies", "guests"]

var start_money: float = 0.0
var products: Array[Dictionary] = []
## Puestos. "batch" son los segundos que cuesta llenarlo (ver Stock) y "servings", en cada nivel, las raciones
## que caben. Sin "batch" no se acaba nunca. Con "cost" se puede comprar otro, hasta "most", desde el nivel "level". "place" es dónde se pone al comprarlo.
var stations: Array[Dictionary] = []
## Muebles. "spots" son sus asientos, contados desde su centro. Con "noble" no son para cualquiera, y con "final"
## solo se consigue tras cumplir el encargo final.
var furniture: Array[Dictionary] = []
## Trabajos que se pueden asignar a un empleado. "task" dice lo que hacen (ver Job).
var jobs: Array[Dictionary] = []
## Encargos que salen a veces en el tablón: tantas unidades de un producto en una jornada.
## Con "goods" piden varias cosas: {producto: unidades}. El que lleva "final" solo sale en el último nivel: ver GameState.
## "chance" es lo a menudo que salen, y "fail", la fama que se pierde si falta algo.
var requests: Array[Dictionary] = []
var requests_chance: float = 0.0
var requests_fail: float = 0.0
## Clientes especiales, y lo a menudo que viene uno. "task" dice lo que hacen: ver Guest.
var guests: Array[Dictionary] = []
var guests_chance: float = 0.0
## Los nobles: solo se sientan en un asiento con "noble". "chance" es lo a menudo que un cliente lo es, si está libre,
## y "pays", por cuánto multiplica lo que paga.
var nobles: Dictionary = {}
## Lo común a todos los empleados: lo que cuestan y cuánto influyen sus habilidades.
var staff: Dictionary = {}
## "crowd": por cuánto se multiplican los clientes sin fama y con toda.
var day: Dictionary = {}
var customer: Dictionary = {}
## Cuánto pesa cada cosa en lo que opina un cliente, y qué consigue eso.
var opinion: Dictionary = {}
## Publicidad para la jornada siguiente. "options" es cuánta gente más viene (0.5, la mitad más).
var publicity: Dictionary = {}
## Nota sin decorar y lo que resta la suciedad.
var ambience: Dictionary = {}
## Los niveles del local. "customers" son los clientes de una jornada con fama media, "arrival" los segundos
## entre uno y otro, "stains" multiplica las manchas y "workers" es a cuántos empleados se puede tener.
## "decor" son los puntos de decoración que se esperan en ese nivel: con ellos se llega al 100 %.
## "improve" son los puntos de adornos de cocina que se esperan para cada trabajo.
## Para subir, "next_reputation" es la fama con la que hay que acabar "days" días seguidos (uno, si no lo dice).
## En el último nivel son lo que hace falta para el encargo final: ver GameState.
## "seat_wait" son los segundos que espera el siguiente cliente si no quedan asientos, antes de irse.
## "unlock" es lo nuevo que se explica al llegar: un puesto, "staff", "publicity", "request", "pantry", "team" (más empleados) o "guests".
var levels: Array = []
## La parte de lo pagado que se recupera al vender.
var resale: float = 0.5
## Lo que suben la calidad los adornos de cocina ("improves", el trabajo) cuando están todos los que se esperan.
var improvement: float = 0.0
## Cada cuántos segundos andando deja un cliente una mancha, y con cuántas está todo sucio.
var stains: Dictionary = {}
## Lo que se compra para la despensa: cada unidad llena una vez su puesto ("station"). Ver Pantry.
## "gift" son las que se regalan a quien se queda sin nada. Ver GameState.take_gift.
var supplies: Array[Dictionary] = []
var player: Dictionary = {}
## Los locales, uno por cada vez que el jugador se muda. "level" es el primer nivel que se juega en él "money", el oro con que se empieza,
## y "prices", por cuánto se multiplica lo que se cobra. "stains_limit" es con cuántas manchas está todo sucio, si no vale lo de "stains".
## En cada uno, la parcela y sus zonas. En una zona, "level" es el nivel del local que pide, "items" lo que trae puesto
## "part_of", la habitación a la que se suma, y "walled" la separa con paredes de lo que no sea de empleados.
## "plot_from" es la casilla de más arriba y a la izquierda, y "plot", cuántas hay. Las de números negativos son terreno
## añadido después, sin mover lo que ya había.
## "board" es dónde está el tablón de anuncios, y "crate", la caja de los encargos.
var sites: Array = []
## Lo que está mal en el archivo. Las pruebas exigen que esté vacío.
var errors: Array[String] = []


static func from_file(path: String = PATH) -> GameRules:
	return from_data(JsonFile.read(path))


static func from_data(data: Dictionary) -> GameRules:
	var rules := GameRules.new()
	rules.start_money = float(data.get("start_money", 0.0))
	for section: String in ["day", "customer", "opinion", "publicity", "ambience", "stains", "staff", "player", "nobles"]:
		rules.set(section, data.get(section, {}))
	rules.levels = data.get("levels", [{"customers": 10, "arrival": 5.0, "stains": 1.0, "workers": 0}])
	rules.sites = data.get("sites", [{}])
	rules.requests_chance = float(data.get("requests_chance", 0.0))
	rules.guests_chance = float(data.get("guests_chance", 0.0))
	rules.requests_fail = float(data.get("requests_fail", 0.0))
	rules.resale = float(data.get("resale", 0.5))
	rules.improvement = float(data.get("improvement", 0.0))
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
		if job.get("task") == "serve" and (rules.products_of(str(job["id"])).is_empty() or rules.products_of(str(job["id"])).any(func(p: Variant) -> bool: return rules.product(str(p)).is_empty())):
			rules.errors.append("%s: su producto no existe" % job["id"])
	for request in rules.requests:
		if goods_of(request).keys().any(func(id: String) -> bool: return rules.product(id).is_empty()):
			rules.errors.append("%s: su producto no existe" % request["id"])
	for product in rules.products:
		if not rules.stations.any(func(s: Dictionary) -> bool: return s["id"] == product.get("station")):
			rules.errors.append("%s: su puesto no existe" % product["id"])
	return rules


## Cuál de los locales toca en un nivel.
func site_index(level: int) -> int:
	var result := 0
	for i in sites.size():
		if level >= int(sites[i].get("level", 1)):
			result = i
	return result


## Los productos que prepara y sirve un trabajo. Vacío si no sirve nada.
func products_of(job_id: String) -> Array:
	return job(job_id).get("products", [])


## El producto que sale de un puesto. Vacío si no es un puesto.
func product_of(kind_id: String) -> Dictionary:
	for item in products:
		if item["station"] == kind_id:
			return item
	return {}


## Lo que gasta un puesto al llenarlo, o "" si nada.
func supply_of(kind_id: String) -> String:
	for item in supplies:
		if item["station"] == kind_id:
			return item["id"]
	return ""


func supply(id: String) -> Dictionary:
	for item in supplies:
		if item["id"] == id:
			return item
	return {}


## El trabajo que lleva un puesto, o "" si ninguno.
func job_of_station(kind_id: String) -> String:
	for item in jobs:
		if products_of(item["id"]).has(product_of(kind_id).get("id", "")):
			return item["id"]
	return ""


func job(id: String) -> Dictionary:
	for item in jobs:
		if item["id"] == id:
			return item
	return {}


func request(id: String) -> Dictionary:
	for item in requests:
		if item["id"] == id:
			return item
	return {}


## Lo que pide un encargo: las unidades de cada producto.
static func goods_of(data: Dictionary) -> Dictionary[String, int]:
	var result: Dictionary[String, int] = {}
	var goods: Dictionary = data.get("goods", {str(data.get("product")): data.get("count", 0)})
	for id: String in goods:
		result[id] = int(goods[id])
	return result


## El encargo con el que se acaba el juego, o vacío si no lo hay.
func final_request() -> Dictionary:
	for item in requests:
		if item.get("final", false):
			return item
	return {}


func guest(id: String) -> Dictionary:
	for item in guests:
		if item["id"] == id:
			return item
	return {}


## El primer mueble con asientos: lo que echa de menos quien no tiene sitio.
func seat_kind() -> String:
	for item in furniture:
		if item.has("spots"):
			return item["id"]
	return ""


## Lo que se puede comprar para el local: puestos y muebles.
func for_sale() -> Array[Dictionary]:
	return (stations + furniture).filter(func(f: Dictionary) -> bool: return f.has("cost"))


func is_station(kind: String) -> bool:
	return stations.any(func(s: Dictionary) -> bool: return s["id"] == kind)


## Todo lo que una skin tiene que nombrar.
func ids() -> Array[String]:
	var result: Array[String] = []
	for list: Array[Dictionary] in [products, stations, furniture, jobs, requests, supplies, guests]:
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
