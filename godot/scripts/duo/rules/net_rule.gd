class_name NetRule
extends DuoRule
## THE NET: una rete tra i due aerei. Prende i marinai che scendono dal cielo, se è tesa giusta: né troppo vicini né troppo lontani.

const NEAR := 56.0
const FAR := 235.0
const CATCH := 17.0
const EVERY := Vector2(5.6, 4.4)
const POINTS := 400


class Sailor extends RefCounted:
	var x := 0.0
	var y := -30.0
	var speed := 44.0
	var phase := 0.0
	var t := 0.0
	## Preso: secondi da allora. Sotto zero sta ancora scendendo.
	var safe := -1.0

	func at() -> Vector2:
		return Vector2(x + sin(t * 1.1 + phase) * 22.0, y)


var sailors: Array[Sailor] = []
var on := false
## Quanto affonda la rete dopo una presa, da 1 a 0.
var dip := 0.0
var dip_at := 0.5
var lost := 0
var _wait := 4.5
var _count := 0


func step(s: Sim, d: Duo, dt: float) -> void:
	var gap := d.gap(s)
	var now := not d.anyone_down() and gap > NEAR and gap < FAR
	if now != on:
		on = now
		d.happened.emit(&"link" if on else &"cut", d.at(s, 0).lerp(d.at(s, 1), 0.5))
	dip = maxf(0.0, dip - dt * 2.0)
	_wait -= dt
	if _wait <= 0.0 and s.phase == Sim.Phase.RUN and s.progress() < 0.9:
		_wait = lerpf(EVERY.x, EVERY.y, s.progress())
		_drop(s)
	for i in range(sailors.size() - 1, -1, -1):
		var p := sailors[i]
		p.t += dt
		if p.safe >= 0.0:
			p.safe += dt
			if p.safe > 0.9:
				sailors.remove_at(i)
			continue
		p.y += p.speed * dt
		var from := d.from_line(s, p.at())
		if on and from.x < CATCH and from.y > 0.06 and from.y < 0.94:
			p.safe = 0.0
			dip = 1.0
			dip_at = from.y
			d.count()
			Combat.spawn_coins(s, p.x, p.y, 4)
			s.pop(p.x, p.y - 20.0, "SAFE! +%s" % K.fmt_int(s.add_points(POINTS * s.level)), Color("8dffb0"), 16, 1.0)
			d.happened.emit(&"catch", p.at())
		elif p.y > s.field_h + 20.0:
			lost += 1
			sailors.remove_at(i)
			d.happened.emit(&"miss", Vector2(p.x, s.field_h - 20.0))


## Ogni tanto due insieme, vicini abbastanza per una rete sola.
func _drop(s: Sim) -> void:
	_count += 1
	var x := lerpf(70.0, K.W - 70.0, s.rng.randf())
	for i in 2 if _count % 4 == 0 else 1:
		var p := Sailor.new()
		p.x = clampf(x + i * 60.0 * (1.0 if x < K.W / 2.0 else -1.0), 50.0, K.W - 50.0)
		p.y = -30.0 - i * 26.0
		p.speed = lerpf(44.0, 62.0, s.progress())
		p.phase = s.rng.randf() * TAU
		sailors.append(p)


## Uno per lato del marinaio più basso.
func wish(s: Sim, d: Duo, who: int) -> Vector2:
	var low: Sailor = null
	for p in sailors:
		if p.safe < 0.0 and p.y > 60.0 and p.y < s.field_h - 40.0 and (low == null or p.y > low.y):
			low = p
	if low == null:
		return Vector2.INF
	var you := d.at(s, 1 - who)
	var side := signf(d.at(s, who).x - you.x)
	var mine := low.at().x + (side if side != 0.0 else 1.0) * 52.0
	return Vector2(mine, clampf(maxf(low.y + 30.0, you.y), 200.0, s.field_h - 70.0))
