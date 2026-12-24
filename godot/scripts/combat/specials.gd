class_name Specials
extends RefCounted
## La mossa speciale di ogni pilota. La carica sale abbattendo nemici e colpendo il boss; piena, si lancia con un comando.
## Sei mosse diverse, e ogni pilota dà alla sua un nome (`PilotData.special`, `special_name`). Numeri: docs/ARMI.md.

const KINDS: Array[StringName] = [&"lance", &"strike", &"storm", &"chrono", &"swarm", &"nova"]
const SECONDS: Dictionary[StringName, float] = {&"lance": 2.8, &"strike": 2.4, &"storm": 3.0, &"chrono": 6.0, &"swarm": 1.4, &"nova": 1.0}
## Con quanta carica si decolla.
const START := 0.5
const LANCE_HALF := 58.0
const NOVA_RADIUS := 560.0
## Quanto corrono nemici e colpi mentre il tempo è rallentato, e quanto spara più in fretta il giocatore.
const SLOW := 0.3
const CHRONO_TEMPO := 1.6
const SWARM_ROCKETS := 36


static func time_factor(s: Sim) -> float:
	return SLOW if active(s, &"chrono") else 1.0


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
	gain(s, 0.028 + 0.004 * minf(e.max_hp, 14.0))


static func use(s: Sim, by_mate := false) -> bool:
	if not s.playing or s.special_t > 0.0 or s.tutorial != null or s.phase == Sim.Phase.CLEAR:
		return false
	if s.charge < 1.0:
		s.weapon_empty.emit()
		return false
	var kind := s.pilot.special
	s.charge = 0.0
	s.special_time = SECONDS[kind]
	s.special_t = s.special_time
	s.special_cd = 0.0
	s.special_hit.clear()
	s.special_by_mate = by_mate
	var p := s.plane_of(by_mate)
	s.special_at = Vector2(p.x, p.y)
	s.beam_end = -20.0
	# Chi la lancia è protetto finché dura (con il rallentamento solo un istante).
	var safe := s.special_time + 0.4 if kind != &"chrono" else 1.0
	if by_mate:
		s.mate_inv = maxf(s.mate_inv, safe)
	else:
		s.inv = maxf(s.inv, safe)
	s.flash_t = 0.3
	s.say(s.pilot.special_name + "!", 1.4)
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
	if s.special_t <= 0.0:
		s.special_t = 0.0
		if s.pilot.special == &"nova":
			if s.special_by_mate:
				s.mate_shield = maxf(s.mate_shield, 6.0)
			else:
				s.shield = maxf(s.shield, 6.0)
		s.special_ended.emit(s.pilot.special)


static func _power(s: Sim) -> float:
	return s.pilot.damage * (1.0 + 0.12 * (s.gun_level() - 1))


static func _lance(s: Sim) -> void:
	var p := s.special_plane()
	var x := p.x
	s.enemy_shots = s.enemy_shots.filter(func(b: Shot) -> bool: return absf(b.x - x) > LANCE_HALF or b.y > p.y)
	s.foe.sweep(func(at: Vector2) -> bool: return absf(at.x - x) < LANCE_HALF and at.y < p.y)
	if s.special_cd > 0.0:
		return
	s.special_cd += Arsenal.TICK
	var damage := 7.0 * _power(s)
	for e in Arsenal.targets(s):
		if absf(e.x - x) < LANCE_HALF + e.r * 0.5 and e.y < p.y:
			Arsenal.wound(s, e, damage, Vector2(e.x, e.y + e.r * 0.5))
	# Sul boss tre colonne: chi sta sotto in pieno lo prende con tutta la larghezza.
	for dx: float in [-32.0, 0.0, 32.0]:
		var y := p.y - 24.0
		while y > 0.0:
			if Arsenal.wound_boss(s, Vector2(x + dx, y), damage * 0.7):
				break
			y -= 8.0


## Fin dove è arrivata la squadriglia: parte dal fondo dello schermo ed esce in alto.
static func strike_y(s: Sim) -> float:
	if not active(s, &"strike"):
		return INF
	return lerpf(s.field_h + 60.0, -80.0, 1.0 - s.special_t / s.special_time)


static func _strike(s: Sim) -> void:
	var y := strike_y(s)
	s.enemy_shots = s.enemy_shots.filter(func(b: Shot) -> bool: return b.y < y)
	s.foe.sweep(func(at: Vector2) -> bool: return at.y >= y)
	for e in Arsenal.targets(s):
		if e.y >= y and not s.special_hit.has(e.uid):
			s.special_hit[e.uid] = true
			s.explosion.emit(Vector2(e.x, e.y), 1.0, Sim.Blast.MISSILE)
			Combat.hit_enemy(s, e, 32.0 * _power(s))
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
		Arsenal.wound(s, e, 9.0 * _power(s), at)
	elif on_boss:
		Arsenal.wound_boss(s, at, 9.0 * _power(s))
	s.enemy_shots = s.enemy_shots.filter(func(b: Shot) -> bool: return at.distance_to(Vector2(b.x, b.y)) > 60.0)
	s.foe.sweep(func(from: Vector2) -> bool: return at.distance_to(from) <= 60.0)


static func _swarm(s: Sim) -> void:
	var p := s.special_plane()
	if s.special_cd > 0.0 or s.special_hit.size() >= SWARM_ROCKETS:
		return
	s.special_cd += 0.16
	for i in 6:
		var n := s.special_hit.size()
		var a := -PI / 2.0 + (i - 2.5) * 0.5 + sin(n * 0.7) * 0.2
		s.missiles.append(Missile.new(p.x, p.y - 8.0, cos(a) * 220.0, sin(a) * 220.0, 220.0))
		s.special_hit[n] = true
	s.missiles_launched.emit()


## Centro e raggio dell'onda d'urto; raggio 0 se non c'è.
static func nova(s: Sim) -> Vector3:
	if not active(s, &"nova"):
		return Vector3.ZERO
	var grow := 1.0 - s.special_t / s.special_time
	return Vector3(s.special_at.x, s.special_at.y, NOVA_RADIUS * ease(grow, 0.6))


static func _nova(s: Sim) -> void:
	var w := nova(s)
	var at := Vector2(w.x, w.y)
	var radius := maxf(w.z, 40.0)
	s.enemy_shots = s.enemy_shots.filter(func(b: Shot) -> bool: return at.distance_to(Vector2(b.x, b.y)) > radius)
	s.foe.sweep(func(from: Vector2) -> bool: return at.distance_to(from) <= radius)
	for e in Arsenal.targets(s):
		if at.distance_to(Vector2(e.x, e.y)) < radius and not s.special_hit.has(e.uid):
			s.special_hit[e.uid] = true
			Combat.hit_enemy(s, e, 24.0 * _power(s))
	for m in Arsenal.boss_marks(s):
		if at.distance_to(m) < radius and not s.special_hit.has(0):
			s.special_hit[0] = true
			BossFight.bomb(s, 1.4)
