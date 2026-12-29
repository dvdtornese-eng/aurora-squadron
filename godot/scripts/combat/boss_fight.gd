class_name BossFight
extends RefCounted
## Vita di un boss, uguale per tutti: arrivo, scontro, furia, distruzione.

## Quanta vita del boss se ne va distruggendo tutte le sue parti.
const PARTS_SHARE := 0.4
## Quota di vita sotto cui salta la corazza, e sotto cui il boss va in furia.
const STAGE_1 := 0.7
const STAGE_2 := 0.42
## Secondi di urlo al cambio di fase.
const ROAR := 1.4


static func begin(s: Sim) -> void:
	var b := Boss.new()
	b.type = s.boss_type()
	b.name = s.boss_title()
	b.look = &"" if s.second_boss else s.stage.boss_look
	b.level = s.level
	var brain := BossBrain.for_type(b.type)
	b.hover_y = brain.hover_y
	b.place = brain.place
	b.shot_speed = s.mode.shot_speed * brain.haste
	b.max_hp = roundf(brain.health * (250 + (s.level - 1) * 8) * s.mode.boss_health * Pacer.boss_health(s.boss_grade))
	brain.setup(b)
	# navi e bestie lunghe si fermano un po' più giù: in cima al campo il nome e la barra ne coprirebbero il muso
	b.hover_y = maxf(brain.hover_y, minf(b.half_h + 62.0, brain.hover_y + 26.0))
	var total := 0.0
	for p in b.parts:
		p.hp = roundf(p.hp * 1.4 * s.mode.boss_health * Pacer.boss_health(s.boss_grade))
		p.max_hp = p.hp
		total += p.hp
	if b.sum_parts:
		b.max_hp = total
	b.hp = b.max_hp
	s.boss = b
	s.boss_brain = brain
	s.boss_arrived.emit(b)


static func step(s: Sim, dt: float) -> void:
	var b := s.boss
	s.look_for_prey(null)
	b.t += dt
	b.flash = maxf(0.0, b.flash - dt)
	for p in b.parts:
		p.flash = maxf(0.0, p.flash - dt)
	match b.phase:
		Boss.Phase.ENTER:
			var stop := b.hover_y
			var k := clampf(b.t / 3.0, 0.0, 1.0)
			b.hover_y = -200.0 + (stop + 200.0) * (1.0 - pow(1.0 - k, 3.0))
			s.boss_brain.move(s, b, dt)
			b.hover_y = stop
			_place_parts(b)
			if b.t > 3.0:
				b.phase = Boss.Phase.FIGHT
				s.say(s.boss_brain.hint, 2.2)
				Loot.boss_supply(s)
		Boss.Phase.DYING:
			_die(s, b, dt)
		Boss.Phase.FIGHT:
			_fight(s, b, dt)


static func _place_parts(b: Boss) -> void:
	for p in b.parts:
		if not p.free:
			p.x = b.x + p.ox
			p.y = b.y + p.oy


static func _fight(s: Sim, b: Boss, dt: float) -> void:
	var stage := 2 if b.hp < b.max_hp * STAGE_2 else (1 if b.hp < b.max_hp * STAGE_1 else 0)
	if stage > b.stage_n:
		_shift(s, b, stage)
	s.boss_brain.move(s, b, dt)
	_place_parts(b)
	_burn(s, b, dt)
	_hazards(s, b, dt)
	if b.shift_t > 0.0:
		b.shift_t -= dt
	elif b.busy_t > 0.0:      # sta eseguendo il suo attacco speciale: il resto tace, così si legge
		b.busy_t -= dt
	else:
		var rate := dt * s.boss_brain.pace * (1.0 + 0.01 * b.level) * (1.25 if b.enraged else 1.0) * s.mode.fire_rate * Pacer.boss_fury(s.boss_grade) * (1.0 + 0.5 * (s.edge_fire() - 1.0))
		s.boss_brain.attack(s, b, rate)
		b.special_in -= dt * (1.25 if b.enraged else 1.0)
		if b.special_in <= 0.0 and s.playing and s.boss_brain.can_special(b):
			b.special_in = s.boss_brain.special_every
			b.busy_t = s.boss_brain.special(s, b)
			s.boss_special.emit(b, s.boss_brain.special_name)
	if not s.playing or s.inv > 0.0:
		return
	var p := Vector2(s.player.x, s.player.y)
	var touch := b.core_r > 0.0 and p.distance_to(Vector2(b.x, b.y + b.core_y)) < b.core_r + 10.0
	for part in b.parts:
		touch = touch or (part.alive and p.distance_to(Vector2(part.x, part.y)) < part.r + 8.0)
	if touch:
		Combat.hurt_player(s)


