class_name Player
extends RefCounted
## L'aereo del giocatore: posizione e assetto. Vite, armi e bonus stanno nella simulazione.

const MARGIN := 16.0
const TOP := 80.0
const BOTTOM := 28.0
## Unità al secondo con la levetta a fondo o un tasto giù, a spinta piena (`PlayerInput.BUILD`): poco più di mezzo secondo da un bordo all'altro.
const STICK_SPEED := 680.0
## Dito e mouse: ogni secondo l'aereo colma la distanza `FOLLOW_RATE` volte, e mai a meno di `FOLLOW_SPEED`. Così sta con la mano.
const FOLLOW_RATE := 36.0
const FOLLOW_SPEED := 900.0

var x := K.W / 2.0
var y := K.H - 120.0
## Inclinazione delle ali, da -1 a 1.
var bank := 0.0
var dead := false


## `axis` da tastiera o levetta (1 è la spinta piena, di più con la sensibilità alta); `target` è il punto indicato da mouse o dito, INF se non c'è.
func move(dt: float, axis: Vector2, target: Vector2, agility: float, field_h: float) -> void:
	var lean := clampf(axis.x, -1.0, 1.0)
	if target.is_finite():
		var to := Vector2(clampf(target.x, MARGIN, K.W - MARGIN), clampf(target.y, TOP, field_h - BOTTOM)) - Vector2(x, y)
		var d := to.length()
		if d > 0.01:
			var step := minf(d, maxf(FOLLOW_SPEED * agility * dt, d * (1.0 - exp(-FOLLOW_RATE * agility * dt))))
			x += to.x / d * step
			y += to.y / d * step
		lean = clampf(to.x / 12.0, -1.0, 1.0)
	else:
		x += axis.x * STICK_SPEED * agility * dt
		y += axis.y * STICK_SPEED * agility * dt
	x = clampf(x, MARGIN, K.W - MARGIN)
	y = clampf(y, TOP, field_h - BOTTOM)
	bank += (lean - bank) * minf(1.0, dt * 8.0)
