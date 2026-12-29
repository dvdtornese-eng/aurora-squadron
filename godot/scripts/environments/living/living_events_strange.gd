extends RefCounted
## Gli eventi dei mondi lontani: la pioggia di meteore, gli archi elettrici del nucleo, il varco che si apre, la stazione che passa.

const Base := preload("living_events_base.gd")
const ROCK_FRAME := 176.0


static func rock(on: CanvasItem, sheet: Texture2D, frame: int, at: Vector2, size: float, tint: Color) -> void:
	on.draw_texture_rect_region(sheet, Rect2(at - Vector2.ONE * size * 0.5, Vector2.ONE * size), Rect2(Vector2(posmod(frame, 16) * ROCK_FRAME, 0), Vector2.ONE * ROCK_FRAME), tint)


static func rock_sheet(env: LivingEvents) -> Texture2D:
	return load("res://assets/enemies/rocks/%s.webp" % ("rock_moon" if env.place == &"moon" else "rock_space"))


class Meteors extends Base:
	const MANY := 7
	const FALL := 1.25
	## Da dove arrivano: in alto a destra, rispetto al punto d'impatto.
	const FROM := Vector2(120.0, -150.0)

	var _rock: Texture2D
	var _at := PackedVector2Array()
	var _when := PackedFloat32Array()
	var _size := PackedFloat32Array()
	var _n := MANY
	var _space := false
	var _light: Node2D
	var _craters: Node2D
	var _crater_tex: Texture2D

	func start() -> bool:
		_space = env.place == &"deep_space"
		var centre := spot(Rect2(150, 100, 60, 60), func(_p: Vector2) -> bool: return true)
		plant(centre)
		drag = 0.5 if _space else 0.0
		duration = 9.5
		_rock = Strange.rock_sheet(env)
		_crater_tex = load(Kit.EVENTS + "crater.webp")
		_n = 4 if env.low() else MANY
		for i in _n:
			var at := Vector2.ZERO
			for k in 12:
				at = Vector2(env.rng.randf_range(-135, 135), env.rng.randf_range(-20, 220))
				var free := true
				for other in _at:
					free = free and (at - Vector2(0, ahead(1.6 + i * (5.0 / _n)))).distance_to(other) > 55.0
				if free:
					break
			_when.append(0.4 + i * (5.0 / _n) + env.rng.randf_range(0.0, 0.5))
			# il punto d'impatto si sceglie per quando ci arriva, non per adesso
			_at.append(at - Vector2(0, ahead(_when[i] + FALL)))
			_size.append(env.rng.randf_range(11.0, 22.0))
		_craters = Node2D.new()
		_craters.draw.connect(_draw_craters)
		add_child(_craters)
		_light = Kit.light_node(self, _draw_light)
		return true

	func step(delta: float) -> void:
		for i in _n:
			var age := t - _when[i]
			if age > 0.0 and age < FALL and beat(0.07, delta):
				env.puff(Kit.layer(&"wisp" if _space else &"smoke"), position + _pos(i, age / FALL), 0.55)
			if passed(_when[i] + FALL, delta) and not _space:
				var at := position + _at[i]
				var big := _size[i] / 16.0
				env.puff(Kit.layer(&"ring_dust"), at, 1.5 * big)
				env.puff(Kit.layer(&"dust"), at, 1.2 * big)
				env.puff(Kit.layer(&"rocks"), at, big)
				env.puff(Kit.layer(&"scorch"), at, 0.7 * big)
				env.puff(Kit.layer(&"ember_fire"), at, 0.9 * big)
				env.rumble(0.13 * big, &"impatto_roccia" if i % 2 == 0 else &"", 0.5)
		_light.queue_redraw()
		_craters.queue_redraw()

	## Dove si vede il meteorite `i` a parte `u` della caduta. Nello spazio non cade: attraversa.
	func _pos(i: int, u: float) -> Vector2:
		if _space:
			return _at[i] + FROM * (1.0 - u * 2.2)
		return _at[i] + FROM * (1.0 - u)

	## Si disegna per strati (ombre, crateri, sassi): le immagini uguali vanno in un colpo solo.
	func _draw_craters() -> void:
		# l'ombra si stringe sul punto d'impatto
		if not _space:
			for i in _n:
				var u := (t - _when[i]) / FALL
				if u > 0.0 and u < 1.0:
					Kit.draw_glow(_craters, _at[i], Vector2.ONE * (7.0 + 18.0 * (1.0 - u)), Color(0.0, 0.0, 0.0, 0.2 + 0.45 * u))
			# i crateri freschi, resi in 3D con la luce del resto dello scenario
			for i in _n:
				if (t - _when[i]) >= FALL:
					var size := Vector2.ONE * _radius(i) * 2.3
					_craters.draw_texture_rect(_crater_tex, Rect2(_at[i] - size * 0.5, size), false, Color(0.90, 0.88, 0.86))
			for i in _n:      # il fondo ancora annerito
				if (t - _when[i]) >= FALL:
					Kit.draw_glow(_craters, _at[i], Vector2.ONE * _radius(i) * 0.55, Color(0.03, 0.02, 0.03, 0.55))
		for i in _n:
			var u := (t - _when[i]) / FALL
			if u > 0.0 and u < 1.0:
				Strange.rock(_craters, _rock, int(t * 16.0) + i * 4, _pos(i, u), _size[i] * (2.1 - 0.7 * u), Color(0.78, 0.76, 0.86))
			elif _space and u >= 1.0 and u < 2.0:
				Strange.rock(_craters, _rock, int(t * 16.0) + i * 4, _pos(i, u), _size[i] * 1.1, Color(0.55, 0.55, 0.68, 2.0 - u))

	func _radius(i: int) -> float:
		var grow := smoothstep(0.0, 0.12, t - _when[i] - FALL)
		return 17.0 * _size[i] / 16.0 * (0.6 + 0.4 * grow)

	func _draw_light() -> void:
		# le code, poi il filo chiaro, poi i bagliori
		for i in _n:
			var u := (t - _when[i]) / FALL
			if u > 0.0 and u < (2.0 if _space else 1.0):
				var head := _pos(i, u)
				var back := FROM.normalized() * (48.0 + _size[i] * 2.2)
				var side := back.orthogonal().normalized() * _size[i] * 0.5
				var on := _on(u)
				_light.draw_primitive(PackedVector2Array([head + side, head + back, head - side]),
						PackedColorArray([Color(0.22, 0.34, 0.95, 0.55 * on), Color(0.3, 0.2, 0.8, 0.0), Color(0.22, 0.34, 0.95, 0.55 * on)]), PackedVector2Array())
		for i in _n:
			var u := (t - _when[i]) / FALL
			if u > 0.0 and u < (2.0 if _space else 1.0):
				var head := _pos(i, u)
				_light.draw_line(head, head + FROM.normalized() * (29.0 + _size[i] * 1.3), Color(0.7, 0.82, 1.0, 0.45 * _on(u)), 1.6, true)
		for i in _n:
			var u := (t - _when[i]) / FALL
			if u > 0.0 and u < (2.0 if _space else 1.0):
				Kit.draw_glow(_light, _pos(i, u) - FROM.normalized() * _size[i] * 0.4, Vector2.ONE * _size[i] * 0.9, Color(0.4, 0.55, 1.0, 0.45 * _on(u)))
			var since := (u - 1.0) * FALL
			if not _space and since >= 0.0 and since < 0.5:
				var k := 1.0 - since / 0.5
				Kit.draw_glow(_light, _at[i], Vector2.ONE * (26.0 + 30.0 * (1.0 - k)), Color(0.45, 0.55, 0.9, (0.25 if Settings.reduced_flashes else 0.65) * k))

	func _on(u: float) -> float:
		return minf(1.0, u * 4.0) * (1.0 if not _space else clampf(2.0 - u, 0.0, 1.0))


