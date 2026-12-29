class_name Combat
extends RefCounted
## Armi, colpi, punteggio, combo, monete e bonus.

const Kind := Enemy.Kind
## Riga sotto la striscia di punti e obiettivo: più su i nemici non si vedono e i colpi del giocatore non arrivano.
const REACH_TOP := 96.0
## Nei capitoli la striscia è più bassa: ordini e ondate non ci sono.
const REACH_SHORT := 60.0
## Aiuto alla mira di levetta e tasti: quanto può piegarsi un colpo (radianti al secondo), fin dove vede e quanto di lato dal centro del nemico.
const AIM_TURN := 0.45
const AIM_SIGHT := 420.0
const AIM_WIDE := 34.0
## Forza delle ondate di bomba dopo la prima, e dopo quanto arrivano.
const ECHO := 0.7
const ECHO_AFTER := 0.75
## La calamita delle monete: da quanto lontano vengono all'aereo, e quanto in fretta.
const COIN_PULL := 98.0
const COIN_RUSH := 340.0


# ================= punteggio =================

## Punti per un abbattimento: colpi ravvicinati fanno salire il moltiplicatore fino a x4.
static func score(s: Sim, points: int, x: float, y: float) -> void:
	s.combo += 1
	s.combo_t = s.combo_time
	s.best_combo = maxi(s.best_combo, s.combo)
	var m := 1.0 + mini(6, s.combo / 4) * 0.5
	if m > s.multiplier:
		s.multiplier = m
		s.multiplier_flash = 0.7
		s.pop(x, y - 18.0, "COMBO x%s" % String.num(m, 1).trim_suffix(".0"), Color("ff5fd2"), 16, 0.9)
		s.combo_raised.emit(m)
	var v := s.add_points(points * m)
	s.pop(x, y, "+" + K.fmt_int(v), Color("ffd36b") if m > 1.0 else Color.WHITE, 14 if m > 1.0 else 12)


static func _bonus(s: Sim, e: Enemy, label: String, points: int, lift: float, color: Color) -> void:
	s.pop(e.x, e.y - lift, "%s +%s" % [label, K.fmt_int(s.add_points(points))], color, 15, 1.1)
	s.group_destroyed.emit(e)


# ================= danni ai nemici =================

static func hit_enemy(s: Sim, e: Enemy, damage: float) -> void:
	if e.dead or e.gone or e.under or e.x < -100.0:
		return
	e.hp -= damage * weight(s, e) / s.hide
	e.flash = 0.06
	if e.hp <= 0.0:
		kill_enemy(s, e)


static func weight(s: Sim, e: Enemy) -> float:
	return (s.pilot.ground_mult if e.is_ground() else 1.0) * (Specials.step_of(s, "brittle") if Specials.active(s, &"ice") else 1.0)


static func kill_enemy(s: Sim, e: Enemy) -> void:
	if e.dead:
		return
	e.dead = true
	s.kills += 1
	s.director.enemy_killed(s, e)
	score(s, e.points, e.x, e.y)
	Specials.killed(s, e)
	s.enemy_destroyed.emit(e)
	if e.ace:
		s.ace_left.emit(e, true)
	if e.kind == Enemy.Kind.ROCK and e.heavy:
		Spawner.split_rock(s, e)
	var squad_done := false
	if e.form != null:
		e.form.killed += 1
		squad_done = e.form.killed == e.form.count
		if squad_done:
			_bonus(s, e, "SQUADRON", 150 * e.form.count, 20.0, Color("7fdcff"))
			Loot.drop(s, e.x, e.y, 0.75, false, e.luck)
	else:
		Loot.drop(s, e.x, e.y, Loot.enemy_chance(e), Loot.carries_cargo(e), e.luck)
	if e.train != null:
		if e.id == &"loco":
			e.train.loco_alive = false
		e.train.cars_left -= 1
		if e.train.cars_left <= 0:
			_bonus(s, e, "TRAIN DESTROYED", 400 * s.level, 24.0, Color("ffd36b"))
			Loot.drop(s, e.x, e.y, 1.0, true, -1.0)
	# Monete per i bersagli grossi, le squadriglie intere e le raffiche di abbattimenti.
	while not s.recent_kills.is_empty() and s.time - s.recent_kills[0] >= 0.7:
		s.recent_kills.remove_at(0)
	s.recent_kills.append(s.time)
	var chain := s.recent_kills.size()
	var big := e.kind == Kind.BOMBER or e.heavy or e.id == &"loco"
	spawn_coins(s, e.x, e.y, (mini(9, chain + 2) if chain >= 3 else 0) + (6 if big else 0) + (6 if squad_done else 0) + e.purse)


