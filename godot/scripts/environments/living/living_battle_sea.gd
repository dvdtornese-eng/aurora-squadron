class_name LivingBattleSea
extends RefCounted
## Le scene sull'acqua: squadre che si cannoneggiano (anche velieri), siluranti, relitti che bruciano, balene, creature e meduse,
## il Kraken sul veliero, zattere inseguite dagli annegati.


## Due file di navi che si scambiano bordate. cfg: a, b (immagini), scale, n, gap, speed, powder (velieri: fumo bianco e palle),
## color (i traccianti), sinks (quante possono affondare), space (astronavi: niente acqua, raggi al posto delle salve pesanti).
class Fleet extends LivingBattleScene:
	var sides: Array = [[], []]
	var sunk := 0
	var dir := Vector2.UP

	func start() -> void:
		reach = 190.0
		var up := 1.0 if rng().randf() < 0.5 else -1.0
		var tilt := rng().randf_range(-0.28, 0.28)
		dir = Vector2(sin(tilt), cos(tilt) * up)
		var across := Vector2(dir.y, -dir.x)
		var gap: float = cfg.get("gap", 108.0)
		var scale: float = cfg.get("scale", 0.62)
		for side in 2:
			var ids: Array = cfg.a if side == 0 else cfg.b
			var n := some(int(cfg.get("n", 2)))
			for i in n:
				var id: StringName = ids[rng().randi() % ids.size()]
				var off := across * (gap * 0.5) * (1.0 if side == 0 else -1.0) * rng().randf_range(0.85, 1.15)
				off += dir * ((i - (n - 1) * 0.5) * 72.0 + rng().randf_range(-12.0, 12.0) + (26.0 if side == 1 else 0.0))
				var u := add(id, scale, Vector2(x, wy) + off, false, not cfg.get("space", false))
				u.vel = dir * float(cfg.get("speed", 7.0))
				u.face(dir)
				u.cd = rng().randf_range(0.3, 2.0)
				u.hp = 3 + rng().randi() % 2
				var h: Vector2 = ShipWake.HULL.get(id, Vector2(u.info.w * 0.4, u.info.h * 0.85))
				u.hull = h
				sides[side].append(u)

	func update(delta: float) -> bool:
		for side in 2:
			for u: LivingBattleUnit in sides[side].duplicate():
				advance(u, delta)
				u.face(dir.rotated(sin(u.t * 0.4) * 0.05))
				var foe := pick(_typed(sides[1 - side]))
				u.aim = NAN
				if foe != null and not u.dead:
					var to := bg.at(foe.pos) - bg.at(u.pos)
					u.aim = atan2(to.y, to.x) + PI / 2.0
					u.cd -= delta
					if u.cd <= 0.0:
						var powder: bool = cfg.get("powder", false)
						u.cd = rng().randf_range(2.2, 3.8) if powder else rng().randf_range(0.9, 2.3)
						if bg.calm:
							u.cd *= 3.0
						if powder:
							_broadside(u, foe)
						else:
							_volley(u, foe)
				if u.burning:
					burn(u, delta, Vector2(0.0, u.hull.y * 0.12), 4.6 * clampf(u.hull.y / 80.0, 0.7, 1.3))
				if cfg.get("space", false) and foe != null and not u.dead:
					# un raggio tenue che si accende a tratti fra chi spara e il suo bersaglio
					var beam := sin(u.t * 1.7 + u.hp * 2.0)
					if beam > 0.82 and not bg.calm:
						var c := color("beam", VIOLET)
						bg.beams.add(bg.at(u.pos), bg.at(foe.pos), 5.0, Color(c, 0.55 * (beam - 0.82) / 0.18))
				if u.doom > 0.0:
					_sink(u, side, delta)
					if u.spr == null:
						continue
				u.place(bg)
		return true

	func _typed(list: Array) -> Array[LivingBattleUnit]:
		var out: Array[LivingBattleUnit] = []
		out.assign(list)
		return out

	func _volley(u: LivingBattleUnit, foe: LivingBattleUnit) -> void:
		var bow := -0.27 if rng().randf() < 0.5 else 0.28
		var from := u.point(Vector2(0.0, u.hull.y * bow))
		var to := near(foe.pos, 24.0)
		var screen_dir := (bg.at(to) - bg.at(from)).normalized()
		bg.muzzle(bg.at(from), screen_dir, 9.0)
		var lucky := rng().randf() < 0.3
		if lucky:
			to = near(foe.point(Vector2(0.0, u.hull.y * rng().randf_range(-0.25, 0.25))), 3.0)
		var time := from.distance_to(to) / 190.0
		var tint := color("color", RED)
		if rng().randf() < 0.45 and not cfg.get("space", false):      # salva pesante, ad arco
			bg.shots.fire(LivingBattleShots.Kind.SHELL, from, to, time * 1.7, tint, 26.0, _land.bind(foe, lucky))
		else:                          # raffica di traccianti bassi
			for i in some(4):
				var miss := near(to, 7.0)
				bg.shots.fire(LivingBattleShots.Kind.TRACER, from, miss, time * 0.8, tint, 0.0,
						_land.bind(foe, lucky) if i == 0 else Callable(), i * 0.07)

	func _broadside(u: LivingBattleUnit, foe: LivingBattleUnit) -> void:
		var local := (bg.at(foe.pos) - bg.at(u.pos)).rotated(-u.angle)
		var flank := signf(local.x) if local.x != 0.0 else 1.0
		var lucky := rng().randf() < 0.34
		for i in some(4):
			var at := u.point(Vector2(flank * u.hull.x * 0.55, u.hull.y * (i - 1.5) * 0.17))
			var out := Vector2(flank, 0.0).rotated(u.angle)
			bg.smoke(bg.at(at) + out * 5.0, 3.8, rng().randf_range(2.0, 3.0), out * 16.0, 0.52, 0.55, 2.8, i * 0.06)
			if not Settings.reduced_flashes and i % 2 == 0:
				bg.muzzle(bg.at(at), out, 7.0)
			var to := near(foe.pos, 26.0)
			if lucky and i == 1:
				to = near(foe.pos, 5.0)
			bg.shots.fire(LivingBattleShots.Kind.BALL, at, to, at.distance_to(to) / 110.0, RED, 12.0, _land.bind(foe, lucky and i == 1), i * 0.06)

	## L'arrivo di un colpo: colonna d'acqua, o scoppio sullo scafo.
	func _land(to: Vector2, foe: LivingBattleUnit, hit: bool) -> void:
		if not hit or foe.spr == null or foe.dead:
			if not cfg.get("space", false):
				bg.splash(bg.at(to), rng().randf_range(5.5, 8.5))
			return
		bg.blast(bg.at(to), 7.5, false)
		foe.hp -= 1
		if foe.hp <= 2:
			foe.burning = true
		if foe.hp <= 0 and sunk < int(cfg.get("sinks", 1)):
			sunk += 1
			foe.dead = true
			foe.burning = true
			foe.doom = 0.001
			bg.blast(bg.at(foe.pos), 14.0, true)
		foe.hp = maxi(foe.hp, 1) if not foe.dead else 0

	## Affonda: si inclina, si accorcia, va giù fra la schiuma e lascia la nafta.
	func _sink(u: LivingBattleUnit, side: int, delta: float) -> void:
		var before := u.doom
		u.doom += delta / 7.0
		u.vel *= exp(-delta * 1.2)
		var k := minf(u.doom, 1.0)
		var dark := Color.WHITE.lerp(Color(0.45, 0.55, 0.62), k)
		dark.a = 1.0 - smoothstep(0.55, 1.0, k)
		u.tint(dark)
		u.place(bg)
		u.spr.scale *= Vector2(1.0 - 0.15 * k, 1.0 - 0.3 * k * k)
		u.spr.rotation += 0.28 * k
		if u.wake != null:
			u.wake.modulate.a = maxf(0.0, 1.0 - k * 2.2)
		if cfg.get("space", false):
			if int(before * 9.0) != int(u.doom * 9.0):
				bg.blast(bg.at(near(u.pos, u.hull.y * u.size * 0.3)), 6.0, false)
		elif int(before * 9.0) != int(u.doom * 9.0):
			bg.ring(bg.at(near(u.pos, u.hull.y * u.size * 0.3)), 5.0, 22.0, 1.6, Color(0.7, 0.82, 0.86, 0.6))
		if u.doom >= 1.0:
			if not cfg.get("space", false):
				bg.splash(bg.at(u.pos), 12.0)
				bg.mark(bg.at(u.pos), u.hull.y * u.size * 0.45, 1.7, 9.0, Color(0.02, 0.05, 0.06, 0.55), VfxLayer.Mark.PATCH)
			sides[side].erase(u)
			drop(u)


