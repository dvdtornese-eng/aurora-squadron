class_name Filler
extends RefCounted
## Il riempitivo della campagna: nessuno resta a guardare il mare. Quando il cielo è vuoto da un po' e il copione non porta nessuno a breve, entra
## una squadriglia leggera di aerei già conosciuti. Arriva solo a chi ha ripulito il campo in fretta e, come le riserve, non conta negli ordini.
##
## I silenzi voluti restano: l'azione `lull`, le corse, il respiro dopo una svolta e gli ultimi secondi prima dell'allarme o del traguardo.

## Secondi di cielo vuoto prima di chiamare qualcuno, e quanto deve essere lontano il prossimo ingresso.
const PATIENCE := 0.6
const AHEAD := 0.9
## Secondi in cui chi è stato chiamato arriva in vista, e respiro alla fine di una svolta.
const ARRIVAL := 1.3
const BREATH := 2.0
## Secondi finali lasciati liberi.
const ENDING := 4.0

## Da quanto il cielo è vuoto. Sotto zero: qualcuno sta arrivando, oppure si respira.
var quiet := 0.0
## Quante squadriglie ha chiamato.
var calls := 0
var _seed: int
var _cue := 0
var _twist := &""
var _lull := false
var _cast: Dictionary[StringName, StringName] = {}


func _init(seed_number: int) -> void:
	_seed = seed_number * 6151 + 29


func step(s: Sim, dt: float) -> void:
	if s.sortie == null or s.phase != Sim.Phase.RUN or not s.playing:
		return
	_follow(s)
	if _cast.is_empty() or _lull or s.twist.kind == Twist.RUSH or anyone(s):
		quiet = minf(quiet, 0.0)
		return
	quiet += dt
	if quiet < PATIENCE or _seconds_to(s, 1.0) < ENDING or _seconds_to(s, _next_arrival(s)) < AHEAD:
		return
	quiet = -ARRIVAL
	Spawner.run_cue(s, _squadron(s))
	calls += 1


## Tiene d'occhio il copione: chi è appena entrato, che azione è, se una svolta è finita.
func _follow(s: Sim) -> void:
	while _cue < s.next_cue:
		var c := s.script_cues[_cue]
		_cue += 1
		_cast = c.cast
		if c.beat != &"twist" and c.beat != &"reserve":
			_lull = c.beat == &"lull"
	if _twist != s.twist.kind:
		_twist = s.twist.kind
		if _twist == &"":
			quiet = -BREATH


## Vero se c'è qualcuno in campo o sul punto di entrare.
func anyone(s: Sim) -> bool:
	for list: Array[Enemy] in [s.air, s.ground]:
		for e in list:
			if not e.dead and not e.gone and e.y > -50.0 and e.y < s.field_h and e.x > -30.0 and e.x < K.W + 30.0:
				return true
	return false


## Il punto del quadro, da 0 a 1, dove entra il prossimo.
func _next_arrival(s: Sim) -> float:
	for i in range(s.next_cue, s.script_cues.size()):
		var c := s.script_cues[i]
		if c.action != &"coins" and (c.action != &"twist" or c.arg == Twist.ACE) and Pacer.enters(s.grade, c):
			return c.at
	return 1.0


func _seconds_to(s: Sim, at: float) -> float:
	return (at - s.progress()) * s.stage_length / maxf(1.0, s.speed)


func _squadron(s: Sim) -> Screenplay.Cue:
	var c := Screenplay.Cue.new()
	c.at = s.progress()
	c.order = calls
	c.beat = &"filler"
	c.rng_seed = _seed + calls * 977
	c.cast = _cast
	c.action = &"formation"
	c.arg = Screenplay.MINI_PATHS[(_seed + calls) % Screenplay.MINI_PATHS.size()]
	c.arg2 = roundi(lerpf(5.0, 7.0, Campaign.ramp(s.grade)))
	return c
