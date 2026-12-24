class_name Species
extends RefCounted
## Come volano, camminano e sparano gli attori dei capitoli 2, 3 e 4. Ognuno prende la parte di un nemico di prima (Roster) e ne
## rispetta il peso nel copione: quanti colpi manda e quanta vita ha restano vicini a quelli della parte. Cambia il modo.
## Ogni manovra ha inerzia, e quelle pericolose si annunciano: chi carica si ferma prima, chi spara forte si illumina (`Enemy.charge`).

const Kind := Enemy.Kind
## Mezzo lato del riquadro di collisione, secondo il disegno.
const RADIUS: Dictionary[StringName, float] = {
	&"hornet": 12.0, &"raptor": 14.0, &"hornet_mk2": 12.0, &"raptor_mk2": 14.0, &"wasp": 13.0, &"gunship": 18.0,
	&"spore": 11.0, &"stinger": 14.0, &"serpent": 13.0, &"manta": 15.0, &"crawler": 15.0, &"maw": 31.0, &"bloom": 14.0,
	&"drone": 13.0, &"gyro": 17.0, &"razor": 13.0, &"walker": 15.0, &"pylon": 14.0, &"gyro_heavy": 21.0, &"foundry": 34.0, &"skimmer": 14.0,
 &"sloop": 15.0, &"galleon": 27.0, &"wisp": 10.0, &"saucer": 15.0, &"lance": 11.0, &"strider": 14.0, &"orbiter": 17.0, &"obelisk": 14.0, &"reaver": 34.0,
}
## Chi non ha un muso: non gira mai verso dove va.
const ROUND: Array[StringName] = [&"spore", &"wisp", &"saucer", &"orbiter"]
## Chi resta sospeso guarda il giocatore e si inclina da dove si sposta.
const HOVER: Array[StringName] = [&"gunship", &"drone", &"gyro", &"gyro_heavy", &"foundry"]
## Colpi delle squadriglie: velocità rispetto a quella di base e raggio.
const SQUAD_SHOT := {&"spore": Vector2(0.62, 5.0), &"wisp": Vector2(1.05, 3.5)}
const MAX_BROOD := 4


static func dress(e: Enemy) -> void:
	e.r = RADIUS.get(e.id, e.r)
	match e.id:
		&"stinger":
			e.target_y = 84.0 + e.phase * 12.0
		&"saucer":
			e.x0 = e.x
			e.target_y = 70.0
		&"lance":
			e.target_y = 78.0 + absf(e.x - K.W / 2.0) * 0.25
		&"foundry":
			e.target_y = 112.0
			e.stay = 9.0
		&"serpent":
			e.sway *= 1.25


# ================= aria =================

## Posto di un aereo di squadriglia: la rotta è quella della formazione, il modo di percorrerla è suo.
static func path(e: Enemy, t: float) -> Vector2:
	match e.id:
		&"spore":      # un seme portato dal vento
			var i := e.form_index * 1.3
			return Flight.path_position(e, t) + Vector2(sin(t * 1.7 + i) * 9.0, sin(t * 2.3 + i) * 6.0)
		&"drone":      # scatti e frenate, tutti insieme
			return Flight.path_position(e, t + 0.27 * sin(t * 2.6))
		&"wisp":
			var a := t * 4.4 + e.form_index * 1.1
			return Flight.path_position(e, t) + Vector2(cos(a), sin(a)) * 10.0
	return Flight.path_position(e, t)