## Aerosiluranti a pelo d'acqua contro una nave: sganciano, la scia del siluro corre, la colonna si alza. cfg: ship, plane.
class TorpedoRun extends LivingBattleScene:
	var ship: LivingBattleUnit
	var planes: Array[LivingBattleUnit] = []
	var torpedoes: Array[Dictionary] = []
	var wait := 0.6
	var runs := 0

	func start() -> void:
		reach = 170.0
		var dir := Vector2.from_angle(rng().randf_range(-0.5, 0.5) + (PI / 2.0 if rng().randf() < 0.5 else -PI / 2.0))
		ship = add(cfg.ship, cfg.get("scale", 0.66), Vector2(x, wy), false, true)
		ship.vel = dir * 8.0
		ship.face(dir)
		ship.hull = ShipWake.HULL.get(cfg.ship, Vector2(14, 80))

	func _launch() -> void:
		runs += 1
		var side := 1.0 if x < K.W / 2.0 else -1.0
		for i in some(2):
			var from := ship.pos + Vector2(side * (190.0 + i * 26.0), rng().randf_range(-60.0, 60.0) + i * 30.0)
			var p := add(cfg.get("plane", &"wildcat"), 0.36, from, true)
			p.vel = (ship.pos + ship.vel * 2.0 - from).normalized() * 74.0
			p.tag = 0.0
			p.face(p.vel)
			planes.append(p)

	func update(delta: float) -> bool:
		wait -= delta
		if wait <= 0.0 and runs < 2 and planes.is_empty() and not bg.calm:
			_launch()
			wait = 6.0
		advance(ship, delta)
		if ship.hp <= 2:
			burn(ship, delta, Vector2(0, 8), 4.5)
		ship.place(bg)
		for p: LivingBattleUnit in planes.duplicate():
			advance(p, delta)
			var far := p.pos.distance_to(ship.pos)
			if p.tag == 0.0 and far < 112.0:
				p.tag = 1.0
				var aim := near(ship.pos + ship.vel * 3.0, 14.0)
				torpedoes.append({at = p.pos, to = aim, t = 0.0, time = p.pos.distance_to(aim) / 42.0, puff = 0.0})
				bg.splash(bg.at(p.pos), 3.5)
			if p.tag == 1.0:      # tira su e vira via
				p.vel = p.vel.rotated(0.7 * delta)
				p.face(p.vel)
				if far > 75.0 and rng().randf() < delta * 2.0 and not bg.calm:
					bg.shots.fire(LivingBattleShots.Kind.TRACER, ship.pos, near(p.pos + p.vel * 0.4, 12.0), 0.45, RED)
			p.bank(0.0 if p.tag == 0.0 else 0.7)
			p.place(bg, 9.0)
			if far > 260.0 and p.t > 2.0:
				planes.erase(p)
				drop(p)
		for i in range(torpedoes.size() - 1, -1, -1):
			var tp := torpedoes[i]
			tp.t += delta
			var k := minf(1.0, tp.t / tp.time)
			var at: Vector2 = (tp.at as Vector2).lerp(tp.to, k)
			tp.puff -= delta
			if tp.puff <= 0.0:
				tp.puff = 0.12 if not bg.low else 0.24
				bg.ring(bg.at(at), 1.4, 5.5, 1.5, Color(0.76, 0.87, 0.9, 0.5))
			if k >= 1.0:
				var hit := at.distance_to(ship.pos) < 30.0
				bg.splash(bg.at(at), 13.0)
				if hit:
					bg.blast(bg.at(at), 10.0, true)
					ship.hp -= 1
				torpedoes.remove_at(i)
		return true