class Arcs extends Base:
	const POINTS := 17
	const DISCHARGE := 1.1

	var _pylons := PackedVector2Array()
	var _tower := {}
	var _core := {}
	var _links: Array[Vector2i] = []
	var _bolts: Array[PackedVector2Array] = []
	var _light: Node2D
	var _next := 0.0
	var _wires := PackedVector2Array()

	func start() -> bool:
		var at := spot(Rect2(110, 90, 140, 80), func(p: Vector2) -> bool: return env.ground_at(p) != SceneryMap.Ground.DEEP_WATER, 60.0)
		if at == Vector2.INF:
			at = spot(Rect2(110, 90, 140, 80), func(_p: Vector2) -> bool: return true)
		plant(at)
		duration = 8.0
		_tower = Kit.prop(env, "torre_macchina_01")
		_core = Kit.prop(env, "nucleo_02")
		var turn := env.rng.randf() * TAU
		for i in 4:
			_pylons.append(Vector2.from_angle(turn + TAU * i / 4.0) * env.rng.randf_range(56.0, 70.0))
		_pylons.append(Vector2.ZERO)
		for i in 4:
			_links.append(Vector2i(i, (i + 1) % 4))
			_links.append(Vector2i(i, 4))
		for link in _links:
			var line := PackedVector2Array()
			line.resize(POINTS)
			_bolts.append(line)
		_light = Kit.light_node(self, _draw_light)
		return true

	func step(delta: float) -> void:
		if t >= _next:
			_next = t + (0.34 if Settings.reduced_flashes else 0.07)
			for i in _links.size():
				_jag(_bolts[i], _pylons[_links[i].x] + Vector2(0, -10), _pylons[_links[i].y] + Vector2(0, -10))
		var here := position
		if beat(0.3, delta, 0.3, 5.4):
			var p := _pylons[env.rng.randi() % 5]
			env.puff(Kit.layer(&"zap"), here + p + Vector2(0, -10), 1.0)
		if passed(DISCHARGE, delta):
			env.puff(Kit.layer(&"shock"), here, 2.0)
			env.rumble(0.16, &"tuono", 0.3)
		if passed(5.0, delta):
			env.puff(Kit.layer(&"shock"), here, 3.2)
			env.puff(Kit.layer(&"ring_dust"), here, 3.5)
			env.puff(Kit.layer(&"zap"), here, 2.2)
			env.puff(Kit.layer(&"smoke"), here, 3.0)
			env.rumble(0.26, &"esplosione_media", 0.4)
		_light.queue_redraw()
		queue_redraw()

	func _jag(line: PackedVector2Array, from: Vector2, to: Vector2) -> void:
		var across := (to - from).orthogonal() / 14.0
		for k in POINTS:
			var u := k / float(POINTS - 1)
			var wild := sin(u * PI)
			line[k] = from.lerp(to, u) + across * wild * (env.rng.randf_range(-1.0, 1.0) + 0.8 * sin(u * 9.0 + t * 5.0))

	func _draw() -> void:
		var on := smoothstep(0.0, 0.5, t) * (1.0 - smoothstep(duration - 1.0, duration, t))
		for i in 5:
			Kit.draw_glow(self, _pylons[i] + Vector2(9, 11), Vector2(26, 22), Color(0.0, 0.0, 0.04, 0.75 * on))
		# il nucleo e le torri si alzano dal terreno
		for i in 5:
			var p := _pylons[i]
			var prop: Dictionary = _core if i == 4 else _tower
			if not prop.is_empty():
				Kit.draw_prop(self, prop, p, 0.55 if i == 4 else 1.0, Color(0.34, 0.34, 0.42, on))
				Kit.draw_prop(self, prop, p + Vector2(0, -6), 0.55 if i == 4 else 1.0, Color(0.52, 0.56, 0.68, on))
				Kit.draw_prop(self, prop, p + Vector2(0, -10), 0.46 if i == 4 else 0.82, Color(0.72, 0.80, 0.95, on))

	func _draw_light() -> void:
		var on := 1.0 - smoothstep(5.0, 5.8, t)
		var soft := 0.6 if Settings.reduced_flashes else 1.0
		var charge := smoothstep(0.0, DISCHARGE, t)
		for i in 5:
			var p := _pylons[i] + Vector2(0, -10)
			Kit.draw_glow(_light, p, Vector2.ONE * (10.0 + 14.0 * charge), Color(0.3, 0.55, 1.0, 0.7 * charge * on * soft))
		if t < DISCHARGE:
			return
		_wires.clear()
		for i in _links.size():
			# gli archi saltano: mai tutti accesi insieme
			if int(t * 6.0 + i * 3) % 5 == 0:
				continue
			for k in POINTS - 1:
				_wires.append(_bolts[i][k])
				_wires.append(_bolts[i][k + 1])
		if not _wires.is_empty():
			_light.draw_multiline(_wires, Color(0.20, 0.30, 0.95, 0.35 * on * soft), 6.0, true)
			_light.draw_multiline(_wires, Color(0.45, 0.85, 1.0, 0.9 * on * soft), 1.6, true)
		var burst := t - 5.0
		if burst >= 0.0 and burst < 0.8:
			Kit.draw_glow(_light, Vector2.ZERO, Vector2.ONE * (40.0 + 130.0 * burst), Color(0.4, 0.6, 1.0, (1.0 - burst / 0.8) * 0.7 * soft))


