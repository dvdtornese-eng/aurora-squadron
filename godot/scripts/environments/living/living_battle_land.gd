class_name LivingBattleLand
extends RefCounted
## Le scene a terra: schieramenti che si scambiano colpi (artiglierie, carri, camminatori), colonne in marcia, incendi, assedi,
## mandrie, eruzioni, bombardamenti, convogli di macchine.


## Due schieramenti che si sparano. cfg: a, b (immagini), scale, n, gap, speed (di quanto avanzano), color, color_b,
## arc (granate alte invece di traccianti), fires (quanti focolai attorno).
class Clash extends LivingBattleScene:
	var sides: Array = [[], []]
	var centre := Vector2.ZERO
	var fires: Array[Vector2] = []
	var fire_t := 0.0

	func start() -> void:
		reach = 150.0
		centre = Vector2(x, wy)
		var axis := Vector2.from_angle(rng().randf_range(-0.7, 0.7) + (0.0 if rng().randf() < 0.5 else PI))
		var across := Vector2(-axis.y, axis.x)
		var gap: float = cfg.get("gap", 96.0)
		for side in 2:
			var ids: Array = cfg.a if side == 0 else cfg.b
			var s := 1.0 if side == 0 else -1.0
			var n := some(int(cfg.get("n", 3)))
			for i in n:
				var id: StringName = ids[rng().randi() % ids.size()]
				var off := axis * s * (gap * 0.5 + rng().randf_range(-10.0, 16.0)) + across * ((i - (n - 1) * 0.5) * 30.0 + rng().randf_range(-7.0, 7.0))
				var u := add(id, cfg.get("scale", 0.55), centre + off, true)
				u.vel = -axis * s * float(cfg.get("speed", 0.0))
				u.face(-axis * s)
				u.cd = rng().randf_range(0.2, 2.4)
				u.hp = 2 + rng().randi() % 2
				sides[side].append(u)
		for i in some(int(cfg.get("fires", 2))):
			fires.append(centre + Vector2(rng().randf_range(-60, 60), rng().randf_range(-70, 70)))
		for p in fires:
			bg.mark(bg.at(p), 13.0, 1.0, 30.0, Color(0.05, 0.04, 0.03, 0.6))

	func update(delta: float) -> bool:
		for side in 2:
			for u: LivingBattleUnit in sides[side]:
				u.t += delta
				var moving := not u.dead and u.pos.distance_to(centre) > 30.0 and fmod(u.t, 7.0) < 4.0
				if moving:
					u.pos += u.vel * delta
					u.tag -= delta
					if u.tag <= 0.0 and cfg.get("dust", true) and not bg.wet(u.pos):
						u.tag = 0.4 if not bg.low else 0.8
						bg.dust(bg.at(u.point(Vector2(0.0, u.info.h * 0.3))), 3.4, 1.2)
				var foe := _foe(1 - side)
				u.aim = NAN
				if foe != null and not u.dead:
					var to := bg.at(foe.pos) - bg.at(u.pos)
					u.aim = atan2(to.y, to.x) + PI / 2.0
					u.cd -= delta
					if u.cd <= 0.0:
						u.cd = rng().randf_range(1.2, 2.8) * (3.0 if bg.calm else 1.0)
						_shoot(u, foe, color("color" if side == 0 else "color_b", RED))
				u.place(bg)
				if u.burning:
					u.hp = 0
					burn(u, delta, Vector2.ZERO, 3.8)
		fire_t -= delta
		if fire_t <= 0.0:
			fire_t = 0.22 if not bg.low else 0.45
			for p in fires:
				if rng().randf() < 0.6:
					bg.flame(bg.at(near(p, 6.0)), rng().randf_range(2.6, 4.2), 0.7, Vector2(2.0, -9.0), 0.6)
				if rng().randf() < 0.28:
					bg.smoke(bg.at(p), 4.0, 3.6, Vector2(7.0, -12.0), 0.12, 0.55, 3.2)
		return true

	func _foe(side: int) -> LivingBattleUnit:
		var alive: Array[LivingBattleUnit] = []
		for u: LivingBattleUnit in sides[side]:
			if not u.dead:
				alive.append(u)
		return null if alive.is_empty() else alive[rng().randi() % alive.size()]

	func _shoot(u: LivingBattleUnit, foe: LivingBattleUnit, tint: Color) -> void:
		var out := Vector2.UP.rotated(u.aim)
		var from: Vector2 = u.pos + Vector2(out.x, -out.y) * float(u.info.w) * u.size * 0.34
		var lucky := rng().randf() < 0.24
		var to := near(foe.pos, 22.0) if not lucky else near(foe.pos, 3.0)
		var flash: Color = cfg.get("flash", Color(1.0, 0.56, 0.24))
		bg.muzzle(bg.at(from), out, 8.0, flash)
		if cfg.get("arc", false) or rng().randf() < 0.35:
			bg.shots.fire(LivingBattleShots.Kind.SHELL, from, to, from.distance_to(to) / 100.0 + 0.2, tint, 30.0, _land.bind(foe, lucky))
		else:
			var kind := LivingBattleShots.Kind.BOLT if cfg.get("bolts", false) else LivingBattleShots.Kind.TRACER
			for i in some(3):
				bg.shots.fire(kind, from, near(to, 5.0), from.distance_to(to) / 170.0, tint, 0.0, _land.bind(foe, lucky) if i == 0 else Callable(), i * 0.08)

	func _land(to: Vector2, foe: LivingBattleUnit, hit: bool) -> void:
		var at := bg.at(to)
		if not hit or foe.spr == null or foe.dead:
			if bg.wet(to):
				bg.splash(at, 5.0)
			else:
				bg.flame(at, 3.2, 0.4, Vector2.ZERO, 0.6)
				bg.dust(at, 4.5, 1.3)
				bg.mark(at, 5.5, 1.0, 9.0, Color(0.05, 0.04, 0.03, 0.55))
			return
		bg.blast(at, 7.0, bg.wet(to))
		foe.hp -= 1
		if foe.hp <= 0:
			foe.dead = true
			foe.burning = true
			foe.tint(Color(0.34, 0.30, 0.29))