# ================= giocatore =================

static func hurt_player(s: Sim) -> void:
	# A quadro vinto non si perde più: chi cadesse nella dissolvenza entrerebbe già abbattuto nel quadro dopo.
	if s.inv > 0.0 or not s.playing or s.phase == Sim.Phase.CLEAR:
		return
	if s.shield > 0.0:
		s.shield = 0.0
		s.inv = 1.0
		s.shield_broken.emit()
		return
	if Perks.dodge(s):
		return
	if s.combo >= 5:
		s.pop(s.player.x, s.player.y - 30.0, "COMBO LOST", Color("ff6b6b"), 13, 0.8)
	s.combo = 0
	s.combo_t = 0.0
	s.multiplier = 1.0
	s.director.hurt()
	s.lives -= 1
	s.hits += 1
	s.inv = 2.2
	s.hurt_t = 0.5
	Perks.hurt(s)
	if s.lives <= 0:
		s.lose()
	else:
		s.player_hurt.emit()


static func fire_guns(s: Sim, dt: float) -> void:
	var gun := s.gun_level()
	var p := s.player
	s.gun_cd -= dt
	var share := 1.0 if s.duo == null else s.duo.guns(Duo.ONE)
	if share <= 0.0:
		s.gun_cd = maxf(s.gun_cd, 0.0)
		return
	if s.gun_cd <= 0.0 and s.phase != Sim.Phase.CLEAR and not Arsenal.replaces_gun(s):
		# L'avanzo si conta nel colpo dopo: la cadenza è la stessa a 30 e a 144 fotogrammi al secondo.
		var jam := Twist.JAM_FIRE if s.twist.kind == Twist.JAM else 1.0
		s.gun_cd = maxf(s.gun_cd, -dt) + (0.13 if gun >= 5 else 0.16 if gun >= 3 else 0.19) / (s.pilot.fire_rate * Perks.tempo(s) * Specials.tempo(s) * jam)
		s.player_shots.append_array(s.gun.burst(p.x, p.y - 20.0, gun, s.pilot.damage * share))
		s.player_fired.emit(gun)
	# Dal quarto livello partono da soli anche razzi leggeri a ricerca.
	if gun >= 4 and s.phase != Sim.Phase.CLEAR:
		s.auto_missile_cd -= dt
		if s.auto_missile_cd <= 0.0:
			s.auto_missile_cd = maxf(s.auto_missile_cd, -dt) + (0.75 if gun >= 6 else 0.95 if gun >= 5 else 1.25)
			for i in 4 if gun >= 6 else 2:
				var side := 1.0 if i % 2 == 1 else -1.0
				s.missiles.append(Missile.new(p.x + side * (10.0 + (i >> 1) * 6.0), p.y + 2.0, side * 120.0, -60.0, 150.0, true))


static func use_bomb(s: Sim, by_mate := false) -> bool:
	if not s.playing or s.bomb_t > 0.0:
		return false
	if s.bombs <= 0:
		s.weapon_empty.emit()
		return false
	s.bombs -= 1
	if by_mate:
		s.mate_inv = maxf(s.mate_inv, 1.4)
	else:
		s.inv = maxf(s.inv, 1.4)
	s.echo_left = s.pilot.bomb_waves - 1
	s.echo_t = ECHO_AFTER
	var p := s.plane_of(by_mate)
	blast(s, Vector2(p.x, p.y - 30.0), 1.0)
	s.say("BOMB!", 0.6)
	return true


## Le ondate di una bomba che arrivano dopo la prima, una per parte.
static func step_echo(s: Sim, dt: float) -> void:
	if s.echo_left <= 0:
		return
	s.echo_t -= dt
	if s.echo_t <= 0.0:
		s.echo_left -= 1
		s.echo_t = ECHO_AFTER
		var side := K.W * 0.28 if s.player.x < K.W / 2.0 else K.W * -0.28
		blast(s, Vector2(s.player.x + side, s.player.y - 90.0), ECHO)


