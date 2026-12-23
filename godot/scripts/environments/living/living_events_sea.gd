extends RefCounted
## Gli eventi del mare: la megattera che salta, il sommergibile che affiora, il relitto che va sotto, il Kraken e il veliero.
## L'acqua che taglia gli scafi e la schiuma attorno sono quelle delle navi affondate (shader `sinking`, già preparati).

const Base := preload("living_events_base.gd")
const AREA := Rect2(60, 40, 240, 130)


## Uno scafo che sta a filo d'acqua: sommerso di `water` (1.6 tutto sotto, -0.3 all'asciutto). Misure in unità del mondo.
static func hull(parent: Node, texture: Texture2D, scale: float, length: float, width: float, seed: float) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = texture
	s.scale = Vector2.ONE * scale
	var m := ShaderMaterial.new()
	m.shader = SinkingShip.HULL_SHADER
	for pair: Array in [[&"noise_tex", ShipWake.noise()], [&"basis", Vector4(scale, 0.0, 0.0, scale)], [&"origin", Vector2.ZERO], [&"side", 0.0],
			[&"end_from", length * 0.5], [&"end_to", -length * 0.5], [&"half_w", width * 0.5], [&"seed", seed], [&"water", -0.3]]:
		m.set_shader_parameter(pair[0], pair[1])
	s.material = m
	parent.add_child(s)
	return s


## La chiazza e la schiuma attorno allo scafo.
static func wash(parent: Node, length: float, width: float, seed: float) -> ShaderMaterial:
	var r := ColorRect.new()
	r.size = Vector2(width * 3.4 + length * 0.35, length * 1.7 + 30.0)
	r.position = -r.size * 0.5
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = SinkingShip.WATER_SHADER
	for pair: Array in [[&"noise_tex", ShipWake.noise()], [&"box", r.size], [&"hull", Vector2(width, length)], [&"seed", seed], [&"fade", 0.0]]:
		m.set_shader_parameter(pair[0], pair[1])
	r.material = m
	parent.add_child(r)
	return m


