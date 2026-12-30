class_name Worker
extends Walker
## Alguien que trabaja en el local: prepara productos y los lleva.
## Lo usan el jugador, al que se le dan órdenes, y los empleados, que deciden solos (ver Job).

var speed: float
var capacity: int
## ids de los productos que lleva encima.
var carrying: Array[String] = []
## El puesto donde ha ido a preparar, o la papelera si va a tirar lo que lleva. null si nada.
var task: PlacedItem
## La mancha que va a limpiar, o null.
var stain: Stain
## Solo para empleados: quién es, a qué cliente va a servir, su ritmo y dónde espera.
var employee: Employee
var customer: Customer
var pace: float = 1.0
var home: Vector2
## True si está preparando o limpiando algo, y cuánto lleva hecho, de 0 a 1.
var working := false
var progress: float = 0.0


func _init(data: Dictionary, start: Vector2) -> void:
	speed = data["speed"]
	capacity = int(data.get("capacity", 0))
	home = start
	position = start


func is_full() -> bool:
	return carrying.size() >= capacity


## Se pone con el trabajo que tiene asignado. Deja lo que estuviera haciendo.
func start_job(rules: GameRules) -> void:
	pace = employee.pace(rules)
	speed = float(rules.staff["speed"]) * pace
	carrying.clear()
	_forget_task()


## Tarea terminada: gana experiencia en su trabajo y queda libre para otra.
func finish_task() -> void:
	employee.experience[employee.job] = employee.experience.get(employee.job, 0) + 1
	_forget_task()


func _forget_task() -> void:
	task = null
	stain = null
	customer = null
	progress = 0.0
	working = false
	go([])
