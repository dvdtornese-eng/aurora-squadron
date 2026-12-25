class_name Wonders
extends RefCounted
## Le nove mosse nate col negozio dei poteri: una per ogni pilota che ne aveva una uguale a un altro. Carica, durata e comando sono di `Specials`;
## qui c'è che cosa succede. Che cosa aggiunge ogni grado: docs/POTERI.md.

const KINDS: Array[StringName] = [&"guard", &"slash", &"dragon", &"tide", &"rift", &"rain", &"ice", &"cyclone", &"bloom"]
const TICK := 0.1

## La scorta: aerei per grado, a che distanza e quanto in fretta girano, quanto prendono dei colpi che passano, ogni quanto sparano.
const GUARDS: Array[int] = [3, 5, 5]
const GUARD_RADIUS := 58.0
const GUARD_SPIN := 2.4
const GUARD_REACH := 24.0
const GUARD_EVERY := 0.2
const GUARD_SALVO := 6
const GUARD_CONE := 0.7
## I tagli: quanti per grado, ogni quanto, mezza larghezza.
const CUTS: Array[int] = [5, 8, 8]
const CUT_EVERY := 0.29
const CUT_HALF := 22.0
## Il drago: secondi per attraversare il campo, quanto si allarga serpeggiando, quanti pezzi di corpo e quanto uno segue l'altro.
const DRAGON_CROSS := 2.2
const DRAGON_SWAY := 122.0
const DRAGON_BODY := 20
const DRAGON_LAG := 0.032
const DRAGON_HALF := 32.0
## Le onde: quante per grado, ogni quanto ne parte una, quanto ci mette, quanto è alta.
const WAVES: Array[int] = [2, 3, 3]
const WAVE_EVERY := 0.9
const WAVE_TIME := 1.5
const WAVE_BAND := 96.0
## Il buco nero: raggio per grado, e la forza con cui piega i colpi.
const RIFT_RADIUS: Array[float] = [150.0, 205.0, 205.0]
const RIFT_PULL := 1500.0
const RIFT_EYE := 20.0
## I razzi dal cielo: ogni quanto, quanto ci mettono a cadere, quanto prendono in largo.
const RAIN_EVERY: Array[float] = [0.115, 0.08, 0.08]
const RAIN_FALL := 0.5
const RAIN_SPLASH: Array[float] = [40.0, 40.0, 80.0]
## Il gelo: quanto si muove ancora il boss, quanto fa più male colpire chi è gelato, fin dove volano le schegge.
const BOSS_CHILL := 0.3
const BRITTLE := 1.7
const SPLINTERS := 80.0
## Le trombe d'aria: quante per grado, quanto corrono, quanto sono larghe.
const TWISTERS: Array[int] = [1, 2, 3]
const TWISTER_SPEED := 200.0
const TWISTER_HALF := 52.0
## I petali: quanto corrono e quanto piegano verso il bersaglio.
const PETAL_SPEED := 380.0
const PETAL_TURN := 7.0
const PETAL_EVERY := 0.13


## Un pezzo della mossa in corso: un razzo che cade su qualcuno, una tromba d'aria.
class Mark extends RefCounted:
	var at: Vector2
	var t := 0.0
	var foe: Enemy
	## Quale dei punti del boss segue; -1 se non è il boss.
	var part := -1

	func _init(from: Vector2) -> void:
		at = from


static func begin(s: Sim) -> void:
	var p := s.special_plane()
	match s.pilot.special:
		&"rift":
			s.special_at = Vector2(clampf(p.x, 70.0, K.W - 70.0), maxf(p.y - 220.0, 150.0))
		&"ice":
			s.enemy_shots.clear()
			s.foe.clear()
			for e in Arsenal.targets(s):
				Combat.hit_enemy(s, e, 10.0 * Specials.power(s))
			BossFight.bomb(s, 0.9)
		&"cyclone":
			var n := TWISTERS[Specials.rank(s) - 1]
			for i in n:
				s.special_marks.append(Mark.new(Vector2(clampf(p.x + (i - (n - 1) / 2.0) * 90.0, 30.0, K.W - 30.0), p.y - 60.0)))


static func step(s: Sim, dt: float) -> void:
	match s.pilot.special:
		&"guard":
			_guard(s)
		&"slash":
			_slash(s)
		&"dragon":
			_dragon(s)
		&"tide":
			_tide(s)
		&"rift":
			_rift(s, dt)
		&"rain":
			_rain(s, dt)
		&"cyclone":
			_cyclone(s, dt)
		&"bloom":
			_bloom(s, dt)


