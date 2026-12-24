class_name WireRule
extends DuoRule
## LIVE WIRE: il filo tra i due aerei è l'arma, le mitragliatrici danno una mano.

var wire := DuoWire.new()


func step(s: Sim, d: Duo, dt: float) -> void:
	d.count(wire.step(s, d, dt))


func guns(_who: int) -> float:
	return 0.4


## In coppia, uno per lato del nemico più vicino.
func wish(s: Sim, d: Duo, who: int) -> Vector2:
	var mid := d.at(s, 1 - who)
	return Vector2(mid.x + (100.0 if mid.x < K.W / 2.0 else -100.0), mid.y)
