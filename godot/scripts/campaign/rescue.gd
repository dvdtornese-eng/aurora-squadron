class_name Rescue
extends RefCounted
## I prigionieri di un quadro: chi resta vicino alla gabbia per il tempo che serve la apre e prende punti.
## Le gabbie non toccano il copione: nemici, tempi e difficoltà dei quadri restano quelli di prima.

## Per quadro, in quale parte della strada verso il boss (da 0 a 1) compare ogni gabbia: nelle pause del copione, lontano dalle
## missioni. La prima è al quadro 2: il primo serve per imparare a volare.
const CAGES: Dictionary[int, Array] = {
	2: [0.53, 0.82],
	4: [0.19, 0.61],
	5: [0.16, 0.71],
	7: [0.27, 0.51],
	8: [0.36, 0.59],
	10: [0.34, 0.55],
}
## Nei voli della campagna lunga che le chiedono: la seconda arriva in tempo per liberarla prima che finisca la strada.
const SORTIE: Array = [0.3, 0.66]
## Quanto vicino deve stare l'aereo, e per quanti secondi.
const RADIUS := 64.0
const HOLD := 1.4
## Allontanandosi si perde piano: al secondo passaggio non si ricomincia da capo.
const LEAK := 0.3
## Punti per ogni prigioniero, da moltiplicare per il grado del quadro.
const REWARD := 750

var captives: Array[Captive] = []
var _at: Array = []
var _next := 0


## Nullo nei quadri senza gabbie e nei voli che hanno un altro obiettivo.
static func of(stage: StageData) -> Rescue:
	if not CAGES.has(stage.number) if stage.sortie == 0 else not Sorties.goal(stage.sortie).has(Sorties.Goal.PRISONERS):
		return null
	var r := Rescue.new()
	r._at = CAGES[stage.number] if stage.sortie == 0 else SORTIE
	return r


func step(s: Sim, dt: float) -> void:
	while s.playing and s.phase == Sim.Phase.RUN and _next < _at.size() and s.progress() >= _at[_next] and s.progress() < 1.0:
		captives.append(_place(s, _next))
		_next += 1
	for i in range(captives.size() - 1, -1, -1):
		_step_captive(s, captives[i], dt)
		if captives[i].y > s.field_h + 60.0:
			var c := captives[i]
			captives.remove_at(i)
			if not c.freed:
				s.prisoners_lost.emit(c)
			s.prisoners_removed.emit(c)


func _step_captive(s: Sim, c: Captive, dt: float) -> void:
	c.t += dt
	c.y = K.H - (c.wy - s.scroll)
	if not c.seen and c.y > 0.0:
		c.seen = true
		s.prisoners_seen.emit(c)
	if c.freed:
		c.freed_t += dt
		return
	var p := s.nearest_plane(Vector2(c.x, c.y))
	c.near = s.playing and c.seen and Vector2(p.x, p.y).distance_to(Vector2(c.x, c.y)) <= RADIUS
	c.charge = clampf(c.charge + dt * (1.0 / HOLD if c.near else -LEAK), 0.0, 1.0)
	if c.charge >= 1.0:
		c.freed = true
		c.near = false
		var won := s.add_points(REWARD * s.level)
		s.pop(c.x, c.y - 30.0, "FREE!", Color("8dffb0"), 16, 1.3)
		s.pop(c.x, c.y - 12.0, "+" + K.fmt_int(won), Color("ffd36b"), 14, 1.3)
		s.prisoners_freed.emit(c)


## Il posto è sempre lo stesso a ogni partita: terra libera, altrimenti mare aperto, lontano dai bordi e dai mezzi già lì.
func _place(s: Sim, index: int) -> Captive:
	var rng := Mulberry.new(s.stage.number * 6113 + s.stage.sortie * 7717 + index * 977 + 5)
	var line := s.spawn_line()
	var fallback: Captive = null
	for attempt in 60:
		var x := 60.0 + rng.randf() * (K.W - 120.0)
		var wy := line + rng.randf() * 120.0
		if s.ground.any(func(e: Enemy) -> bool: return Vector2(e.x, e.wy).distance_to(Vector2(x, wy)) < 44.0):
			continue
		if s.terrain.room_for_vehicle(x, wy) and s.stage.has_land_war():
			return Captive.new(x, wy)
		if fallback == null and s.terrain.open_water(x, wy, 16.0):
			fallback = Captive.new(x, wy, true)
	if fallback != null:
		return fallback
	return Captive.new(K.W / 2.0, line, s.terrain.is_water(K.W / 2.0, line))
