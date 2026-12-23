extends RefCounted
## Gli eventi della terra: il vulcano che erutta, la valanga e il ghiacciaio che si spacca, i geyser, il palazzo che crolla.

const Base := preload("living_events_base.gd")
const ROCK_FRAME := 176.0      ## lato di una posa nei fogli dei massi (16 pose)


static func not_water(env: LivingEvents, p: Vector2) -> bool:
	var kind := env.ground_at(p)
	return kind != SceneryMap.Ground.DEEP_WATER and kind != SceneryMap.Ground.SHALLOW_WATER


## Un masso dell'atlante delle rocce, che gira.
static func rock(on: CanvasItem, sheet: Texture2D, frame: int, at: Vector2, size: float, tint: Color) -> void:
	on.draw_texture_rect_region(sheet, Rect2(at - Vector2.ONE * size * 0.5, Vector2.ONE * size), Rect2(Vector2(posmod(frame, 16) * ROCK_FRAME, 0), Vector2.ONE * ROCK_FRAME), tint)


class Eruption extends Base:
	const BOMBS := 9
	const FLIGHT := 1.7

	var _rock: Texture2D
	var _vent := {}
	var _go := PackedVector2Array()
	var _when := PackedFloat32Array()
	var _size := PackedFloat32Array()
	var _n := BOMBS
	var _light: Node2D
	var _bombs: Node2D

	func start() -> bool:
		var at := spot(Rect2(75, 90, 210, 80), func(p: Vector2) -> bool: return env.ground_at(p) == SceneryMap.Ground.ROCK)
		if at == Vector2.INF:
			at = spot(Rect2(75, 90, 210, 80), func(p: Vector2) -> bool: return Land.not_water(env, p))
		if at == Vector2.INF:
			at = spot(Rect2(75, 90, 210, 80), func(_p: Vector2) -> bool: return true)
		plant(at)
		duration = 12.0
		_rock = load("res://assets/enemies/rocks/rock_lava.webp")
		_vent = Kit.prop(env, "fumarola_01")
		_n = 5 if env.low() else BOMBS
		var away := env.rng.randf() * TAU
		for i in _n:
			away += TAU / _n + env.rng.randf_range(-0.3, 0.3)
			_go.append(Vector2.from_angle(away) * env.rng.randf_range(55.0, 135.0))
			_when.append(1.0 + i * 0.26 + env.rng.randf_range(0.0, 0.2))
			_size.append(env.rng.randf_range(21.0, 32.0))
		_light = Kit.light_node(self, _draw_light)
		_bombs = Node2D.new()
		_bombs.draw.connect(_draw_bombs)
		add_child(_bombs)
		return true

	func step(delta: float) -> void:
		var here := position
		if beat(0.2, delta, 0.0, 1.0):
			env.puff(Kit.layer(&"ash"), here, 0.55)
		if passed(1.0, delta):
			env.puff(Kit.layer(&"blast"), here + Vector2(0, -12), 1.5)
			env.puff(Kit.layer(&"shock"), here, 1.5)
			env.puff(Kit.layer(&"ring_dust"), here, 2.2)
			env.puff(Kit.layer(&"rocks"), here, 1.6)
			env.rumble(0.34, &"esplosione_grande", 0.45)
		if beat(0.14, delta, 1.0, 3.6):
			env.puff(Kit.layer(&"ash_fire"), here + Vector2(env.rng.randf_range(-7, 7), -4), 1.15)
		if beat(0.19, delta, 1.2, 10.0):
			env.puff(Kit.layer(&"ash"), here + Vector2(env.rng.randf_range(-9, 9), -8), 1.0 if t < 6.0 else 0.75)
		for i in _n:
			var age := t - _when[i]
			if age > 0.0 and age < FLIGHT and beat(0.075, delta):
				env.puff(Kit.layer(&"trail"), _bomb_at(i, age / FLIGHT) + here, 0.8)
			if passed(_when[i] + FLIGHT, delta):
				var at := here + _go[i]
				if Land.not_water(env, at):
					env.puff(Kit.layer(&"scorch"), at, 0.9)
					env.puff(Kit.layer(&"blast"), at, 0.45)
					env.puff(Kit.layer(&"ember_fire"), at, 1.4)
					env.puff(Kit.layer(&"ring_dust"), at, 1.1)
					env.puff(Kit.layer(&"dust"), at, 1.0)
				else:
					env.puff(Kit.layer(&"column"), at, 0.9)
					env.puff(Kit.layer(&"foam"), at, 1.4)
					env.puff(Kit.layer(&"steam"), at, 0.9)
				env.rumble(0.07, &"esplosione_media" if i % 3 == 0 else &"", 0.22)
		_light.queue_redraw()
		_bombs.queue_redraw()
		queue_redraw()

	## Dove si vede il masso `i` a parte `u` del volo (rispetto alla bocca del vulcano).
	func _bomb_at(i: int, u: float) -> Vector2:
		var ground_point := position + _go[i] * u
		return env.lift(ground_point, sin(u * PI) * 105.0) - position

	func _draw() -> void:
		var on := smoothstep(0.0, 1.0, t)
		Kit.draw_glow(self, Vector2.ZERO, Vector2(62, 52), Color(0.06, 0.04, 0.035, 0.85 * on))
		if not _vent.is_empty():
			Kit.draw_prop(self, _vent, Vector2.ZERO, 1.75, Color(0.85, 0.78, 0.76, on))
		# le ombre dei massi in volo
		for i in _n:
			var u := (t - _when[i]) / FLIGHT
			if u > 0.0 and u < 1.0:
				var h := sin(u * PI)
				Kit.draw_glow(self, _go[i] * u + Vector2(20, 24) * h, Vector2(11, 9) * (1.0 - 0.4 * h), Color(0.0, 0.0, 0.0, 0.55))

	func _draw_light() -> void:
		var on := smoothstep(0.0, 1.0, t) * (1.0 - smoothstep(9.0, duration, t))
		var burst := 1.0 - smoothstep(1.0, 3.0, t) if t >= 1.0 else 0.0
		var breathe := 1.0 if Settings.reduced_flashes else 0.88 + 0.12 * sin(t * 9.0) * sin(t * 3.7)
		Kit.draw_glow(_light, Vector2.ZERO, Vector2(34, 30), Color(0.9, 0.26, 0.05, (0.55 + 0.3 * burst) * on * breathe))
		Kit.draw_glow(_light, Vector2.ZERO, Vector2(105, 90), Color(0.6, 0.13, 0.03, (0.20 + 0.25 * burst) * on * breathe))
		for i in _n:
			var since := t - _when[i] - FLIGHT
			if since > 0.0 and since < 3.0:
				Kit.draw_glow(_light, _go[i], Vector2(22, 18), Color(0.75, 0.2, 0.04, 0.45 * (1.0 - since / 3.0)))

	## Pietre scure appena arrossate (non devono sembrare colpi): prima tutti gli aloni, poi tutti i massi.
	func _draw_bombs() -> void:
		for pass_i in 2:
			for i in _n:
				var u := (t - _when[i]) / FLIGHT
				if u <= 0.0 or u >= 1.0:
					continue
				var at := _bomb_at(i, u)
				var size := _size[i] * (1.0 + 0.5 * sin(u * PI))
				if pass_i == 0:
					Kit.draw_glow(_bombs, at, Vector2.ONE * size * 0.75, Color(0.45, 0.09, 0.02, 0.45))
				else:
					Land.rock(_bombs, _rock, int((t - _when[i]) * 14.0) + i * 3, at, size, Color(0.85, 0.56, 0.46))