## Navi morte che bruciano e scendono piano, fra la nafta. cfg: ships, scale.
class Derelicts extends LivingBattleScene:
	func start() -> void:
		reach = 150.0
		for i in some(rng().randi_range(2, 3)):
			var id: StringName = cfg.ships[rng().randi() % cfg.ships.size()]
			var u := add(id, cfg.get("scale", 0.6) * rng().randf_range(0.85, 1.1), Vector2(x, wy) + Vector2(rng().randf_range(-55.0, 55.0), (i - 1) * 70.0))
			u.angle = rng().randf() * TAU
			u.hp = i
			u.tint(Color(0.62, 0.62, 0.66))

	func update(delta: float) -> bool:
		for u in units:
			u.t += delta
			var sway := sin(u.t * 0.7) * 0.05
			u.place(bg)
			var k := u.info.scale * u.size as float
			u.spr.scale = Vector2(k * (0.92 + sway * 0.4), k * 0.9)
			u.spr.rotation += sway
			for p in u.pieces:
				p.spr.rotation += sway
			if u.hp < 2 or not cfg.get("quiet", false):
				burn(u, delta, Vector2(0.0, (u.hp - 1) * 12.0), 4.6)
			u.cd -= delta
			if u.cd <= 0.0:
				u.cd = rng().randf_range(0.8, 1.6)
				bg.ring(bg.at(near(u.pos, 18.0)), 4.0, 18.0, 2.2, Color(0.55, 0.68, 0.72, 0.4))
				if rng().randf() < 0.12:
					bg.blast(bg.at(near(u.pos, 12.0)), 6.0, true)
		return true


