class_name Flight
extends RefCounted
## Rotte degli aerei nemici: formazioni su percorsi con nome e piani di volo dei singoli.


static func _softplus(z: float) -> float:
	return z if z > 20.0 else log(1.0 + exp(z))


static func _sigmoid(z: float) -> float:
	return 1.0 / (1.0 + exp(-z))


static func _ease(k: float) -> float:
	return 1.0 - exp(-k)


static func make_plan(e: Enemy) -> Enemy.FlightPlan:
	var f := Enemy.FlightPlan.new()
	f.x0 = e.x
	f.y0 = e.y
	f.vy = e.v0
	f.phase = e.phase
	match e.kind:
		Enemy.Kind.JET:
			f.amp = 24.0
			f.freq = 0.8
		Enemy.Kind.BOMBER:
			f.amp = 14.0
			f.freq = 0.4
		Enemy.Kind.FIGHTER:
			f.amp = 16.0
			f.freq = 0.7
			f.t0 = maxf(0.8, (230.0 - e.y) / e.v0)
			f.tau = 0.8
			f.dive = 110.0
		Enemy.Kind.DART:
			f.t0 = 0.6
			f.tau = 0.5
			f.dive = 200.0
	return f


## Volo di un singolo: scende ondeggiando, i caccia e i siluranti accelerano in picchiata.
static func fly(e: Enemy, dt: float, field_h: float) -> void:
	if e.plan == null:
		e.plan = make_plan(e)
	var f := e.plan
	e.t += dt
	var z := (e.t - f.t0) / f.tau
	var s := f.tau * (_softplus(z) - _softplus(-f.t0 / f.tau))
	e.x = f.x0 + f.amp * (sin(f.freq * e.t + f.phase) - sin(f.phase))
	e.y = f.y0 + f.vy * e.t + f.dive * s
	if is_nan(e.heading):
		e.heading = atan2(f.vy + f.dive * _sigmoid(z), f.amp * f.freq * cos(f.freq * e.t + f.phase))
	if e.y > field_h + 50.0 or (e.t > 8.0 and (e.x < -K.FOE_OUT or e.x > K.W + K.FOE_OUT)):
		e.gone = true


## Posizione di un aereo di squadriglia al tempo `t` lungo il suo percorso.
static func path_position(e: Enemy, t: float) -> Vector2:
	var p := e.form
	var i := e.form_index
	var y := -30.0 + t * p.speed
	var cx := clampf(p.cx, 70.0, K.W - 70.0)
	var a := minf(minf(p.amp, cx - 28.0), minf(K.W - 28.0 - cx, 60.0))
	match e.path:
		&"snake":
			return Vector2(cx + a * sin(t * p.freq * 0.55), y)
		&"zig":
			return Vector2(cx + a * (0.85 * sin(t * p.freq * 0.5) + 0.15 * sin(t * p.freq * 1.5)), y)
		&"split":
			var u := maxf(0.0, t - (p.split_y + 30.0) / p.speed)
			var d := 1.0 if i % 2 == 1 else -1.0
			return Vector2(cx + d * minf(minf(58.0, cx - 24.0), K.W - 24.0 - cx) * _ease(u * 1.3), y)
		&"fan":
			var u := maxf(0.0, t - (p.split_y + 30.0) / p.speed)
			var o := (i / float(p.count - 1) - 0.5 if p.count > 1 else 0.0) * minf(170.0, 2.0 * minf(cx, K.W - cx) - 50.0)
			return Vector2(cx + o * _ease(u * 1.1), y)
		&"swoop":
			var sx := 70.0 if p.side < 0 else K.W - 70.0
			return Vector2(sx + (K.W / 2.0 - sx) * 0.75 * _ease(t * 0.55), y)
		&"loop":
			return Vector2(cx + p.side * 36.0 * sin(t * 0.9), y)
		&"dloop":
			return Vector2(cx + (1.0 if i % 2 == 1 else -1.0) * 36.0 * sin(t * 0.9), y)
		&"cross":
			return Vector2(K.W * 0.3 + 40.0 * sin(t * 0.9) if p.from_left else K.W * 0.7 - 40.0 * sin(t * 0.9), y)
		&"spiral":
			return Vector2(cx + 40.0 * sin(t + i * 0.5), y)
	return Vector2(Enemy.AWAY, Enemy.AWAY)


## Muso e inclinazione seguono il movimento reale, con un po' di inerzia.
static func update_attitude(e: Enemy, dt: float) -> void:
	if e.x <= -500.0:
		return
	if not is_nan(e.prev_x):
		var dx := e.x - e.prev_x
		var dy := e.y - e.prev_y
		if dx * dx + dy * dy > 0.0004:
			var h := atan2(dy, dx)
			var prev := h if is_nan(e.heading) else e.heading
			var next := K.lerp_ang(prev, h, 1.0 - exp(-dt * (2.0 if e.kind == Enemy.Kind.HELI else 7.0)))
			var want := clampf(K.ang_diff(prev, next) / maxf(dt, 0.001) * 0.34, -0.45, 0.45)
			e.bank = lerpf(e.bank, want, 1.0 - exp(-dt * 5.0))
			e.heading = next
	e.prev_x = e.x
	e.prev_y = e.y
