class_name Worker
extends Walker
## Alguien que trabaja en el local: prepara productos y los lleva.
## Lo usan el jugador, al que se le dan órdenes, y los empleados, que deciden solos (ver Job).

var speed: float
var capacity: int
## ids de los productos que lleva encima.
var carrying: Array[String] = []
## Lo que lleva de la despensa para llenar su puesto: un id de "supplies", o "".
var supply := ""
## True si va a la despensa a por ello. Luego irá a su puesto.
var fetching := false
## La calidad de lo último que ha preparado. Puede pasar de 1.
var quality: float = 0.0
## El puesto donde ha ido a preparar, o la caja del encargo. null si nada.
var task: PlacedItem
## La mancha que va a limpiar, o null.
var stain: Stain
## A qué cliente va a servir, o null.
var customer: Customer
## Solo para el jugador: el cliente especial al que va a ver, aunque se mueva.
var guest: Customer
## Solo para el jugador: el asiento de nobles en el que descansa, o al que va, y desde dónde se sienta y se levanta.
var seat: Spot
var is_seated := false
var access: Vector2
## Solo para empleados: quién es, su trabajo de ahora, su ritmo y dónde espera. Lo del jugador está en Day.manager.
var employee: Employee
## El producto que prepara para la caja del encargo, o "" si no es para ella.
var crate_product := ""
## El trabajo que hace ahora. No siempre es el suyo: parado, ayuda en otros.
var job := ""
var pace: float = 1.0
## Lo que suma su habilidad a la calidad.
var quality_bonus: float = 0.0
var home: Vector2
## True mientras viene por la calle, al empezar el día.
var entering := false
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


func is_idle() -> bool:
	return task == null and stain == null and customer == null


## Se pone con el trabajo que tiene asignado. Deja lo que estuviera haciendo.
func start_job(rules: GameRules) -> void:
	carrying.clear()
	drop_task()
	use_job(rules, employee.job)


## Cambia de trabajo sin cambiar el que tiene asignado. Va al ritmo de su habilidad en él, y anda según su velocidad.
func use_job(rules: GameRules, new_job: String) -> void:
	job = new_job
	pace = employee.pace(rules, job)
	quality_bonus = employee.quality_bonus(rules, job)
	speed = float(rules.staff["speed"]) * employee.pace(rules, Employee.SPEED)


## Tarea terminada: gana experiencia en el trabajo que ha hecho y en velocidad, y queda libre para otra.
func finish_task() -> void:
	employee.practice(job)
	drop_task()


func drop_task() -> void:
	fetching = false
	crate_product = ""
	task = null
	stain = null
	customer = null
	progress = 0.0
	working = false
	go([])
