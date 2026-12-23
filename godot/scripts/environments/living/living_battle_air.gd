class_name LivingBattleAir
extends RefCounted
## Quello che succede a mezz'aria, molto più in basso di chi gioca: duelli con caccia che precipitano, scoppi di contraerea,
## stormi, riflettori notturni, meteore.

## I duelli restano piccoli: un caccia del gioco è largo quasi il triplo.
const PLANE := 0.44


## Uno o due inseguimenti: chi è dietro spara a raffiche, chi è davanti scarta; a volte uno si incendia e va giù in vite fino
## a schiantarsi. cfg: hunter, prey (liste di immagini), scale, color, speed.
class Dogfight extends LivingBattleScene:
	var pairs: Array[Dictionary] = []

	func start() -> void:
		airborne = true
		reach = 400.0
		for i in some(1 if rng().randf() < 0.65 else 2):
			_pair(i)

	func _pair(i: int) -> void:
		var from_left := rng().randf() < 0.5
		var hunters: Array = cfg.hunter
		var preys: Array = cfg.prey
		var turned := rng().randf() < 0.4      # a volte sono i nostri a scappare
		var h: StringName = (preys if turned else hunters)[0]
		var p: StringName = (hunters if turned else preys)[0]
		var head := Vector2(1.0 if from_left else -1.0, rng().randf_range(-0.8, 0.5)).normalized()
		var start := Vector2(-30.0 if from_left else 390.0, wy + rng().randf_range(-90.0, 90.0) - i * 110.0)
		var size: float = cfg.get("scale", PLANE)
		var prey := add(p, size, start, true)
		var hunter := add(h, size, start - head * 58.0 + Vector2(-head.y, head.x) * rng().randf_range(-14, 14), true)
		prey.vel = head * float(cfg.get("speed", 62.0))
		hunter.vel = prey.vel * 1.04
		prey.face(prey.vel)
		hunter.face(hunter.vel)
		pairs.append({a = hunter, b = prey, t = 0.0, swing = rng().randf_range(1.0, 1.7), turn = rng().randf_range(0.7, 1.25) * (1.0 if rng().randf() < 0.5 else -1.0),
				fall = rng().randf_range(2.2, 5.5) if rng().randf() < 0.7 else INF, burst = 0.6})

	func update(delta: float) -> bool:
		var calm_motion := 0.35 if Settings.reduced_motion else 1.0
		for i in range(pairs.size() - 1, -1, -1):
			var p := pairs[i]
			p.t += delta
			var a: LivingBattleUnit = p.a
			var b: LivingBattleUnit = p.b
			var bend := 0.0
			if b.spr != null:
				if b.doom == 0.0:
					bend = sin(p.t * p.swing) * p.turn * calm_motion
					b.vel = b.vel.rotated(bend * delta)
					_keep_in(b, delta)
					_fly(b, delta, bend)
					if p.t > p.fall and b.pos.x > 20.0 and b.pos.x < 340.0:
						b.doom = 0.001
						bg.blast(bg.at(b.pos), 4.0, false) if not bg.wet(b.pos) else bg.flame(bg.at(b.pos), 4.0, 0.5)
				else:
					_crash(b, delta)
			if a.spr != null:
				var goal := b.pos if b.spr != null and b.doom == 0.0 else a.pos + a.vel * 3.0 + Vector2(0.0, 40.0)
				var want := (goal - a.pos).angle()
				var diff := wrapf(want - a.vel.angle(), -PI, PI)
				var steer := clampf(diff, -1.4, 1.4) * calm_motion
				a.vel = a.vel.rotated(steer * delta)
				_fly(a, delta, steer)
				p.burst -= delta
				if p.burst <= 0.0 and b.spr != null and b.doom == 0.0 and absf(diff) < 0.45 and a.pos.distance_to(b.pos) < 130.0:
					p.burst = rng().randf_range(0.7, 1.4) * (3.0 if bg.calm else 1.0)
					for wing: float in [-7.0, 7.0]:
						var from := a.point(Vector2(wing, -6.0))
						for j in some(3):
							bg.shots.fire(LivingBattleShots.Kind.TRACER, from, from + a.vel.normalized() * 92.0 + near(Vector2.ZERO, 5.0), 0.34,
									color("color", RED), 0.0, Callable(), j * 0.07)
			for u: LivingBattleUnit in [a, b]:
				if u.spr != null and (u.pos.x < -70.0 or u.pos.x > 430.0 or bg.screen_y(u.pos.y) < -140.0 or bg.screen_y(u.pos.y) > bg.field_h + 120.0) and p.t > 2.0:
					drop(u)
			if a.spr == null and b.spr == null:
				pairs.remove_at(i)
		return not pairs.is_empty()

	func gone() -> bool:
		return false

	func _keep_in(u: LivingBattleUnit, delta: float) -> void:
		# a metà del duello chi scappa vira verso il centro, così lo scontro si vede per intero
		var y := bg.screen_y(u.pos.y)
		if u.t > 1.0 and u.t < 7.0 and (u.pos.x < 40.0 and u.vel.x < 0.0 or u.pos.x > 320.0 and u.vel.x > 0.0):
			u.vel = u.vel.rotated(1.8 * delta * (1.0 if u.vel.y * u.vel.x < 0.0 else -1.0))
		if y > bg.field_h * 0.8 and u.vel.y < 40.0:
			u.vel = u.vel.rotated(1.5 * delta * (1.0 if u.vel.x > 0.0 else -1.0))

	func _fly(u: LivingBattleUnit, delta: float, bend: float) -> void:
		u.t += delta
		# chi vola basso va anche per conto suo, non solo col terreno
		u.pos += Vector2(u.vel.x, u.vel.y + bg.drift * 0.45) * delta
		u.face(u.vel)
		u.bank(clampf(-bend, -1.0, 1.0))
		u.place(bg, 13.0)

	func _crash(u: LivingBattleUnit, delta: float) -> void:
		u.doom += delta / 2.6
		var k := minf(u.doom, 1.0)
		u.pos += Vector2(u.vel.x, u.vel.y) * (1.0 - k * 0.6) * delta
		if not Settings.reduced_motion:
			u.angle += delta * (2.5 + k * 5.0)
			u.vel = u.vel.rotated(1.3 * delta)
		u.bank(sin(u.doom * 14.0))
		var dark := Color(1, 1, 1).lerp(Color(0.45, 0.4, 0.38), k)
		u.tint(dark)
		u.size = lerpf(cfg.get("scale", PLANE), float(cfg.get("scale", PLANE)) * 0.6, k)
		u.place(bg, 13.0 * (1.0 - k))
		u.tag -= delta
		if u.tag <= 0.0:
			u.tag = 0.05 if not bg.low else 0.11
			var at := bg.at(u.pos)
			bg.smoke(at, 2.6, 1.9, Vector2(2.0, -3.0), 0.12, 0.7, 2.8)
			if bg.fx_rng.randf() < 0.45:
				bg.flame(at, 2.4, 0.35, Vector2.ZERO, 0.7)
		if u.doom >= 1.0:
			var wet := bg.wet(u.pos)
			bg.blast(bg.at(u.pos), 7.5, wet)
			if wet:
				bg.splash(bg.at(u.pos), 10.0)
			drop(u)