## Vero se questo attore ha pensato da solo a volo e fuoco.
static func fly(s: Sim, e: Enemy, dt: float) -> bool:
	match e.id:
		&"stinger": _sting(s, e, dt)
		&"razor": _slash(s, e, dt)
		&"saucer": _hop(s, e, dt)
		&"drone", &"wisp": _buzz(s, e, dt)
		&"manta": _glide(s, e, dt)
		&"lance": _pierce(s, e, dt)
		&"gyro", &"gyro_heavy": _strafe(s, e, dt)
		&"orbiter": _orbit(s, e, dt)
		&"maw": _flap(s, e, dt)
		&"foundry": _build(s, e, dt)
		&"reaver": _loom(s, e, dt)
		_: return false
	e.t += dt
	e.stance_t += dt
	if e.y > s.field_h + 60.0 or e.t > 1.5 and (e.x < -K.FOE_OUT or e.x > K.W + K.FOE_OUT or e.y < -90.0):
		e.gone = true
	return true


## Vero se il muso e l'inclinazione non vengono dalla rotta.
static func attitude(s: Sim, e: Enemy, dt: float) -> bool:
	if e.id in ROUND:
		e.heading = PI / 2.0
	elif e.id in HOVER:
		var to := PI / 2.0 if e.id == &"foundry" else clampf(_aim(s, e), PI / 2.0 - 0.7, PI / 2.0 + 0.7)
		e.heading = to if is_nan(e.heading) else K.lerp_ang(e.heading, to, 1.0 - exp(-dt * 2.6))
		if not is_nan(e.prev_x) and dt > 0.0:
			var side := (e.x - e.prev_x) / dt
			e.bank = lerpf(e.bank, clampf(-side / 210.0, -0.4, 0.4), 1.0 - exp(-dt * 4.0))
	elif e.id == &"stinger" and e.stance == 1 or e.id == &"lance" and e.stance < 2:
		e.heading = PI / 2.0 if is_nan(e.heading) else K.lerp_ang(e.heading, _aim(s, e), 1.0 - exp(-dt * 7.0))
		e.bank = lerpf(e.bank, 0.0, 1.0 - exp(-dt * 5.0))
	else:
		return false
	e.prev_x = e.x
	e.prev_y = e.y
	return true


static func _aim(s: Sim, e: Enemy) -> float:
	return atan2(s.player.y - e.y, s.player.x - e.x)


static func _go(e: Enemy, stance: int) -> void:
	e.stance = stance
	e.stance_t = 0.0


## La velocità insegue quella voluta con una certa prontezza: niente cambia direzione di colpo.
static func _push(e: Enemy, vx: float, vy: float, quick: float, dt: float) -> void:
	var k := 1.0 - exp(-dt * quick)
	e.vx += (vx - e.vx) * k
	e.vy += (vy - e.vy) * k
	e.x += e.vx * dt
	e.y += e.vy * dt


static func _shoot(s: Sim, e: Enemy, at: Vector2, angle: float, speed: float, r := 4.0) -> void:
	s.add_enemy_shot(at.x, at.y, cos(angle) * speed, sin(angle) * speed, r)
	s.enemy_fired.emit(at, angle, e)


static func _may_fire(s: Sim, e: Enemy, low := 0.6) -> bool:
	return s.enemies_may_fire and e.y > 24.0 and e.y < K.H * low


## Vespa: scende ondeggiando, si ferma a ronzare con il pungiglione puntato, poi si lancia dritta.
static func _sting(s: Sim, e: Enemy, dt: float) -> void:
	match e.stance:
		0:
			_push(e, cos(e.t * 3.1 + e.phase) * 52.0, e.v0, 6.0, dt)
			if e.y >= e.target_y:
				_go(e, 1)
		1:
			_push(e, sin(e.t * 9.0) * 14.0, cos(e.t * 7.0) * 10.0 - (26.0 if e.stance_t > 0.6 else 0.0), 7.0, dt)
			e.charge = clampf(e.stance_t / 0.9, 0.0, 1.0)
			if e.stance_t > 0.9:
				if _may_fire(s, e):
					s.aimed_shot(e, e.x, e.y + 10.0, s.shot_speed * 0.95)
				e.aim = clampf(_aim(s, e), PI / 2.0 - 0.9, PI / 2.0 + 0.9)
				_go(e, 2)
		_:
			var v := e.v0 + 130.0
			_push(e, cos(e.aim) * v, sin(e.aim) * v, 5.0, dt)