## Una bomba scoppia in `at`: spegne i colpi in aria e ferisce tutto quello che si vede.
static func blast(s: Sim, at: Vector2, force: float) -> void:
	s.bomb_t = 1.4
	s.flash_t = 0.45
	s.enemy_shots.clear()
	s.foe.clear()
	if s.mission != null:
		s.mission.falling.clear()
	s.bomb_dropped.emit(at)
	for list: Array[Enemy] in [s.air, s.ground]:
		for e in list:
			if e.y > -10.0 and e.y < s.field_h + 10.0 and e.x > -10.0 and e.x < K.W + 10.0:
				hit_enemy(s, e, 25.0 * force)
	BossFight.bomb(s, force)


static func use_missiles(s: Sim, by_mate := false) -> bool:
	if not s.playing or s.salvo_left > 0:
		return false
	if s.missile_stock <= 0:
		s.weapon_empty.emit()
		return false
	s.missile_stock -= 1
	s.salvo_by_mate = by_mate
	s.salvo_left = s.pilot.salvo
	s.salvo_t = 0.0
	s.missiles_launched.emit()
	return true


# ================= razzi a ricerca =================

static func _find_target(s: Sim, m: Missile) -> void:
	m.enemy = null
	m.part = null
	m.boss = null
	var from := Vector2(m.x, m.y)
	var best := INF
	for list: Array[Enemy] in [s.air, s.ground]:
		for e in list:
			if e.dead or e.gone or e.under or e.y < maxf(14.0, reach(s) - 10.0) or e.y > s.field_h or e.x < 0.0 or e.x > K.W:
				continue
			var d := from.distance_to(Vector2(e.x, e.y)) - (60.0 if e.kind == Kind.BOMBER or e.kind == Kind.HELI else 0.0)
			if d < best:
				best = d
				m.enemy = e
	var b := s.boss
	if b == null or b.phase != Boss.Phase.FIGHT:
		return
	for p in b.parts:
		if p.alive and from.distance_to(Vector2(p.x, p.y)) < best:
			best = from.distance_to(Vector2(p.x, p.y))
			m.enemy = null
			m.part = p
	if not b.sum_parts and from.distance_to(Vector2(b.x, b.y + b.core_y)) < best:
		m.enemy = null
		m.part = null
		m.boss = b


static func step_missiles(s: Sim, dt: float) -> void:
	if s.salvo_left > 0:
		s.salvo_t -= dt
		if s.salvo_t <= 0.0:
			s.salvo_t = maxf(s.salvo_t, -dt) + 0.05
			s.salvo_left -= 1
			var side := -1.0 if s.salvo_left % 2 == 1 else 1.0
			var p := s.plane_of(s.salvo_by_mate)
			s.missiles.append(Missile.new(p.x + side * 14.0, p.y, side * 160.0, -40.0, 160.0))
	var kept := 0
	for m in s.missiles:
		_step_missile(s, m, dt)
		if not m.done:
			s.missiles[kept] = m
			kept += 1
	s.missiles.resize(kept)


static func _step_missile(s: Sim, m: Missile, dt: float) -> void:
	m.t += dt
	if m.heavy:
		_step_rocket(s, m, dt)
		return
	var valid := (m.enemy != null and not m.enemy.dead and not m.enemy.gone) or (m.part != null and m.part.alive and s.boss != null) \
			or (m.boss != null and s.boss == m.boss)
	if not valid:
		_find_target(s, m)
	var to := Vector2(m.x, m.y - 200.0)
	if m.enemy != null:
		to = Vector2(m.enemy.x, m.enemy.y)
	elif m.part != null:
		to = Vector2(m.part.x, m.part.y)
	elif m.boss != null:
		to = Vector2(m.boss.x, m.boss.y + m.boss.core_y)
	m.speed = minf(460.0, m.speed + 700.0 * dt)
	var a := atan2(m.vy, m.vx)
	a += clampf(K.ang_diff(a, atan2(to.y - m.y, to.x - m.x)), -7.0 * dt, 7.0 * dt)
	m.vx = cos(a) * m.speed
	m.vy = sin(a) * m.speed
	m.x += m.vx * dt
	m.y += m.vy * dt
	var damage := 2.0 if m.mini else 5.0
	if m.enemy != null:
		var e := m.enemy
		if absf(m.x - e.x) < e.r + 4.0 and absf(m.y - e.y) < e.r + 6.0:
			m.done = true
			s.explosion.emit(Vector2(m.x, m.y), 0.4 if m.mini else 0.7, Sim.Blast.MISSILE)
			hit_enemy(s, e, damage)
			if m.blast > 0.0:
				_firework(s, m, e)
	elif BossFight.hit(s, m.x, m.y, damage):
		m.done = true
		s.explosion.emit(Vector2(m.x, m.y), 0.7, Sim.Blast.MISSILE)
	if m.t > (2.2 if m.mini else 3.0) or m.y < -40.0 or m.y > s.field_h + 40.0 or m.x < -K.FOE_IN or m.x > K.W + K.FOE_IN:
		m.done = true