class Whale extends Base:
	## Il salto in secondi: quando comincia ciascuna posa (le undici del foglio, 4 per riga, 224 × 256 pixel).
	const POSES: PackedFloat32Array = [0.0, 0.14, 0.3, 0.48, 0.68, 0.9, 1.12, 1.32, 1.5, 1.72, 2.1]
	const CELL := Vector2(224, 256)
	const UP := 1.5             ## secondi d'ombra sotto il pelo dell'acqua, prima del salto
	const FLUKE := 6.0          ## quando ricompare la coda
	const SIZE := 0.56

	var _sheet: Texture2D
	var _turn := 0.0

	func start() -> bool:
		var at := spot(Rect2(60, 80, 240, 130), func(p: Vector2) -> bool: return env.deep(p, 48.0))
		if at == Vector2.INF:
			at = spot(Rect2(35, 60, 290, 230), func(p: Vector2) -> bool: return env.water(p, 30.0))
		if at == Vector2.INF:
			return false
		plant(at)
		_sheet = load(Kit.EVENTS + "whale.webp")
		_turn = env.rng.randf_range(-0.2, 0.2)
		drag = 0.45
		duration = 10.0
		return true

	func step(delta: float) -> void:
		if beat(0.22, delta, 0.1, UP):
			env.puff(Kit.layer(&"boil"), position + Vector2(env.rng.randf_range(-9, 9), env.rng.randf_range(-22, 22)), 1.3)
		if passed(0.7, delta):
			env.puff(Kit.layer(&"foam"), position, 1.4)
		if passed(UP, delta):
			env.puff(Kit.layer(&"column"), position + Vector2(-4, 10), 1.0)
			env.puff(Kit.layer(&"foam"), position + Vector2(-4, 8), 1.6)
			env.rumble(0.06, &"esplosione_acqua", 0.3)
		if beat(0.1, delta, UP + 0.1, UP + 1.3):
			env.puff(Kit.layer(&"boil"), position + Vector2(env.rng.randf_range(-8, 8), env.rng.randf_range(0, 18)), 1.6)
		# il tonfo sul fianco
		if passed(UP + 1.5, delta):
			Vfx.play(&"splash_large", env.to_global(position + Vector2(8, -12)), 1.25)
			for off: Vector2 in [Vector2(-6, -24), Vector2(10, -8), Vector2(18, 12)]:
				env.puff(Kit.layer(&"column"), position + off, 1.25, env.rng.randf_range(-0.5, 0.5))
				env.puff(Kit.layer(&"spray"), position + off, 1.5)
			env.puff(Kit.layer(&"drops"), position + Vector2(6, -6), 1.2)
			env.puff(Kit.layer(&"foam"), position + Vector2(8, -6), 2.3)
			env.rumble(0.14, &"esplosione_acqua", 0.55)
		if passed(UP + 2.3, delta):
			env.puff(Kit.layer(&"foam"), position + Vector2(8, -6), 3.0)
		if passed(FLUKE, delta):
			env.puff(Kit.layer(&"foam"), position + Vector2(-12, -34), 1.2)
		if passed(FLUKE + 1.7, delta):
			env.puff(Kit.layer(&"spray"), position + Vector2(-12, -34), 1.0)
			env.puff(Kit.layer(&"foam"), position + Vector2(-12, -34), 1.5)
		queue_redraw()

	func _draw() -> void:
		if t < UP + 0.5:
			# l'ombra lunga che sale dal profondo
			var near := clampf(t / UP, 0.0, 1.0)
			var out := 1.0 - clampf((t - UP) / 0.5, 0.0, 1.0)
			_pose(5, Vector2(0, 14.0 * (1.0 - near)), SIZE * (0.8 + 0.2 * near), Color(0.02, 0.10, 0.16, 0.55 * near * out))
		var jump := t - UP
		if jump >= 0.0 and jump < 3.2:
			var i := 0
			while i < 9 and jump >= POSES[i + 1]:
				i += 1
			var rise := sin(clampf(jump / 1.6, 0.0, 1.0) * PI)
			var at := Vector2(4.0 * jump, -5.0 * jump - 7.0 * rise)
			var fade := 1.0 - smoothstep(2.0, 3.2, jump)
			# il riflesso scuro sull'acqua, sotto il corpo
			_pose(i, at + Vector2(9, 12) * rise, SIZE, Color(0.0, 0.05, 0.1, 0.30 * fade))
			var blend := clampf((jump - POSES[i]) / maxf(POSES[i + 1] - POSES[i], 0.01), 0.0, 1.0)
			var tint := Color(0.96, 0.98, 1.0, fade)
			_pose(i, at, SIZE, tint)
			if blend > 0.55 and i < 9:
				_pose(i + 1, at, SIZE, Color(tint, fade * (blend - 0.55) * 2.0))
		var tail := t - FLUKE
		if tail >= 0.0 and tail < 1.9:
			# la coda si alza e scivola giù: la riga dell'acqua taglia il disegno dal basso
			var up := smoothstep(0.0, 0.5, tail) * (1.0 - smoothstep(1.1, 1.9, tail))
			var water_line := 140.0
			var hidden := (1.0 - up) * 66.0
			var region := Rect2(Vector2(2, 2) * CELL, Vector2(CELL.x, water_line - hidden))
			var at := Vector2(-12, -34) - CELL * SIZE * 0.5 + Vector2(0, hidden * SIZE)
			draw_texture_rect_region(_sheet, Rect2(at, region.size * SIZE), region, Color(0.96, 0.98, 1.0, minf(1.0, up * 3.0)))

	func _pose(i: int, at: Vector2, size: float, tint: Color) -> void:
		draw_set_transform(at, _turn)
		draw_texture_rect_region(_sheet, Rect2(-CELL * size * 0.5, CELL * size), Rect2(Vector2(i % 4, i / 4) * CELL, CELL), tint)
		draw_set_transform(Vector2.ZERO)