## Balene: nuotano sotto il pelo dell'acqua, affiorano e soffiano, alzano la coda e vanno giù.
class Whales extends LivingBattleScene:
	func start() -> void:
		reach = 130.0
		var dir := Vector2.from_angle(rng().randf() * TAU)
		for i in some(rng().randi_range(2, 3)):
			var u := add(&"whale", rng().randf_range(0.55, 0.85) * (1.0 if i < 2 else 0.6), Vector2(x, wy) + Vector2(rng().randf_range(-45, 45), rng().randf_range(-55, 55)), false)
			u.vel = dir * rng().randf_range(8.0, 11.0)
			u.face(dir)
			u.tag = rng().randf_range(0.0, 8.0)

	func update(delta: float) -> bool:
		for u in units:
			advance(u, delta)
			var before := fmod(u.tag, 9.0)
			u.tag += delta
			var phase := fmod(u.tag, 9.0)
			# 0..1 affiora, 1..5 in superficie, 5..6 coda, poi sotto
			var up := smoothstep(0.0, 1.2, phase) * (1.0 - smoothstep(5.2, 6.4, phase))
			var c := Color(0.42, 0.62, 0.72, 0.34).lerp(Color(1, 1, 1, 1), up)
			u.tint(c)
			u.spr.frame = 2 if phase > 4.9 and phase < 6.4 else (int(u.t * 1.6) % 2)
			u.place(bg)
			if up > 0.6 and rng().randf() < delta * 1.6:
				bg.ring(bg.at(u.pos), 6.0, 22.0, 1.8, Color(0.75, 0.87, 0.9, 0.5))
			if before < 1.4 and phase >= 1.4:      # lo sfiato
				bg.splash(bg.at(u.point(Vector2(0.0, -12.0))), 6.0, Color(0.82, 0.88, 0.92))
			if before < 5.9 and phase >= 5.9:
				bg.splash(bg.at(u.point(Vector2(0.0, 22.0))), 7.0)
		return true


