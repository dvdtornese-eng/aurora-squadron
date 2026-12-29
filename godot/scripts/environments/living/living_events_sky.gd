extends RefCounted
## Gli eventi dell'aria: lo stormo che fugge, il temporale con i fulmini, le trombe d'aria e marine, il raid notturno coi
## riflettori, i fuochi e i petali al castello. Tutto resta sotto gli aerei e lontano dai colori dei colpi.

const Base := preload("living_events_base.gd")


class Birds extends Base:
	const CELL := Vector2(96, 54)
	const SPAN := 17.0                 ## apertura alare sul terreno, in unità
	const MANY := 30

	var _sheet: Texture2D
	var _n := 0
	var _at := PackedVector2Array()     ## scarto dal punto di partenza, a terra
	var _go := PackedVector2Array()
	var _top := PackedFloat32Array()
	var _wait := PackedFloat32Array()
	var _beat := PackedFloat32Array()
	var _tint := Color.WHITE
	var _flap := 2.6
	var _span := SPAN

	func start() -> bool:
		var good: Callable
		match env.place:
			&"midway", &"glacier", &"coral_sea":
				good = func(p: Vector2) -> bool: return env.ground_at(p) in [SceneryMap.Ground.BEACH, SceneryMap.Ground.OPEN, SceneryMap.Ground.ROCK]
			&"ruined_city":
				good = func(p: Vector2) -> bool: return env.ground_at(p) == SceneryMap.Ground.BUILT
			_:
				good = func(p: Vector2) -> bool: return env.ground_at(p) in [SceneryMap.Ground.FOREST, SceneryMap.Ground.OPEN]
		var at := spot(Rect2(60, 60, 240, 190), good, 30.0)
		if at == Vector2.INF:
			# niente terra: lo stormo stava posato sull'acqua
			at = spot(Rect2(60, 60, 240, 190), func(_p: Vector2) -> bool: return true)
		plant(at)
		duration = 9.0
		_sheet = load(Kit.EVENTS + "bird.webp")
		match env.place:
			&"midway", &"glacier", &"coral_sea":
				_tint = Color(0.88, 0.9, 0.94)        # albatri e gabbiani
				_flap = 1.7
				_span = SPAN * 1.2
			&"castle":
				_tint = Color(0.9, 0.86, 0.9)         # gru
				_flap = 1.5
				_span = SPAN * 1.4
			&"rotten_skies", &"ruined_city":
				_tint = Color(0.14, 0.13, 0.15)       # corvi
				_flap = 3.2
			_:
				_tint = Color(0.95, 0.97, 0.88)       # aironi e pappagalli chiari: spiccano sulle chiome
				_flap = 2.8
		_n = MANY / 2 if env.low() else MANY
		_at.resize(_n)
		_go.resize(_n)
		_top.resize(_n)
		_wait.resize(_n)
		_beat.resize(_n)
		# scappano tutti dalla stessa parte, verso il lato dove c'è più campo
		var heading := Vector2(1.0 if at.x < K.W * 0.5 else -1.0, env.rng.randf_range(-0.5, 0.35)).normalized()
		for i in _n:
			_at[i] = Vector2.from_angle(env.rng.randf() * TAU) * sqrt(env.rng.randf()) * 28.0
			_go[i] = heading.rotated(env.rng.randf_range(-0.55, 0.55)) * env.rng.randf_range(24.0, 46.0)
			_top[i] = env.rng.randf_range(45.0, 110.0)
			_wait[i] = env.rng.randf_range(0.0, 1.6) * env.rng.randf()
			_beat[i] = env.rng.randf()
		return true

	func step(delta: float) -> void:
		if passed(0.05, delta):
			env.puff(Kit.layer(&"dust"), position, 1.1)
		queue_redraw()

	func _draw() -> void:
		var here := position
		# prima le ombre, tutte insieme: stanno sul terreno
		for pass_i in 2:
			for i in _n:
				var age := t - _wait[i]
				if age < 0.0:
					if pass_i == 1:
						_bird(_at[i], _go[i].angle() + PI / 2.0, _span * 0.8, 0, _tint.darkened(0.15))
					continue
				var h := _top[i] * (1.0 - exp(-age * 0.55))
				var on_ground := _at[i] + _go[i] * (age - 0.6 * (1.0 - exp(-age / 0.6)))
				var angle := _go[i].angle() + PI / 2.0 + sin(age * 1.7 + _beat[i] * TAU) * 0.18
				var frame := int((age * _flap + _beat[i]) * 8.0) % 8
				var span := _span * (1.0 + h / 300.0)
				var fade := 1.0 - smoothstep(duration - 1.6, duration, t)
				if pass_i == 0:
					_bird(on_ground + Vector2(0.4, 0.5) * h * 0.7, angle, _span * 0.85, frame, Color(0.0, 0.03, 0.08, 0.30 * fade * (1.0 - h / 260.0)))
				else:
					_bird(env.lift(here + on_ground, h) - here, angle, span, frame, Color(_tint, fade))
		draw_set_transform(Vector2.ZERO)

	func _bird(at: Vector2, angle: float, span: float, frame: int, tint: Color) -> void:
		var size := Vector2(span, span * CELL.y / CELL.x) * 1.1
		draw_set_transform(at, angle)
		draw_texture_rect_region(_sheet, Rect2(-size * 0.5, size), Rect2(Vector2(frame * CELL.x, 0.0), CELL), tint)


