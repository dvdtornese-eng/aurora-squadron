class_name TentacleAI
extends RefCounted
## I tentacoli del Kraken. Prima si vede l'ombra sott'acqua con le bolle, poi il braccio si alza, si carica verso il punto dove si trova
## il giocatore (cerchio rosso), frusta lì e torna sotto. Chi si sposta in tempo non viene preso; chi gli spara lo taglia.
## Il disegno e il danno usano la stessa spina (`Enemy.spine`): quello che si vede è quello che colpisce.

enum State { WARN, RISE, AIM, STRIKE, HOLD, SINK }

## Secondi di ogni momento, nell'ordine di `State`.
const TIMES: Array[float] = [1.15, 0.45, 0.4, 0.22, 0.55, 0.6]
const POINTS := 18
## Mezza larghezza alla base e in punta.
const WIDTH := 17.0
const TIP := 3.0
## Fin dove arriva la frustata, dalla base.
const REACH := 230.0
## Il punto della spina dove mirano i razzi e scoppiano le bombe.
const HEART := 10


static func step(s: Sim, e: Enemy, dt: float) -> void:
	e.stance_t += dt
	# la base sta nel mare, che scorre sotto
	e.root.y += s.speed * dt
	if e.stance_t >= TIMES[e.stance]:
		e.stance_t = 0.0
		if e.stance == State.SINK:
			e.gone = true
			return
		e.stance += 1
		if e.stance == State.RISE:      # il bersaglio si fissa qui: resta un secondo per spostarsi
			e.to = e.root + (Vector2(s.player.x, s.player.y) - e.root).limit_length(REACH)
			e.phase = 1.0 if e.to.x >= e.root.x else -1.0
	e.under = e.stance == State.WARN or (e.stance == State.SINK and e.stance_t > TIMES[State.SINK] * 0.5)
	shape(e)
	if s.playing and not e.dead and s.inv <= 0.0 and dangerous(e) \
			and touches(e, Vector2(s.player.x, s.player.y), s.pilot.hit_radius - 2.0, 4):
		Combat.hurt_player(s)


## Vero quando il braccio è fuori dall'acqua e fa male.
static func dangerous(e: Enemy) -> bool:
	return e.stance == State.AIM or e.stance == State.STRIKE or e.stance == State.HOLD


## Mezza larghezza nel punto `i` della spina.
static func width(i: int) -> float:
	return lerpf(WIDTH, TIP, pow(i / float(POINTS - 1), 0.85))


## Il punto tocca il braccio, dal nodo `first` in su, con `pad` di margine?
static func touches(e: Enemy, at: Vector2, pad: float, first := 2) -> bool:
	for i in range(first, e.spine.size() - 1):
		var near := Geometry2D.get_closest_point_to_segment(at, e.spine[i], e.spine[i + 1])
		if near.distance_to(at) < width(i) + pad:
			return true
	return false


## La spina del braccio in questo istante, e il punto che si può centrare (`x`, `y`).
static func shape(e: Enemy) -> void:
	var side := e.phase
	var k := clampf(e.stance_t / TIMES[e.stance], 0.0, 1.0)
	var toward := (e.to - e.root).normalized() if e.to != e.root else Vector2.UP
	var up := e.root + Vector2(-side * 26.0, -96.0)      # il braccio alzato, piegato all'indietro rispetto al bersaglio
	var tip := e.root
	var bow := 0.0      # quanto si gonfia di lato
	var curl := 0.0     # quanto è arricciata la punta
	var grown := 1.0
	match e.stance:
		State.WARN:
			tip = up
			grown = 0.0
		State.RISE:
			grown = smoothstep(0.0, 1.0, k)
			tip = up
			bow = 34.0
			curl = 1.0
		State.AIM:
			tip = up - toward * 14.0 * k + Vector2(sin(e.stance_t * 22.0) * 3.0, 0.0)
			bow = 34.0 + 12.0 * k
			curl = 1.0
		State.STRIKE:
			var w := k * k
			tip = (up - toward * 14.0).lerp(e.to, w)
			bow = lerpf(46.0, -22.0, w)
			curl = 1.0 - w
		State.HOLD:
			tip = e.to + Vector2(sin(e.stance_t * 9.0) * 4.0, cos(e.stance_t * 7.0) * 3.0)
			bow = -22.0
			curl = 0.15
		State.SINK:
			var w := smoothstep(0.0, 1.0, k)
			tip = e.to.lerp(e.root, w)
			bow = lerpf(-22.0, 26.0, w)
			curl = w
			grown = 1.0 - w * 0.85
	var way := tip - e.root
	var mid := e.root + way * 0.5 + way.orthogonal().normalized() * bow * side
	var pts := PackedVector2Array()
	pts.resize(POINTS)
	for i in POINTS:
		var u := i / float(POINTS - 1) * grown
		var p := e.root.lerp(mid, u).lerp(mid.lerp(tip, u), u)
		pts[i] = p + way.orthogonal().normalized() * sin(u * 9.0 - e.t * 7.0) * 4.0 * u
	# la punta si arriccia: ogni nodo dell'ultimo terzo gira un poco di più
	var from := int(POINTS * 0.62)
	var turn := 0.0
	var last := pts[from]
	for i in range(from + 1, POINTS):
		var seg := pts[i] - last
		last = pts[i]
		turn += 0.36 * curl * side
		pts[i] = pts[i - 1] + seg.rotated(turn)
	e.t += 1.0 / 60.0
	e.spine = pts
	e.x = pts[HEART].x
	e.y = pts[HEART].y