class Portal extends Base:
	const RADIUS := 47.0
	const ROCKS := 12

	var _ring := {}
	var _well := Sprite2D.new()
	var _mat := ShaderMaterial.new()
	var _frame: Node2D
	var _rock: Texture2D
	var _seed := PackedFloat32Array()
	var _light: Node2D
	## La corona dell'anello, già tagliata in spicchi (misurata una volta, poi si scala e basta).
	var _quads: Array[PackedVector2Array] = []
	var _uvs: Array[PackedVector2Array] = []
	var _tints := PackedColorArray([Color(0.92, 0.9, 1.0)])
	const SIDES := 24

	func _cut() -> void:
		var src: Rect2 = _ring.region
		var size := (_ring.size as Vector2) * 1.1
		var sheet := (_ring.texture as Texture2D).get_size()
		var anchor := (_ring.anchor as Vector2) / src.size
		for k in SIDES:
			var quad := PackedVector2Array()
			var uv := PackedVector2Array()
			for corner: Vector2 in [Vector2(0, 0.62), Vector2(0, 1.42), Vector2(1, 1.42), Vector2(1, 0.62)]:
				var d := Vector2.from_angle(TAU * (k + corner.x) / SIDES) * corner.y * 0.5
				var u := (Vector2(0.5, 0.5) + d).clamp(Vector2.ZERO, Vector2.ONE)
				quad.append((u - anchor) * size)
				uv.append((src.position + u * src.size) / sheet)
			_quads.append(quad)
			_uvs.append(uv)

	func start() -> bool:
		var at := spot(Rect2(85, 80, 190, 70), func(p: Vector2) -> bool: return env.ground_at(p) != SceneryMap.Ground.DEEP_WATER, 60.0)
		if at == Vector2.INF:
			at = spot(Rect2(85, 80, 190, 70), func(_p: Vector2) -> bool: return true)
		plant(at)
		duration = 9.0
		_ring = Kit.prop(env, "portale_01")
		if not _ring.is_empty():
			_cut()
		_rock = load("res://assets/enemies/rocks/rock_space.webp")
		if env.place == &"hive_world":
			_mat.set_shader_parameter(&"arm", Color(0.85, 0.18, 0.55))
			_mat.set_shader_parameter(&"edge", Color(0.55, 0.95, 0.45))
		_mat.shader = load(Kit.PORTAL)
		_well.texture = Kit.glow()
		_well.material = _mat
		add_child(_well)
		_frame = Node2D.new()
		_frame.draw.connect(_draw_frame)
		add_child(_frame)
		_light = Kit.light_node(self, _draw_light)
		for i in (ROCKS / 2 if env.low() else ROCKS):
			_seed.append(env.rng.randf())
		return true

	func _open() -> float:
		var up := clampf(t / 1.2, 0.0, 1.0)
		up = 1.0 + 2.4 * pow(up - 1.0, 3.0) + 1.4 * pow(up - 1.0, 2.0) if up < 1.0 else 1.0
		return maxf(0.0, up) * (1.0 - smoothstep(5.8, 7.0, t))

	func step(delta: float) -> void:
		var here := position
		var open := _open()
		_mat.set_shader_parameter(&"clock", t * (0.4 if Settings.reduced_motion else 1.0))
		# il quadrato del pozzo è largo quanto l'interno dell'anello
		_well.scale = Vector2.ONE * (RADIUS * 1.55 / 64.0) * open
		_well.visible = open > 0.01
		if passed(0.2, delta):
			env.rumble(0.12, &"tuono", 0.25)
			env.puff(Kit.layer(&"ring_dust"), here, 3.0)
		if beat(0.13, delta, 0.6, 5.8):
			var a := env.rng.randf() * TAU
			env.puff(Kit.layer(&"wisp"), here + Vector2.from_angle(a) * RADIUS * 1.1, 1.2, 0.0, Vector2.from_angle(a + PI * 0.65) * 40.0)
		if passed(6.7, delta):
			env.puff(Kit.layer(&"shock"), here, 3.0)
			env.puff(Kit.layer(&"zap"), here, 2.0)
			env.puff(Kit.layer(&"ring_dust"), here, 2.4)
			env.rumble(0.2, &"esplosione_media", 0.35)
		_frame.queue_redraw()
		_light.queue_redraw()
		queue_redraw()

	func _draw() -> void:
		var open := _open()
		Kit.draw_glow(self, Vector2(8, 10), Vector2.ONE * RADIUS * 1.6 * open, Color(0.02, 0.0, 0.06, 0.7))

	## L'anello di pietra viva attorno al pozzo, e i sassi risucchiati a spirale.
	func _draw_frame() -> void:
		var open := _open()
		if open <= 0.01:
			return
		# solo la corona: il centro resta al pozzo
		_frame.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE * open)
		for k in _quads.size():
			_frame.draw_polygon(_quads[k], _tints, _uvs[k], _ring.texture)
		_frame.draw_set_transform(Vector2.ZERO)
		for i in _seed.size():
			var s := _seed[i]
			var life := fposmod(t * (0.28 + 0.2 * s) + s * 7.0, 1.0)
			var r := lerpf(RADIUS * 2.1, 5.0, life * life) * open
			var a := s * TAU * 5.0 + life * 5.5 + t * 0.7
			var fade := smoothstep(0.0, 0.15, life) * (1.0 - smoothstep(0.82, 1.0, life)) * open * smoothstep(0.6, 1.4, t)
			Strange.rock(_frame, _rock, int(t * 9.0 + s * 16.0), Vector2.from_angle(a) * r, (6.0 + 9.0 * s) * (1.0 - 0.7 * life), Color(0.72, 0.6, 0.85, fade))

	func _draw_light() -> void:
		var open := _open()
		var arm := Color(0.9, 0.2, 0.6) if env.place == &"hive_world" else Color(0.45, 0.3, 1.0)
		var pulse := 1.0 if Settings.reduced_flashes else 0.85 + 0.15 * sin(t * 5.0)
		Kit.draw_glow(_light, Vector2.ZERO, Vector2.ONE * RADIUS * 2.0 * open, Color(arm, 0.26 * pulse * open))


