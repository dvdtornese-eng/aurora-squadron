class_name GroundAI
extends RefCounted
## Movimento e fuoco di carri, camion, contraerea, treni e navi.

const Kind := Enemy.Kind


static func step(s: Sim, dt: float) -> void:
	for tr in s.trains:
		if not tr.loco_alive:
			tr.v *= pow(0.25, dt)
		tr.wy += tr.v * dt
	for e in s.ground:
		s.shooter = e
		s.look_for_prey(e)
		_move(s, e, dt)
		e.y = K.H - (e.wy - s.scroll)
		if e.kind == Kind.TRUCK or e.kind == Kind.TORPEDO or (e.kind == Kind.RAIL and e.id != &"flak_car"):
			continue
		e.aim = K.lerp_ang(e.aim, atan2(s.prey.y - e.y, s.prey.x - e.x), 1.0 - exp(-dt * 3.0))
		_fire(s, e, dt, e.x > 0.0 and e.x < K.W and e.y > 30.0 and e.y < s.prey.y - 50.0 and s.enemies_may_fire and s.phase == Sim.Phase.RUN)
	s.shooter = null


static func _move(s: Sim, e: Enemy, dt: float) -> void:
	match e.kind:
		Kind.TANK:
			if e.on_road:
				_follow_road(s, e, dt, 14.0 * Species.pace(s, e))
			else:
				_roam(s, e, dt)
		Kind.TRUCK:
			_follow_road(s, e, dt, 24.0)
		Kind.RAIL:
			var tr := e.train
			e.wy = tr.wy + (e.car_index * 25.0 if tr.v < 0.0 else -e.car_index * 25.0)
			var x := s.terrain.rail_x(e.wy)
			var ahead := signf(tr.v) if tr.v != 0.0 else -1.0
			var nx := s.terrain.rail_x(e.wy + ahead * 2.0)
			if not is_nan(x):
				e.x = x
				if not is_nan(nx):
					e.dir = atan2(-ahead * 2.0, nx - x)
		Kind.SHIP:
			_sail(s, e, dt)
		Kind.TORPEDO:
			Mission.steer_torpedo(s, e, dt)


## Lungo la strada verso il giocatore; dove la strada finisce il mezzo si ferma.
static func _follow_road(s: Sim, e: Enemy, dt: float, speed: float) -> void:
	var x := s.terrain.road_x(e.wy - speed * dt)
	var ahead := s.terrain.road_x(e.wy - speed * dt - 2.0)
	# La mappa può avere più strade: se quella seguita finisce non si salta sull'altra.
	if is_nan(x) or is_nan(ahead) or absf(x - e.x) > 8.0:
		return
	e.wy -= speed * dt
	e.x = x
	e.dir = atan2(2.0, ahead - x)


## Un carro fuori strada guarda poco avanti e gira prima di acqua, case, boschi e rocce.
static func _roam(s: Sim, e: Enemy, dt: float) -> void:
	var sp := (8.0 if e.heavy else 12.0) * Species.pace(s, e)
	var nx := e.x + cos(e.dir) * sp * dt
	var nw := e.wy - sin(e.dir) * sp * dt
	var clear := true
	for probe: Vector2 in [Vector2(0.0, 14.0), Vector2(0.5, 12.0), Vector2(-0.5, 12.0)]:
		var a := e.dir + probe.x
		var x := nx + cos(a) * probe.y
		if x < 0.0 or x > K.W or not s.terrain.drivable(x, nw - sin(a) * probe.y):
			clear = false
			break
	if clear:
		e.x = nx
		e.wy = nw
	elif is_nan(e.turn_to):
		e.turns += 1
		e.turn_to = e.dir + PI * (0.6 + 0.8 * fmod(e.luck * 9.7 + e.turns * 0.618, 1.0))
	if not is_nan(e.turn_to):
		e.dir = K.lerp_ang(e.dir, e.turn_to, 1.0 - exp(-dt * 2.2))
		if absf(K.ang_diff(e.dir, e.turn_to)) < 0.05:
			e.turn_to = NAN


static func _sail(s: Sim, e: Enemy, dt: float) -> void:
	e.t += dt
	var freq := 0.7
	var amp := e.sway
	match e.ship:
		Enemy.Ship.TORPEDO:
			freq = 1.2
			if e.id == &"serpent":
				Species.dive(e)
		Enemy.Ship.DESTROYER:
			freq = 0.3
			amp = 16.0
		Enemy.Ship.SUBMARINE:
			freq = 0.35
			amp = 24.0
			var u := fmod(e.t + e.phase, 7.0)
			e.under = u < 3.0
			e.rise = 0.0 if u < 3.0 else minf(1.0, (u - 3.0) / 0.6)
	var nw := e.wy + e.vy * dt
	var nx := e.x0 + amp * (sin(e.t * freq + e.phase) - sin(e.phase))
	var h := atan2(-e.vy, amp * freq * cos(e.t * freq + e.phase))
	var reach := 40.0 if e.ship == Enemy.Ship.DESTROYER else 16.0
	var ax := nx + cos(h) * reach
	if s.terrain.is_water(nx, nw) and (ax < 0.0 or ax >= K.W or s.terrain.is_water(ax, nw - sin(h) * reach)):
		e.x = nx
		e.wy = nw
	else:
		e.x0 += e.x - nx      # ferma davanti alla riva; quando il mare è libero riparte da qui, senza saltare dove sarebbe stata
	e.dir = K.lerp_ang(e.dir, h, 1.0 - exp(-dt * 3.0))