static func finish(s: Sim) -> void:
	match s.pilot.special:
		&"guard" when Specials.rank(s) >= 3:
			for g in guards(s):
				for i in GUARD_SALVO:
					var a := -PI / 2.0 + (i - (GUARD_SALVO - 1) / 2.0) * 0.35
					s.missiles.append(Missile.new(g.x, g.y, cos(a) * 220.0, sin(a) * 220.0, 220.0))
			s.missiles_launched.emit()
		&"rift":
			_collapse(s)
		&"ice":      # quello che era rimasto fermo in aria si sbriciola
			s.enemy_shots.clear()
			s.foe.clear()


## Qualcuno è caduto mentre la mossa durava.
static func killed(s: Sim, e: Enemy) -> void:
	if Specials.rank(s) < 3:
		return
	if s.pilot.special == &"cyclone":
		Combat.spawn_coins(s, e.x, e.y, 3)
	elif s.pilot.special == &"ice":
		var at := Vector2(e.x, e.y)
		s.special_beat.emit(at, at)
		for near in Arsenal.targets(s):
			if at.distance_to(Vector2(near.x, near.y)) < SPLINTERS + near.r:
				Combat.hit_enemy(s, near, 5.0 * Specials.power(s))


static func elapsed(s: Sim) -> float:
	return s.special_time - s.special_t


## Toglie i colpi e i raggi nemici che partono da dove dice `hit`.
static func _wipe(s: Sim, hit: Callable) -> void:
	s.enemy_shots = s.enemy_shots.filter(func(b: Shot) -> bool: return not hit.call(Vector2(b.x, b.y)))
	s.foe.sweep(hit)


## Vero ogni `every` secondi della mossa.
static func _due(s: Sim, every: float) -> bool:
	if s.special_cd > 0.0:
		return false
	s.special_cd += every
	return true


# ================= la scorta =================

static func guards(s: Sim) -> PackedVector2Array:
	var out := PackedVector2Array()
	if not Specials.active(s, &"guard"):
		return out
	var p := s.special_plane()
	var n := GUARDS[Specials.rank(s) - 1]
	var t := elapsed(s)
	var r := GUARD_RADIUS * (1.0 + 4.0 * pow(1.0 - minf(1.0, t / 0.6), 2.0))      # arrivano da lontano e stringono il cerchio
	for i in n:
		out.append(Vector2(p.x, p.y) + Vector2.from_angle(t * GUARD_SPIN + TAU * i / n) * r)
	return out


static func _guard(s: Sim) -> void:
	var ring := guards(s)
	_wipe(s, func(at: Vector2) -> bool:
		for g in ring:
			if at.distance_squared_to(g) < GUARD_REACH * GUARD_REACH:
				return true
		return false)
	if not _due(s, GUARD_EVERY):
		return
	var goals := Arsenal.boss_marks(s)
	for e in Arsenal.targets(s):
		goals.append(Vector2(e.x, e.y))
	for g in ring:
		if g.x > 0.0 and g.x < K.W and g.y < s.field_h:
			var way := Vector2.UP * Gun.SPEED
			var least := INF
			for goal in goals:      # ognuno mira al più vicino che ha davanti
				var to := goal - g
				if absf(Vector2.UP.angle_to(to)) < GUARD_CONE and to.length_squared() < least:
					least = to.length_squared()
					way = to.normalized() * Gun.SPEED
			var b := Shot.new(g.x, g.y - 12.0, way.x, way.y, 3.0)
			b.damage = 1.9 * Specials.power(s)
			b.from_y = b.y
			b.by = 1 if s.special_by_mate else 0
			s.player_shots.append(b)
	s.wings_fired.emit()


# ================= i tagli =================

static func _slash(s: Sim) -> void:
	if s.special_count >= CUTS[Specials.rank(s) - 1] or not _due(s, CUT_EVERY):
		return
	s.special_count += 1
	var lean := s.arsenal_rng.randf_range(0.25, 0.75) * (1.0 if s.special_count % 2 == 0 else -1.0)
	var at := _pick(s).at
	_cut(s, at, lean)
	if Specials.rank(s) >= 3:
		_cut(s, at, lean + PI / 2.0)