class Station extends Base:
	const ROCKS := 16
	const BIG := 1.9

	var _station := {}
	var _rock: Texture2D
	var _at := PackedVector2Array()
	var _seed := PackedFloat32Array()
	var _start := Vector2.ZERO
	var _light: Node2D
	var _turn := 0.0

	func start() -> bool:
		_station = Kit.prop(env, "stazione_0%d" % (1 + env.rng.randi() % 2))
		if _station.is_empty():
			return false
		var left := env.rng.randf() < 0.5
		_start = Vector2(env.rng.randf_range(55, 105) if left else env.rng.randf_range(255, 305), -95.0)
		duration = 18.0
		_rock = Strange.rock_sheet(env)
		_turn = env.rng.randf_range(-0.6, 0.6)
		for i in (ROCKS / 2 if env.low() else ROCKS):
			_at.append(Vector2(env.rng.randf_range(-110, 110), env.rng.randf_range(-130, 120)))
			_seed.append(env.rng.randf())
		ground = Vector2(_start.x, env.world_y(0.0))
		follow()
		_light = Kit.light_node(self, _draw_light)
		return true

	## Sta molto più in alto del terreno ma sotto di noi: scorre più piano.
	func follow() -> void:
		position = _start + Vector2(sin(t * 0.21) * 9.0, t * 36.0)
		ground.y = env.world_y(position.y)

	func step(_delta: float) -> void:
		_light.queue_redraw()
		queue_redraw()

	func _draw() -> void:
		var on := smoothstep(0.0, 1.0, t)
		for i in _at.size():
			var s := _seed[i]
			var at := _at[i] + Vector2(sin(t * 0.3 + s * 20.0) * 6.0, t * (s - 0.5) * 9.0)
			Strange.rock(self, _rock, int(t * (3.0 + s * 8.0) + s * 16.0), at, 5.0 + 17.0 * s * s, Color(0.42 + 0.22 * s, 0.44 + 0.2 * s, 0.62, on))
		var angle := _turn + t * 0.05
		# grande e lontana: lo spessore è il lato in ombra ripetuto sotto, poi il corpo, velato del blu dello spazio
		for k in range(3, 0, -1):
			Kit.draw_prop(self, _station, Vector2(1.6, 2.2) * k, BIG, Color(0.07, 0.08, 0.16, 0.92 * on), angle)
		Kit.draw_prop(self, _station, Vector2.ZERO, BIG, Color(0.50, 0.55, 0.76, on), angle)

	func _draw_light() -> void:
		# finestre accese e luci di posizione, piccole e fredde
		var angle := _turn + t * 0.05
		var wide := (_station.size as Vector2).x * BIG * 0.46
		for k in 5:
			var at := Vector2(-9.0 + 4.5 * k, 3.0 * sin(k * 2.1)).rotated(angle) * BIG
			Kit.draw_glow(_light, at, Vector2.ONE * 2.6, Color(0.55, 0.85, 1.0, 0.55))
		var blink := 0.6 if Settings.reduced_flashes else (1.0 if fmod(t, 1.4) < 0.18 else 0.15)
		for side: float in [-1.0, 1.0]:
			Kit.draw_glow(_light, Vector2(side * wide, 0).rotated(angle), Vector2.ONE * 5.0, Color(0.75, 0.9, 1.0, 0.8 * blink))