## Drone a reazione: taglia il campo a zig zag e spara dove va, non dove si trova il giocatore.
static func _slash(s: Sim, e: Enemy, dt: float) -> void:
	if e.t == 0.0:
		e.aim = PI / 2.0
		e.turn_to = PI / 2.0 + (0.7 if e.x > K.W / 2.0 else -0.7)
	if e.stance_t > 0.85 or e.x < 34.0 and e.turn_to > PI / 2.0 or e.x > K.W - 34.0 and e.turn_to < PI / 2.0:
		e.turn_to = PI - e.turn_to
		_go(e, 0)
	e.aim = K.lerp_ang(e.aim, e.turn_to, 1.0 - exp(-dt * 7.0))
	var v := e.v0 * 1.3
	e.x += cos(e.aim) * v * dt
	e.y += sin(e.aim) * v * dt
	e.cd -= dt
	if e.cd <= 0.0 and _may_fire(s, e, 0.55):
		e.cd = 2.0 * s.fire_pause
		for side: float in [-4.0, 4.0]:
			_shoot(s, e, Vector2(e.x + side, e.y + 12.0), e.aim, s.shot_speed * 1.15)


## Disco: scatta da un punto all'altro, si ferma, spara e scatta di nuovo.
static func _hop(s: Sim, e: Enemy, dt: float) -> void:
	const W := 8.0
	e.vx += ((e.x0 - e.x) * W * W - 2.0 * W * e.vx) * dt
	e.vy += ((e.target_y - e.y) * W * W - 2.0 * W * e.vy) * dt
	e.x += e.vx * dt
	e.y += e.vy * dt
	if e.volley < e.stance and e.stance_t > 0.62:
		e.volley = e.stance
		if _may_fire(s, e, 0.55) and e.stance % 2 == 1:
			s.aimed_shot(e, e.x, e.y + 8.0, s.shot_speed)
	if e.stance_t > lerpf(1.25, 0.95, minf(1.0, s.difficulty)):
		var far := 60.0 + 70.0 * fmod(e.luck * 5.3 + e.stance * 0.618, 1.0)
		var side := 1.0 if fmod(e.luck * 3.7 + e.stance * 0.382, 1.0) < 0.5 else -1.0
		if e.x0 + side * far < 30.0 or e.x0 + side * far > K.W - 30.0:
			side = -side
		e.x0 += side * far
		e.target_y += 62.0 if e.stance < 5 else 150.0
		_go(e, e.stance + 1)


## Drone uscito da una fabbrica: scende a scatti e si sposta piano sopra il giocatore.
static func _buzz(s: Sim, e: Enemy, dt: float) -> void:
	_push(e, clampf((s.player.x - e.x) * 0.9, -60.0, 60.0) + cos(e.t * 2.2 + e.phase) * 34.0, e.v0 * (1.0 + 0.7 * sin(e.t * 2.6 + e.phase)), 3.2, dt)
	e.cd -= dt
	if e.cd <= 0.0 and _may_fire(s, e, 0.5):
		e.cd = 2.4 * s.fire_pause
		s.aimed_shot(e, e.x, e.y + 10.0, s.shot_speed * 0.9)


## Razza: plana in una curva larga verso il giocatore e gli passa accanto accelerando. Non spara.
static func _glide(s: Sim, e: Enemy, dt: float) -> void:
	if e.t == 0.0:
		e.aim = PI / 2.0 + (0.8 if e.x < K.W / 2.0 else -0.8)
	if e.y < K.H * 0.5:
		var want := clampf(_aim(s, e), PI / 2.0 - 1.1, PI / 2.0 + 1.1)
		e.aim += clampf(K.ang_diff(e.aim, want), -1.15 * dt, 1.15 * dt)
	var v := e.v0 * (0.85 + 0.9 * smoothstep(0.3, 2.2, e.t)) * (1.0 + 0.12 * sin(e.t * 5.0))
	e.x += cos(e.aim) * v * dt
	e.y += sin(e.aim) * v * dt