class Avalanche extends Base:
	const POINTS := 33
	const CHUNKS := 13

	var _rock: Texture2D
	var _crack := PackedVector2Array()
	var _wide := PackedFloat32Array()
	var _chunk := PackedVector2Array()
	var _size := PackedFloat32Array()
	var _n := CHUNKS
	var _crevasse: Node2D
	var _ice: Node2D

	func start() -> bool:
		var at := spot(Rect2(105, 60, 150, 60), func(p: Vector2) -> bool: return Land.not_water(env, p) and Land.not_water(env, p + Vector2(0, 70)), 55.0)
		if at == Vector2.INF:
			at = spot(Rect2(80, 50, 200, 160), func(p: Vector2) -> bool: return Land.not_water(env, p))
		if at == Vector2.INF:
			return false
		plant(at)
		duration = 9.0
		_rock = load("res://assets/enemies/rocks/rock_ice.webp")
		var tilt := env.rng.randf_range(-0.28, 0.28)
		# una frattura vera: pieghe grandi e, fra una e l'altra, denti piccoli
		var bend := 0.0
		for i in POINTS:
			var u := i / float(POINTS - 1) - 0.5
			if i % 4 == 0:
				bend = env.rng.randf_range(-13.0, 13.0)
			var next := env.rng.randf_range(-4.5, 4.5)
			_crack.append(Vector2(u * 190.0 + env.rng.randf_range(-2.0, 2.0), u * 190.0 * tilt + bend * (1.0 - 0.18 * (i % 4)) + next))
			_wide.append(maxf(0.0, 1.0 - 4.0 * u * u) * env.rng.randf_range(0.55, 1.35))
		_n = 7 if env.low() else CHUNKS
		for i in _n:
			_chunk.append(Vector2(env.rng.randf_range(-70, 70), env.rng.randf_range(8, 30)))
			_size.append(env.rng.randf_range(13.0, 30.0))
		_crevasse = Node2D.new()
		_crevasse.draw.connect(_draw_crevasse)
		add_child(_crevasse)
		_ice = Node2D.new()
		_ice.draw.connect(_draw_ice)
		add_child(_ice)
		return true

	func step(delta: float) -> void:
		var here := position
		# la crepa corre
		if beat(0.08, delta, 0.3, 1.3):
			var i := int(clampf((t - 0.3) / 1.0, 0.0, 1.0) * (POINTS - 1))
			env.puff(Kit.layer(&"snow"), here + _crack[i], 0.55)
		if passed(0.3, delta):
			env.rumble(0.1, &"esplosione_media", 0.3)
		if passed(1.4, delta):
			env.rumble(0.3, &"esplosione_grande", 0.4)
			env.puff(Kit.layer(&"ring_snow"), here, 3.0)
			env.puff(Kit.layer(&"rocks"), here, 1.0)
		# il fronte di neve scende
		var front := _front()
		if beat(0.11, delta, 1.4, 5.0):
			for k in (1 if env.low() else 2):
				var x := env.rng.randf_range(-58.0, 58.0)
				env.puff(Kit.layer(&"snow"), here + Vector2(x, front - absf(x) * 0.25 + env.rng.randf_range(-8, 8)), 0.85 + front / 340.0)
		if passed(4.2, delta):
			env.rumble(0.14, &"", 0.0)
			env.puff(Kit.layer(&"ring_snow"), here + Vector2(0, front), 2.6)
		_crevasse.queue_redraw()
		_ice.queue_redraw()

	func _front() -> float:
		return 150.0 * smoothstep(1.3, 5.2, t)

	## Il crepaccio: nero azzurro in fondo, la parete in ombra in alto, quella al sole in basso e il labbro chiaro.
	func _draw_crevasse() -> void:
		var run := clampf((t - 0.3) / 1.0, 0.0, 1.0)
		if run <= 0.0:
			return
		var open := 0.3 + 0.7 * smoothstep(1.2, 2.0, t)
		var last := int(run * (POINTS - 1))
		# il ghiaccio attorno si incrina e si ombreggia: niente contorno netto
		for i in last:
			var soft := _wide[i] * open
			if i % 2 == 0 and soft > 0.1:
				Kit.draw_glow(_crevasse, _crack[i], Vector2(13.0, 8.0) * (0.6 + soft), Color(0.10, 0.28, 0.46, 0.30))
		for i in last:
			var a := _crack[i]
			var b := _crack[i + 1]
			var wa := _wide[i] * 8.5 * open
			var wb := _wide[i + 1] * 8.5 * open
			var deep := Color(0.015, 0.05, 0.11, 0.96)
			var shade := Color(0.10, 0.27, 0.43, 0.9)
			var lit := Color(0.45, 0.70, 0.86, 0.85)
			_band(a + Vector2(0, -wa * 0.8), b + Vector2(0, -wb * 0.8), a, b, shade, deep)
			_band(a, b, a + Vector2(0, wa), b + Vector2(0, wb), deep, lit)
			_crevasse.draw_line(a + Vector2(0, wa + 0.4), b + Vector2(0, wb + 0.4), Color(0.90, 0.96, 1.0, 0.45), 0.7, true)
			# le crepe sottili che partono di lato
			if i % 5 == 2 and _wide[i] > 0.25:
				var side := -1.0 if i % 2 == 0 else 1.0
				var mid := a + Vector2(9.0, 9.0 * side) * open
				_crevasse.draw_polyline(PackedVector2Array([a, mid, mid + Vector2(5.0, 11.0 * side) * open]), Color(0.08, 0.22, 0.38, 0.65), 1.0, true)

	func _band(a: Vector2, b: Vector2, c: Vector2, d: Vector2, top: Color, bottom: Color) -> void:
		if a.distance_to(c) < 0.3 and b.distance_to(d) < 0.3:
			return
		_crevasse.draw_primitive(PackedVector2Array([a, b, d]), PackedColorArray([top, top, bottom]), PackedVector2Array())
		_crevasse.draw_primitive(PackedVector2Array([a, d, c]), PackedColorArray([top, bottom, bottom]), PackedVector2Array())

	## I blocchi di ghiaccio che rotolano davanti al fronte e restano giù.
	func _draw_ice() -> void:
		if t < 1.4:
			return
		var front := _front()
		for i in _n:
			var lead := front * (0.75 + 0.5 * fposmod(i * 0.381, 1.0))
			var at := _chunk[i] + Vector2(_chunk[i].x * 0.004 * lead, lead - 14.0)
			var hop := absf(sin(t * 6.0 + i * 1.7)) * 8.0 * (1.0 - smoothstep(3.6, 5.2, t))
			var fade := smoothstep(1.4, 1.8, t)
			Kit.draw_glow(_ice, at + Vector2(6, 8), Vector2.ONE * _size[i] * 0.55, Color(0.03, 0.1, 0.22, 0.55 * fade))
			var spin := int(minf(t, 5.2) * (7.0 + i % 4)) + i * 5
			Land.rock(_ice, _rock, spin, at + Vector2(0, -hop), _size[i] * 1.35, Color(0.92, 0.95, 1.0, fade))