## Una colonna in marcia: segue la strada se c'è, se no tira dritto; ogni tanto un colpo le scoppia vicino e uno resta a bruciare.
## cfg: a (immagini), n, scale, speed, hit (ogni quanti secondi un colpo; 0 mai), dust (tinta).
class Column extends LivingBattleScene:
	var dir := 1.0
	var on_road := false
	var hit_t := 0.0
	var lane := 0.0

	func start() -> void:
		reach = 190.0
		dir = 1.0 if rng().randf() < 0.5 else -1.0
		lane = rng().randf_range(-0.16, 0.16)
		var road := bg.scenery.map.road_x(wy)
		on_road = not is_nan(road) and road > -20.0 and road < 380.0 and cfg.get("road", true)
		if on_road:
			x = road
		var n := some(int(cfg.get("n", 5)))
		for i in n:
			var id: StringName = cfg.a[rng().randi() % cfg.a.size()]
			var y := wy + (i - (n - 1) * 0.5) * float(cfg.get("spacing", 30.0))
			var u := add(id, cfg.get("scale", 0.55), Vector2(_way(y), y), true)
			if cfg.has("tint"):
				u.tint(cfg.tint)
			u.cd = 0.0
			u.hp = 1
		hit_t = rng().randf_range(2.0, 5.0)

	func _way(y: float) -> float:
		if on_road:
			var r := bg.scenery.map.road_x(y)
			if not is_nan(r) and absf(r - x) < 90.0:
				return r
		return x + (y - wy) * lane

	func update(delta: float) -> bool:
		var speed: float = cfg.get("speed", 13.0)
		for u in units:
			u.t += delta
			if not u.dead:
				var y := u.pos.y + dir * speed * delta
				# `cd` qui è lo scarto di lato: fuori strada si gira attorno a fiumi e colate, e se non si passa si aspetta
				var next := Vector2(_way(y) + u.cd, y)
				if not on_road and bg.wet(next + Vector2(0.0, dir * 8.0)):
					for dx: float in [8.0, -8.0, 18.0, -18.0]:
						if not bg.wet(next + Vector2(dx, dir * 8.0)):
							u.cd += signf(dx) * speed * delta
							break
					next = Vector2(_way(y) + u.cd, y)
					if bg.wet(next + Vector2(0.0, dir * 6.0)):
						next = u.pos
				if next != u.pos:
					u.face(next - u.pos)
				u.pos = next
				u.tag -= delta
				if u.tag <= 0.0 and cfg.has("dust") and not bg.wet(u.pos):
					u.tag = 0.28 if not bg.low else 0.6
					bg.dust(bg.at(u.point(Vector2(0.0, u.info.h * 0.34))), 3.6, 1.6, Vector2(3.0, 0.0), cfg.dust, 0.3)
			u.place(bg)
			if u.burning:
				burn(u, delta, Vector2.ZERO, 3.6)
		hit_t -= delta
		var every: float = cfg.get("hit", 4.0)
		if every > 0.0 and hit_t <= 0.0 and not bg.calm:
			hit_t = rng().randf_range(every * 0.6, every * 1.4)
			var u := pick(units)
			if u != null:
				if rng().randf() < 0.3:
					u.dead = true
					u.burning = true
					u.tint(Color(0.36, 0.32, 0.30))
					bg.blast(bg.at(u.pos), 8.0, false)
				else:
					var p := near(u.pos, 26.0)
					bg.blast(bg.at(p), 6.0, bg.wet(p))
		return true