class Storm extends Base:
	const STRIKES: PackedFloat32Array = [1.2, 2.3, 2.75, 4.3, 5.6]

	var _bolt := PackedVector2Array()
	var _branch := PackedVector2Array()
	var _ages := PackedFloat32Array()
	var _ends := PackedVector2Array()
	var _light: Node2D
	var _lit := -10.0
	var _hit := Vector2.ZERO
	var _flashes := 5
	var _rain := PackedVector2Array()
	var _drops := PackedVector3Array()   ## (x, y, fase) di ogni goccia sotto la nube

	func start() -> bool:
		var at := spot(Rect2(80, 100, 200, 80), func(p: Vector2) -> bool: return env.ground_at(p) != SceneryMap.Ground.DEEP_WATER, 30.0)
		if at == Vector2.INF:
			at = spot(Rect2(80, 100, 200, 80), func(_p: Vector2) -> bool: return true)
		plant(at)
		drag = 0.6
		duration = 8.5
		_flashes = 3 if Settings.reduced_flashes else STRIKES.size()
		_light = Kit.light_node(self, _draw_light)
		_bolt.resize(33)
		_branch.resize(9)
		for i in (45 if env.low() else 90):
			var a := env.rng.randf() * TAU
			var d := sqrt(env.rng.randf())
			_drops.append(Vector3(cos(a) * d * 92.0, sin(a) * d * 70.0, env.rng.randf()))
		_rain.resize(_drops.size() * 2)
		return true

	func step(delta: float) -> void:
		if beat(0.4, delta, 0.0, 6.0):
			var at := position + Vector2(env.rng.randf_range(-70, 70), env.rng.randf_range(-45, 45))
			env.puff(Kit.layer(&"storm_cloud"), env.lift(at, 90.0), 1.7)
		for i in _flashes:
			if passed(STRIKES[i], delta):
				_strike(i)
		_light.queue_redraw()
		queue_redraw()

	func _strike(i: int) -> void:
		_hit = Vector2(env.rng.randf_range(-60, 60), env.rng.randf_range(-40, 40))
		_lit = t
		var from := env.lift(position + _hit + Vector2(env.rng.randf_range(-40, 40), -30.0), 230.0) - position
		_jag(_bolt, from, _hit, 26.0)
		var fork := _bolt[14 + env.rng.randi() % 8]
		_jag(_branch, fork, fork + Vector2(env.rng.randf_range(-45, 45), env.rng.randf_range(10, 45)), 9.0)
		var at := position + _hit
		if env.water(at, 4.0):
			env.puff(Kit.layer(&"column"), at, 0.6)
			env.puff(Kit.layer(&"foam"), at, 1.2)
		else:
			env.puff(Kit.layer(&"scorch"), at, 0.7)
			env.puff(Kit.layer(&"smoke"), at, 1.5)
			env.puff(Kit.layer(&"ember_fire"), at, 1.0)
			env.puff(Kit.layer(&"ring_dust"), at, 0.8)
		env.puff(Kit.layer(&"zap"), at, 1.0)
		env.rumble(0.2 if i == 0 else 0.08, &"tuono" if i == 0 or i == 3 else &"", 0.55)
		if not Settings.reduced_flashes:
			Vfx.flash(Color(0.62, 0.72, 1.0, 0.10), 0.12)

	## Spezzata a punto medio: il fulmine non va mai dritto.
	func _jag(line: PackedVector2Array, from: Vector2, to: Vector2, wild: float) -> void:
		var n := line.size() - 1
		line[0] = from
		line[n] = to
		var step_i := n / 2
		var spread := wild
		while step_i >= 1:
			for k in range(step_i, n, step_i * 2):
				var mid := (line[k - step_i] + line[k + step_i]) * 0.5
				line[k] = mid + (to - from).orthogonal().normalized() * env.rng.randf_range(-spread, spread)
			spread *= 0.52
			step_i /= 2

	func _draw() -> void:
		# l'ombra della nube sul terreno
		var cover := smoothstep(0.0, 1.5, t) * (1.0 - smoothstep(6.8, 9.0, t))
		Kit.draw_glow(self, Vector2(sin(t * 0.3) * 14.0, 6.0), Vector2(150, 120), Color(0.01, 0.02, 0.06, 0.74 * cover))
		# il rovescio: fili d'acqua che cadono di sbieco dentro l'ombra
		var slant := Vector2(-3.5, 13.0)
		for i in _drops.size():
			var d := _drops[i]
			var fall := fposmod(d.z + t * 2.3, 1.0)
			var from := Vector2(d.x, d.y) + slant * (fall * 3.0 - 1.5)
			_rain[i * 2] = from
			_rain[i * 2 + 1] = from + slant
		draw_multiline(_rain, Color(0.66, 0.76, 0.95, 0.34 * cover), 0.7)

	func _draw_light() -> void:
		var age := t - _lit
		var soft := Settings.reduced_flashes
		var life := 0.6 if soft else 0.45
		if age < 0.0 or age > life:
			return
		var k := 1.0 - age / life
		if not soft:
			k *= 1.0 if fmod(age, 0.11) < 0.07 else 0.35
		else:
			k *= 0.55
		Kit.draw_glow(_light, _hit, Vector2.ONE * 105.0, Color(0.30, 0.42, 0.95, 0.6 * k))
		Kit.draw_glow(_light, _bolt[0], Vector2(120, 85), Color(0.35, 0.40, 0.85, 0.5 * k))
		_light.draw_polyline(_bolt, Color(0.25, 0.32, 0.85, 0.40 * k), 11.0, true)
		_light.draw_polyline(_bolt, Color(0.45, 0.62, 1.0, 0.8 * k), 4.5, true)
		_light.draw_polyline(_bolt, Color(0.9, 0.95, 1.0, k), 1.8, true)
		_light.draw_polyline(_branch, Color(0.55, 0.68, 1.0, 0.7 * k), 2.0, true)