## Creature d'acqua che nuotano in branco e, se c'è `boat`, si azzuffano con le barche. cfg: beast, n, scale, speed, boat, spit, frames.
class Swimmers extends LivingBattleScene:
	var beasts: Array[LivingBattleUnit] = []
	var boats: Array[LivingBattleUnit] = []
	var centre := Vector2.ZERO
	var turn := 1.0

	func start() -> void:
		reach = 150.0
		centre = Vector2(x, wy)
		turn = 1.0 if rng().randf() < 0.5 else -1.0
		if cfg.has("boat"):
			for i in some(2):
				var b := add(cfg.boat, cfg.get("boat_scale", 0.66), centre + Vector2(rng().randf_range(-16, 16), (i - 0.5) * 62.0), false, true)
				b.hull = ShipWake.HULL.get(cfg.boat, Vector2(13, 34))
				b.face(Vector2.from_angle(rng().randf() * TAU))
				b.cd = rng().randf_range(0.5, 1.5)
				boats.append(b)
		var n := some(int(cfg.get("n", 3)))
		for i in n:
			var u := add(cfg.beast, cfg.get("scale", 0.55) * rng().randf_range(0.8, 1.15), centre)
			u.tag = TAU * i / n + rng().randf_range(-0.3, 0.3)
			u.hp = i
			beasts.append(u)

	func update(delta: float) -> bool:
		var speed: float = cfg.get("speed", 0.35)
		for u in beasts:
			u.t += delta
			u.tag += delta * speed * turn
			var r := 58.0 + 14.0 * sin(u.t * 0.7 + u.hp)
			var before := u.pos
			u.pos = centre + Vector2(cos(u.tag) * r, sin(u.tag) * r * 1.3)
			if before != u.pos:
				u.face(u.pos - before)
			u.angle += sin(u.t * 3.0) * 0.08
			var frames: int = u.info.frames
			u.spr.frame = int(u.info.level) if frames < 2 else clampi(int(u.info.level) + roundi(sin(u.t * 2.2)), 0, frames - 1)
			# mezzo sotto il pelo dell'acqua
			var dive := snappedf(0.5 + 0.5 * sin(u.t * 0.9 + u.hp * 2.0), 0.5)
			u.tint(Color(0.55, 0.75, 0.80, 0.62).lerp(Color.WHITE, dive))
			u.place(bg)
			u.cd -= delta
			if u.cd <= 0.0:
				u.cd = rng().randf_range(0.45, 0.8)
				bg.ring(bg.at(u.point(Vector2(0, u.info.h * 0.3))), 3.0, 13.0, 1.7, Color(0.66, 0.82, 0.84, 0.42))
			var prey := pick(boats)
			if prey != null and cfg.has("spit") and rng().randf() < delta * 0.45 and not bg.calm:
				var to := near(prey.pos, 14.0)
				bg.shots.fire(LivingBattleShots.Kind.BOLT, u.pos, to, u.pos.distance_to(to) / 90.0, color("spit", TEAL), 8.0, _splat.bind(prey))
		for b in boats:
			b.t += delta
			var foe := pick(beasts)
			b.aim = NAN
			if foe != null:
				var to := bg.at(foe.pos) - bg.at(b.pos)
				b.aim = atan2(to.y, to.x) + PI / 2.0
				b.cd -= delta
				if b.cd <= 0.0 and not bg.calm:
					b.cd = rng().randf_range(1.0, 2.2)
					var aim := near(foe.pos, 16.0)
					bg.muzzle(bg.at(b.pos), to.normalized(), 7.0)
					for i in some(3):
						bg.shots.fire(LivingBattleShots.Kind.TRACER, b.pos, near(aim, 6.0), b.pos.distance_to(aim) / 170.0, RED, 0.0,
								_water.bind() if i == 0 else Callable(), i * 0.07)
			if b.burning:
				burn(b, delta, Vector2.ZERO, 3.4)
			b.place(bg)
		return true

	func _water(to: Vector2) -> void:
		bg.splash(bg.at(to), 5.0)

	func _splat(to: Vector2, prey: LivingBattleUnit) -> void:
		var at := bg.at(to)
		bg.book(VfxLayer.Book.WATER, at, 5.0, 9.0, 0.9, Vector2.ZERO, Color(0.34, 0.62, 0.34), 0.0, 0.8)
		bg.ring(at, 3.0, 17.0, 1.2, Color(0.45, 0.72, 0.45, 0.5))
		if prey.spr != null and to.distance_to(prey.pos) < 10.0:
			prey.hp -= 1
			prey.burning = prey.hp <= 1