## Un quartiere, un deposito o un pezzo di giungla che brucia. cfg: n, smoke (quanto è scuro il fumo).
class Fires extends LivingBattleScene:
	var spots: Array[Vector3] = []
	var clock := 0.0

	func start() -> void:
		reach = 130.0
		for i in some(rng().randi_range(3, 5)):
			var p := Vector2(x + rng().randf_range(-55, 55), wy + rng().randf_range(-70, 70))
			if i > 0 and bg.wet(p):
				continue
			spots.append(Vector3(p.x, p.y, rng().randf_range(3.6, 6.5)))
			bg.mark(bg.at(p), spots[-1].z * 3.2, 1.0, 40.0, Color(0.05, 0.035, 0.025, 0.65))

	func update(delta: float) -> bool:
		clock -= delta
		if clock > 0.0:
			return true
		clock = 0.14 if not bg.low else 0.3
		var shade: float = cfg.get("smoke", 0.12)
		for s in spots:
			var at := bg.at(Vector2(s.x, s.y))
			bg.flame(at + Vector2(bg.fx_rng.randf_range(-s.z, s.z), bg.fx_rng.randf_range(-s.z, s.z)) * 0.8,
					s.z * bg.fx_rng.randf_range(0.6, 1.0), 0.75, Vector2(2.0, -11.0), 0.64)
			if bg.fx_rng.randf() < 0.3:
				bg.smoke(at, s.z, 4.5, Vector2(bg.fx_rng.randf_range(6.0, 11.0), -13.0), shade, 0.62, 3.8)
		return true