## Lancia: si ferma in alto, prende la mira, poi parte come un dardo. Negli ultimi istanti la mira è bloccata.
static func _pierce(s: Sim, e: Enemy, dt: float) -> void:
	match e.stance:
		0:
			_push(e, 0.0, maxf(30.0, (e.target_y - e.y) * 4.0), 8.0, dt)
			if e.y > e.target_y - 8.0:
				_go(e, 1)
		1:
			_push(e, 0.0, -14.0, 5.0, dt)
			e.charge = clampf(e.stance_t / 0.95, 0.0, 1.0)
			if e.stance_t < 0.7:
				e.aim = clampf(_aim(s, e), PI / 2.0 - 1.0, PI / 2.0 + 1.0)
			if e.stance_t > 0.95:
				_go(e, 2)
		_:
			var v := e.v0 + 250.0
			_push(e, cos(e.aim) * v, sin(e.aim) * v, 9.0, dt)


## Elicottero robot: si tiene di fronte al giocatore, sempre un po' in ritardo, e spara dove punta il muso.
static func _strafe(s: Sim, e: Enemy, dt: float) -> void:
	var slow := 0.62 if e.heavy else 1.0
	if e.t > e.stay:
		_push(e, signf(e.x - K.W / 2.0) * 60.0, 120.0, 1.6, dt)
	else:
		var want := clampf(s.player.x + cos(e.t * 0.8 + e.phase) * 74.0, 44.0, K.W - 44.0) - e.x
		var up := 76.0 if e.y < e.target_y - 30.0 else (e.target_y - e.y) * 1.4 + sin(e.t * 1.3 + e.phase) * 14.0
		_push(e, clampf(want * 1.5, -96.0, 96.0) * slow, up, 2.0 * slow, dt)
	if not _may_fire(s, e):
		return
	e.cd -= dt
	if e.cd <= 0.0:
		e.cd = 2.3 * s.fire_pause
		e.burst = 5 if e.heavy else 3
		e.burst_t = 0.0
	if e.burst > 0:
		e.burst_t -= dt
		if e.burst_t <= 0.0:
			e.burst_t = 0.13
			e.burst -= 1
			var nose := Vector2(e.x, e.y) + Vector2.from_angle(e.heading) * e.r
			for spread: float in ([-0.25, 0.0, 0.25] if e.heavy else [0.0]):
				_shoot(s, e, nose, e.heading + spread, s.shot_speed)


## Sfera con gli anelli: scivola in larghe ellissi e lascia una girandola di colpi lenti.
static func _orbit(s: Sim, e: Enemy, dt: float) -> void:
	var leaving := e.t > e.stay
	var cx := K.W / 2.0 + cos(e.t * 0.62 + e.phase) * 104.0
	var cy := e.target_y + sin(e.t * 1.24 + e.phase) * 34.0
	_push(e, (cx - e.x) * 1.3, 95.0 if leaving else (60.0 if e.y < e.target_y - 60.0 else (cy - e.y) * 1.3), 2.4, dt)
	if not _may_fire(s, e):
		return
	e.cd -= dt
	e.charge = clampf(1.0 - e.cd / 0.7, 0.0, 1.0) if e.burst == 0 else 1.0
	if e.cd <= 0.0 and e.burst == 0:
		e.cd = 3.3 * s.fire_pause
		e.burst = 6 if e.heavy else 3
		e.burst_t = 0.0
		e.volley += 1
	if e.burst > 0:
		e.burst_t -= dt
		if e.burst_t <= 0.0:
			e.burst_t = 0.16
			e.burst -= 1
			var a := e.burst * 0.42 * (1.0 if e.volley % 2 == 0 else -1.0) + e.phase
			for i in 3:
				_shoot(s, e, Vector2(e.x, e.y), a + i * TAU / 3.0, s.shot_speed * 0.62)