class Geysers extends Base:
	const VENTS := 6
	const STONES := 9

	var _at := PackedVector2Array()
	var _when := PackedFloat32Array()
	var _n := VENTS
	var _jet: VfxLayer
	var _rock: Texture2D
	var _stone := Color(0.45, 0.42, 0.45)
	var _color := Color.WHITE
	var _light: Node2D

	func start() -> bool:
		match env.place:
			&"hive_world", &"alien_shore":
				_jet = Kit.layer(&"spore")
				_color = Color(0.55, 0.24, 0.74)
				_stone = Color(0.50, 0.34, 0.58)
			&"volcano":
				_jet = Kit.layer(&"steam")
				_color = Color(0.72, 0.26, 0.08)
				_stone = Color(0.45, 0.34, 0.32)
			_:
				_jet = Kit.layer(&"toxic")
				_color = Color(0.30, 0.62, 0.14)
				_stone = Color(0.42, 0.44, 0.34)
		_rock = load("res://assets/enemies/rocks/rock_lava.webp")
		var centre := spot(Rect2(110, 80, 140, 80), func(_p: Vector2) -> bool: return true, 25.0)
		plant(centre)
		duration = 11.0
		_n = 4 if env.low() else VENTS
		for i in _n:
			var at := Vector2.ZERO
			for k in 12:
				at = Vector2(env.rng.randf_range(-105, 105), env.rng.randf_range(-20, 130))
				var free := true
				for other in _at:
					free = free and (at - Vector2(0, ahead(0.6 + i * (4.4 / _n)))).distance_to(other) > 46.0
				if free:
					break
			_when.append(0.6 + i * (4.4 / _n) + env.rng.randf_range(0.0, 0.5))
			_at.append(at - Vector2(0, ahead(_when[i])))
		_light = Kit.light_node(self, _draw_light)
		return true

	func step(delta: float) -> void:
		var here := position
		for i in _n:
			var at := here + _at[i]
			var from := _when[i]
			if passed(from + 0.9, delta):
				env.puff(Kit.layer(&"ring_dust"), at, 0.9)
				env.puff(_jet, at, 1.3)
				env.puff(Kit.layer(&"rocks"), at, 0.7)
				env.rumble(0.07, &"esplosione_acqua" if i % 2 == 0 else &"", 0.28)
			# il getto sale: gli sbuffi nascono sempre più in alto, con la prospettiva del terreno
			if beat(0.06, delta, from + 0.9, from + 2.7):
				var age := t - from - 0.9
				var reach := 110.0 * smoothstep(0.0, 0.5, age) * (1.0 - smoothstep(1.3, 1.8, age))
				var h := env.rng.randf() * reach
				env.puff(_jet, env.lift(at, h), 0.6 + h / 95.0)
		_light.queue_redraw()
		queue_redraw()

	## La bocca: una pozza in mezzo a un orlo di sassi veri (i fotogrammi dei massi resi in 3D). A strati, così le immagini
	## uguali vanno in un colpo solo.
	func _draw() -> void:
		for i in _n:
			var on := _shown(i)
			if on <= 0.0:
				continue
			Kit.draw_glow(self, _at[i] + Vector2(2, 3), Vector2(32, 25), Color(0.02, 0.015, 0.03, 0.9 * on))
			# l'ombra del getto, sul terreno di fianco: dice quanto è alto
			var up := smoothstep(_when[i] + 0.9, _when[i] + 1.4, t) * (1.0 - smoothstep(_when[i] + 2.6, _when[i] + 3.4, t))
			Kit.draw_glow(self, _at[i] + Vector2(22, 20), Vector2(20, 13), Color(0.0, 0.02, 0.02, 0.55 * up))
		for i in _n:
			var on := _shown(i)
			if on > 0.0:
				var wide := Vector2(10.6, 8.8) * (1.0 + 0.04 * sin(t * 5.0 + i * 1.9))
				draw_texture_rect(Kit.disc(), Rect2(_at[i] - wide, wide * 2.0), false, Color(_color.darkened(0.55), on))
		for i in _n:
			var on := _shown(i)
			if on <= 0.0:
				continue
			for k in STONES:
				var a := TAU * k / STONES + i * 0.7
				var far := 11.8 + 2.0 * sin(k * 4.1 + i * 2.0)
				var size := 8.5 + 4.0 * fposmod(k * 0.618 + i * 0.3, 1.0)
				Land.rock(self, _rock, k * 3 + i, _at[i] + Vector2(cos(a), sin(a) * 0.82) * far, size, Color(_stone, on))

	func _shown(i: int) -> float:
		return smoothstep(_when[i] - 0.5, _when[i] + 0.2, t)

	func _draw_light() -> void:
		for i in _n:
			var age := t - _when[i]
			if age <= 0.0 or age > 4.2:
				continue
			var glow := smoothstep(0.0, 0.9, age) * (1.0 - smoothstep(2.6, 4.2, age))
			var breathe := 1.0 if Settings.reduced_flashes else 0.9 + 0.1 * sin(t * 8.0 + i)
			Kit.draw_glow(_light, _at[i], Vector2(34, 27), Color(_color, 0.42 * glow * breathe))
			Kit.draw_glow(_light, _at[i] + Vector2(-1.5, -1.0), Vector2(9, 7), Color(_color.lightened(0.45), 0.75 * glow * breathe))


