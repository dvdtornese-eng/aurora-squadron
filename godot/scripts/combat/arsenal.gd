class_name Arsenal
extends RefCounted
## Armi speciali che si raccolgono in volo: arrivano col paracadute, sostituiscono per qualche secondo le mitragliatrici
## (i WINGMEN invece si aggiungono) e poi finiscono. Tutte valgono per tutti i piloti. Nella campagna sono premi: quali arrivano, e ogni quanto,
## lo dice `Ladder`. Regole e numeri: docs/ARMI.md.

const IDS: Array[StringName] = [&"laser", &"flame", &"tesla", &"rockets", &"wings"]
const PREFIX := "wpn_"
const NAMES: Dictionary[StringName, String] = {
	&"laser": "SOLAR LASER", &"flame": "DRAGON FLAME", &"tesla": "TESLA COIL", &"rockets": "THUNDER ROCKETS", &"wings": "WINGMEN",
}
const LETTERS: Dictionary[StringName, String] = {&"laser": "L", &"flame": "F", &"tesla": "T", &"rockets": "R", &"wings": "W"}
const COLORS: Dictionary[StringName, Color] = {
	&"laser": Color("ff4f6d"), &"flame": Color("ff9a2e"), &"tesla": Color("66e0ff"), &"rockets": Color("ffd23f"), &"wings": Color("8cf07a"),
}
## Quanto dura un'arma raccolta.
const SECONDS := 12.0
## Quanto dura in più col premio LONGER WEAPONS.
const LONG_BURN := 1.35
## La prima cassa di un quadro arriva dopo tanti secondi di volo, le altre al passo di `Ladder.CRATE_EVERY` (più un po' di caso).
const FIRST_CRATE := 9.0
const CRATE_SPREAD := 10.0

const TICK := 0.1
const LASER_HALF := 7.0
const FLAME_RANGE := 240.0
## Mezza larghezza della fiammata, al muso e in punta.
const FLAME_NEAR := 10.0
const FLAME_FAR := 70.0
const TESLA_EVERY := 0.24
const TESLA_REACH := 310.0
const TESLA_JUMP := 120.0
const TESLA_TARGETS := 4
const ROCKET_EVERY := 0.5
const ROCKET_SPEED := 300.0
const SPLASH := 58.0
const WING_EVERY := 0.17
## Dove volano i gregari rispetto all'aereo: i primi due, e gli altri due del premio FOUR WINGMEN.
const WING_AT: Array[Vector2] = [Vector2(-36.0, 16.0), Vector2(36.0, 16.0), Vector2(-68.0, 34.0), Vector2(68.0, 34.0)]


## Il tipo di bonus di un'arma («wpn_laser»), e l'arma di un bonus (vuota se non è una cassa d'armi).
static func pickup_of(id: StringName) -> StringName:
	return StringName(PREFIX + id)


static func weapon_of(kind: StringName) -> StringName:
	return StringName(kind.trim_prefix(PREFIX)) if kind.begins_with(PREFIX) else &""


## Vero se le mitragliatrici dell'aereo tacciono perché spara l'arma raccolta.
static func replaces_gun(s: Sim, of_mate := false) -> bool:
	return s.weapon != &"" and s.weapon != &"wings" and (s.weapon_by_mate and Wingman.flying(s)) == of_mate


static func take(s: Sim, id: StringName, by_mate := false) -> void:
	s.weapon = id
	s.weapon_by_mate = by_mate
	s.weapon_t = SECONDS * s.pilot.boost_mult * (LONG_BURN if has(s, &"long_burn") else 1.0)
	s.weapon_time = s.weapon_t
	s.weapon_cd = 0.0
	s.beam_end = 0.0
	s.weapon_taken.emit(id)


## Vero se il premio è già arrivato. Tra gli zombie la campagna non conta: le armi ci sono tutte, le migliorie no.
static func has(s: Sim, prize: StringName) -> bool:
	return s.survival == null and prize in Ladder.prizes(s.stage)


static func drop_weapon(s: Sim) -> void:
	if s.weapon == &"":
		return
	var id := s.weapon
	s.weapon = &""
	s.weapon_t = 0.0
	s.weapon_ended.emit(id)