## L'assedio al castello: trabucchi che tirano massi infuocati, la torre che avanza, schiere di soldati, nugoli di frecce.
class Siege extends LivingBattleScene:
	var engines: Array[LivingBattleUnit] = []
	var troops: Array[LivingBattleUnit] = []
	var tower: LivingBattleUnit
	var walls := Vector2.ZERO
	var side := 1.0
	var volley := 2.0

	func start() -> void:
		reach = 190.0
		# le mura dal lato del centro, l'assedio dal margine
		side = 1.0 if x < K.W / 2.0 else -1.0
		walls = Vector2(x + side * 62.0, wy + rng().randf_range(-20.0, 20.0))
		for i in some(2):
			var u := add(&"trebuchet", 1.0, Vector2(x - side * 48.0, wy + (i - 0.5) * 96.0), true)
			u.tint(Color(1.18, 1.14, 1.05))
			u.face(walls - u.pos)
			u.cd = 0.8 + i * 1.7
			engines.append(u)
		tower = add(&"siege_tower", 1.0, Vector2(x - side * 30.0, wy), true)
		tower.tint(Color(1.18, 1.14, 1.05))
		tower.face(walls - tower.pos)
		var ranks := some(4)
		for r in ranks:
			for i in 4:
				var u := add(&"soldier", 1.12, Vector2(x - side * (4.0 + r * 14.0), wy + (i - 1.5) * 13.0 - 48.0 + (r % 2) * 4.0), false)
				u.face(Vector2(side, 0.0))
				u.tint(Color(1.45, 0.82, 0.62))      # le schiere dell'assedio, in rosso
				u.tag = rng().randf() * TAU
				troops.append(u)

	func update(delta: float) -> bool:
		if absf(tower.pos.x - walls.x) > 30.0:
			tower.pos.x += side * 3.0 * delta
		tower.place(bg)
		for u in troops:
			u.t += delta
			var step := sin(u.t * 6.0 + u.tag)
			if absf(u.pos.x - walls.x) > 24.0 + absf(u.tag):
				u.pos.x += side * (5.0 + step) * delta
			u.angle = side * PI / 2.0 + step * 0.12
			u.place(bg)
		for e in engines:
			e.t += delta
			e.cd -= delta
			e.spr.frame = 1 if e.cd > 2.4 else 0
			if e.cd <= 0.0:
				e.cd = rng().randf_range(3.2, 4.4) * (2.0 if bg.calm else 1.0)
				var to := near(walls, 26.0)
				bg.shots.fire(LivingBattleShots.Kind.SHELL, e.pos, to, 1.5, RED, 62.0, _rock)
				bg.dust(bg.at(e.pos), 6.0, 1.2)
			e.place(bg)
		volley -= delta
		if volley <= 0.0 and not bg.calm:
			volley = rng().randf_range(1.6, 3.0)
			var back := rng().randf() < 0.5
			var from := walls + Vector2(side * 14.0, rng().randf_range(-40, 40)) if back else near(Vector2(x - side * 14.0, wy - 46.0), 18.0)
			var to := near(Vector2(x - side * 10.0, wy - 30.0), 20.0) if back else near(walls, 20.0)
			for i in some(14):
				bg.shots.fire(LivingBattleShots.Kind.ARROW, near(from, 9.0), near(to, 17.0), 1.0, Color(0.10, 0.07, 0.05, 0.85), 26.0, Callable(), rng().randf() * 0.22)
		return true

	func _rock(to: Vector2) -> void:
		var at := bg.at(to)
		bg.blast(at, 6.5, bg.wet(to))
		for i in some(5):      # sulle mura resta il fuoco
			bg.flame(at + Vector2(bg.fx_rng.randf_range(-5, 5), bg.fx_rng.randf_range(-5, 5)), 5.0, 0.8, Vector2(2.0, -9.0), 0.66, 0.4 + i * 0.45)
		bg.smoke(at, 4.5, 4.0, Vector2(7.0, -11.0), 0.12, 0.55, 3.0, 1.0)


## Una mandria che cammina. cfg: beast, n, scale, speed, tint.
class Herd extends LivingBattleScene:
	var dir := Vector2.RIGHT

	func start() -> void:
		reach = 170.0
		dir = Vector2.from_angle(rng().randf() * TAU)
		var side := Vector2(-dir.y, dir.x)
		var n := some(int(cfg.get("n", 6)))
		for i in n:
			var p := Vector2(x, wy) + side * ((i % 3 - 1) * 30.0 + rng().randf_range(-9, 9)) - dir * (int(i / 3.0) * 36.0 + rng().randf_range(-9, 9) - 24.0)
			var small := 0.62 if i % 4 == 3 else 1.0
			var u := add(cfg.beast, cfg.get("scale", 0.6) * small * rng().randf_range(0.88, 1.12), p, true)
			u.vel = dir * float(cfg.get("speed", 7.0))
			u.t = rng().randf() * 4.0
			if cfg.has("tint"):
				u.spr.self_modulate = cfg.tint

	func update(delta: float) -> bool:
		for u in units:
			advance(u, delta)
			u.face(dir.rotated(sin(u.t * 0.6 + u.size * 9.0) * 0.14))
			var frames: int = u.info.frames
			if frames > 1 and u.pieces.is_empty():
				u.spr.frame = int(u.t * 4.0) % frames
			u.place(bg)
			u.tag -= delta
			if u.tag <= 0.0 and not bg.wet(u.pos):
				u.tag = rng().randf_range(0.6, 1.1) * (2.0 if bg.low else 1.0)
				bg.dust(bg.at(u.point(Vector2(0.0, u.info.h * 0.3))), 3.0, 1.4, Vector2.ZERO, cfg.get("dust", Color(0.6, 0.55, 0.46)), 0.45)
		return true