## Meduse che salgono e si lasciano portare, pulsando, con un alone tenue.
class Jellies extends LivingBattleScene:
	func start() -> void:
		reach = 150.0
		var drift := Vector2.from_angle(rng().randf() * TAU) * 5.0
		for i in some(rng().randi_range(5, 8)):
			var u := add(&"jelly", rng().randf_range(0.45, 1.0), Vector2(x, wy) + Vector2(rng().randf_range(-70, 70), rng().randf_range(-90, 90)), false)
			u.vel = drift * rng().randf_range(0.6, 1.4)
			u.angle = drift.angle() * 0.2 + rng().randf_range(-0.4, 0.4)
			u.tag = rng().randf() * TAU

	func update(delta: float) -> bool:
		for u in units:
			advance(u, delta)
			var beat := sin(u.t * 2.4 + u.tag)
			u.spr.frame = 1 if beat < -0.2 else 0
			var under := snappedf(0.5 + 0.5 * sin(u.t * 0.5 + u.tag * 2.0), 0.5)
			u.tint(Color(0.7, 0.8, 0.95, 0.5).lerp(Color(1, 1, 1, 0.92), under))
			u.pos += Vector2(-sin(u.angle), cos(u.angle)) * maxf(0.0, beat) * 9.0 * delta
			u.place(bg)
			u.spr.scale *= Vector2(1.0 + 0.07 * beat, 1.0 - 0.07 * beat)
			u.cd -= delta
			if u.cd <= 0.0:
				u.cd = rng().randf_range(1.6, 3.2)
				bg.glow(bg.at(u.pos), 22.0 * u.size, 1.4, Color(0.34, 0.36, 0.95, 0.22))
				bg.ring(bg.at(u.pos), 5.0 * u.size, 19.0 * u.size, 1.8, Color(0.5, 0.6, 0.9, 0.3))
		return true


## I tentacoli salgono attorno a un veliero, lo stringono e lo trascinano giù. cfg: ship.
class Kraken extends LivingBattleScene:
	var ship: LivingBattleUnit
	var arms: Array[LivingBattleUnit] = []

	func start() -> void:
		reach = 140.0
		ship = add(cfg.ship, 0.62, Vector2(x, wy))
		ship.hull = Vector2(28, 90)
		ship.angle = rng().randf_range(-0.5, 0.5)
		for i in some(4):
			var side := -1.0 if i % 2 == 0 else 1.0
			var a := add(&"tentacle", rng().randf_range(0.8, 1.05), Vector2(x, wy) + Vector2(side * rng().randf_range(26, 36), (i - 1.5) * 22.0), false)
			a.hp = int(side)
			a.tag = i * 0.9
			arms.append(a)

	func update(delta: float) -> bool:
		ship.t += delta
		var k := clampf((ship.t - 7.0) / 8.0, 0.0, 1.0)      # dopo un po' la trascina sotto
		var rock := sin(ship.t * 2.6) * 0.12 * (1.0 - k)
		var tint := Color.WHITE.lerp(Color(0.4, 0.55, 0.62), k)
		tint.a = 1.0 - smoothstep(0.6, 1.0, k)
		ship.tint(tint)
		ship.place(bg)
		ship.spr.rotation += rock
		ship.spr.scale *= 1.0 - 0.25 * k
		for a in arms:
			a.t += delta
			var rise := smoothstep(0.2 + a.tag * 0.4, 2.0 + a.tag * 0.4, ship.t) * (1.0 - smoothstep(0.75, 1.0, k))
			var grip := sin(a.t * 1.7 + a.tag) * 0.24
			# il tentacolo è disegnato ritto: la punta si piega verso la nave
			a.angle = -a.hp * (PI / 2.0 - 0.5 + grip) if a.hp != 0 else 0.0
			a.tint(Color(0.55, 0.70, 0.75, 0.0).lerp(Color.WHITE, rise))
			a.place(bg)
			a.spr.scale *= Vector2(-1.0 if a.hp < 0 else 1.0, 1.0) * (0.45 + 0.55 * rise)
			a.cd -= delta
			if a.cd <= 0.0 and rise > 0.05 and rise < 1.5:
				a.cd = rng().randf_range(0.5, 1.0)
				bg.ring(bg.at(a.point(Vector2(0, 18))), 5.0, 20.0, 1.6, Color(0.7, 0.84, 0.86, 0.6))
				if rise < 0.6:
					bg.splash(bg.at(a.point(Vector2(0, 14))), 8.0)
		ship.cd -= delta
		if ship.cd <= 0.0 and k < 0.6 and not bg.calm:      # i pirati non si arrendono
			ship.cd = rng().randf_range(1.3, 2.4)
			var a: LivingBattleUnit = arms[rng().randi() % arms.size()]
			var side := Vector2(signf(a.pos.x - ship.pos.x), 0.0)
			bg.smoke(bg.at(ship.pos + side * 14.0), 5.0, 2.2, side * 18.0, 0.72, 0.6, 2.8)
			bg.muzzle(bg.at(ship.pos + side * 12.0), side, 7.0)
			bg.shots.fire(LivingBattleShots.Kind.BALL, ship.pos, near(a.pos, 9.0), 0.5, RED, 8.0, _water.bind())
		return true

	func _water(to: Vector2) -> void:
		bg.splash(bg.at(to), 6.0)


