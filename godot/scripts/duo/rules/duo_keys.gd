class_name DuoKeys
extends RefCounted
## Due anelli, uno per aereo: si tengono insieme finché la serratura si apre.

const RADIUS := 30.0
const HOLD := 1.1
## Secondi prima che si richiudano, e quanto scendono piano.
const LASTS := 11.0
const FALL := 9.0
## Dove nascono i due anelli (P1, P2), in parti del campo: accanto, incrociati, uno su e uno giù, lontani.
const SPOTS: Array[Array] = [
	[Vector2(0.34, 0.66), Vector2(0.66, 0.66)], [Vector2(0.72, 0.6), Vector2(0.28, 0.6)], [Vector2(0.3, 0.46), Vector2(0.62, 0.68)],
	[Vector2(0.84, 0.58), Vector2(0.16, 0.58)], [Vector2(0.5, 0.42), Vector2(0.5, 0.72)], [Vector2(0.16, 0.46), Vector2(0.84, 0.6)],
	[Vector2(0.6, 0.7), Vector2(0.38, 0.46)],
]

var live := false
var at: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO]
var held: Array[bool] = [false, false]
var charge := 0.0
var t := 0.0
var turn := 0


func place(s: Sim, d: Duo) -> void:
	live = true
	t = 0.0
	charge = 0.0
	held = [false, false]
	for who in 2:
		var k: Vector2 = SPOTS[turn % SPOTS.size()][who]
		at[who] = Vector2(k.x * K.W, k.y * s.field_h)
	turn += 1
	d.happened.emit(&"key", at[0].lerp(at[1], 0.5))


## Vero nel momento in cui si apre.
func step(s: Sim, d: Duo, dt: float) -> bool:
	if not live:
		return false
	t += dt
	for who in 2:
		at[who].y += FALL * dt
		held[who] = not d.down[who] and d.at(s, who).distance_to(at[who]) < RADIUS
	charge = clampf(charge + (dt / HOLD if held[0] and held[1] else -dt * 0.8), 0.0, 1.0)
	if charge >= 1.0:
		live = false
		return true
	if t > LASTS:
		live = false
		d.happened.emit(&"miss", at[0].lerp(at[1], 0.5))
	return false