## La contraerea: nuvolette nere che sbocciano in un pezzo di cielo, e da sotto, se c'è terra o una nave, le raffiche che salgono.
class Flak extends LivingBattleScene:
	var clock := 0.0
	var bursts := 0
	var total := 0
	var guns: Array[Vector2] = []

	func start() -> void:
		airborne = true
		reach = 140.0
		total = some(rng().randi_range(14, 22))
		for i in 2:
			guns.append(Vector2(x + rng().randf_range(-70, 70), wy - rng().randf_range(40, 100)))

	func update(delta: float) -> bool:
		clock -= delta
		if clock <= 0.0 and bursts < total:
			bursts += 1
			clock = rng().randf_range(0.12, 0.55)
			var p := Vector2(x + rng().randf_range(-62, 62), wy + rng().randf_range(-55, 55))
			var from := guns[bursts % 2]
			if bursts % 3 == 0 and not bg.scenery.theme.space:
				for j in some(3):
					bg.shots.fire(LivingBattleShots.Kind.TRACER, from, near(p, 8.0), 0.55, color("color", RED), 0.0, Callable(), j * 0.08)
			var at := bg.at(p)
			bg.glow(at, 14.0, 0.14, Color(1.0, 0.5, 0.2, 0.38))
			bg.flame(at, 2.6, 0.22, Vector2.ZERO, 0.55)
			for j in 2:
				bg.smoke(at + Vector2(bg.fx_rng.randf_range(-3, 3), bg.fx_rng.randf_range(-3, 3)), bg.fx_rng.randf_range(3.4, 5.6),
						bg.fx_rng.randf_range(2.2, 3.4), Vector2(3.0, -2.0), 0.20, 0.62, 2.1)
		return bursts < total or t < 14.0