## Cambio di fase: il boss urla, i colpi in volo spariscono e subito dopo arriva il suo attacco speciale.
static func _shift(s: Sim, b: Boss, stage: int) -> void:
	b.stage_n = stage
	b.shift_t = ROAR
	b.busy_t = 0.0
	b.special_in = 0.8
	b.clear_hazards()
	s.enemy_shots.clear()
	s.foe.clear()
	s.boss_phase.emit(b, stage)
	if stage == 2:
		b.enraged = true
		s.say("IT IS ENRAGED!", 1.8)
		s.boss_enraged.emit(b)
	else:
		s.say("ARMOR BROKEN!", 1.6)


## Bombe a bersaglio e fronti col varco: colpiscono solo dopo il loro avviso.
static func _hazards(s: Sim, b: Boss, dt: float) -> void:
	var me := Vector2(s.player.x, s.player.y)
	for i in range(b.zones.size() - 1, -1, -1):
		var z := b.zones[i]
		if z.delay > 0.0:
			z.delay -= dt
		elif z.warn > 0.0:
			z.warn -= dt
			if z.warn <= 0.0:
				s.boss_blast.emit(z.at, z.r)
		else:
			z.live -= dt
			if z.live <= 0.0:
				b.zones.remove_at(i)
			elif s.playing and me.distance_to(z.at) < z.r + s.pilot.hit_radius:
				Combat.hurt_player(s)
	for i in range(b.waves.size() - 1, -1, -1):
		var w := b.waves[i]
		if w.delay > 0.0:
			w.delay -= dt
			continue
		w.t += dt
		if w.warn > 0.0:
			w.warn -= dt
			continue
		if w.wall:
			w.y += w.speed * dt
		else:
			w.radius += w.speed * dt
		if (w.y > s.field_h + 30.0 if w.wall else w.radius > 700.0 or w.radius < 10.0):
			b.waves.remove_at(i)
		elif s.playing and w.clearance(me) < s.pilot.hit_radius:
			Combat.hurt_player(s)


## I raggi: prima l'avviso, poi bruciano chi ci sta dentro.
static func _burn(s: Sim, b: Boss, dt: float) -> void:
	for i in range(b.beams.size() - 1, -1, -1):
		var m := b.beams[i]
		if m.warn > 0.0:
			m.warn -= dt
			continue
		m.live -= dt
		m.angle += m.turn * dt
		if m.live <= 0.0:
			b.beams.remove_at(i)
			continue
		if not s.playing:
			continue
		var from := Vector2(b.x, b.y) + m.at
		var me := Vector2(s.player.x, s.player.y) - from
		var along := me.dot(Vector2.from_angle(m.angle))
		var aside := absf(me.cross(Vector2.from_angle(m.angle)))
		if along < 0.0 or along > m.length:
			continue
		if m.pull and aside < m.width * 1.9:
			# trascina verso il centro del raggio: si scappa di lato, spingendo
			s.player.x -= signf(me.x) * minf(absf(me.x), 48.0 * dt)
		if aside < m.width * (0.3 if m.pull else 0.5) + s.pilot.hit_radius:
			Combat.hurt_player(s)


static func _die(s: Sim, b: Boss, dt: float) -> void:
	b.death_t += dt
	b.x += (s.rng.randf() - 0.5) * 2.0
	var r := clampf(b.half_w, 40.0, 110.0)
	if s.rng.randf() < dt * 16.0:
		var at := Vector2(b.x + (s.rng.randf() - 0.5) * r * 2.0, b.y + (s.rng.randf() - 0.5) * minf(r, b.half_h) * 2.0)
		s.explosion.emit(at, 0.8 + s.rng.randf() * 0.7, Sim.Blast.BOSS_CHAIN)
	if b.death_t > 2.8:
		s.boss = null
		s.boss_brain = null
		s.boss_destroyed.emit(b)
		if s.survival == null and not s.second_boss and s.stage.boss_after != &"":
			s.next_boss()
		elif s.sortie == null:      # la campagna lo chiude da sé, contando il boss
			_reward(s)