class Twister extends Base:
	const SLICES := 30
	const HEIGHT := 190.0

	var _many := MultiMeshInstance2D.new()
	var _mat := ShaderMaterial.new()
	var _cores: Array[Vector3] = []       ## (scarto x, scarto y, misura) di ogni vortice
	var _n := SLICES
	var _wet := true
	var _drift := 0.0
	var _phase := 0.0

	func start() -> bool:
		_wet = env.place != &"scrap_desert"
		var good := func(p: Vector2) -> bool: return env.water(p, 30.0) if _wet else env.ground_at(p) != SceneryMap.Ground.DEEP_WATER
		var at := spot(Rect2(55, 60, 250, 90), good)
		if at == Vector2.INF:
			return false
		plant(at)
		drag = 0.55
		duration = 11.0
		_drift = (1.0 if at.x < K.W * 0.5 else -1.0) * env.rng.randf_range(7.0, 13.0)
		_phase = env.rng.randf() * TAU
		_cores = [Vector3(0, 0, 1.0 if _wet else 1.15)]
		if not _wet:      # nel deserto arrivano in famiglia
			_cores.append(Vector3(-78.0 * signf(_drift), 46.0, 0.75))
			_cores.append(Vector3(62.0 * signf(_drift), -38.0, 0.55))
		_n = SLICES / 2 if env.low() else SLICES
		_mat.shader = load(Kit.FUNNEL)
		if _wet:
			_mat.set_shader_parameter(&"lit", Color(0.80, 0.87, 0.92))
			_mat.set_shader_parameter(&"dark", Color(0.22, 0.32, 0.44))
		else:
			_mat.set_shader_parameter(&"lit", Color(0.62, 0.50, 0.36))
			_mat.set_shader_parameter(&"dark", Color(0.20, 0.13, 0.09))
		_many.material = _mat
		_many.multimesh = Kit.slices(_n * _cores.size())
		add_child(_many)
		env.rumble(0.0, &"tuono" if _wet else &"", 0.3)
		return true

	func step(delta: float) -> void:
		var here := position
		var grow := smoothstep(0.0, 2.2, t)
		var fade := 1.0 - smoothstep(duration - 2.4, duration, t)
		for c in _cores.size():
			var core := _cores[c]
			var base := Vector2(core.x + _drift * t + sin(t * 0.9 + c) * 6.0, core.y)
			for i in _n:
				var u := i / float(_n - 1)
				var h := u * HEIGHT * core.z
				var bend := Vector2(sin(t * 1.3 + u * 3.4 + _phase + c) * 16.0 * u, cos(t * 0.8 + u * 2.0) * 6.0 * u) * core.z
				var radius := (6.5 + 30.0 * pow(u, 1.8) + sin(u * 22.0 - t * 7.0) * 1.2) * core.z * (0.5 + 0.5 * fade)
				var at := env.lift(here + base + bend, h) - here
				# nasce dall'alto e scende fino a toccare
				var born := smoothstep(1.0 - grow * 1.15, 1.15 - grow * 1.15, u)
				var alpha := born * fade * lerpf(0.85, 0.26, u * u) * (0.55 if u < 0.04 else 1.0)
				var k := c * _n + i
				_many.multimesh.set_instance_transform_2d(k, Transform2D(0.0, Vector2(radius, radius * 0.62), 0.0, at))
				_many.multimesh.set_instance_custom_data(k, Color(_phase + u * 9.0, u, alpha, 1.0))
			if t > 1.8 and beat(0.09 / core.z, delta, 1.8, duration - 2.0):
				var ring := here + base + Vector2.from_angle(env.rng.randf() * TAU) * Vector2(16, 10) * core.z
				env.puff(Kit.layer(&"spray" if _wet else &"sand"), ring, 0.8 * core.z)
				if _wet and beat(0.45, delta):
					env.puff(Kit.layer(&"foam"), here + base, 1.5)
			if beat(0.3, delta, 0.0, duration - 2.5):
				env.puff(Kit.layer(&"storm_cloud" if _wet else &"sand"), env.lift(here + base, HEIGHT * core.z * 1.04), core.z)
		_mat.set_shader_parameter(&"clock", t)
		if passed(1.9, delta):
			env.rumble(0.12, &"", 0.0)
		queue_redraw()

	func _draw() -> void:
		var fade := smoothstep(0.5, 2.5, t) * (1.0 - smoothstep(duration - 2.4, duration, t))
		for c in _cores.size():
			var core := _cores[c]
			var base := Vector2(core.x + _drift * t + sin(t * 0.9 + c) * 6.0, core.y)
			Kit.draw_glow(self, base + Vector2(16, 14) * core.z, Vector2(44, 30) * core.z, Color(0.0, 0.04, 0.1, 0.42 * fade))


