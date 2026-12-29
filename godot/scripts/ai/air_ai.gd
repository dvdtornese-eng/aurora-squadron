class_name AirAI
extends RefCounted
## Decisioni degli aerei nemici: rotta, ritmo di fuoco, contatto con il giocatore.

const Kind := Enemy.Kind
## Distanza a cui un assalitore sgancia.
const TORPEDO_RANGE := 150.0
## Quanto sotto il centro dell'aereo si stacca il siluro.
const RELEASE := 10.0
const BOMB_RANGE := 78.0


static func step(s: Sim, dt: float) -> void:
	for e in s.air:
		s.shooter = e
		s.look_for_prey(e)
		if e.kind == Kind.TENTACLE:      # si muove e colpisce da sé: il suo contatto è tutto il braccio
			TentacleAI.step(s, e, dt)
			continue
		match e.kind:
			_ when e.ace:
				_ace(s, e, dt)
			Kind.PROP:
				if not _squad(s, e, dt):
					continue
			Kind.HELI:
				if not Species.fly(s, e, dt):
					_floatplane(s, e, dt)
			Kind.ROCK:
				_rock(e, dt, s.field_h)
			Kind.ZOMBIE:
				ZombieAI.step(s, e, dt)
			_:
				if e.payload > 0 or e.prey != null:
					_raider(s, e, dt)
				elif not Species.fly(s, e, dt):
					_single(s, e, dt)
		if not Species.attitude(s, e, dt):
			Flight.update_attitude(e, dt)
		if s.playing and not e.dead and not e.under and s.inv <= 0.0 \
				and Vector2(e.x - s.player.x, e.y - s.player.y).length() < e.r + s.pilot.hit_radius + 3.0:
			if e.kind != Kind.BOMBER and e.kind != Kind.HELI and not e.ace:
				e.dead = true
				s.enemy_destroyed.emit(e)
			Combat.hurt_player(s)
		if s.mate != null and s.playing and not e.dead and not e.under and Wingman.touched(s, Vector2(e.x, e.y), e.r + s.pilot.hit_radius + 3.0):
			if e.kind != Kind.BOMBER and e.kind != Kind.HELI and not e.ace:
				e.dead = true
				s.enemy_destroyed.emit(e)
			Wingman.hurt(s)
	s.shooter = null


## Aereo di squadriglia. Falso se non è ancora entrato in campo o è uscito.
static func _squad(s: Sim, e: Enemy, dt: float) -> bool:
	e.t += dt
	if e.t < 0.0:
		return false
	var p := Species.path(e, e.t)
	if e.x < -500.0:
		e.x = p.x
		e.y = p.y
	else:
		var k := 1.0 - exp(-dt * 9.0)
		e.x += (p.x - e.x) * k
		e.y += (p.y - e.y) * k
	if e.y > s.field_h + 40.0 or e.t > 40.0:
		e.gone = true
		return false
	if s.enemies_may_fire and e.y > 30.0 and e.y < K.H * 0.55:
		e.cd -= dt
		if e.cd <= 0.0:
			e.volley += 1
			e.cd = (2.2 + fmod(e.form_index * 0.37 + e.volley * 0.618, 1.0) * 2.6) * s.fire_pause
			var shot: Vector2 = Species.SQUAD_SHOT.get(e.id, Vector2(0.9, 4.0))
			s.aimed_shot(e, e.x, e.y, s.shot_speed * shot.x, shot.y)
	return true


## Gli idrovolanti non si fermano mai: larghi otto lenti, poi se ne vanno verso il basso.
static func _floatplane(s: Sim, e: Enemy, dt: float) -> void:
	e.t += dt
	var leaving := e.t > e.stay
	var want_x := (K.W / 2.0 - e.x) * 0.1 if leaving else cos(e.t * 0.55 + e.phase) * 46.0 + (K.W / 2.0 - e.x) * 0.15
	var want_y := 85.0 if leaving else (60.0 if e.y < e.target_y else sin(e.t * 0.8 + e.phase) * 16.0 + 5.0)
	var k := 1.0 - exp(-dt * 1.1)
	e.vx += (want_x - e.vx) * k
	e.vy += (want_y - e.vy) * k
	e.x += e.vx * dt
	e.y += e.vy * dt
	if e.y > s.field_h + 60.0:
		e.gone = true
	if not s.enemies_may_fire or e.y <= 20.0:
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
			if e.heavy:
				for spread: float in [-0.25, 0.0, 0.25]:
					s.aimed_shot(e, e.x, e.y + 12.0, s.shot_speed, 4.0, spread)
			else:
				s.aimed_shot(e, e.x, e.y + 12.0, s.shot_speed)