## Il razzo scoppia come un fuoco d'artificio: metà del danno a chi sta intorno.
static func _firework(s: Sim, m: Missile, hit: Enemy) -> void:
	var at := Vector2(m.x, m.y)
	for e in Arsenal.targets(s):
		if e != hit and at.distance_to(Vector2(e.x, e.y)) < m.blast + e.r:
			hit_enemy(s, e, 2.5)


## Un razzo pesante tira dritto, accelera e scoppia sul primo che tocca.
static func _step_rocket(s: Sim, m: Missile, dt: float) -> void:
	m.speed = minf(560.0, m.speed + 800.0 * dt)
	m.vy = -m.speed
	m.x += m.vx * dt
	m.y += m.vy * dt
	var at := Vector2(m.x, m.y)
	for e in Arsenal.targets(s):
		if absf(m.x - e.x) < e.r + 5.0 and absf(m.y - e.y) < e.r + 8.0:
			m.done = true
			break
	for mark in Arsenal.boss_marks(s):
		if not m.done and at.distance_to(mark) < 22.0:
			m.done = true
	if not m.done and s.boss != null and s.boss.phase == Boss.Phase.FIGHT and absf(m.x - s.boss.x) < s.boss.core_r and m.y <= s.boss.y + s.boss.core_y:
		m.done = true
	if m.done:
		Arsenal.burst(s, at)
	elif m.y < maxf(-40.0, reach(s)):
		m.done = true


# ================= proiettili =================

## I colpi che cercano il bersaglio girano verso il nemico più vicino tra quelli che hanno davanti.
static func bend_shots(s: Sim, dt: float) -> void:
	var seeks := s.gun.turn > 0.0
	if not seeks and not s.aim_help:
		return
	var turn := (s.gun.turn if seeks else AIM_TURN) * dt
	var marks := PackedVector2Array()
	for list: Array[Enemy] in [s.air, s.ground]:
		for e in list:
			if not e.dead and not e.gone and not e.under and e.y >= 8.0 and e.y < s.field_h and e.x > 0.0 and e.x < K.W:
				marks.append(Vector2(e.x, e.y))
	if s.boss != null and s.boss.phase == Boss.Phase.FIGHT:
		for p in s.boss.parts:
			if p.alive:
				marks.append(Vector2(p.x, p.y))
		if not s.boss.sum_parts:
			marks.append(Vector2(s.boss.x, s.boss.y + s.boss.core_y))
	for b in s.player_shots:
		var at := Vector2(b.x, b.y)
		var way := Vector2(b.vx, b.vy)
		var best := s.gun.sight if seeks else AIM_SIGHT
		var lean := 0.0
		for m in marks:
			var d := at.distance_to(m)
			var a := way.angle_to(m - at)
			if d < best and (absf(a) < s.gun.cone if seeks else absf(a) < PI / 2.0 and absf(sin(a)) * d < AIM_WIDE):
				best = d
				lean = a
		way = way.rotated(clampf(lean, -turn, turn))
		b.vx = way.x
		b.vy = way.y


## Fin dove arrivano i colpi del giocatore: sotto gli strumenti in alto, così nessuno cade dove non lo si vede. I boss si colpiscono ovunque.
static func reach(s: Sim) -> float:
	if s.boss != null:
		return -20.0
	return REACH_TOP if s.sortie != null or s.survival != null else REACH_SHORT