## Uno stormo che attraversa a nastro: droni, lance aliene, vespe, spore. cfg: flyer, n, scale, speed, glow, tint.
class Swarm extends LivingBattleScene:
	var from := Vector2.ZERO
	var dir := Vector2.RIGHT

	func start() -> void:
		airborne = true
		reach = 400.0
		var left := rng().randf() < 0.5
		dir = Vector2(1.0 if left else -1.0, rng().randf_range(-0.7, 0.35)).normalized()
		from = Vector2(-20.0 if left else 380.0, wy + rng().randf_range(-70, 70))
		var n := some(int(cfg.get("n", 11)))
		for i in n:
			var u := add(cfg.flyer, cfg.get("scale", 0.34) * rng().randf_range(0.85, 1.15), from - dir * (i * 17.0), true)
			u.tag = i * 0.55
			u.hp = i
			if cfg.has("tint"):
				u.spr.self_modulate = cfg.tint

	func update(delta: float) -> bool:
		var speed: float = cfg.get("speed", 46.0)
		var side := Vector2(-dir.y, dir.x)
		for u: LivingBattleUnit in units.duplicate():
			u.t += delta
			var along := t * speed - u.hp * 17.0
			var wave := along * 0.024
			var spread := 26.0 + (u.hp % 3) * 7.0
			var p := from + dir * along + side * (sin(wave + u.hp * 0.35) * spread)
			p.y += (t * bg.drift) * 0.4
			u.face(p - u.pos)
			u.pos = p
			var frames: int = u.info.frames
			if frames > 1:
				u.spr.frame = clampi(int(u.info.level) + roundi(cos(wave + u.hp * 0.35) * 2.0), 0, frames - 1)
			u.place(bg, 11.0)
			if along > 500.0:
				drop(u)
			elif cfg.has("glow") and bg.fx_rng.randf() < delta * 0.5:
				bg.glow(bg.at(u.pos), 9.0, 0.7, cfg.glow)
		return not units.is_empty()

	func gone() -> bool:
		return false


