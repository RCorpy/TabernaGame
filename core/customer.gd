class_name Customer
extends Walker
## Un cliente: entra, espera lo que ha pedido, lo consume, paga y se va.
## Si lo ha pedido en el mostrador, después se lo lleva a su asiento.

enum State { ENTERING, WAITING, CARRYING, CONSUMING, LEAVING }

var state := State.ENTERING
var product: String
## Su asiento, reservado desde que entra.
var spot: Spot
## Donde pide, si es en el mostrador. null si le sirven en la mesa.
var counter: Spot
## Desde dónde se sienta y se levanta: el asiento en sí no se puede pisar.
var access: Vector2
## Segundos que le quedan de espera o de consumir.
var time_left: float = 0.0
## Se ha ido sin que le atiendan.
var upset := false
## Número para elegir su aspecto. El motor no sabe cuál es.
var variant: int = 0


## Donde espera a que le sirvan.
func waiting_at() -> Spot:
	return counter if counter != null else spot


func is_seated() -> bool:
	return state == State.CONSUMING or (state == State.WAITING and counter == null)