## Colpi del giocatore contro nemici e boss. Le collisioni si calcolano qui e non con Area2D:
## centinaia di proiettili semplici costano meno come confronti diretti e restano identici a ogni partita.
static func resolve_player_shots(s: Sim) -> void:
	if s.player_shots.is_empty():
		return
	var targets: Array[Enemy] = []
	for list: Array[Enemy] in [s.air, s.ground]:
		for e in list:
			if not e.dead and not e.gone and not e.under and e.y >= 8.0 and e.y < s.field_h + 40.0:
				targets.append(e)
	var end := reach(s)
	var kept := 0
	for b in s.player_shots:
		if b.y <= end:
			continue
		for e in targets:
			# un tentacolo si colpisce su tutto il braccio, gli altri nel loro riquadro
			var on := TentacleAI.touches(e, Vector2(b.x, b.y), b.r) if e.kind == Kind.TENTACLE \
					else absf(b.x - e.x) < e.r and absf(b.y - e.y) < e.r + 5.0
			if on and not e.dead and not b.passed.has(e):
				b.hit = b.pierce <= 0
				if not b.hit:
					b.pierce -= 1
					b.passed.append(e)
				var hurt := s.gun.force(b) * weight(s, e)
				if s.duo != null:
					s.duo.hand = b.by
					hurt *= s.duo.force(s, b.by, e)
				e.hp -= hurt / s.hide if b.back else hurt
				e.flash = 0.06
				s.impact.emit(Vector2(b.x, b.y), e)
				if e.hp <= 0.0:
					kill_enemy(s, e)
				break
		if not b.hit and BossFight.hit(s, b.x, b.y, s.gun.force(b)):
			b.hit = true
			s.impact.emit(Vector2(b.x, b.y), null)
		if not b.hit:
			s.player_shots[kept] = b
			kept += 1
	s.player_shots.resize(kept)
	if s.duo != null:
		s.duo.hand = Duo.BOTH


static func resolve_enemy_shots(s: Sim) -> void:
	if not s.playing:
		return
	var reach := s.pilot.hit_radius
	for i in range(s.enemy_shots.size() - 1, -1, -1):
		var b := s.enemy_shots[i]
		var gap := Vector2(b.x - s.player.x, b.y - s.player.y).length() - b.r - reach
		# svanito non ferisce; e se in quel momento era addosso, non ferirà più
		if b.through:
			continue
		if not FoeFire.solid(b):
			b.through = gap < 0.0
		elif gap >= 0.0:
			Perks.brush(s, b, gap)
		else:
			s.enemy_shots.remove_at(i)
			hurt_player(s)
			if s.enemy_shots.size() < i:
				return
	if s.mate != null:
		for i in range(s.enemy_shots.size() - 1, -1, -1):
			var b := s.enemy_shots[i]
			if b.through:
				continue
			if not FoeFire.solid(b):
				b.through = Wingman.flying(s) and Vector2(b.x - s.mate.x, b.y - s.mate.y).length() < b.r + reach
			elif Wingman.touched(s, Vector2(b.x, b.y), b.r + reach):
				s.enemy_shots.remove_at(i)
				Wingman.hurt(s)


# ================= monete e bonus =================

static func spawn_coins(s: Sim, x: float, y: float, n: int) -> void:
	for i in n:
		var a := s.rng.randf() * TAU
		var v := 50.0 + s.rng.randf() * 110.0
		s.coins.append(Coin.new(x, y, cos(a) * v, sin(a) * v - 40.0, s.rng.randf() * 6.0))


static func step_coins(s: Sim, dt: float) -> void:
	var kept := 0
	for c in s.coins:
		c.t += dt
		c.vx *= pow(0.25, dt)
		c.vy += (c.fall - c.vy) * (1.0 - exp(-dt * 1.5))
		c.x += c.vx * dt
		c.y += c.vy * dt
		var p := s.nearest_plane(Vector2(c.x, c.y))
		var to := Vector2(p.x - c.x, p.y - c.y)
		var d := maxf(to.length(), 0.001)
		if s.playing and c.t > 0.35 and d < COIN_PULL:
			c.x += to.x / d * COIN_RUSH * dt
			c.y += to.y / d * COIN_RUSH * dt
		if s.playing and d < 16.0:
			c.taken = true
			var n := 1 if s.duo == null else s.duo.coin(Duo.TWO if p == s.mate else Duo.ONE)
			s.coin_count += n
			s.pop_coins(s.add_points(10.0 * s.level * s.multiplier * n), p)
			s.coin_picked.emit(Vector2(c.x, c.y))
		if not c.taken and c.t < c.life and c.y < s.field_h + 20.0:
			s.coins[kept] = c
			kept += 1
	s.coins.resize(kept)


