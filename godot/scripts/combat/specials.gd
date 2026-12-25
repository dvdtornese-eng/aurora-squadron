class_name Specials
extends RefCounted
## La mossa speciale di ogni pilota. La carica sale abbattendo nemici e colpendo il boss; piena, si lancia con un comando.
## Una mossa diversa per ogni pilota, che le dà un nome (`PilotData.special`, `special_name`), con tre gradi (`Powers`, `PilotData.special_rank`).
## Qui ci sono carica, durata e le prime sei; le altre nove in `Wonders`. Numeri: docs/ARMI.md, docs/POTERI.md.

const KINDS: Array[StringName] = [&"lance", &"strike", &"storm", &"chrono", &"swarm", &"nova"] + Wonders.KINDS
## Quanto dura ogni mossa, dal primo grado al terzo.
const SECONDS: Dictionary[StringName, Array] = {
	&"lance": [2.8, 4.2, 4.2], &"strike": [2.4, 4.8, 4.8], &"storm": [3.0, 4.5, 4.5], &"chrono": [6.0, 8.5, 8.5], &"swarm": [1.4, 2.0, 2.0],
	&"nova": [1.0, 1.0, 2.0], &"guard": [8.0, 8.0, 8.0], &"slash": [1.6, 2.5, 2.5], &"dragon": [2.8, 5.0, 5.0], &"tide": [2.4, 3.3, 3.3],
	&"rift": [3.4, 4.6, 4.6], &"rain": [2.4, 3.6, 3.6], &"ice": [4.0, 6.0, 6.0], &"cyclone": [4.5, 4.5, 4.5], &"bloom": [3.6, 5.4, 5.4],
}
## Con quanta carica si decolla.
const START := 0.5
const LANCE_HALF := 58.0
const LANCE_WIDE := 88.0
const NOVA_RADIUS := 560.0
## Quanto corrono nemici e colpi mentre il tempo è rallentato, e quanto spara più in fretta il giocatore.
const SLOW := 0.3
const CHRONO_TEMPO := 1.6
## Razzi dello sciame, per grado, e quanto prende in largo ognuno al terzo.
const SWARM_ROCKETS: Array[int] = [36, 60, 60]
const FIREWORK := 42.0


## Quanto corre il tempo di nemici e colpi, e quello del boss.
static func time_factor(s: Sim) -> float:
	return SLOW if active(s, &"chrono") else 0.0 if active(s, &"ice") else 1.0


static func boss_time(s: Sim) -> float:
	return Wonders.BOSS_CHILL if active(s, &"ice") else time_factor(s)


## Il grado della mossa, da 1 a 3.
static func rank(s: Sim) -> int:
	return clampi(s.pilot.special_rank, 1, Powers.MAX)


static func seconds(kind: StringName, at_rank := 1) -> float:
	return SECONDS[kind][at_rank - 1]


static func lance_half(s: Sim) -> float:
	return LANCE_WIDE if rank(s) >= 3 else LANCE_HALF


static func tempo(s: Sim) -> float:
	return CHRONO_TEMPO if active(s, &"chrono") else 1.0


static func active(s: Sim, kind: StringName) -> bool:
	return s.special_t > 0.0 and s.pilot.special == kind


static func gain(s: Sim, amount: float) -> void:
	if s.special_t > 0.0 or s.charge >= 1.0 or s.tutorial != null or not s.playing:
		return
	s.charge = minf(1.0, s.charge + amount)
	if s.charge >= 1.0:
		s.pop(s.player.x, s.player.y - 34.0, "SPECIAL READY", s.pilot.accent, 14, 1.2)
		s.special_ready.emit()


static func killed(s: Sim, e: Enemy) -> void:
	if s.special_t > 0.0:
		Wonders.killed(s, e)
	gain(s, 0.028 + 0.004 * minf(e.max_hp, 14.0))


static func use(s: Sim, by_mate := false) -> bool:
	if not s.playing or s.special_t > 0.0 or s.tutorial != null or s.phase == Sim.Phase.CLEAR:
		return false
	if s.charge < 1.0:
		s.weapon_empty.emit()
		return false
	var kind := s.pilot.special
	s.charge = 0.0
	s.special_time = seconds(kind, rank(s))
	s.special_t = s.special_time
	s.special_cd = 0.0
	s.special_hit.clear()
	s.special_marks.clear()
	s.special_count = 0
	s.special_by_mate = by_mate
	var p := s.plane_of(by_mate)
	s.special_at = Vector2(p.x, p.y)
	s.beam_end = -20.0
	# Chi la lancia è protetto finché dura; dove a proteggere è la mossa stessa, solo un istante.
	var safe := s.special_time + 0.4 if kind != &"chrono" and kind != &"guard" and kind != &"cyclone" else 1.0
	if by_mate:
		s.mate_inv = maxf(s.mate_inv, safe)
	else:
		s.inv = maxf(s.inv, safe)
	s.flash_t = 0.3
	s.say(s.pilot.special_name + "!", 1.4)
	if kind in Wonders.KINDS:
		Wonders.begin(s)
	s.special_used.emit(kind, s.pilot.special_name)
	return true


