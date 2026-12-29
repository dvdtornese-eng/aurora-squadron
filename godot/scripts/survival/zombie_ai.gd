class_name ZombieAI
extends RefCounted
## Come si muovono gli aerei zombie. Non scappano mai: puntano il giocatore e, se lo mancano, rientrano dall'alto più veloci.

## Secondi per risalire dal mare.
const RISE_TIME := 1.15
## Quanto oltre il bordo in basso si rientra dall'alto: prima che Sim._sweep li tolga.
const WRAP := 34.0
const HASTE := 1.16
const TOP_SPEED := 230.0
## L'urlatore si ferma in alto, urla, poi si butta dritto.
const SCREAM_TIME := 0.75
const PLUNGE := 2.9


static func prepare(s: Sim, e: Enemy) -> void:
	e.aim = PI / 2.0
	e.heading = PI / 2.0
	e.cd = s.rng.randf_range(1.0, 2.4)
	e.stay = 0.0
	match e.id:
		&"shrieker":
			e.target_y = s.rng.randf_range(56.0, 170.0)
		&"spitter":
			e.target_y = s.rng.randf_range(80.0, 180.0)
			e.stay = s.rng.randf_range(8.0, 12.0)


static func step(s: Sim, e: Enemy, dt: float) -> void:
	e.t += dt
	if e.under:
		e.rise = minf(1.0, e.rise + dt / RISE_TIME)
		e.under = e.rise < 1.0
		return
	match e.id:
		&"shrieker":
			_shriek(s, e, dt)
		&"spitter":
			_spit(s, e, dt)
		&"bloater":
			_chase(s, e, dt, 0.35, 0.12)
		&"wraith":
			_chase(s, e, dt, 1.5, 0.0)
		_:
			_chase(s, e, dt, 0.95, 0.3)
			_potshot(s, e, dt)
	e.x = clampf(e.x, 14.0, K.W - 14.0)
	if e.y > s.field_h + WRAP:
		_come_back(s, e)


static func _come_back(s: Sim, e: Enemy) -> void:
	e.v0 = minf(TOP_SPEED, e.v0 * HASTE)
	e.x = s.rng.randf_range(24.0, K.W - 24.0)
	e.y = -34.0
	e.prev_x = NAN
	e.aim = PI / 2.0
	e.heading = PI / 2.0
	e.volley = 0
	e.stay = 0.0


## Gli ultimi rimasti corrono.
static func _hurry(s: Sim) -> float:
	var v := s.survival
	return 1.55 if v != null and v.state == Survival.State.WAVE and v.queue.is_empty() and s.air.size() <= Survival.LAST_ONES else 1.0


## Scende verso il giocatore virando piano (`turn` radianti al secondo) e barcollando. Superato, va dritto fino in fondo.
static func _chase(s: Sim, e: Enemy, dt: float, turn: float, lurch: float) -> void:
	var dy := s.player.y - e.y
	var want := PI / 2.0
	if dy > 24.0:
		# non tutti sullo stesso punto: da lontano ognuno mira un po' di lato
		var aside := sin(e.phase * 5.0) * minf(80.0, dy * 0.3)
		want = clampf(atan2(dy, s.player.x + aside - e.x), PI / 2.0 - 1.0, PI / 2.0 + 1.0)
	e.aim += clampf(want - e.aim, -turn * dt, turn * dt)
	var v := e.v0 * _hurry(s) * (1.0 + lurch * sin(e.t * 2.6 + e.phase))
	e.x += cos(e.aim) * v * dt
	e.y += sin(e.aim) * v * dt


## Dalla quarta ondata a qualcuno restano delle munizioni, e più si va avanti più sono.
static func _potshot(s: Sim, e: Enemy, dt: float) -> void:
	if s.level < 3 or e.luck < maxf(0.45, 0.94 - s.level * 0.045) or not s.enemies_may_fire or e.y < 30.0 or e.y > K.H * 0.5:
		return
	e.cd -= dt
	if e.cd <= 0.0:
		e.cd = 2.6 * s.fire_pause
		s.aimed_shot(e, e.x, e.y + 14.0, s.shot_speed * 0.8)


static func _shriek(s: Sim, e: Enemy, dt: float) -> void:
	if e.volley == 0:      # arriva in quota
		e.y += e.v0 * 1.7 * dt
		e.x += sin(e.t * 3.0 + e.phase) * 40.0 * dt
		if e.y >= e.target_y:
			e.volley = 1
			e.stay = SCREAM_TIME
	elif e.volley == 1:    # si gira verso il giocatore: è il momento di spostarsi
		e.stay -= dt
		var want := clampf(atan2(maxf(40.0, s.player.y - e.y), s.player.x - e.x), PI / 2.0 - 0.8, PI / 2.0 + 0.8)
		e.aim = lerpf(e.aim, want, 1.0 - exp(-dt * 7.0))
		e.y -= 16.0 * dt
		if e.stay <= 0.0:
			e.volley = 2
	else:
		e.x += cos(e.aim) * e.v0 * PLUNGE * dt
		e.y += sin(e.aim) * e.v0 * PLUNGE * dt


static func _spit(s: Sim, e: Enemy, dt: float) -> void:
	if e.stay <= 0.0:
		_chase(s, e, dt, 0.6, 0.0)
		return
	e.stay -= dt
	e.y += (e.target_y - e.y) * (1.0 - exp(-dt * 1.6))
	e.x += cos(e.t * 0.8 + e.phase) * 46.0 * dt + (K.W / 2.0 - e.x) * 0.12 * dt
	if not s.enemies_may_fire or e.y < 20.0:
		return
	e.cd -= dt
	if e.cd <= 0.0:
		e.cd = 2.1 * s.fire_pause
		s.aimed_shot(e, e.x, e.y + 22.0, s.shot_speed * 0.72, 8.0)
		for spread: float in [-0.22, 0.22]:
			s.aimed_shot(e, e.x, e.y + 20.0, s.shot_speed * 0.62, 4.0, spread)
