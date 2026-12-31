class_name Opinion
extends RefCounted
## Lo que opina un cliente al irse. Cada nota va de 0 a 1, y "weights", en las reglas,
## dice cuánto pesa cada una. De aquí salen la reputación y la propina.


## Nota por la espera: perfecta hasta "fast_seconds" y 0 si casi se va.
static func speed(rules: GameRules, waited: float) -> float:
	var fast: float = rules.opinion["fast_seconds"]
	return clampf(inverse_lerp(float(rules.customer["patience"]), fast, waited), 0.0, 1.0)


## Nota por el ambiente: la decoración la sube y las manchas estropean lo que haya. Las dos van de 0 a 1.
static func ambience(rules: GameRules, decoration: float, dirt: float) -> float:
	return lerpf(float(rules.ambience["base"]), 1.0, decoration) * (1.0 - float(rules.ambience["dirt"]) * dirt)


## La media de las notas, contando lo que pesa cada una.
static func satisfaction(rules: GameRules, scores: Dictionary) -> float:
	var total := 0.0
	var weights := 0.0
	for id: String in rules.opinion["weights"]:
		var weight: float = rules.opinion["weights"][id]
		total += weight * float(scores.get(id, 0.0))
		weights += weight
	return total / weights


## Lo que se cobra por algo: su precio, y más cuanto mejor hecho esté. La calidad puede pasar de 1.
static func price(rules: GameRules, base: float, quality: float) -> float:
	var data: Dictionary = rules.opinion.get("quality_price", {})
	if data.is_empty():
		return base
	return roundf(base * (1.0 + float(data["most"]) * clampf(inverse_lerp(float(data["from"]), float(data["to"]), quality), 0.0, 1.0)))


## Solo hay propina si ha quedado bastante contento. Cuanto más, mayor.
static func tip(rules: GameRules, price: float, value: float) -> float:
	var from: float = rules.opinion["tip_from"]
	return roundf(price * float(rules.opinion["tip_share"]) * clampf(inverse_lerp(from, 1.0, value), 0.0, 1.0))


## Cada cliente acerca un poco la reputación a lo que él opina. "weight" es por cuántos cuenta.
static func new_reputation(rules: GameRules, reputation: float, value: float, weight := 1.0) -> float:
	return lerpf(reputation, value, minf(float(rules.opinion["reputation_step"]) * weight, 1.0))


## Los clientes que se esperan en una jornada: más con más nivel, más reputación y publicidad
## (0.5 es la mitad más). "change" es lo que han cambiado los clientes especiales de ayer.
static func expected_customers(rules: GameRules, reputation: float, level: int, publicity: float = 0.0, change: float = 0.0) -> int:
	var crowd: Array = rules.day["crowd"]
	return roundi(float(rules.levels[level - 1]["customers"]) * lerpf(crowd[0], crowd[1], reputation) * (1.0 + publicity) * (1.0 + change))