class Submarine extends Base:
	var _boat: Sprite2D
	var _under: Sprite2D
	var _wash: ShaderMaterial

	func start() -> bool:
		var left := env.rng.randf() < 0.5
		var area := Rect2(52 if left else 232, 60, 76, 110)
		var at := spot(area, func(p: Vector2) -> bool: return env.water(p, 34.0))
		if at == Vector2.INF:
			at = spot(Rect2(40, 50, 280, 170), func(p: Vector2) -> bool: return env.water(p, 34.0))
		if at == Vector2.INF:
			return false
		plant(at)
		drag = 0.5
		duration = 8.0
		var holder := Node2D.new()
		holder.rotation = env.rng.randf_range(-0.6, 0.6)
		add_child(holder)
		_wash = Sea.wash(holder, 76.0, 12.0, env.rng.randf())
		_under = Sprite2D.new()
		_under.texture = load("res://assets/enemies/sea/submarine_under.png")
		_under.scale = Vector2.ONE * 0.35
		holder.add_child(_under)
		_boat = Sea.hull(holder, load("res://assets/enemies/sea/submarine.png"), 0.35, 76.0, 12.0, 0.31)
		# più scuro e velato dei mezzi veri: è lontano, non è un bersaglio
		holder.modulate = Color(0.80, 0.86, 0.94)
		return true

	func step(delta: float) -> void:
		# affiora di colpo, respira un momento e si rituffa: è uno che scappa, non un bersaglio che resta lì
		var up := smoothstep(1.0, 2.4, t) * (1.0 - smoothstep(3.6, 5.4, t))
		var water := lerpf(1.6, -0.25, up)
		(_boat.material as ShaderMaterial).set_shader_parameter(&"water", water)
		(_boat.material as ShaderMaterial).set_shader_parameter(&"fade", smoothstep(0.9, 1.6, t) * (1.0 - smoothstep(4.9, 5.6, t)))
		_under.modulate.a = smoothstep(0.1, 1.1, t) * (1.0 - up) * (1.0 - smoothstep(6.0, 7.6, t)) * 0.9
		_wash.set_shader_parameter(&"age", t)
		_wash.set_shader_parameter(&"sink", clampf(1.0 - up, 0.0, 1.0) * 0.6)
		_wash.set_shader_parameter(&"fade", smoothstep(0.5, 1.8, t) * (1.0 - smoothstep(6.2, 8.0, t)) * 0.8)
		var along := Vector2(0, -1).rotated((_boat.get_parent() as Node2D).rotation)
		if beat(0.18, delta, 0.6, 2.2) or beat(0.18, delta, 3.6, 5.8):
			env.puff(Kit.layer(&"boil"), position + along * env.rng.randf_range(-36, 36), 1.8)
		if passed(1.6, delta) or passed(5.0, delta):
			env.puff(Kit.layer(&"spray"), position + along * 10.0, 1.0)
			env.puff(Kit.layer(&"foam"), position, 3.0)
		# rompe il pelo dell'acqua di prua: una colonna bianca, poi l'acqua che gli scorre giù dai fianchi
		if passed(1.4, delta):
			env.puff(Kit.layer(&"column"), position + along * 30.0, 1.0)
			env.puff(Kit.layer(&"drops"), position + along * 20.0, 1.0)
			Vfx.play(&"splash_large", env.to_global(position + along * 14.0), 1.0)
			env.rumble(0.06, &"esplosione_acqua", 0.3)
		if beat(0.12, delta, 1.4, 3.0):
			var flank := along.orthogonal() * (7.0 if env.rng.randf() < 0.5 else -7.0)
			env.puff(Kit.layer(&"boil"), position + along * env.rng.randf_range(-34, 34) + flank, 1.4)
		if beat(0.25, delta, 2.4, 3.8):
			env.puff(Kit.layer(&"boil"), position - along * 40.0, 1.5)
			env.puff(Kit.layer(&"boil"), position + along * 36.0, 1.1)