static func _reward(s: Sim) -> void:
	# Il premio è per chi vola il quadro intero: ripartire dal boss non deve valere quanto farcela al primo colpo.
	var bonus := 0 if s.from_boss else s.add_points(5000 * s.level)
	s.enemy_shots.clear()
	s.foe.clear()
	s.set_phase(Sim.Phase.CLEAR)
	s.show_banner("STAGE %d CLEAR" % s.stage.number, "BOSS DESTROYED" if s.from_boss else "+%s POINTS" % K.fmt_int(bonus), 4.2)
	if s.lives < s.max_lives:
		s.add_pickup(&"med", K.W / 2.0, -10.0)
	s.add_pickup(&"bomb", K.W / 2.0 - 40.0, -30.0)
	s.stage_cleared.emit(s.stage.number)


static func kill(s: Sim, b: Boss) -> void:
	if b.phase == Boss.Phase.DYING:
		return
	b.phase = Boss.Phase.DYING
	b.death_t = 0.0
	b.clear_hazards()
	s.enemy_shots.clear()
	s.foe.clear()
	var v := s.add_points(2000 * s.level)
	s.pop(b.x, b.y, "+" + K.fmt_int(v), Color("ffd36b"), 20, 1.2)
	s.boss_dying.emit(b)


static func _damage_hull(s: Sim, b: Boss, amount: float) -> void:
	b.hp -= amount
	b.flash = 0.05
	if b.hp <= 0.0:
		kill(s, b)


static func _damage_part(s: Sim, b: Boss, p: Boss.Part, amount: float) -> void:
	# Quello che avanza oltre la vita della parte non si toglie anche alle altre.
	var dealt := minf(amount, p.hp)
	p.hp -= dealt
	p.flash = 0.05
	if b.sum_parts:
		b.hp -= dealt
	if p.hp <= 0.0:
		p.alive = false
		var v := s.add_points(600 * s.level)
		s.pop(p.x, p.y, "+" + K.fmt_int(v), Color("ffd36b"), 16, 0.9)
		if p.name != "":
			s.pop(p.x, p.y + 16.0, p.name + " DOWN", Color.WHITE, 13, 1.4)
		s.boss_part_destroyed.emit(b, p)
		if not b.sum_parts:
			b.hp -= b.max_hp * PARTS_SHARE / b.parts.size()
		elif b.parts_alive() == 0:
			b.hp = 0.0      # a forza di sottrarre può restare una briciola, e il boss non cadrebbe più
	if b.hp <= 0.0:
		kill(s, b)


## Un colpo del giocatore in (x, y): vero se ha preso il boss. Contro armi più potenti il boss resiste di più.
static func hit(s: Sim, x: float, y: float, damage: float) -> bool:
	var b := s.boss
	if b == null or b.phase != Boss.Phase.FIGHT:
		return false
	damage /= 1.0 + 0.12 * (s.gun_level() - 1)
	if s.duo != null:
		damage *= s.duo.rule.hull()
	for p in b.parts:
		if p.alive and Vector2(x - p.x, y - p.y).length() < p.r:
			_damage_part(s, b, p, damage)
			return true
	if b.sum_parts or _behind(b, x, y):
		return false
	if b.core_r > 0.0 and Vector2(x - b.x, y - b.y - b.core_y).length() < b.core_r:
		_damage_hull(s, b, damage * (0.5 if b.guarded else 1.0))
		return true
	# Si spara dal basso: lungo la colonna centrale i colpi passano sullo scafo e arrivano al punto debole.
	if b.core_r > 0.0 and absf(x - b.x) < b.core_r and y > b.y + b.core_y:
		return false
	if s.boss_brain.hull_hit(b, x, y):
		_damage_hull(s, b, damage * 0.5)
		return true
	return false


## Si spara dal basso: un pezzo montato dietro il punto debole, nella colonna di mezzo, non si raggiungerebbe mai. Finché è intero
## i colpi che gli vanno incontro passano sopra scafo e punto debole: prima si smonta quello, poi si colpisce il cuore.
static func _behind(b: Boss, x: float, y: float) -> bool:
	for p in b.parts:
		if p.alive and not p.free and p.y < b.y + b.core_y and absf(p.ox) < b.core_r and absf(x - p.x) < p.r and y > p.y:
			return true
	return false


static func bomb(s: Sim, force := 1.0) -> void:
	var b := s.boss
	if b == null or b.phase != Boss.Phase.FIGHT:
		return
	for p in b.parts:
		if p.alive and b.phase == Boss.Phase.FIGHT:
			_damage_part(s, b, p, 20.0 * force)
	if not b.sum_parts and b.phase == Boss.Phase.FIGHT:
		_damage_hull(s, b, 40.0 * force)
