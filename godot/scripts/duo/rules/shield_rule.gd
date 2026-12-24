class_name ShieldRule
extends DuoRule
## SWORD AND SHIELD: uno spara per due, l'altro ha uno scudo che rimanda i colpi. Ogni tanto ci si scambia.

const EVERY := 12.0
const WARN := 3.0
const RADIUS := 52.0
## Danno di un colpo rimandato, e quanto torna più veloce.
const RETURN := 5.0
const BACK := 330.0

var guard := Duo.TWO
var left := EVERY
## Dove ha appena parato, per il lampo.
var struck := Vector2.INF
var struck_t := 0.0
var _beep := 0


func step(s: Sim, d: Duo, dt: float) -> void:
	struck_t = maxf(0.0, struck_t - dt)
	left -= dt
	if int(ceilf(left)) != _beep:
		_beep = int(ceilf(left))
		if _beep <= int(WARN) and _beep > 0:
			d.happened.emit(&"tick", d.at(s, guard))
	if left <= 0.0:
		left = EVERY
		guard = 1 - guard
		s.say("%s HAS THE SHIELD" % Duo.NAMES[guard], 1.6)
		d.happened.emit(&"swap", d.at(s, guard))
	if d.down[guard]:      # con lo scudo a terra non resta scoperto chi vola
		return
	var me := d.at(s, guard)
	for i in range(s.enemy_shots.size() - 1, -1, -1):
		var b := s.enemy_shots[i]
		var p := Vector2(b.x, b.y)
		if p.distance_to(me) < RADIUS + b.r:
			s.enemy_shots.remove_at(i)
			_send_back(s, p)
			struck = p
			struck_t = 0.2
			d.count()
			d.happened.emit(&"block", p)


## Torna verso il nemico più vicino; se non ce n'è, dritto in alto.
func _send_back(s: Sim, from: Vector2) -> void:
	var to := from + Vector2.UP * 100.0
	var best := INF
	for e in Arsenal.targets(s):
		var d := from.distance_to(Vector2(e.x, e.y))
		if e.y < from.y + 40.0 and d < best:
			best = d
			to = Vector2(e.x, e.y)
	var v := (to - from).normalized() * BACK
	var b := Shot.new(from.x, from.y, v.x, v.y, 5.0)
	b.damage = RETURN * s.hide
	b.by = guard
	b.from_y = from.y
	b.back = true
	s.player_shots.append(b)


func guns(who: int) -> float:
	return 0.0 if who == guard else 2.3


## Lo scudo sta davanti a chi spara.
func wish(s: Sim, d: Duo, who: int) -> Vector2:
	return d.at(s, 1 - who) + Vector2(0.0, -40.0) if who == guard else Vector2.INF