## L'asso resta in alto e non sta mai fermo: larghi otto, e uno scarto di lato quando si trova sotto tiro. Spara raffiche mirate; ferito,
## le alterna a un ventaglio. Passato il suo tempo risale e se ne va.
static func _ace(s: Sim, e: Enemy, dt: float) -> void:
	e.t += dt
	var leaving := e.t > e.stay
	e.stance_t -= dt
	if absf(e.x - s.prey.x) < 26.0 and e.stance_t <= 0.0 and e.y > 40.0:
		e.stance_t = 1.5
		e.stance = -1 if e.x > K.W - 90.0 or e.x > s.prey.x and e.x > 90.0 and fmod(e.t, 2.0) < 1.0 else 1
	var dodge := e.stance * 170.0 if e.stance_t > 1.0 else 0.0
	var want_x := cos(e.t * 0.9 + e.phase) * 125.0 + (K.W / 2.0 - e.x) * 0.5 + dodge
	var want_y := -150.0 if leaving else (e.target_y + sin(e.t * 0.7 + e.phase) * 55.0 - e.y) * 1.4
	var k := 1.0 - exp(-dt * 3.0)
	e.vx += (want_x - e.vx) * k
	e.vy += (want_y - e.vy) * k
	e.x = clampf(e.x + e.vx * dt, 26.0, K.W - 26.0)
	e.y += e.vy * dt
	if leaving and e.y < -50.0:
		e.gone = true
		s.ace_left.emit(e, false)
	if not s.enemies_may_fire or e.y < 20.0 or leaving:
		return
	e.cd -= dt
	if e.cd <= 0.0:
		e.volley += 1
		e.cd = 1.7 * s.fire_pause
		if e.hp < e.max_hp * 0.55 and e.volley % 2 == 0:
			for i in 7:
				s.aimed_shot(e, e.x, e.y + 14.0, s.shot_speed * 0.85, 4.0, (i - 3) * 0.24)
		else:
			e.burst = 4
			e.burst_t = 0.0
	if e.burst > 0:
		e.burst_t -= dt
		if e.burst_t <= 0.0:
			e.burst_t = 0.12
			e.burst -= 1
			s.aimed_shot(e, e.x, e.y + 14.0, s.shot_speed * 1.1)


## Un masso cade dritto e rimbalza sui bordi del campo, così resta sempre a tiro.
static func _rock(e: Enemy, dt: float, field_h: float) -> void:
	e.t += dt
	e.x += e.vx * dt
	e.y += e.vy * dt
	if (e.x < e.r and e.vx < 0.0) or (e.x > K.W - e.r and e.vx > 0.0):
		e.vx = -e.vx
	if e.y > field_h + 40.0:
		e.gone = true


## Chi va a colpire un alleato: punta su di lui, sgancia e se ne va dritto. Non spara al giocatore.
static func _raider(s: Sim, e: Enemy, dt: float) -> void:
	e.t += dt
	if e.payload > 0 and (e.prey == null or e.prey.dead or e.prey.y > Mission.AIM_BOTTOM + 40.0):
		e.prey = s.mission.pick(s)
	var armed := e.payload > 0 and e.prey != null
	var to := Vector2(e.prey.x - e.x, e.prey.y - e.y) if armed else Vector2(0.0, 1.0)
	# Non risale mai: chi ha sganciato, o ha superato il bersaglio, va via dritto.
	if armed and to.y > 0.0:
		e.aim = K.lerp_ang(e.aim, to.angle(), 1.0 - exp(-dt * 2.0))
	var v := e.v0 * (1.0 if e.payload > 0 else 1.5)
	e.x += cos(e.aim) * v * dt
	e.y += sin(e.aim) * v * dt
	if e.y > s.field_h + 50.0 or e.x < -K.FOE_OUT or e.x > K.W + K.FOE_OUT:
		e.gone = true
	e.cd -= dt
	if not armed or e.y < 24.0 or e.x < 16.0 or e.x > K.W - 16.0 or e.cd > 0.0:
		return
	var far := to.length()
	if e.torpedo and far < TORPEDO_RANGE and _water_ahead(s, e):
		e.payload -= 1
		Mission.launch_torpedo(s, e.x, e.y + RELEASE, e.prey)
	elif far < BOMB_RANGE:
		e.payload -= 1
		e.cd = 0.3
		Mission.drop_bomb(s, e.x, e.y, e.prey, Vector2(0.0, e.prey.half.y * 0.5 * (1.0 if e.payload % 2 == 0 else -1.0)))


## Tra il punto di sgancio, poco sotto l'aereo, e la nave c'è solo acqua. Altrimenti il siluro resta a bordo e si sgancia da vicino, come una bomba.
static func _water_ahead(s: Sim, e: Enemy) -> bool:
	for i in 8:
		var p := Vector2(e.x, e.y + RELEASE).lerp(Vector2(e.prey.x, e.prey.y), i / 8.0)
		if not s.terrain.is_water(p.x, s.scroll + K.H - p.y):
			return false
	return true


static func _single(s: Sim, e: Enemy, dt: float) -> void:
	Flight.fly(e, dt, s.field_h)
	match e.kind:
		Kind.JET:
			if s.enemies_may_fire and e.y > 50.0 and e.y < K.H * 0.5:
				e.cd -= dt
				if e.cd <= 0.0:
					e.cd = 2.0 * s.fire_pause
					s.aimed_shot(e, e.x, e.y + 10.0, s.shot_speed * 0.95)
		Kind.FIGHTER, Kind.BOMBER:
			e.cd -= dt
			if e.cd > 0.0 or e.y <= 20.0 or e.y >= K.H * 0.62 or not s.enemies_may_fire:
				return
			if e.kind == Kind.FIGHTER:
				e.cd = 1.5 * s.fire_pause
				for spread: float in [-0.2, 0.0, 0.2]:
					s.aimed_shot(e, e.x, e.y + 12.0, s.shot_speed, 4.0, spread)
				return
			e.cd = 1.3 * s.fire_pause
			for ox: float in [-24.0, 24.0]:
				s.aimed_shot(e, e.x + ox, e.y + 8.0, s.shot_speed * 0.9, 5.0)
			e.volley += 1
			if e.volley % 3 == 0:
				for i in 8:
					var a := i / 8.0 * 6.28
					s.add_enemy_shot(e.x, e.y, cos(a) * 100.0, sin(a) * 100.0, 4.0)