class Wreck extends Base:
	var _ship: Sprite2D
	var _wash: ShaderMaterial
	var _holder: Node2D
	var _gas: VfxLayer

	func start() -> bool:
		var at := spot(Sea.AREA, func(p: Vector2) -> bool: return env.water(p, 46.0), 55.0)
		if at == Vector2.INF:
			at = spot(Rect2(40, 40, 280, 190), func(p: Vector2) -> bool: return env.water(p, 30.0))
		if at == Vector2.INF:
			return false
		plant(at)
		drag = 0.5
		duration = 12.0
		_gas = Kit.layer(&"toxic" if env.place == &"dead_fleet" or env.place == &"toxic_bay" else &"spray")
		_holder = Node2D.new()
		_holder.rotation = env.rng.randf_range(-0.9, 0.9)
		add_child(_holder)
		_wash = Sea.wash(_holder, 112.0, 19.0, env.rng.randf())
		_ship = Sea.hull(_holder, load("res://assets/enemies/sea/destroyer_dead.png"), 0.34, 112.0, 19.0, 0.73)
		(_ship.material as ShaderMaterial).set_shader_parameter(&"char_amount", 0.75)
		return true

	func step(delta: float) -> void:
		var own := clampf((t - 2.0) / 7.0, 0.0, 1.0)
		var water := -0.2 + 1.8 * own * own
		(_ship.material as ShaderMaterial).set_shader_parameter(&"water", water)
		(_ship.material as ShaderMaterial).set_shader_parameter(&"fade", smoothstep(0.0, 1.0, t) * (1.0 - smoothstep(0.82, 1.0, own)))
		# si corica e scivola di poppa
		_ship.scale = Vector2(0.34 * (1.0 - 0.22 * own), 0.34 * (1.0 - 0.1 * own))
		_ship.rotation = 0.22 * own * own
		_wash.set_shader_parameter(&"age", t)
		_wash.set_shader_parameter(&"sink", own)
		_wash.set_shader_parameter(&"fade", smoothstep(0.0, 1.5, t) * (1.0 - smoothstep(10.0, 12.0, t)))
		var along := Vector2(0, -1).rotated(_holder.rotation)
		if beat(0.2, delta, 0.2, 6.0):
			env.puff(Kit.layer(&"smoke"), position + along * env.rng.randf_range(-6, 30), 1.9)
		# a bordo brucia ancora
		if beat(0.22, delta, 0.2, 4.5):
			env.puff(Kit.layer(&"ember_fire"), position + along * env.rng.randf_range(8, 28) + Vector2(env.rng.randf_range(-4, 4), 0), 1.3)
		if beat(0.2, delta, 2.0, 9.0):
			env.puff(Kit.layer(&"boil"), position + along * env.rng.randf_range(-50, 50) + along.orthogonal() * env.rng.randf_range(-12, 12), 1.9)
		for when: float in [2.2, 4.6, 7.0]:
			if passed(when, delta):
				var at := position + along * env.rng.randf_range(-40, 40)
				env.puff(Kit.layer(&"column"), at, 1.2)
				env.puff(Kit.layer(&"foam"), at, 1.6)
				env.rumble(0.07, &"esplosione_acqua", 0.3)
		if passed(8.8, delta):
			env.puff(_gas, position, 1.6)
			env.puff(Kit.layer(&"spray"), position, 1.8)
			env.puff(Kit.layer(&"foam"), position, 3.0)
			env.rumble(0.12, &"esplosione_media", 0.3)