class Searchlights extends Base:
	var _from := PackedVector2Array()
	var _aim := PackedFloat32Array()
	var _swing := PackedFloat32Array()
	var _light: Node2D
	var _flare := Vector2.ZERO
	var _cone := PackedVector2Array()
	var _shade := PackedColorArray()

	func start() -> bool:
		var at := spot(Rect2(120, 70, 120, 70), func(_p: Vector2) -> bool: return true)
		plant(at)
		# i fari stanno su navi e pontoni che vanno adagio
		drag = 0.6
		duration = 12.0
		var sides := [Vector2(-105, 60), Vector2(108, 20), Vector2(-20, 150)]
		for i in 3:
			var base: Vector2 = sides[i] + Vector2(env.rng.randf_range(-20, 20), env.rng.randf_range(-20, 20))
			# meglio se il faro sta a terra: un poco di ricerca lì attorno
			for k in 14:
				var near := base + Vector2.from_angle(env.rng.randf() * TAU) * env.rng.randf_range(0.0, 46.0)
				var kind := env.ground_at(at + near)
				if kind != SceneryMap.Ground.DEEP_WATER and kind != SceneryMap.Ground.SHALLOW_WATER:
					base = near
					break
			_from.append(base)
			_aim.append((-base).angle() + env.rng.randf_range(-0.3, 0.3))
			_swing.append(env.rng.randf_range(0.5, 0.9) * (1.0 if i % 2 == 0 else -1.0))
		_flare = Vector2(env.rng.randf_range(-60, 60), env.rng.randf_range(-50, 30))
		_cone.resize(6)
		_shade.resize(6)
		_light = Kit.light_node(self, _draw_light)
		return true

	func step(delta: float) -> void:
		var h := _flare_height()
		if beat(0.22, delta, 1.5, 10.0):
			env.puff(Kit.layer(&"smoke"), env.lift(position + _flare + Vector2(sin(t * 1.3) * 5.0, 0.0), h + 6.0), 0.55)
		if beat(2.6, delta, 2.0, 10.0):
			var at := position + Vector2(env.rng.randf_range(-90, 90), env.rng.randf_range(-70, 90))
			env.puff(Kit.layer(&"smoke"), env.lift(at, 140.0), 1.8)
		_light.queue_redraw()
		queue_redraw()

	func _flare_height() -> float:
		return 150.0 - maxf(0.0, t - 1.5) * 13.0

	## I basamenti dei fari: piccole sagome scure, con il loro volume (ombra sotto, tamburo, lente).
	func _draw() -> void:
		var on := smoothstep(0.0, 0.6, t)
		for at in _from:
			Kit.draw_glow(self, at + Vector2(3, 4), Vector2(11, 8), Color(0.0, 0.0, 0.02, 0.8 * on))
			draw_circle(at, 4.6, Color(0.10, 0.12, 0.15, on), true, -1.0, true)
			draw_circle(at + Vector2(-1.0, -1.2), 3.2, Color(0.24, 0.28, 0.34, on), true, -1.0, true)
			draw_circle(at + Vector2(-1.2, -1.6), 1.6, Color(0.55, 0.66, 0.82, on), true, -1.0, true)

	func _draw_light() -> void:
		var here := position
		var on := smoothstep(0.3, 1.4, t) * (1.0 - smoothstep(duration - 1.8, duration, t))
		for i in _from.size():
			var angle := _aim[i] + sin(t * _swing[i] + i * 2.1) * 0.7
			var base := _from[i]
			var reach := Vector2.from_angle(angle) * (150.0 + 30.0 * sin(t * 0.7 + i))
			var tip := env.lift(here + base + reach, 150.0) - here
			var across := (tip - base).orthogonal().normalized()
			_cone[0] = base + across * 2.0
			_cone[1] = base
			_cone[2] = base - across * 2.0
			_cone[3] = tip - across * 30.0
			_cone[4] = tip
			_cone[5] = tip + across * 30.0
			for k in 6:
				_shade[k] = Color(0.55, 0.70, 1.0, 0.0)
			_shade[1] = Color(0.62, 0.76, 1.0, 0.46 * on)
			_shade[4] = Color(0.50, 0.66, 1.0, 0.11 * on)
			_quad(1, 0, 5, 4)
			_quad(1, 2, 3, 4)
			Kit.draw_glow(_light, base, Vector2.ONE * 13.0, Color(0.7, 0.82, 1.0, 0.8 * on))
			# la chiazza dove il fascio tocca le nubi
			Kit.draw_glow(_light, tip, Vector2(36, 26), Color(0.45, 0.58, 0.9, 0.17 * on))
		# il bengala col paracadute: un chiarore largo, mai un punto
		if t > 1.5:
			var burn := smoothstep(1.5, 2.3, t) * on
			if not Settings.reduced_flashes:
				burn *= 0.92 + 0.08 * sin(t * 19.0) * sin(t * 7.0)
			var h := _flare_height()
			var at := _flare + Vector2(sin(t * 1.3) * 5.0, 0.0)
			var up := env.lift(here + at, h) - here
			Kit.draw_glow(_light, up, Vector2.ONE * 34.0, Color(0.55, 0.70, 1.0, 0.55 * burn))
			Kit.draw_glow(_light, up, Vector2.ONE * 12.0, Color(0.75, 0.86, 1.0, 0.7 * burn))
			Kit.draw_glow(_light, at, Vector2(120, 100), Color(0.28, 0.40, 0.72, 0.30 * burn))

	func _quad(a: int, b: int, c: int, d: int) -> void:
		_light.draw_primitive(PackedVector2Array([_cone[a], _cone[b], _cone[c]]), PackedColorArray([_shade[a], _shade[b], _shade[c]]), PackedVector2Array())
		_light.draw_primitive(PackedVector2Array([_cone[a], _cone[c], _cone[d]]), PackedColorArray([_shade[a], _shade[c], _shade[d]]), PackedVector2Array())


