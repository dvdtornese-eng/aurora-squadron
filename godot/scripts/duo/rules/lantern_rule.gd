class_name LanternRule
extends DuoRule
## ONE LANTERN: è buio e la lanterna è una sola. Chi la porta non spara; l'altro colpisce solo quello che è in luce. Tenuta a lungo si spegne:
## passandola si ravviva.

const BRIGHT := 178.0
const DIM := 96.0
const BURNS := 15.0
const LOW := 5.0
const AHEAD := 64.0
const PASS := 40.0
const APART := 90.0

var holder := Duo.ONE
var left := BURNS
var armed := true
var _beep := 0


## Il centro della luce: un po' davanti a chi la porta.
func center(s: Sim, d: Duo) -> Vector2:
	return d.at(s, holder) + Vector2(0.0, -AHEAD)


func radius() -> float:
	return lerpf(DIM, BRIGHT, smoothstep(0.0, LOW, left))


func lit(s: Sim, d: Duo, p: Vector2, r := 0.0) -> bool:
	return p.distance_to(center(s, d)) < radius() + r


func step(s: Sim, d: Duo, dt: float) -> void:
	left = maxf(0.0, left - dt)
	if int(ceilf(left)) != _beep:
		_beep = int(ceilf(left))
		if _beep <= 3 and _beep > 0:
			d.happened.emit(&"tick", d.at(s, holder))
	var gap := d.gap(s)
	armed = armed or gap > APART
	if armed and gap < PASS and not d.anyone_down() and left < BURNS - 2.0:
		_give(s, d, 1 - holder)


func _give(s: Sim, d: Duo, who: int) -> void:
	holder = who
	left = BURNS
	armed = false
	var p := d.at(s, who)
	s.pop(p.x, p.y - 62.0, "%s HAS THE LIGHT" % Duo.NAMES[who], Color("ffe9a8"), 14, 1.0)
	d.happened.emit(&"pass", p)


## Se cade chi la porta, la prende l'altro.
func grounded(s: Sim, d: Duo, who: int) -> void:
	if who == holder and d.down[who]:
		_give(s, d, 1 - who)


func guns(who: int) -> float:
	return 0.0 if who == holder else 2.0


func force(s: Sim, d: Duo, _who: int, e: Enemy) -> float:
	return 1.0 if lit(s, d, Vector2(e.x, e.y), e.r) else 0.0


func enemy_down(s: Sim, d: Duo, e: Enemy) -> void:
	if lit(s, d, Vector2(e.x, e.y), e.r):
		d.count()


func wish(s: Sim, d: Duo, who: int) -> Vector2:
	var you := d.at(s, 1 - who)
	if left < LOW - 1.0:
		return you
	if who != holder:
		return Vector2.INF
	# la luce va sui nemici che l'altro ha davanti
	var best := Vector2.INF
	for e in Arsenal.targets(s):
		var p := Vector2(e.x, e.y)
		if p.y < you.y - 40.0 and (not best.is_finite() or absf(p.x - you.x) + you.y - p.y < absf(best.x - you.x) + you.y - best.y):
			best = p
	if not best.is_finite():
		return you + Vector2(70.0 if you.x < K.W / 2.0 else -70.0, -30.0)
	return Vector2(best.x + (60.0 if best.x < K.W / 2.0 else -60.0), clampf(best.y + 150.0, 220.0, s.field_h - 90.0))


func likes(s: Sim, d: Duo, _who: int, e: Enemy) -> bool:
	return lit(s, d, Vector2(e.x, e.y), e.r)