static func _fire(s: Sim, e: Enemy, dt: float, in_range: bool) -> void:
	if Species.shoot(s, e, dt, in_range):
		return
	if e.kind == Kind.SHIP:
		_ship_fire(s, e, dt, in_range)
		return
	e.cd -= dt
	if e.kind == Kind.TANK:
		if e.cd <= 0.0 and in_range:
			e.volley += 1
			e.cd = (1.8 + 1.3 * fmod(e.luck * 7.1 + e.volley * 0.618, 1.0)) * s.fire_pause
			for spread: float in ([-0.08, 0.08] if e.heavy else [0.0]):
				s.aimed_shot(e, e.x + cos(e.aim) * 14.0, e.y + sin(e.aim) * 14.0, s.shot_speed, 4.0, spread)
		return
	if e.cd <= 0.0 and in_range:
		e.cd = 2.0 * s.fire_pause
		e.burst = 2
		e.burst_t = 0.0
	if e.burst > 0:
		e.burst_t -= dt
		if e.burst_t <= 0.0:
			e.burst_t = 0.16
			e.burst -= 1
			s.aimed_shot(e, e.x + cos(e.aim) * 18.0, e.y + sin(e.aim) * 18.0, s.shot_speed * 1.1)


static func _ship_fire(s: Sim, e: Enemy, dt: float, in_range: bool) -> void:
	e.cd -= dt
	if e.cd > 0.0 or not in_range:
		return
	e.volley += 1
	var es := s.shot_speed
	if e.id == &"galleon":
		_broadside(s, e, es)
		return
	match e.ship:
		Enemy.Ship.GUNBOAT:
			e.cd = 2.2 * s.fire_pause
			for spread: float in [-0.08, 0.08]:
				s.aimed_shot(e, e.x + cos(e.aim) * 14.0, e.y + sin(e.aim) * 14.0, es, 4.0, spread)
		Enemy.Ship.TORPEDO:
			e.cd = (0.18 if e.volley % 3 != 0 else 1.6) * s.fire_pause
			s.aimed_shot(e, e.x, e.y, es * 1.1, 3.0)
		Enemy.Ship.DESTROYER:
			e.cd = 1.9 * s.fire_pause
			for o: float in [24.0, -24.0]:
				for spread: float in [-0.07, 0.07]:
					s.aimed_shot(e, e.x + cos(e.dir) * o, e.y + sin(e.dir) * o, es, 4.0, spread)
			if e.volley % 3 == 0:
				for i in range(-2, 3):
					s.add_enemy_shot(e.x, e.y, sin(i * 0.28) * es * 0.8, cos(i * 0.28) * es * 0.8, 5.0)
		Enemy.Ship.SUBMARINE:
			if e.under or e.rise < 1.0:
				e.cd = 0.2
				return
			if e.volley % 4 == 1:
				e.cd = 1.2 * s.fire_pause
				for i in 10:
					var a := i / 10.0 * 6.283 + e.phase
					s.add_enemy_shot(e.x, e.y, cos(a) * 80.0, sin(a) * 80.0, 4.0)
			else:
				e.cd = 0.8 * s.fire_pause
				s.aimed_shot(e, e.x, e.y, es)


## La bordata del galeone: palle di cannone dalle due fiancate, una volta di traverso e una puntate.
static func _broadside(s: Sim, e: Enemy, speed: float) -> void:
	e.cd = 1.8 * s.fire_pause
	var across := Vector2.from_angle(e.dir).orthogonal()
	for side: float in [-1.0, 1.0]:
		for o: float in [20.0, 0.0, -20.0]:
			var at := Vector2(e.x, e.y) + Vector2.from_angle(e.dir) * o + across * side * 16.0
			if e.volley % 2 == 1:      # di traverso, e la strada le porta giù
				var v := across * side * speed * 0.62 + Vector2(0.0, speed * 0.36)
				s.add_enemy_shot(at.x, at.y, v.x, v.y, 5.0)
			elif o == 0.0:
				s.aimed_shot(e, at.x, at.y, speed * 0.95, 5.5)
				s.aimed_shot(e, at.x, at.y, speed * 0.95, 4.0, side * 0.2)