static func stop(s: Sim) -> void:
	if s.special_t <= 0.0:
		return
	s.special_t = 0.0
	s.special_ended.emit(s.pilot.special)


static func step(s: Sim, dt: float) -> void:
	if s.special_t <= 0.0:
		return
	if s.phase == Sim.Phase.CLEAR:
		stop(s)
		return
	s.special_t -= dt
	s.special_cd -= dt
	match s.pilot.special:
		&"lance":
			_lance(s)
		&"strike":
			_strike(s)
		&"storm":
			_storm(s)
		&"swarm":
			_swarm(s)
		&"nova":
			_nova(s)
		_:
			Wonders.step(s, dt)
	if s.special_t <= 0.0:
		s.special_t = 0.0001      # `_finish` la vede ancora accesa: scorta e buco nero sanno dove sono
		_finish(s)
		s.special_t = 0.0
		s.special_ended.emit(s.pilot.special)


## Quello che la mossa lascia quando arriva in fondo.
static func _finish(s: Sim) -> void:
	match s.pilot.special:
		&"nova":
			var shield := 12.0 if rank(s) >= 2 else 6.0
			if s.special_by_mate:
				s.mate_shield = maxf(s.mate_shield, shield)
			else:
				s.shield = maxf(s.shield, shield)
		&"strike" when rank(s) >= 3:
			s.add_pickup(&"med" if s.lives < s.max_lives else &"bomb", s.special_plane().x, 40.0, true)
		&"chrono" when rank(s) >= 3:
			for b in s.enemy_shots.slice(0, 24):
				Combat.spawn_coins(s, b.x, b.y, 1)
			s.enemy_shots.clear()
		_:
			Wonders.finish(s)


static func power(s: Sim) -> float:
	return s.pilot.damage * (1.0 + 0.12 * (s.gun_level() - 1))


static func _lance(s: Sim) -> void:
	var p := s.special_plane()
	var x := p.x
	var half := lance_half(s)
	s.enemy_shots = s.enemy_shots.filter(func(b: Shot) -> bool: return absf(b.x - x) > half or b.y > p.y)
	s.foe.sweep(func(at: Vector2) -> bool: return absf(at.x - x) < half and at.y < p.y)
	if s.special_cd > 0.0:
		return
	s.special_cd += Arsenal.TICK
	var damage := 7.0 * power(s)
	for e in Arsenal.targets(s):
		if absf(e.x - x) < half + e.r * 0.5 and e.y < p.y:
			Arsenal.wound(s, e, damage, Vector2(e.x, e.y + e.r * 0.5))
	# Sul boss tre colonne: chi sta sotto in pieno lo prende con tutta la larghezza.
	for dx: float in [-half * 0.55, 0.0, half * 0.55]:
		var y := p.y - 24.0
		while y > 0.0:
			if Arsenal.wound_boss(s, Vector2(x + dx, y), damage * 0.7):
				break
			y -= 8.0


## Fin dove è arrivata la squadriglia: parte dal fondo dello schermo ed esce in alto.
static func strike_y(s: Sim) -> float:
	if not active(s, &"strike"):
		return INF
	var gone := 1.0 - s.special_t / s.special_time
	return lerpf(s.field_h + 60.0, -80.0, gone if rank(s) == 1 else fposmod(gone * 2.0, 1.0))


static func _strike(s: Sim) -> void:
	var y := strike_y(s)
	if rank(s) >= 2 and s.special_count == 0 and s.special_t < s.special_time / 2.0:      # il secondo passaggio riprende da capo
		s.special_count = 1
		s.special_hit.clear()
	s.enemy_shots = s.enemy_shots.filter(func(b: Shot) -> bool: return b.y < y)
	s.foe.sweep(func(at: Vector2) -> bool: return at.y >= y)
	for e in Arsenal.targets(s):
		if e.y >= y and not s.special_hit.has(e.uid):
			s.special_hit[e.uid] = true
			s.explosion.emit(Vector2(e.x, e.y), 1.0, Sim.Blast.MISSILE)
			Combat.hit_enemy(s, e, 32.0 * power(s))
	if s.boss != null and s.boss.phase == Boss.Phase.FIGHT and y <= s.boss.y + s.boss.core_y and not s.special_hit.has(0):
		s.special_hit[0] = true
		for m in Arsenal.boss_marks(s):
			s.explosion.emit(m, 1.0, Sim.Blast.MISSILE)
		BossFight.bomb(s, 2.0)