## Bestia alata: ogni colpo d'ala la tira su e poi la lascia cadere. Sputa tre grumi lenti, ogni tanto un anello.
static func _flap(s: Sim, e: Enemy, dt: float) -> void:
	var beat := sin(TAU * 0.9 * e.t)
	_push(e, cos(e.t * 0.55 + e.phase) * 30.0 + (K.W / 2.0 - e.x) * 0.12, e.v0 * (1.0 + 0.55 * beat), 5.0, dt)
	e.cd -= dt
	if e.cd > 0.0 or not _may_fire(s, e):
		return
	e.cd = 1.5 * s.fire_pause
	e.volley += 1
	for spread: float in [-0.3, 0.0, 0.3]:
		s.aimed_shot(e, e.x, e.y + 34.0, s.shot_speed * 0.72, 5.5, spread)
	if e.volley % 3 == 0:
		_ring(s, e, 8, 90.0)


static func _ring(s: Sim, e: Enemy, n: int, speed: float) -> void:
	for i in n:
		var a := i * TAU / n + e.volley * 0.3
		s.add_enemy_shot(e.x, e.y, cos(a) * speed, sin(a) * speed, 4.0)


## Fabbrica volante: si ferma in alto e sforna droni finché non è ora di andarsene.
static func _build(s: Sim, e: Enemy, dt: float) -> void:
	var leaving := e.t > e.stay
	_push(e, cos(e.t * 0.5 + e.phase) * 26.0 + (K.W / 2.0 - e.x) * 0.2, 52.0 if leaving else clampf((e.target_y - e.y) * 1.2, -30.0, 62.0), 1.6, dt)
	if not _may_fire(s, e):
		return
	e.cd -= dt
	e.charge = clampf(1.0 - e.cd / 0.6, 0.0, 1.0)
	if e.cd > 0.0:
		return
	e.cd = 1.7 * s.fire_pause
	e.volley += 1
	if e.volley % 2 == 1 and brood(s, &"drone") < MAX_BROOD:
		hatch(s, &"drone", 1, e.x, e.y, 74.0, e.volley * 1.9)
		return
	for ox: float in [-24.0, 24.0]:
		s.aimed_shot(e, e.x + ox, e.y + 22.0, s.shot_speed * 0.9, 5.0)


## Quanti figli di fabbriche e boss sono in volo.
static func brood(s: Sim, id: StringName) -> int:
	var n := 0
	for e in s.air:
		if e.id == id and e.from_carrier:
			n += 1
	return n


## Un nemico che esce da un altro, invece di arrivare dal bordo.
static func hatch(s: Sim, id: StringName, hp: float, x: float, y: float, v: float, phase: float) -> Enemy:
	var e := Spawner.new_enemy(Kind.JET, id, hp, 12.0, 60)
	e.x = clampf(x, 20.0, K.W - 20.0)
	e.y = y
	e.v0 = v
	e.phase = fmod(phase, TAU)
	e.cd = 1.1
	e.from_carrier = true
	e.luck = fmod(phase * 0.618, 1.0)
	s.add_air(e)
	return e


## Incrociatore alieno: pesante, scivola di traverso e apre a ventaglio una mezzaluna di colpi con un varco al centro.
static func _loom(s: Sim, e: Enemy, dt: float) -> void:
	_push(e, cos(e.t * 0.7 + e.phase) * 62.0 + (K.W / 2.0 - e.x) * 0.25, e.v0 * 0.9, 1.3, dt)
	e.cd -= dt
	if e.cd > 0.0 or not _may_fire(s, e):
		return
	e.cd = 1.4 * s.fire_pause
	e.volley += 1
	for ox: float in [-30.0, 30.0]:
		s.aimed_shot(e, e.x + ox, e.y + 20.0, s.shot_speed * 0.9, 5.0)
	if e.volley % 3 == 0:
		for i in range(-4, 5):
			if absi(i) > 1:
				s.add_enemy_shot(e.x, e.y + 10.0, sin(i * 0.24) * s.shot_speed * 0.7, cos(i * 0.24) * s.shot_speed * 0.7, 4.0)