## Riflettori che frugano il buio e, quando si fermano su qualcosa, la contraerea che ci tira.
class Searchlights extends LivingBattleScene:
	var lamps: Array[Vector4] = []
	var clock := 1.0

	func start() -> void:
		airborne = true
		reach = 200.0
		for i in some(2):
			lamps.append(Vector4(x + rng().randf_range(-55, 55), wy + (i - 0.5) * 100.0, rng().randf() * TAU, rng().randf_range(0.25, 0.55) * (1.0 if i == 0 else -1.0)))

	func update(delta: float) -> bool:
		var swing := 0.3 if Settings.reduced_motion else 1.0
		var night := clampf((0.98 - bg.scenery.theme.actor_light.get_luminance()) * 6.0, 0.35, 1.0)
		for l in lamps:
			var at := bg.at(Vector2(l.x, l.y))
			var a := -PI / 2.0 + sin(l.z + t * l.w * swing) * 1.25
			var tip := at + Vector2.from_angle(a) * 175.0
			bg.beams.add(at, tip, 46.0, Color(0.50, 0.64, 0.92, 0.17 * night))
			bg.beams.add(at, at.lerp(tip, 0.55), 12.0, Color(0.60, 0.74, 1.0, 0.12 * night))
			bg.beams.add(at + Vector2(0, 3), at + Vector2(0, -7), 9.0, Color(0.7, 0.8, 1.0, 0.5 * night))
		clock -= delta
		if clock <= 0.0 and not bg.calm and not lamps.is_empty():
			clock = rng().randf_range(0.5, 1.6)
			var l := lamps[rng().randi() % lamps.size()]
			var a := -PI / 2.0 + sin(l.z + t * l.w * swing) * 1.25
			var d := Vector2.from_angle(a)
			var p := Vector2(l.x, l.y) + Vector2(d.x, -d.y) * rng().randf_range(80.0, 150.0)
			for j in some(4):
				bg.shots.fire(LivingBattleShots.Kind.TRACER, Vector2(l.x + 9.0, l.y), near(p, 7.0), 0.6, color("color", RED), 0.0, Callable(), j * 0.08)
			var at := bg.at(p)
			bg.flame(at, 2.4, 0.22, Vector2.ZERO, 0.55)
			bg.smoke(at, 4.5, 2.6, Vector2(3.0, -2.0), 0.14, 0.65, 2.0, 0.5)
		return true


## Meteore che piombano: un sasso che arriva dall'alto ingrandendosi poco, con la sua scia, e all'urto l'anello di polvere e il cratere.
class Meteors extends LivingBattleScene:
	var falling: Array[Dictionary] = []
	var clock := 0.4

	func start() -> void:
		reach = 170.0

	func update(delta: float) -> bool:
		clock -= delta
		if clock <= 0.0 and not bg.calm:
			clock = rng().randf_range(1.0, 2.6)
			var to := Vector2(x + rng().randf_range(-70, 70), wy + rng().randf_range(-80, 80))
			var u := add(cfg.rock, rng().randf_range(0.3, 0.55), to, true)
			falling.append({u = u, to = to, from = to + Vector2(rng().randf_range(70, 150) * (1.0 if rng().randf() < 0.5 else -1.0), rng().randf_range(90, 180)),
					t = 0.0, time = rng().randf_range(1.1, 1.7), puff = 0.0})
		for i in range(falling.size() - 1, -1, -1):
			var f := falling[i]
			var u: LivingBattleUnit = f.u
			f.t += delta
			var k: float = minf(1.0, f.t / f.time)
			u.pos = (f.from as Vector2).lerp(f.to, k)
			u.spr.frame = int(f.t * 12.0) % int(u.info.frames)
			u.place(bg, 40.0 * (1.0 - k) + 2.0)
			u.spr.scale *= 1.5 - 0.5 * k
			f.puff -= delta
			if f.puff <= 0.0:
				f.puff = 0.05 if not bg.low else 0.11
				bg.flame(u.spr.position, 2.6, 0.3, Vector2.ZERO, 0.55)
				bg.smoke(u.spr.position, 2.0, 1.1, Vector2.ZERO, 0.22, 0.5, 2.6)
			if k >= 1.0:
				var at := bg.at(f.to)
				if bg.scenery.theme.space:
					bg.blast(at, 7.0, false)
				else:
					bg.glow(at, 30.0, 0.25, Color(1.0, 0.55, 0.25, 0.3))
					bg.ring(at, 5.0, 34.0, 1.1, Color(0.62, 0.62, 0.66, 0.6), VfxLayer.Ring.DUST, 0.3)
					bg.dust(at, 9.0, 2.0, Vector2.ZERO, Color(0.55, 0.54, 0.56))
					bg.scraps(at, 8, 60.0)
					bg.mark(at, 11.0, 1.0, 30.0, Color(0.06, 0.06, 0.08, 0.6))
				drop(u)
				falling.remove_at(i)
		return true