class Fireworks extends Base:
	const BURSTS := 7
	const RAYS := 72                 ## scintille di ogni fuoco, sparse su una sfera (LOW: la metà)
	const RISE := 0.8
	const LIFE := 1.9
	## Colori da festa, lontani da quelli dei colpi (rossi e arancio) e delle monete.
	const HUES: Array[Color] = [Color(0.95, 0.40, 0.75), Color(0.55, 0.45, 1.0), Color(0.30, 0.80, 1.0), Color(0.40, 0.95, 0.62), Color(0.80, 0.50, 1.0)]

	var _when := PackedFloat32Array()
	var _from := PackedVector2Array()
	var _kind := PackedInt32Array()
	var _n := BURSTS
	var _light: Node2D
	var _lines := PackedVector2Array()
	var _colors := PackedColorArray()
	var _tails := PackedVector2Array()
	var _faint := PackedColorArray()
	var _sphere := PackedVector3Array()      ## direzioni su una sfera: z dice chi sta davanti e chi dietro
	var _petal := PackedVector2Array()       ## partenza di ogni petalo, attorno al centro
	var _seed := PackedFloat32Array()

	func start() -> bool:
		var at := spot(Rect2(110, 80, 140, 80), func(p: Vector2) -> bool: return env.ground_at(p) == SceneryMap.Ground.BUILT)
		if at == Vector2.INF:
			at = spot(Rect2(110, 80, 140, 80), func(_p: Vector2) -> bool: return true)
		plant(at)
		drag = 0.65
		duration = 10.0
		_n = 4 if env.low() else BURSTS
		var side := 1.0
		for i in _n:
			_when.append(0.3 + i * (6.0 / _n) + env.rng.randf_range(0.0, 0.4))
			side = -side
			# chi parte più tardi parte da più su: quando parte è in alto sullo schermo
			_from.append(Vector2(side * env.rng.randf_range(30.0, 120.0), env.rng.randf_range(20.0, 200.0) - ahead(_when[i])))
			_kind.append((i + env.rng.randi() % 2) % HUES.size())
		for i in (30 if env.low() else 65):
			_petal.append(Vector2(env.rng.randf_range(-210, 160), env.rng.randf_range(-190, 210)))
			_seed.append(env.rng.randf())
		var rays := RAYS / 2 if env.low() else RAYS
		for i in rays:
			# spirale di Fibonacci: punti ben sparsi sulla sfera
			var z := 1.0 - 2.0 * (i + 0.5) / rays
			var round_r := sqrt(1.0 - z * z)
			_sphere.append(Vector3(cos(i * 2.39996) * round_r, sin(i * 2.39996) * round_r, z))
		_light = Kit.light_node(self, _draw_light)
		return true

	func step(delta: float) -> void:
		for i in _n:
			if passed(_when[i], delta):
				env.puff(Kit.layer(&"smoke"), position + _from[i], 0.8)
			if passed(_when[i] + RISE, delta):
				env.puff(Kit.layer(&"smoke"), _burst(i) + position, 1.6)
				env.rumble(0.0, &"esplosione_piccola", 0.18)
		_light.queue_redraw()
		queue_redraw()

	func _burst(i: int) -> Vector2:
		return env.lift(position + _from[i], 130.0) - position

	## I petali: ognuno gira su se stesso, con un fianco più chiaro dell'altro.
	func _draw() -> void:
		var on := smoothstep(0.0, 1.0, t) * (1.0 - smoothstep(duration - 2.0, duration, t))
		var petal := Kit.petal()
		for i in _petal.size():
			var s := _seed[i]
			var at := _petal[i] + Vector2(16.0 + s * 18.0, 12.0 + s * 10.0) * t * 0.9 + Vector2(sin(t * 1.9 + s * 30.0) * 11.0, cos(t * 1.3 + s * 17.0) * 5.0)
			var turn := t * (2.0 + s * 3.0) + s * 40.0
			var flat := cos(turn * 1.7)
			var pink := Color(0.93, 0.62, 0.76).lerp(Color(0.98, 0.82, 0.90), s)
			if flat < 0.0:      # la faccia in ombra
				pink = pink.darkened(0.24)
			draw_set_transform(at, turn * 0.6, Vector2(maxf(0.18, absf(flat)), 1.0) * (0.85 + s * 0.45))
			draw_texture_rect(petal, Rect2(-2.6, -2.9, 5.2, 5.8), false, Color(pink, 0.9 * on))
		draw_set_transform(Vector2.ZERO)

	func _draw_light() -> void:
		var dim := 0.6 if Settings.reduced_flashes else 1.0
		var used := 0
		# prima tutti i bagliori, che sono una sola immagine
		for i in _n:
			var age := t - _when[i]
			if age < RISE or age > RISE + LIFE:
				continue
			var color := HUES[_kind[i]]
			var top := _burst(i)
			var k := (age - RISE) / LIFE
			var out := 1.0 - pow(1.0 - k, 3.0)
			var fade := (1.0 - k * k) * (1.0 - k * 0.3) * dim
			Kit.draw_glow(_light, top, Vector2.ONE * (40.0 + 55.0 * out), Color(color, 0.34 * fade))
			Kit.draw_glow(_light, _from[i], Vector2(105, 90), Color(color, 0.16 * fade))      # la luce sui tetti
			if k < 0.18:
				Kit.draw_glow(_light, top, Vector2.ONE * 16.0, Color(color.lightened(0.7), (1.0 - k / 0.18) * 0.9 * dim))
		# poi le scintille di tutti i fuochi in un colpo solo
		_lines.clear()
		_colors.clear()
		_tails.clear()
		_faint.clear()
		for i in _n:
			var age := t - _when[i]
			if age < 0.0 or age > RISE + LIFE:
				continue
			var color := HUES[_kind[i]]
			var top := _burst(i)
			if age < RISE:
				# il razzo che sale: una scia che sfuma, senza testa accesa
				var u := 1.0 - pow(1.0 - age / RISE, 2.0)
				_lines.append(_from[i].lerp(top, maxf(0.0, u - 0.3)))
				_lines.append(_from[i].lerp(top, u))
				_colors.append(Color(color, 0.55 * dim))
				continue
			var k := (age - RISE) / LIFE
			var out := 1.0 - pow(1.0 - k, 3.0)
			var fade := (1.0 - k * k) * (1.0 - k * 0.3) * dim
			var fall := Vector2(0.0, 30.0 * k * k)
			var before := 1.0 - pow(1.0 - maxf(0.0, k - 0.12), 3.0)
			var earlier := 1.0 - pow(1.0 - maxf(0.0, k - 0.3), 3.0)
			for n in _sphere.size():
				var d := _sphere[(n + i * 7) % _sphere.size()]
				# chi viene verso chi guarda si vede più grande, più acceso; chi va dietro si spegne: è una palla, non una stella
				var near := 1.0 + d.z * 0.28
				var dir := Vector2(d.x, d.y).rotated(i * 1.3) * 68.0 * near * (0.9 + 0.1 * sin(n * 12.7 + i))
				var mid := top + dir * before + fall * 0.72
				_lines.append(mid)
				_lines.append(top + dir * out + fall)
				_tails.append(top + dir * earlier + fall * 0.4)
				_tails.append(mid)
				var spark := 1.0
				if k > 0.5 and not Settings.reduced_flashes:      # in fondo sfrigolano
					spark = 1.0 if fposmod(t * 9.0 + n * 0.37, 1.0) > 0.35 else 0.25
				var lit := 0.62 + 0.38 * d.z
				_colors.append(Color(color.lightened(maxf(0.0, d.z) * 0.45), lit * fade * spark))
				_faint.append(Color(color.darkened(0.15), lit * fade * 0.34))
		if not _tails.is_empty():
			_light.draw_multiline_colors(_tails, _faint, 0.9, true)
		if not _lines.is_empty():
			_light.draw_multiline_colors(_lines, _colors, 1.7, true)