class Collapse extends Base:
	const COLS := 4
	const ROWS := 5
	const STOREYS := 7

	var _block := {}
	var _size := Vector2.ZERO
	var _seed := PackedFloat32Array()
	var _height := 70.0
	var _windows := false
	var _scale := 1.0
	var _tint := Color.WHITE

	func start() -> bool:
		var names: Array
		match env.place:
			&"machine_core":
				names = ["ciminiera_01", "server_02"]
				_height = 85.0
				_scale = 1.3
			&"scrap_desert":
				names = ["ciminiera_01", "serbatoio_01"]
				_height = 75.0
				_scale = 1.4
			_:
				names = ["palazzo_01", "palazzo_05", "palazzo_02"]
				_windows = true
		_block = Kit.prop(env, names[env.rng.randi() % names.size()])
		if _block.is_empty():
			return false
		var good := func(p: Vector2) -> bool: return Land.not_water(env, p)
		var left := env.rng.randf() < 0.5
		var at := spot(Rect2(55 if left else 215, 90, 90, 100), good, 50.0)
		if at == Vector2.INF:
			at = spot(Rect2(60, 80, 240, 150), good)
		if at == Vector2.INF:
			return false
		plant(at)
		duration = 12.0
		_size = (_block.size as Vector2) * _scale
		for i in COLS * ROWS:
			_seed.append(env.rng.randf())
		_tint = Color(0.92, 0.90, 0.92)
		return true

	func step(delta: float) -> void:
		var here := position
		var half := _size * 0.45
		if beat(0.16, delta, 1.0, 2.6):
			env.puff(Kit.layer(&"dust"), here + Vector2(env.rng.randf_range(-half.x, half.x), half.y * env.rng.randf_range(0.6, 1.0)), 0.8)
		if passed(1.0, delta):
			env.rumble(0.14, &"esplosione_media", 0.35)
			env.puff(Kit.layer(&"rocks"), here, 1.2)
		if passed(2.7, delta):
			env.rumble(0.38, &"esplosione_grande", 0.5)
			env.puff(Kit.layer(&"ring_dust"), here, 4.0)
			env.puff(Kit.layer(&"rocks"), here, 2.0)
		if beat(0.13, delta, 2.7, 4.6):
			var a := env.rng.randf() * TAU
			var rim := here + Vector2(cos(a) * half.x, sin(a) * half.y)
			env.puff(Kit.layer(&"cloud"), rim, 0.75, a + PI / 2.0, Vector2.from_angle(a) * 34.0)
		if beat(0.3, delta, 4.6, 7.5):
			env.puff(Kit.layer(&"dust"), here + Vector2(env.rng.randf_range(-half.x, half.x), env.rng.randf_range(-half.y, half.y)), 1.3)
		queue_redraw()

	func _draw() -> void:
		var fall := smoothstep(2.4, 3.9, t)
		var shake := Vector2(sin(t * 47.0), cos(t * 53.0)) * 1.2 * smoothstep(0.9, 1.6, t) * (1.0 - fall)
		if Settings.reduced_motion:
			shake = Vector2.ZERO
		var appear := smoothstep(0.0, 0.7, t)
		var height := _height * (1.0 - fall)
		var region: Rect2 = _block.region
		# ombra portata, che si accorcia mentre va giù
		Kit.draw_glow(self, Vector2(height * 0.38, height * 0.30 + _size.y * 0.1), _size * 0.72, Color(0.0, 0.0, 0.03, 0.75 * appear))
		if fall < 1.0:
			# i piani: la stessa sagoma più scura, impilata dal terreno al tetto. Fitti, così il fianco è un muro e non una pila
			var layers := STOREYS if env.low() else STOREYS * 2
			for k in layers:
				var u := k / float(layers)
				var at := env.lift(position, height * u) - position + shake * u
				_slab(at, Color(0.24 + 0.30 * u, 0.23 + 0.29 * u, 0.27 + 0.28 * u, appear * (1.0 - fall)))
				if _windows and k % 4 == 2:      # una fila di finestre scure
					_slab(at + Vector2(0, 1.0), Color(0.07, 0.07, 0.1, appear * 0.8 * (1.0 - fall)))
		# il tetto, a pezzi: ognuno cede per conto suo
		var piece := _size / Vector2(COLS, ROWS)
		var src := region.size / Vector2(COLS, ROWS)
		for j in ROWS:
			for i in COLS:
				var s := _seed[j * COLS + i]
				var own := smoothstep(2.3 + s * 0.8, 3.4 + s * 0.9, t)
				var centre := Vector2(i + 0.5, j + 0.5) * piece - _size * 0.5
				var up := env.lift(position + centre, _height * (1.0 - own)) - position
				var at := up + shake + Vector2(s - 0.5, fposmod(s * 7.3, 1.0) - 0.5) * 22.0 * own
				var turn := (s - 0.5) * 2.2 * own
				var shrink := 1.0 - 0.28 * own * fposmod(s * 3.1, 1.0)
				var dark := lerpf(1.0, 0.42 + 0.25 * s, own)
				draw_set_transform(at, turn, Vector2.ONE * shrink)
				# finché sta su, i pezzi si sovrappongono un filo: niente fughe
				var seam := Vector2.ONE * (0.0 if own > 0.02 else 0.7)
				draw_texture_rect_region(_block.texture, Rect2(-piece * 0.5, piece + seam), Rect2(region.position + Vector2(i, j) * src, src),
						Color(_tint.r * dark, _tint.g * dark, _tint.b * dark, appear))
		draw_set_transform(Vector2.ZERO)

	func _slab(at: Vector2, tint: Color) -> void:
		draw_texture_rect_region(_block.texture, Rect2(at - _size * 0.5, _size), _block.region, tint)


const Land := preload("living_events_land.gd")
