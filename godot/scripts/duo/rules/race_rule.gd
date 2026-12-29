class_name RaceRule
extends DuoRule
## TREASURE RACE: ognuno ha la sua borsa. Chi è indietro guadagna doppio, chi è avanti porta la corona. Ogni tanto passa un corriere d'oro.

## Con quante monete di distacco chi insegue guadagna doppio.
const BEHIND := 4
const COURIER_EVERY := 11.0
const PURSE := 14

## Chi ha la corona: nessuno finché si è pari.
var king := Duo.BOTH
var couriers: Array[Enemy] = []
var _wait := 6.0


func step(s: Sim, d: Duo, dt: float) -> void:
	var lead := d.coins[Duo.ONE] - d.coins[Duo.TWO]
	var now := king if absi(lead) < 2 else Duo.ONE if lead > 0 else Duo.TWO
	if now != king:
		king = now
		var p := d.at(s, king)
		s.pop(p.x, p.y - 44.0, "%s TAKES THE CROWN" % Duo.NAMES[king], Duo.TINTS[king], 15, 1.3)
		d.happened.emit(&"crown", p)
	couriers = couriers.filter(func(e: Enemy) -> bool: return not e.dead and not e.gone)
	_wait -= dt
	if _wait <= 0.0 and s.phase == Sim.Phase.RUN and s.progress() < 0.93:
		_wait = COURIER_EVERY
		_send(s)


func _send(s: Sim) -> void:
	var e := Spawner.new_enemy(Enemy.Kind.FIGHTER, &"viper" if s.cast.has(&"viper") else &"raptor", 9.0 + s.level * 2.0, 17.0, 400)
	e.x = 60.0 + s.rng.randf() * (K.W - 120.0)
	e.y = -30.0
	e.v0 = 82.0
	e.cd = 2.5
	e.purse = PURSE
	s.add_air(e)
	couriers.append(e)


func coin(d: Duo, who: int) -> int:
	var n := 2 if d.coins[1 - who] - d.coins[who] >= BEHIND else 1
	d.count(n)
	return n


func behind(d: Duo) -> int:
	if absi(d.coins[0] - d.coins[1]) < BEHIND:
		return Duo.BOTH
	return Duo.ONE if d.coins[0] < d.coins[1] else Duo.TWO


## La moneta più comoda, lasciando all'altro quelle che gli stanno più vicine.
func wish(s: Sim, d: Duo, who: int) -> Vector2:
	var me := d.at(s, who)
	var you := d.at(s, 1 - who)
	var best := Vector2.INF
	for c in s.coins:
		var p := Vector2(c.x, c.y)
		if c.y > 170.0 and c.y < s.field_h - 40.0 and me.distance_to(p) < you.distance_to(p) + 30.0 \
				and (not best.is_finite() or me.distance_to(p) < me.distance_to(best)):
			best = p
	return best