class Kraken extends Base:
	## Braccia: da dove escono (rispetto al veliero), dove arriva la punta, quando partono.
	const ARMS: Array[Array] = [
		[Vector2(-52, 6), Vector2(14, -20), 0.3, 1.0], [Vector2(50, -18), Vector2(-12, 4), 0.8, -1.0],
		[Vector2(-40, 46), Vector2(8, 24), 1.4, -1.0], [Vector2(46, 38), Vector2(-4, -36), 1.9, 1.0]]
	const POINTS := 10
	const PACE := 1.0 / 32.0      ## le braccia si rifanno a questo passo: fra una volta e l'altra scorrono e basta

	var _ship: Sprite2D
	var _wash: ShaderMaterial
	var _arms: Node2D
	var _skin: Texture2D
	var _sucker: Texture2D
	var _spine := PackedVector2Array()
	var _widths := PackedFloat32Array()
	var _since := 1.0

	func start() -> bool:
		var at := spot(Rect2(105, 60, 150, 100), func(p: Vector2) -> bool: return env.water(p, 56.0), 65.0)
		if at == Vector2.INF:
			at = spot(Rect2(70, 40, 220, 180), func(p: Vector2) -> bool: return env.water(p, 36.0), 50.0)
		if at == Vector2.INF:
			return false
		plant(at)
		drag = 0.55
		duration = 11.0
		_skin = load("res://assets/enemies/raiders/tentacle_skin.webp")
		_sucker = load("res://assets/enemies/raiders/sucker.webp")
		_spine.resize(POINTS)
		_widths.resize(POINTS)
		_wash = Sea.wash(self, 118.0, 38.0, env.rng.randf())
		_ship = Sea.hull(self, load("res://assets/enemies/raiders/galleon.webp"), 0.26, 120.0, 52.0, 0.11)
		_ship.self_modulate = Color(0.82, 0.82, 0.9)
		_arms = Node2D.new()
		_arms.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		_arms.draw.connect(_draw_arms)
		add_child(_arms)
		return true

	func step(delta: float) -> void:
		var pull := smoothstep(3.4, 7.8, t)
		var water := -0.3 + 1.9 * pull * pull
		(_ship.material as ShaderMaterial).set_shader_parameter(&"water", water)
		(_ship.material as ShaderMaterial).set_shader_parameter(&"fade", smoothstep(0.0, 0.8, t) * (1.0 - smoothstep(7.4, 8.4, t)))
		# il veliero rolla sotto le strette, poi va giù di sbieco
		_ship.rotation = sin(t * 3.4) * 0.05 * smoothstep(1.4, 2.6, t) * (1.0 - pull) + 0.45 * pull * pull
		_ship.scale = Vector2.ONE * 0.26 * (1.0 - 0.18 * pull)
		_ship.position = Vector2(4.0, 8.0) * pull
		_wash.set_shader_parameter(&"age", t)
		_wash.set_shader_parameter(&"sink", pull)
		_wash.set_shader_parameter(&"fade", smoothstep(2.0, 4.0, t) * (1.0 - smoothstep(10.0, 12.0, t)))
		for arm: Array in ARMS:
			if passed(arm[2], delta):
				env.puff(Kit.layer(&"spray"), position + arm[0], 1.3)
				env.puff(Kit.layer(&"foam"), position + arm[0], 1.3)
				env.rumble(0.05, &"esplosione_acqua", 0.25)
			if beat(0.45, delta, arm[2], 7.4):
				env.puff(Kit.layer(&"boil"), position + (arm[0] as Vector2) * (1.0 - 0.3 * pull), 1.7)
		if passed(3.6, delta):
			env.puff(Kit.layer(&"rocks"), position, 1.0)
			env.rumble(0.16, &"esplosione_media", 0.35)
		if beat(0.16, delta, 4.2, 8.0):
			env.puff(Kit.layer(&"boil"), position + Vector2(env.rng.randf_range(-18, 18), env.rng.randf_range(-40, 40)), 1.8)
		if passed(8.0, delta):
			env.puff(Kit.layer(&"column"), position, 1.2)
			env.puff(Kit.layer(&"spray"), position, 2.0)
			env.puff(Kit.layer(&"foam"), position, 3.2)
			env.rumble(0.14, &"esplosione_acqua", 0.5)
		_since += delta
		if _since >= PACE:
			_since = 0.0
			_arms.queue_redraw()
		queue_redraw()

	## La bestia vera sta sotto: una macchia scura che sale sotto il veliero.
	func _draw() -> void:
		var on := smoothstep(0.0, 1.6, t) * (1.0 - smoothstep(8.0, duration, t))
		var breathe := 1.0 + 0.05 * sin(t * 2.2)
		Kit.draw_glow(self, Vector2(0, 8), Vector2(66, 82) * breathe, Color(0.03, 0.0, 0.07, 0.8 * on))

	func _draw_arms() -> void:
		for i in (3 if env.low() else ARMS.size()):
			var arm: Array = ARMS[i]
			var grown := smoothstep(0.0, 1.8, t - float(arm[2]))
			var gone := smoothstep(7.2 + 0.2 * i, 9.0 + 0.2 * i, t)
			if grown <= 0.01 or gone >= 0.99:
				continue
			var pull := smoothstep(3.4, 7.8, t)
			var base: Vector2 = (arm[0] as Vector2) * (1.0 - 0.25 * pull)
			var tip: Vector2 = (arm[1] as Vector2) * (1.0 - 0.4 * pull) + Vector2(4, 8) * pull
			var side: float = arm[3]
			var bend := (tip - base).orthogonal().normalized() * side * 26.0
			var reach := grown * (1.0 - gone)
			for k in POINTS:
				var u := k / float(POINTS - 1) * reach
				var sway := sin(u * 5.0 - t * 2.6 + i) * 4.0 * u
				# un arco che scavalca il ponte e in punta si arriccia
				var curl := maxf(0.0, u - 0.7) / 0.3
				var p := base.lerp(tip, u) + bend * sin(u * PI) + bend.normalized() * sway
				p += (tip - base).rotated(side * 2.3).normalized() * curl * curl * 13.0
				p.y -= sin(u * PI) * 10.0
				_spine[k] = p
				_widths[k] = lerpf(6.0, 0.8, pow(k / float(POINTS - 1), 0.9))
			var wet := 0.2 + 0.8 * gone
			var tint := Color(0.62, 0.55, 0.72, 1.0 - smoothstep(0.6, 1.0, gone))
			TentacleSkin.draw(_arms, _spine, _widths, _skin, _sucker, side, wet, tint)


const Sea := preload("living_events_sea.gd")