static func step(s: Sim, dt: float) -> void:
	_step_crates(s, dt)
	if s.weapon == &"" or s.twist.kind == Twist.JAM:      # inceppate tacciono anche le armi raccolte, e il loro tempo aspetta
		return
	s.weapon_t -= dt
	if s.weapon_t <= 0.0:
		s.pop(s.weapon_plane().x, s.weapon_plane().y - 34.0, "%s OUT" % NAMES[s.weapon], Color("ff9f6b"), 12, 0.8)
		drop_weapon(s)
		return
	if s.phase == Sim.Phase.CLEAR:
		return
	s.weapon_cd -= dt
	if s.weapon_cd > 0.0:
		return
	var every := _every(s.weapon)
	s.weapon_cd = maxf(s.weapon_cd, -dt) + every / Specials.tempo(s)
	match s.weapon:
		&"laser":
			_laser(s)
		&"flame":
			_flame(s)
		&"tesla":
			_tesla(s)
		&"rockets":
			_rockets(s)
		&"wings":
			_wing_fire(s)


static func _every(id: StringName) -> float:
	match id:
		&"tesla":
			return TESLA_EVERY
		&"rockets":
			return ROCKET_EVERY
		&"wings":
			return WING_EVERY
	return TICK


## Quanto picchiano le armi raccolte: crescono con il livello del cannone, così sono sempre un guadagno.
static func power(s: Sim) -> float:
	return s.pilot.damage * s.pilot.fire_rate


static func _crate_due(s: Sim) -> bool:
	return s.tutorial == null and s.playing and not s.arsenal.is_empty() and (s.phase == Sim.Phase.RUN or s.phase == Sim.Phase.BOSS)


static func _step_crates(s: Sim, dt: float) -> void:
	if not _crate_due(s):
		return
	s.crate_t -= dt
	if s.crate_t > 0.0:
		return
	if s.weapon != &"" or s.pickups.any(func(it: Pickup) -> bool: return weapon_of(it.kind) != &""):
		s.crate_t = 4.0
		return
	var fresh := Ladder.fresh(s.stage) if s.last_crate == &"" else &""
	var pool := s.arsenal.filter(func(id: StringName) -> bool: return id != s.last_crate or s.arsenal.size() == 1)
	s.last_crate = fresh if fresh != &"" else pool[s.arsenal_rng.randi() % pool.size()]
	send_crate(s, s.last_crate, 60.0 + s.arsenal_rng.randf() * (K.W - 120.0), fresh != &"")
	s.crate_t = Ladder.CRATE_EVERY[Ladder.chapter(s.stage) - 1] + s.arsenal_rng.randf() * CRATE_SPREAD


static func send_crate(s: Sim, id: StringName, x: float, fresh := false) -> void:
	s.add_pickup(pickup_of(id), x, -24.0, true)
	s.pickups[-1].fall = 52.0
	s.pop(K.W / 2.0, 146.0, "NEW WEAPON" if fresh else "WEAPON DROP", COLORS[id], 13, 1.0)


## Chi si può colpire in questo momento.
static func targets(s: Sim) -> Array[Enemy]:
	var out: Array[Enemy] = []
	var top := maxf(8.0, Combat.reach(s))      # come le mitragliatrici: nessuno cade dietro gli strumenti
	for list: Array[Enemy] in [s.air, s.ground]:
		for e in list:
			if not e.dead and not e.gone and not e.under and e.y >= top and e.y < s.field_h and e.x > 0.0 and e.x < K.W:
				out.append(e)
	return out


## I punti del boss che si possono mirare.
static func boss_marks(s: Sim) -> PackedVector2Array:
	var out := PackedVector2Array()
	if s.boss == null or s.boss.phase != Boss.Phase.FIGHT:
		return out
	for p in s.boss.parts:
		if p.alive:
			out.append(Vector2(p.x, p.y))
	if not s.boss.sum_parts:
		out.append(Vector2(s.boss.x, s.boss.y + s.boss.core_y))
	return out


## Il danno di un'arma su un nemico, col segno a video.
static func wound(s: Sim, e: Enemy, damage: float, at: Vector2) -> void:
	e.hp -= damage * Combat.weight(s, e) / s.hide
	e.flash = 0.06
	s.impact.emit(at, e)
	if e.hp <= 0.0:
		Combat.kill_enemy(s, e)


static func wound_boss(s: Sim, at: Vector2, damage: float) -> bool:
	if not BossFight.hit(s, at.x, at.y, damage):
		return false
	s.impact.emit(at, null)
	return true


## Il raggio attraversa tutti i nemici della colonna e si ferma sul boss.
static func _laser(s: Sim) -> void:
	var p := s.weapon_plane()
	var damage := (1.5 + 0.6 * s.gun_level()) * power(s)
	var x := p.x
	s.beam_end = Combat.reach(s)
	var y := p.y - 24.0
	while y > 0.0:
		if wound_boss(s, Vector2(x, y), damage):
			s.beam_end = y
			break
		y -= 8.0
	for e in targets(s):
		if absf(e.x - x) < e.r + LASER_HALF and e.y < p.y and e.y > s.beam_end:
			wound(s, e, damage, Vector2(x, e.y + e.r * 0.5))


