class_name Player
extends RefCounted
## L'aereo del giocatore: posizione e assetto. Vite, armi e bonus stanno nella simulazione.

const MARGIN := 16.0
const TOP := 80.0
const BOTTOM := 28.0

var x := K.W / 2.0
var y := K.H - 120.0
## Inclinazione delle ali, da -1 a 1.
var bank := 0.0
var dead := false


## `axis` da tastiera o levetta (ogni componente tra -1 e 1); `target` è il punto indicato da mouse o dito, INF se non c'è.
func move(dt: float, axis: Vector2, target: Vector2, agility: float, field_h: float) -> void:
	var lean := axis.x
	if target.is_finite():
		var to := Vector2(clampf(target.x, MARGIN, K.W - MARGIN), clampf(target.y, TOP, field_h - BOTTOM)) - Vector2(x, y)
		var d := to.length()
		if d > 0.01:
			var step := minf(d, maxf(420.0 * agility * dt, d * minf(1.0, dt * 12.0 * agility)))
			x += to.x / d * step
			y += to.y / d * step
		lean = clampf(to.x / 26.0, -1.0, 1.0)
	else:
		x += axis.x * 240.0 * agility * dt
		y += axis.y * 240.0 * agility * dt
	x = clampf(x, MARGIN, K.W - MARGIN)
	y = clampf(y, TOP, field_h - BOTTOM)
	bank += (lean - bank) * minf(1.0, dt * 8.0)