class Lander extends Base:
	const HIGH := 150.0          ## quota di partenza
	const DOWN := 3.6            ## secondi per posarsi

	var _craft := {}
	var _light: Node2D
	var _under: Node2D

	func start() -> bool:
		_craft = Kit.prop(env, "lander_01")
		if _craft.is_empty():
			return false
		var at := spot(Rect2(80, 90, 200, 80), func(_p: Vector2) -> bool: return true, 55.0)
		if at == Vector2.INF:
			return false
		plant(at)
		duration = 11.0
		_under = Node2D.new()
		_under.draw.connect(_draw_under)
		add_child(_under)
		_light = Kit.light_node(self, _draw_light)
		return true

	## Quanto è ancora alto: frena sempre di più fino a posarsi.
	func _height() -> float:
		var u := clampf(1.0 - t / DOWN, 0.0, 1.0)
		return HIGH * u * u

	func step(delta: float) -> void:
		var here := position
		if beat(0.09, delta, DOWN - 1.6, DOWN):
			var a := env.rng.randf() * TAU
			env.puff(Kit.layer(&"regolith"), here + Vector2(cos(a), sin(a) * 0.7) * 16.0, 1.1, a, Vector2.from_angle(a) * 46.0)
		if passed(DOWN - 1.0, delta):
			env.rumble(0.08, &"tuono", 0.18)
		if passed(DOWN, delta):
			env.puff(Kit.layer(&"ring_dust"), here, 3.0)
			env.puff(Kit.layer(&"regolith"), here, 2.2)
			env.puff(Kit.layer(&"rocks"), here, 1.0)
			env.rumble(0.18, &"impatto_roccia", 0.4)
		_under.queue_redraw()
		_light.queue_redraw()

	func _draw_under() -> void:
		var on := smoothstep(0.0, 0.5, t)
		var h := _height()
		var near := 1.0 - h / HIGH
		# l'ombra parte larga e lontana (il sole è in alto a sinistra) e gli torna sotto
		Kit.draw_glow(_under, Vector2(6, 8) + Vector2(0.5, 0.62) * h, Vector2(30, 25) * (1.6 - 0.6 * near), Color(0.0, 0.0, 0.0, (0.3 + 0.55 * near) * on))
		var at := env.lift(position, h) - position
		var size := 2.3 + 0.9 * (h / HIGH)
		Kit.draw_prop(_under, _craft, at + Vector2(1.5, 3.0), size, Color(0.22, 0.23, 0.30, on))
		Kit.draw_prop(_under, _craft, at, size, Color(1.0, 0.98, 0.95, on))

	func _draw_light() -> void:
		var h := _height()
		var at := env.lift(position, h) - position
		var thrust := smoothstep(0.0, 0.4, t) * (1.0 - smoothstep(DOWN, DOWN + 0.35, t))
		if thrust > 0.01:
			var flicker := 1.0 if Settings.reduced_flashes else 0.85 + 0.15 * sin(t * 41.0)
			var tail := Vector2(0.0, 26.0 + h * 0.12) * flicker
			_light.draw_primitive(PackedVector2Array([at + Vector2(-7, 6), at + Vector2(7, 6), at + Vector2(0, 8) + tail]),
					PackedColorArray([Color(0.45, 0.65, 1.0, 0.8 * thrust), Color(0.45, 0.65, 1.0, 0.8 * thrust), Color(0.25, 0.3, 0.9, 0.0)]), PackedVector2Array())
			Kit.draw_glow(_light, at + Vector2(0, 9), Vector2(13, 13) * flicker, Color(0.75, 0.88, 1.0, 0.85 * thrust))
			Kit.draw_glow(_light, Vector2.ZERO, Vector2(46, 36), Color(0.35, 0.5, 0.95, 0.4 * thrust * (1.0 - h / HIGH)))
		var blink := 0.7 if Settings.reduced_flashes else (1.0 if fmod(t, 1.2) < 0.2 else 0.2)
		Kit.draw_glow(_light, at + Vector2(0, -9), Vector2.ONE * 6.0, Color(0.7, 0.9, 1.0, 0.8 * blink))


const Strange := preload("living_events_strange.gd")
