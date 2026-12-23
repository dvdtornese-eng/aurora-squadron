class_name LivingBattleShots
extends RefCounted
## I colpi delle battaglie sullo sfondo: traccianti bassi, palle di cannone, granate, massi, frecce, bombe. Sono righe sottili e
## spente, mai puntini accesi: non si possono scambiare per i colpi nemici o per le monete. All'arrivo chiamano chi li ha sparati.

enum Kind { TRACER, BOLT, BALL, SHELL, ARROW, BOMB }

const MAX := 90


class Round extends RefCounted:
	var kind := 0
	var from: Vector2      ## nel mondo
	var to: Vector2
	var t := 0.0
	var time := 1.0
	var high := 0.0        ## quanto sale l'arco, in unità
	var color: Color
	var hit := Callable()
	var live := false


var _bg: LivingBattle
var _shots: Array[Round] = []


func _init(bg: LivingBattle) -> void:
	_bg = bg


func count() -> int:
	var n := 0
	for s in _shots:
		if s.live:
			n += 1
	return n


## `delay` in secondi: le raffiche partono a scaglioni.
func fire(kind: Kind, from: Vector2, to: Vector2, time: float, color: Color, high := 0.0, hit := Callable(), delay := 0.0) -> void:
	var shot: Round = null
	for s in _shots:
		if not s.live:
			shot = s
			break
	if shot == null:
		if _shots.size() >= MAX:
			return
		shot = Round.new()
		_shots.append(shot)
	shot.live = true
	shot.kind = kind
	shot.from = from
	shot.to = to
	shot.t = -delay
	shot.time = maxf(time, 0.05)
	shot.color = color
	shot.high = high
	shot.hit = hit


func _where(s: Round, k: float) -> Vector2:
	return _bg.at(s.from.lerp(s.to, k)) - Vector2(0.0, s.high * 4.0 * k * (1.0 - k))


func update(delta: float) -> void:
	var lines := _bg.lines
	for s in _shots:
		if not s.live:
			continue
		s.t += delta
		if s.t < 0.0:
			continue
		var k := s.t / s.time
		if k >= 1.0:
			s.live = false
			if s.hit.is_valid():
				s.hit.call(s.to)
				s.hit = Callable()
			continue
		var head := _where(s, k)
		match s.kind:
			Kind.TRACER, Kind.BOLT:
				var tail := _where(s, maxf(0.0, k - (0.13 if s.kind == Kind.TRACER else 0.09)))
				lines.add(tail, tail.lerp(head, 0.5), Color(s.color, s.color.a * 0.4), 1.2 if s.kind == Kind.TRACER else 2.0)
				lines.add(tail.lerp(head, 0.5), head, s.color, 1.2 if s.kind == Kind.TRACER else 2.0)
			Kind.ARROW:
				var back := _where(s, maxf(0.0, k - 0.045))
				lines.add(back, head, s.color, 0.8)
			_:      # corpi scuri con la loro ombra che corre sul suolo
				var lift := 1.0 + sin(k * PI) * s.high / 60.0
				var size := (1.2 if s.kind == Kind.BALL else 1.35 if s.kind == Kind.SHELL else 2.0) * lift
				if s.kind == Kind.BOMB:
					lift = 1.0 - k * 0.5
					size = 2.6 * lift
				var ground := _bg.at(s.from.lerp(s.to, k))
				if s.high > 6.0:
					lines.dot(ground + Vector2(1.5, 2.0), size * 0.9, Color(0.0, 0.02, 0.04, 0.22))
				var behind := _where(s, maxf(0.0, k - 0.05))
				lines.add(behind, head, Color(0.09, 0.09, 0.10, 0.35), size * 1.1)
				lines.dot(head, size, Color(0.10, 0.10, 0.11, 0.95))
				lines.dot(head - Vector2(0.3, 0.35) * size, size * 0.45, Color(0.42, 0.42, 0.45, 0.9))