static func _flame(s: Sim) -> void:
	var p := s.weapon_plane()
	var damage := (2.3 + 0.75 * s.gun_level()) * power(s)
	var nose := Vector2(p.x, p.y - 20.0)
	for e in targets(s):
		var d := nose.y - e.y
		if d > -e.r and d < FLAME_RANGE + e.r and absf(e.x - nose.x) < lerpf(FLAME_NEAR, FLAME_FAR, clampf(d / FLAME_RANGE, 0.0, 1.0)) + e.r:
			wound(s, e, damage, Vector2(e.x, e.y))
	# Sul boss un colpo per giro: il primo punto della fiammata che lo tocca.
	for off: Vector2 in [Vector2(0, 40), Vector2(0, 100), Vector2(0, 170), Vector2(-32, 140), Vector2(32, 140), Vector2(0, FLAME_RANGE)]:
		if wound_boss(s, nose + Vector2(off.x, -off.y), damage):
			return


static func _tesla(s: Sim) -> void:
	var p := s.weapon_plane()
	var damage := (3.2 + 0.9 * s.gun_level()) * power(s)
	var from := Vector2(p.x, p.y - 20.0)
	var path := PackedVector2Array([from])
	var left := targets(s)
	var at := from
	var reach := TESLA_REACH
	while path.size() <= TESLA_TARGETS:
		var best: Enemy = null
		var near := reach
		for e in left:
			var d := at.distance_to(Vector2(e.x, e.y))
			if d < near:
				near = d
				best = e
		if best == null:
			break
		left.erase(best)
		at = Vector2(best.x, best.y)
		path.append(at)
		wound(s, best, damage, at)
		reach = TESLA_JUMP
	for m in boss_marks(s):
		if path.size() <= TESLA_TARGETS and at.distance_to(m) < (TESLA_REACH if path.size() == 1 else TESLA_JUMP * 1.6) \
				and wound_boss(s, m, damage * 1.4):
			path.append(m)
			break
	if path.size() > 1:
		s.zap.emit(path)


static func _rockets(s: Sim) -> void:
	var p := s.weapon_plane()
	var sides: Array[float] = [0.0]
	if s.gun_level() >= 5:
		sides = [-16.0, 16.0]
	elif s.gun_level() >= 3:
		sides = [0.0, -20.0, 20.0]
	for dx in sides:
		var m := Missile.new(p.x + dx, p.y - 16.0, dx * 1.2, -ROCKET_SPEED, ROCKET_SPEED)
		m.heavy = true
		s.missiles.append(m)
	s.rockets_fired.emit()


## Un razzo pesante scoppia: ferisce tutto quello che gli sta intorno.
static func burst(s: Sim, at: Vector2) -> void:
	var damage := (7.0 + 1.8 * s.gun_level()) * power(s)
	s.rocket_burst.emit(at, SPLASH)
	for e in targets(s):
		if at.distance_to(Vector2(e.x, e.y)) < SPLASH + e.r:
			e.hp -= damage * Combat.weight(s, e) / s.hide
			e.flash = 0.06
			if e.hp <= 0.0:
				Combat.kill_enemy(s, e)
	if not BossFight.hit(s, at.x, at.y, damage * 1.4):
		for m in boss_marks(s):
			if at.distance_to(m) < SPLASH * 0.8 and BossFight.hit(s, m.x, m.y, damage):
				break


## Dove volano i gregari: due, o quattro col premio FOUR WINGMEN.
static func wingmen(s: Sim) -> PackedVector2Array:
	if s.weapon != &"wings":
		return PackedVector2Array()
	var out := PackedVector2Array()
	var p := s.weapon_plane()
	for at in WING_AT.slice(0, 4 if has(s, &"escort") else 2):
		out.append(Vector2(p.x, p.y) + at)
	return out


static func _wing_fire(s: Sim) -> void:
	var damage := s.pilot.damage * (1.4 + 0.6 * s.gun_level())
	for w in wingmen(s):
		if w.x > 0.0 and w.x < K.W:
			var b := Shot.new(w.x, w.y - 12.0, 0.0, -Gun.SPEED, 3.0)
			b.damage = damage
			b.from_y = w.y - 12.0
			s.player_shots.append(b)
	s.wings_fired.emit()