static func _cut(s: Sim, at: Vector2, angle: float) -> void:
	var way := Vector2.from_angle(angle)
	var off := func(p: Vector2) -> float: return absf((p - at).cross(way))
	s.special_beat.emit(at - way * 460.0, at + way * 460.0)
	_wipe(s, func(p: Vector2) -> bool: return off.call(p) < CUT_HALF + 12.0)
	for e in Arsenal.targets(s):
		var p := Vector2(e.x, e.y)
		if off.call(p) < CUT_HALF + e.r:
			Arsenal.wound(s, e, 14.0 * Specials.power(s), p)
	for m in Arsenal.boss_marks(s):
		if off.call(m) < CUT_HALF + 16.0:
			Arsenal.wound_boss(s, m, 24.0 * Specials.power(s))


## Un bersaglio a caso: un nemico, un punto del boss o, se non c'è nessuno, un posto del cielo.
static func _pick(s: Sim) -> Mark:
	var foes := Arsenal.targets(s)
	var spots := Arsenal.boss_marks(s)
	var roll := s.arsenal_rng.randi()
	var m := Mark.new(Vector2(s.arsenal_rng.randf_range(40.0, K.W - 40.0), s.arsenal_rng.randf_range(90.0, s.field_h * 0.6)))
	if not spots.is_empty() and (foes.is_empty() or roll % 3 > 0):
		m.part = roll % spots.size()
		m.at = spots[m.part]
	elif not foes.is_empty():
		m.foe = foes[roll % foes.size()]
		m.at = Vector2(m.foe.x, m.foe.y)
	return m


# ================= il drago =================

static func dragons(s: Sim) -> int:
	return 0 if not Specials.active(s, &"dragon") else 2 if Specials.rank(s) >= 3 else 1


## Dove passa il drago a un certo istante. Il secondo vola allo specchio.
static func dragon_at(s: Sim, which: int, t: float) -> Vector2:
	var low := s.field_h + 50.0
	var y := lerpf(low, -70.0, t / DRAGON_CROSS)
	if Specials.rank(s) >= 2:      # in cima gira e torna giù
		y = lerpf(-90.0, low, 0.5 + 0.5 * cos(PI * t / DRAGON_CROSS))
	var side := -1.0 if which == 1 else 1.0
	return Vector2(K.W / 2.0 + side * DRAGON_SWAY * sin(t * 3.3 + 0.5) * clampf(y / 420.0, 0.3, 1.0), y)      # in alto, dove stanno i boss, stringe


static func _dragon(s: Sim) -> void:
	var body := PackedVector2Array()
	var heads := dragons(s)
	for which in heads:
		for i in range(0, DRAGON_BODY, 3):
			body.append(dragon_at(s, which, elapsed(s) - i * DRAGON_LAG))
	var near := func(at: Vector2, reach: float) -> bool:
		for b in body:
			if at.distance_squared_to(b) < reach * reach:
				return true
		return false
	_wipe(s, func(at: Vector2) -> bool: return near.call(at, DRAGON_HALF + 10.0))
	if not _due(s, TICK):
		return
	for e in Arsenal.targets(s):
		if near.call(Vector2(e.x, e.y), DRAGON_HALF + e.r):
			Arsenal.wound(s, e, 8.0 * Specials.power(s), Vector2(e.x, e.y))
	for m in Arsenal.boss_marks(s):
		if near.call(m, DRAGON_HALF + 26.0):
			Arsenal.wound_boss(s, m, 10.0 * Specials.power(s))


# ================= le onde =================

## La cresta di ogni onda, dal basso verso l'alto; INF quelle non ancora partite o già passate.
static func wave_y(s: Sim, which: int) -> float:
	var t := (elapsed(s) - which * WAVE_EVERY) / WAVE_TIME
	return lerpf(s.field_h + 40.0, -110.0, t) if t >= 0.0 and t <= 1.0 else INF


static func waves(s: Sim) -> int:
	return WAVES[Specials.rank(s) - 1] if Specials.active(s, &"tide") else 0