## Un cratere che erutta: massi infuocati in arco, pennacchio di cenere, incendi dove ricadono. cfg: rock.
class Eruption extends LivingBattleScene:
	var vent := Vector2.ZERO
	var burst := 0.5
	var puff := 0.0
	var flying: Array[Dictionary] = []

	func start() -> void:
		reach = 170.0
		vent = Vector2(x, wy)
		bg.mark(bg.at(vent), 22.0, 1.0, 40.0, Color(0.05, 0.03, 0.02, 0.7))

	func update(delta: float) -> bool:
		puff -= delta
		if puff <= 0.0:
			puff = 0.2 if not bg.low else 0.4
			var at := bg.at(vent)
			bg.smoke(at, 8.0, 5.0, Vector2(bg.fx_rng.randf_range(8, 15), bg.fx_rng.randf_range(-20, -10)), 0.14, 0.66, 3.6)
			bg.flame(at + Vector2(bg.fx_rng.randf_range(-5, 5), bg.fx_rng.randf_range(-5, 5)), 6.0, 0.7, Vector2(0.0, -14.0), 0.7)
		burst -= delta
		if burst <= 0.0:
			burst = rng().randf_range(2.6, 4.6)
			bg.glow(bg.at(vent), 46.0, 0.6, Color(1.0, 0.36, 0.08, 0.35))
			bg.blast(bg.at(vent), 9.0, false)
			for i in some(rng().randi_range(3, 6)):
				var to := vent + Vector2.from_angle(rng().randf() * TAU) * rng().randf_range(34.0, 100.0)
				var u := add(cfg.rock, rng().randf_range(0.22, 0.38), vent, true)
				u.tint(Color(0.62, 0.46, 0.42))
				flying.append({u = u, to = to, t = -i * 0.09, time = rng().randf_range(1.2, 1.9), puff = 0.0})
		for i in range(flying.size() - 1, -1, -1):
			var f := flying[i]
			var u: LivingBattleUnit = f.u
			f.t += delta
			var k: float = f.t / f.time
			if k < 0.0:
				u.spr.visible = false
				u.shadow_visible(false)
				continue
			u.spr.visible = true
			u.shadow_visible(true)
			if k >= 1.0:
				var at := bg.at(f.to)
				bg.blast(at, 6.0, false)
				bg.flame(at, 4.0, 1.0, Vector2(2.0, -8.0), 0.66, 0.5)
				drop(u)
				flying.remove_at(i)
				continue
			var high := sin(k * PI)
			u.pos = vent.lerp(f.to, k)
			u.spr.frame = int(f.t * 14.0) % int(u.info.frames)
			u.place(bg, 4.0 + high * 30.0)
			u.spr.position.y -= high * 44.0
			u.spr.scale *= 1.0 + high * 0.5
			f.puff -= delta
			if f.puff <= 0.0:
				f.puff = 0.07 if not bg.low else 0.14
				bg.book(VfxLayer.Book.SMOKE, u.spr.position, 2.2, 7.0, 1.2, Vector2.ZERO, Color(0.16, 0.14, 0.13), 0.5, 0.6)
		return true