static func _storm(s: Sim) -> void:
	if s.special_cd > 0.0:
		return
	s.special_cd += 0.11
	var foes := Arsenal.targets(s)
	var marks := Arsenal.boss_marks(s)
	var at := Vector2(s.arsenal_rng.randf_range(20.0, K.W - 20.0), s.arsenal_rng.randf_range(60.0, s.field_h * 0.7))
	var pick := s.arsenal_rng.randi()
	var e: Enemy = null
	var on_boss := not marks.is_empty() and (foes.is_empty() or pick % 2 == 0)
	if on_boss:
		at = marks[pick % marks.size()]
	elif not foes.is_empty():
		e = foes[pick % foes.size()]
		at = Vector2(e.x, e.y)
	s.zap.emit(PackedVector2Array([Vector2(at.x + s.arsenal_rng.randf_range(-70.0, 70.0), -20.0), at]))
	if e != null:
		Arsenal.wound(s, e, 9.0 * power(s), at)
		if rank(s) >= 3:
			_leap(s, foes, e, at)
	elif on_boss:
		Arsenal.wound_boss(s, at, 9.0 * power(s))
	s.enemy_shots = s.enemy_shots.filter(func(b: Shot) -> bool: return at.distance_to(Vector2(b.x, b.y)) > 60.0)
	s.foe.sweep(func(from: Vector2) -> bool: return at.distance_to(from) <= 60.0)


## Dal nemico colpito il fulmine salta sui due più vicini.
static func _leap(s: Sim, foes: Array[Enemy], from: Enemy, at: Vector2) -> void:
	var near := foes.filter(func(e: Enemy) -> bool: return e != from and not e.dead and at.distance_to(Vector2(e.x, e.y)) < 170.0)
	near.sort_custom(func(a: Enemy, b: Enemy) -> bool: return at.distance_squared_to(Vector2(a.x, a.y)) < at.distance_squared_to(Vector2(b.x, b.y)))
	for e: Enemy in near.slice(0, 2):
		var to := Vector2(e.x, e.y)
		s.zap.emit(PackedVector2Array([at, to]))
		Arsenal.wound(s, e, 5.0 * power(s), to)


static func _swarm(s: Sim) -> void:
	var p := s.special_plane()
	if s.special_cd > 0.0 or s.special_hit.size() >= SWARM_ROCKETS[rank(s) - 1]:
		return
	s.special_cd += 0.16
	for i in 6:
		var n := s.special_hit.size()
		var a := -PI / 2.0 + (i - 2.5) * 0.5 + sin(n * 0.7) * 0.2
		s.missiles.append(Missile.new(p.x, p.y - 8.0, cos(a) * 220.0, sin(a) * 220.0, 220.0))
		s.missiles[-1].blast = FIREWORK if rank(s) >= 3 else 0.0
		s.special_hit[n] = true
	s.missiles_launched.emit()


## Centro e raggio dell'onda d'urto; raggio 0 se non c'è.
static func nova(s: Sim) -> Vector3:
	if not active(s, &"nova"):
		return Vector3.ZERO
	return Vector3(s.special_at.x, s.special_at.y, NOVA_RADIUS * ease(nova_growth(s), 0.6))


## A che punto è l'onda, da 0 a 1; al terzo grado, dopo la prima, ne parte un'altra.
static func nova_growth(s: Sim) -> float:
	var gone := 1.0 - s.special_t / s.special_time
	return gone if rank(s) < 3 else fposmod(gone * 2.0, 1.0)


static func _nova(s: Sim) -> void:
	if rank(s) >= 3 and s.special_count == 0 and s.special_t < s.special_time / 2.0:
		s.special_count = 1
		s.special_hit.clear()
		s.special_at = Vector2(s.special_plane().x, s.special_plane().y)
		s.special_beat.emit(s.special_at, s.special_at)
	var w := nova(s)
	var at := Vector2(w.x, w.y)
	var radius := maxf(w.z, 40.0)
	s.enemy_shots = s.enemy_shots.filter(func(b: Shot) -> bool: return at.distance_to(Vector2(b.x, b.y)) > radius)
	s.foe.sweep(func(from: Vector2) -> bool: return at.distance_to(from) <= radius)
	for e in Arsenal.targets(s):
		if at.distance_to(Vector2(e.x, e.y)) < radius and not s.special_hit.has(e.uid):
			s.special_hit[e.uid] = true
			Combat.hit_enemy(s, e, 24.0 * power(s))
	for m in Arsenal.boss_marks(s):
		if at.distance_to(m) < radius and not s.special_hit.has(0):
			s.special_hit[0] = true
			BossFight.bomb(s, 1.4)