static func _tide(s: Sim) -> void:
	for which in waves(s):
		var y := wave_y(s, which)
		if not is_finite(y):
			continue
		if s.special_count <= which:
			s.special_count = which + 1
			s.special_beat.emit(Vector2(0.0, y), Vector2(K.W, y))
			if which == 0 and Specials.rank(s) >= 3:
				s.add_pickup(&"med", s.special_plane().x, s.special_plane().y)
		_wipe(s, func(at: Vector2) -> bool: return at.y > y - 12.0 and at.y < y + WAVE_BAND)
		for e in Arsenal.targets(s):
			var key := e.uid * 4 + which + 4
			if e.y > y and e.y < y + WAVE_BAND and not s.special_hit.has(key):
				s.special_hit[key] = true
				s.impact.emit(Vector2(e.x, e.y), e)
				Combat.hit_enemy(s, e, 18.0 * Specials.power(s))
		if s.boss != null and s.boss.phase == Boss.Phase.FIGHT and y <= s.boss.y + s.boss.core_y and not s.special_hit.has(which):
			s.special_hit[which] = true
			BossFight.bomb(s, 1.0)


# ================= il buco nero =================

static func rift_radius(s: Sim) -> float:
	return RIFT_RADIUS[Specials.rank(s) - 1] if Specials.active(s, &"rift") else 0.0


static func _rift(s: Sim, dt: float) -> void:
	var at := s.special_at
	var radius := rift_radius(s)
	var before := s.enemy_shots.size()
	for b in s.enemy_shots:
		var way := at - Vector2(b.x, b.y)
		if way.length() < radius * 1.7:
			# Più è vicino, più cade dritto: la spinta di lato si spegne e resta quella verso il centro.
			var v := Vector2(b.vx, b.vy) * exp(-dt * 3.0) + way.normalized() * RIFT_PULL * dt * (0.35 + 0.65 * (1.0 - way.length() / (radius * 1.7)))
			b.vx = v.x
			b.vy = v.y
			b.sway = 0.0
	_wipe(s, func(p: Vector2) -> bool: return p.distance_squared_to(at) < RIFT_EYE * RIFT_EYE)
	s.special_count += before - s.enemy_shots.size()
	for e in s.air:
		var way := at - Vector2(e.x, e.y)
		if e.max_hp < 40.0 and way.length() < radius and way.length() > 26.0:
			e.x += way.normalized().x * 70.0 * dt
			e.y += way.normalized().y * 70.0 * dt
	if not _due(s, TICK):
		return
	for e in Arsenal.targets(s):
		var d := at.distance_to(Vector2(e.x, e.y))
		if d < radius + e.r:
			Arsenal.wound(s, e, (1.0 + 1.6 * (1.0 - minf(1.0, d / radius))) * Specials.power(s), Vector2(e.x, e.y))
	for m in Arsenal.boss_marks(s):
		if at.distance_to(m) < radius:
			Arsenal.wound_boss(s, m, 2.0 * Specials.power(s))


## Si chiude: tutto quello che aveva preso esce in un colpo.
static func _collapse(s: Sim) -> void:
	var at := s.special_at
	var radius := rift_radius(s) * 1.25
	s.special_beat.emit(at, at)
	_wipe(s, func(p: Vector2) -> bool: return p.distance_squared_to(at) < radius * radius)
	for e in Arsenal.targets(s):
		if at.distance_to(Vector2(e.x, e.y)) < radius + e.r:
			Combat.hit_enemy(s, e, 16.0 * Specials.power(s))
	if s.boss != null and s.boss.phase == Boss.Phase.FIGHT:
		BossFight.bomb(s, 1.0)
	if Specials.rank(s) >= 3:
		var n := clampi(s.special_count, 8, 28)
		for i in n:
			var way := Vector2.from_angle(TAU * i / n)
			s.missiles.append(Missile.new(at.x, at.y, way.x * 240.0, way.y * 240.0, 240.0))
		s.missiles_launched.emit()


# ================= i razzi dal cielo =================