## Una pattuglia bassa che sgancia una fila di bombe sul bersaglio. cfg: plane.
class Bombing extends LivingBattleScene:
	var planes: Array[LivingBattleUnit] = []
	var wait := 0.8
	var dir := Vector2.RIGHT
	var passes := 0

	func start() -> void:
		reach = 140.0

	func _launch() -> void:
		passes += 1
		dir = Vector2.from_angle(rng().randf_range(-0.5, 0.5) + (0.0 if x < K.W / 2.0 else PI) + (PI if passes > 1 else 0.0))
		var side := Vector2(-dir.y, dir.x)
		for i in some(3):
			var from := Vector2(x, wy) - dir * 250.0 + side * ((i - 1) * 24.0) - dir * absf(i - 1) * 18.0
			var p := add(cfg.plane, 0.36, from, true)
			p.vel = dir * 82.0
			p.face(dir)
			p.cd = 0.0
			planes.append(p)

	func update(delta: float) -> bool:
		wait -= delta
		if wait <= 0.0 and passes < 2 and planes.is_empty() and not bg.calm:
			_launch()
			wait = 7.0
		for p: LivingBattleUnit in planes.duplicate():
			advance(p, delta)
			var along := (p.pos - Vector2(x, wy)).dot(dir)
			p.cd -= delta
			if along > -70.0 and along < 50.0 and p.cd <= 0.0:
				p.cd = 0.32
				var to := near(p.pos + dir * 26.0, 6.0)
				bg.shots.fire(LivingBattleShots.Kind.BOMB, p.pos, to, 0.6, RED, 0.0, _boom)
			p.place(bg, 11.0)
			if along > 290.0:
				planes.erase(p)
				drop(p)
		return true

	func _boom(to: Vector2) -> void:
		bg.blast(bg.at(to), 7.0, bg.wet(to))


## La fabbrica: file di macchine che corrono su binari invisibili, scintille di saldatura, sfiati di vapore. cfg: a, n, scale.
class Convoy extends LivingBattleScene:
	var dir := Vector2.UP
	var vents: Array[Vector2] = []
	var clock := 0.0

	func start() -> void:
		reach = 170.0
		var up := rng().randf() < 0.5
		dir = Vector2.UP if up else Vector2.DOWN
		if rng().randf() < 0.4:
			dir = Vector2.RIGHT if x < K.W / 2.0 else Vector2.LEFT
		var side := Vector2(-dir.y, dir.x)
		for lane in 2:
			var id: StringName = cfg.a[rng().randi() % cfg.a.size()]
			for i in some(5):
				var p := Vector2(x, wy) + side * (lane - 0.5) * 34.0 + dir * ((i - 2) * 34.0 + lane * 12.0)
				var u := add(id, cfg.get("scale", 0.5), p, true)
				u.vel = dir * (16.0 if lane == 0 else -16.0)
				u.face(u.vel)
				u.tag = lane
		for i in 2:
			vents.append(Vector2(x, wy) + Vector2(rng().randf_range(-50, 50), rng().randf_range(-70, 70)))

	func update(delta: float) -> bool:
		for u in units:
			advance(u, delta)
			# il nastro è chiuso: chi arriva in fondo rientra dall'altra parte
			var along := (u.pos - Vector2(x, wy)).dot(u.vel.normalized())
			if along > 90.0:
				u.pos -= u.vel.normalized() * 180.0
			# agli estremi le macchine rimpiccioliscono come se scendessero in un portello (una tinta diversa per ognuna
			# spezzerebbe il disegno in altrettante chiamate)
			var edge := 1.0 - smoothstep(64.0, 90.0, absf(along))
			u.size = float(cfg.get("scale", 0.5)) * (0.35 + 0.65 * edge)
			u.spr.visible = edge > 0.02
			u.shadow_visible(edge > 0.02)
			u.place(bg)
		clock -= delta
		if clock <= 0.0:
			clock = rng().randf_range(0.25, 0.7)
			var v := vents[rng().randi() % vents.size()]
			if rng().randf() < 0.5:
				bg.smoke(bg.at(v), 4.0, 2.2, Vector2(3.0, -20.0), 0.62, 0.5, 2.8)
			else:
				bg.sparks(bg.at(near(v, 14.0)), 7, 70.0, Color(0.45, 0.75, 1.0, 0.7))
				bg.glow(bg.at(v), 16.0, 0.2, Color(0.3, 0.6, 1.0, 0.25))
		return true