## I bonus galleggiano, girano al largo dal giocatore e vengono attirati solo da vicino.
static func step_pickups(s: Sim, dt: float) -> void:
	var magnet := s.pilot.magnet
	var pull := 260.0 if magnet > 100.0 else 180.0
	var kept := 0
	for it in s.pickups:
		it.t += dt
		var p := s.nearest_plane(Vector2(it.x, it.y))
		var to := Vector2(p.x - it.x, p.y - it.y)
		var d := maxf(to.length(), 0.001)
		if it.supply:
			it.y += it.fall * dt
			it.x += sin(it.t * 1.3 + it.phase) * 10.0 * dt
		else:
			var ax := sin(it.t * 1.1 + it.phase) * 26.0
			var ay := 24.0 + cos(it.t * 0.9 + it.phase) * 10.0
			if s.playing and d < 150.0 and d >= magnet:
				var f := (1.0 - d / 150.0) * 150.0
				ax -= to.x / d * f
				ay -= to.y / d * f * 0.8
			if it.x < 26.0:
				ax += 60.0
			if it.x > K.W - 26.0:
				ax -= 60.0
			if it.y < 60.0:
				ay += 50.0
			var k := 1.0 - exp(-dt * 2.2)
			it.vx += (ax - it.vx) * k
			it.vy += (ay - it.vy) * k
			it.x += it.vx * dt
			it.y += it.vy * dt
		var crate := Survival.PERKS.has(it.kind)      # se ne prende una su tre: la sceglie il giocatore, non la calamita
		if s.playing and d < magnet and not crate:
			it.x += to.x / d * pull * dt
			it.y += to.y / d * pull * dt
		if s.playing and d < (32.0 if crate else 20.0):
			it.taken = true
			_take(s, it, p == s.mate)
		if not it.taken and it.y < s.field_h + 20.0 and (it.supply or it.t < 14.0):
			s.pickups[kept] = it
			kept += 1
	s.pickups.resize(kept)


static func _take(s: Sim, it: Pickup, by_mate := false) -> void:
	var found := Arsenal.weapon_of(it.kind)
	if found != &"":
		Arsenal.take(s, found, by_mate)
		s.pop(it.x, it.y, Arsenal.NAMES[found] + "!", Arsenal.COLORS[found], 17, 1.3)
		s.pickup_taken.emit(it)
		return
	if s.survival != null and s.survival.take(s, it):
		s.pickup_taken.emit(it)
		return
	var text := ""
	match it.kind:
		&"med":
			# La vita va a chi la prende; se le ha già tutte passa al primo.
			if by_mate and s.mate_lives < Wingman.LIVES:
				s.mate_lives += 1
			else:
				s.lives = mini(s.max_lives, s.lives + 1)
			text = "+1 LIFE"
		&"shield":
			if by_mate:
				s.mate_shield = s.shield_time
			else:
				s.shield = s.shield_time
			text = "SHIELD %ds" % roundi(s.shield_time)
		&"bomb":
			s.bombs = mini(s.pilot.max_bombs, s.bombs + 1)
			text = "+1 BOMB"
		&"msl":
			s.missile_stock = mini(s.pilot.max_missiles, s.missile_stock + 2)
			text = "+2 MISSILES"
		&"pow":
			var before := s.gun_level()
			if before < K.MAX_GUN:
				s.boost += 1
			s.boost_t = s.boost_time
			text = "POWER x%d · %ds" % [s.gun_level(), roundi(s.boost_time)]
			if before < 4 and s.gun_level() >= 4:
				s.pop(K.W / 2.0, K.H * 0.42, "HOMING ROCKETS ONLINE", Color("7fdcff"), 13, 1.2)
			elif before < K.MAX_GUN and s.gun_level() >= K.MAX_GUN:
				s.pop(K.W / 2.0, K.H * 0.42, "ROCKET SWARM", Color("7fdcff"), 13, 1.2)
	s.pop(it.x, it.y, text, K.ITEM_COLORS[it.kind], 14, 0.9)
	s.pickup_taken.emit(it)
