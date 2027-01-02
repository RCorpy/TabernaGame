class_name Customer
extends Walker
## Un cliente: llega hasta la puerta, entra, espera lo que ha pedido, lo consume, paga y se va.
## Si lo pide en el mostrador, hace cola si hace falta y después se lo lleva a su asiento.

enum State { ARRIVING, QUEUING, ENTERING, WAITING, CARRYING, CONSUMING, LEAVING, VISITING }

var state := State.ARRIVING
var product: String
## Su asiento, reservado desde que entra.
var spot: Spot
## Donde pide, si es en el mostrador. null si le sirven en la mesa.
var counter: Spot
## Desde dónde se sienta y se levanta: el asiento en sí no se puede pisar.
var access: Vector2
## Segundos que le quedan de espera, contando la cola, o de consumir.
var time_left: float = 0.0
## La calidad de lo que le han servido. Puede pasar de 1: en su nota no cuenta más, pero lo paga mejor.
var quality: float = 0.0
## Sus notas, de 0 a 1: "speed", "quality" y "ambience". Ver Opinion.
var scores: Dictionary[String, float] = {}
## Se ha ido sin que le atiendan.
var upset := false
## Lo que ha echado en falta y le ha hecho darse la vuelta en la puerta: un producto que aquí
## todavía no se hace o, sin asiento, una mesa. "" si nada.
var missing := ""
## Si es un cliente especial, sus datos de las reglas. Ver Guest.
var guest: Dictionary = {}
## Un noble: se sienta donde los demás no pueden y paga mucho más.
var is_noble := false
## Lo que se va sin pagar. El jugador puede cobrárselo si lo alcanza.
var owes: float = 0.0
## Segundos hasta la próxima mancha de quien viene a ensuciar.
var next_stain: float = 0.0
## Número para elegir su aspecto. El motor no sabe cuál es.
var variant: int = 0


## Donde espera a que le sirvan.
func waiting_at() -> Spot:
	return counter if counter != null else spot


func is_seated() -> bool:
	return state == State.CONSUMING or (state == State.WAITING and counter == null)