static func _rain(s: Sim, dt: float) -> void:
	var splash := RAIN_SPLASH[Specials.rank(s) - 1]
	var spots := Arsenal.boss_marks(s)
	for m in s.special_marks:
		m.t += dt
		if m.foe != null and not m.foe.dead and not m.foe.gone:
			m.at = Vector2(m.foe.x, m.foe.y)
		elif m.part >= 0 and m.part < spots.size():
			m.at = spots[m.part]
		if m.t >= RAIN_FALL:
			s.explosion.emit(m.at, 0.9 if splash < 60.0 else 1.5, Sim.Blast.MISSILE)
			_wipe(s, func(p: Vector2) -> bool: return p.distance_squared_to(m.at) < splash * splash)
			for e in Arsenal.targets(s):
				if m.at.distance_to(Vector2(e.x, e.y)) < splash + e.r:
					Combat.hit_enemy(s, e, 9.0 * Specials.power(s))
			BossFight.hit(s, m.at.x, m.at.y, 11.0 * Specials.power(s))
	s.special_marks = s.special_marks.filter(func(m: Mark) -> bool: return m.t < RAIN_FALL)
	if s.special_t > RAIN_FALL + 0.05 and _due(s, RAIN_EVERY[Specials.rank(s) - 1]):
		s.special_marks.append(_pick(s))
		s.special_beat.emit(s.special_marks[-1].at, s.special_marks[-1].at)


# ================= le trombe d'aria =================

static func _cyclone(s: Sim, dt: float) -> void:
	var foes := Arsenal.targets(s)
	var spots := Arsenal.boss_marks(s)
	var taken: Array[Enemy] = []
	for m in s.special_marks:
		m.t += dt
		if m.foe == null or m.foe.dead or m.foe.gone or not foes.has(m.foe):
			m.foe = null
			var least := INF
			for e in foes:
				var d := m.at.distance_squared_to(Vector2(e.x, e.y))
				if d < least and not taken.has(e) and not s.special_marks.any(func(o: Mark) -> bool: return o.foe == e):
					least = d
					m.foe = e
		var to := Vector2(m.at.x + 90.0 * sin(m.t * 3.0), maxf(110.0, m.at.y - 60.0))
		if m.foe != null:
			to = Vector2(m.foe.x, m.foe.y)
			taken.append(m.foe)
		elif not spots.is_empty():
			to = spots[s.special_marks.find(m) % spots.size()]
		m.at = m.at.move_toward(to, TWISTER_SPEED * dt)
		m.at.x = clampf(m.at.x, 20.0, K.W - 20.0)
	_wipe(s, func(p: Vector2) -> bool: return s.special_marks.any(func(m: Mark) -> bool: return p.distance_squared_to(m.at) < 66.0 * 66.0))
	if not _due(s, TICK):
		return
	for m in s.special_marks:
		for e in foes:
			if not e.dead and m.at.distance_to(Vector2(e.x, e.y)) < TWISTER_HALF + e.r * 0.5:
				Arsenal.wound(s, e, 5.0 * Specials.power(s), Vector2(e.x, e.y))
		for spot in spots:
			if m.at.distance_to(spot) < TWISTER_HALF:
				Arsenal.wound_boss(s, spot, 6.0 * Specials.power(s))
				break


# ================= i petali =================

static func _bloom(s: Sim, dt: float) -> void:
	var goals := Arsenal.boss_marks(s)
	for e in Arsenal.targets(s):
		goals.append(Vector2(e.x, e.y))
	s.foe.clear()
	for b in s.enemy_shots:
		_petal(s, Vector2(b.x, b.y), Vector2(b.vx, b.vy).angle() + PI)
	s.enemy_shots.clear()
	if _due(s, PETAL_EVERY):      # anche senza colpi da girare la danza non resta vuota
		var p := s.special_plane()
		for side: float in [0.0, PI]:
			_petal(s, Vector2(p.x, p.y) + Vector2.from_angle(elapsed(s) * 5.0 + side) * 26.0, elapsed(s) * 5.0 + side)
	for b in s.player_shots:
		if not b.petal:
			continue
		var at := Vector2(b.x, b.y)
		var way := Vector2(b.vx, b.vy)
		var least := INF
		var goal := Vector2.INF
		for g in goals:
			var d := at.distance_squared_to(g)
			if d < least:
				least = d
				goal = g
		if goal.is_finite():
			way = way.rotated(clampf(way.angle_to(goal - at), -PETAL_TURN * dt, PETAL_TURN * dt))
			b.vx = way.x
			b.vy = way.y


static func _petal(s: Sim, at: Vector2, angle: float) -> void:
	var way := Vector2.from_angle(angle) * PETAL_SPEED
	var b := Shot.new(at.x, at.y, way.x, way.y, 5.0)
	b.damage = 3.6 * Specials.power(s)
	b.from_y = at.y
	b.petal = true
	b.pierce = 1 if Specials.rank(s) >= 3 else 0
	b.by = 1 if s.special_by_mate else 0
	s.player_shots.append(b)