# ================= terra e mare =================

## Passo di chi cammina, rispetto a quello di un carro: il granchio corre e si ferma, il treppiede avanza a falcate.
static func pace(s: Sim, e: Enemy) -> float:
	match e.id:
		&"crawler":
			return 1.9 if fmod(s.time + e.luck * 9.0, 2.4) < 1.3 else 0.0
		&"strider":
			return 1.0 + 0.8 * sin(s.time * 3.4 + e.luck * 9.0)
	return 1.0


## Il serpente nuota a pelo d'acqua e si immerge: sotto non lo si colpisce e non sputa.
static func dive(e: Enemy) -> void:
	var u := fmod(e.t + e.phase, 6.4)
	e.under = u < 1.7
	e.rise = 0.0 if e.under else minf(1.0, (u - 1.7) / 0.55) * (1.0 - clampf((u - 5.9) / 0.5, 0.0, 1.0))


## Vero se questo attore ha pensato da solo al fuoco. `in_range` dice se può sparare in questo momento.
static func shoot(s: Sim, e: Enemy, dt: float, in_range: bool) -> bool:
	match e.id:
		&"serpent":
			e.cd -= dt
			if e.cd <= 0.0 and in_range and e.rise >= 1.0:
				e.cd = 2.2 * s.fire_pause
				e.volley += 1
				for spread: float in [-0.24, 0.0, 0.24]:
					s.aimed_shot(e, e.x + cos(e.dir) * 14.0, e.y + sin(e.dir) * 14.0, s.shot_speed * 0.85, 4.5, spread)
		&"bloom":
			if _charged(s, e, dt, in_range, 2.3, 0.6):
				for spread: float in [-0.3, 0.0, 0.3]:
					_shoot(s, e, _muzzle(e, 12.0), e.aim + spread, s.shot_speed * 0.8, 5.0)
		&"obelisk":
			# dorme finché non gli si vola vicino
			var near := in_range and Vector2(e.x, e.y).distance_to(Vector2(s.player.x, s.player.y)) < 330.0
			if _charged(s, e, dt, near, 2.9, 0.8):
				for i in range(-2, 3):
					_shoot(s, e, _muzzle(e, 10.0), e.aim + i * 0.3, s.shot_speed * 0.72)
		&"pylon":
			if _charged(s, e, dt, in_range, 2.7, 0.8):
				e.burst = 4
				e.burst_t = 0.0
				e.turn_to = e.aim
			if e.burst > 0:
				e.aim = e.turn_to
				e.burst_t -= dt
				if e.burst_t <= 0.0:
					e.burst_t = 0.07
					e.burst -= 1
					_shoot(s, e, _muzzle(e, 16.0), e.aim, s.shot_speed * 1.55, 3.5)
		_:
			return false
	return true


static func _muzzle(e: Enemy, reach: float) -> Vector2:
	return Vector2(e.x, e.y) + Vector2.from_angle(e.aim) * reach


## Vero nell'istante in cui il colpo è carico. Prima di sparare si illumina per `warn` secondi.
static func _charged(s: Sim, e: Enemy, dt: float, in_range: bool, every: float, warn: float) -> bool:
	if e.cd > warn or in_range:
		e.cd -= dt
	elif e.cd < warn:
		e.cd = minf(warn, e.cd + dt)      # il bersaglio si è allontanato: si spegne
	e.charge = clampf(1.0 - e.cd / warn, 0.0, 1.0)
	if e.cd > 0.0:
		return false
	e.cd = every * s.fire_pause + warn
	e.volley += 1
	return true