## Superstiti su una zattera, le bestie morte che volano basse e ci si buttano sopra, e la barca che accorre sparando. cfg: flyer,
## boat.
class Rafts extends LivingBattleScene:
	var raft: LivingBattleUnit
	var crew: Array[LivingBattleUnit] = []
	var dead_ones: Array[LivingBattleUnit] = []
	var boat: LivingBattleUnit
	var dir := Vector2.UP
	var clock := 1.0

	func start() -> void:
		reach = 170.0
		dir = Vector2.from_angle(rng().randf_range(-2.4, -0.7) * (1.0 if rng().randf() < 0.5 else -1.0))
		var side := Vector2(-dir.y, dir.x)
		raft = add(&"raft", 0.46, Vector2(x, wy))
		for i in 2:
			var c := add(&"captive_free_a" if i == 0 else &"captive_free_b", 0.42, raft.pos, false)
			c.tag = i - 0.5
			crew.append(c)
		for i in some(4):
			var z := add(cfg.flyer, 0.34 * rng().randf_range(0.85, 1.1), raft.pos, true)
			z.tag = TAU * i / 4.0 + rng().randf() * 0.6
			z.hp = 1
			dead_ones.append(z)
		boat = add(cfg.boat, 0.66, raft.pos + dir * 95.0 + side * 30.0, false, true)
		boat.hull = ShipWake.HULL.get(cfg.boat, Vector2(13, 34))
		boat.vel = -dir * 6.0
		boat.face(-dir)

	func update(delta: float) -> bool:
		raft.t += delta
		raft.pos += dir * 8.0 * delta
		raft.angle = sin(raft.t * 1.3) * 0.15
		raft.place(bg)
		for c in crew:
			c.t += delta
			c.pos = raft.pos + Vector2(c.tag * 11.0, sin(c.t * 2.0 + c.tag) * 1.0)
			c.angle = sin(c.t * 5.0 + c.tag * 4.0) * 0.18
			c.place(bg)
		if rng().randf() < delta * 3.0:
			bg.ring(bg.at(raft.pos - dir * 10.0), 5.0, 19.0, 1.5, Color(0.7, 0.82, 0.84, 0.45))
		var orbit := 0.3 if Settings.reduced_motion else 1.0
		for z in dead_ones:
			z.t += delta
			# girano larghe e ogni tanto si buttano sulla zattera
			var a := z.tag + z.t * 0.9 * orbit
			var far := 34.0 + 26.0 * sin(z.t * 0.8 + z.tag * 3.0)
			var p := raft.pos + Vector2(cos(a), sin(a) * 0.8) * far
			z.face(p - z.pos)
			z.pos = p
			z.tint(Color(0.66, 0.78, 0.66, 0.9))
			z.place(bg, 9.0)
		boat.t += delta
		if boat.pos.distance_to(raft.pos) > 52.0:
			boat.pos += boat.vel * delta
		else:
			boat.pos += dir * 8.0 * delta
		var foe: LivingBattleUnit = null if dead_ones.is_empty() else dead_ones[int(boat.t / 2.5) % dead_ones.size()]
		if foe != null:
			var to := bg.at(foe.pos) - bg.at(boat.pos)
			boat.aim = atan2(to.y, to.x) + PI / 2.0
			boat.cd -= delta
			if boat.cd <= 0.0 and not bg.calm:
				boat.cd = rng().randf_range(0.7, 1.4)
				bg.muzzle(bg.at(boat.pos), to.normalized(), 7.0)
				for i in some(3):
					bg.shots.fire(LivingBattleShots.Kind.TRACER, boat.pos, near(foe.pos, 8.0), 0.45, RED, 0.0, Callable(), i * 0.08)
		boat.place(bg)
		clock -= delta
		if clock <= 0.0 and not bg.calm and not dead_ones.is_empty():
			# una è presa: uno sbuffo, giù in acqua, e un'altra arriva
			clock = rng().randf_range(2.6, 4.5)
			var z := dead_ones[rng().randi() % dead_ones.size()]
			bg.blast(bg.at(z.pos), 4.5, bg.wet(z.pos))
			z.t = 0.0
			z.tag += PI * 0.7
		return true
