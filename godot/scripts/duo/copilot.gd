class_name Copilot
extends RefCounted
## Il computer al posto del secondo giocatore: fa la sua parte nella regola, corre a salvare il compagno, schiva, e lascia le glorie a chi gioca.
## Guarda pochi pericoli vicini, con un po' di ritardo: bravo quanto un amico, non una macchina. Con un altro numero fa volare anche il primo
## aereo nelle prove (`tests/collaudo/prova_duo.gd`).

## Secondi fra una decisione e l'altra, quanto avanti guarda, quanti pericoli segue.
const THINK := 0.11
const AHEAD := 0.75
const EYES := 12
## Velocità massima, rispetto alla levetta a fondo.
const HASTE := 0.62

var who: int
## Secondi prima di accorgersi di un colpo, ed errore della mano in unità.
var late := 0.22
var shaky := 5.0
var _rng := RandomNumberGenerator.new()
var _goal := Vector2.INF
var _axis := Vector2.ZERO
var _wait := 0.0


func _init(plane: int, seed_number: int) -> void:
	who = plane
	_rng.seed = seed_number


## La levetta per questo passo.
func steer(s: Sim, d: Duo, dt: float) -> Vector2:
	if d.down[who] or not s.playing:
		_axis = Vector2.ZERO
		return _axis
	_wait -= dt
	if _wait <= 0.0 or not _goal.is_finite():
		_wait = THINK * _rng.randf_range(0.8, 1.2)
		_goal = _choose(s, d)
	var to := _goal - d.at(s, who)
	_axis = _axis.lerp((to * 7.0 / Player.STICK_SPEED).limit_length(HASTE), 1.0 - exp(-dt * 16.0))
	return _axis


## Dove vorrebbe stare se nessuno gli sparasse; `y` quanto ci tiene.
func _want(s: Sim, d: Duo) -> Array:
	var me := d.at(s, who)
	var you := d.at(s, 1 - who)
	if d.down[1 - who]:
		return [you, 0.9]
	var rule := d.rule.wish(s, d, who)
	if rule.is_finite():
		return [rule, 0.75]
	for it in s.pickups:      # i bonus vicini, se non sono più comodi all'altro
		var p := Vector2(it.x, it.y)
		if p.y > 120.0 and me.distance_to(p) < 130.0 and me.distance_to(p) < you.distance_to(p):
			return [p, 0.6]
	var want := Vector2(me.x, s.field_h - 130.0)
	var best := INF
	for e in Arsenal.targets(s):
		if e.y > me.y - 40.0 or not d.rule.likes(s, d, who, e):
			continue
		var cost := absf(e.x - me.x) + (me.y - e.y) * 0.25 + (50.0 if absf(e.x - you.x) < 24.0 else 0.0)
		if cost < best:
			best = cost
			want.x = e.x
	for mark in Arsenal.boss_marks(s):
		want.x = mark.x
		break
	if absf(want.x - you.x) < 34.0 and absf(want.y - you.y) < 60.0:      # affiancati, non uno sull'altro
		want.x = you.x + (44.0 if me.x > you.x or you.x < 60.0 and you.x < K.W - 60.0 else -44.0)
	return [want, 0.35]


func _choose(s: Sim, d: Duo) -> Vector2:
	var me := d.at(s, who)
	var want := _want(s, d)
	var goal: Vector2 = want[0]
	var threats := _threats(s, d, me)
	var run := Player.STICK_SPEED * HASTE * s.pilot.speed
	var far := run * AHEAD * 0.45
	var tries: Array[Vector2] = [me, goal.clamp(me - Vector2.ONE * far, me + Vector2.ONE * far)]
	for i in 8:
		var way := Vector2.from_angle(i * TAU / 8.0)
		tries.append(me + way * far)
		tries.append(me + way * far * 0.35)
	var best := INF
	var pick := goal
	for p in tries:
		p = p.clamp(Vector2(Player.MARGIN, 130.0), Vector2(K.W - Player.MARGIN, s.field_h - Player.BOTTOM))
		var cost := p.distance_to(goal) * float(want[1]) + _danger(s, me, p, run, threats)
		if cost < best:
			best = cost
			pick = p
	return pick + Vector2(_rng.randfn(0.0, shaky), _rng.randfn(0.0, shaky * 0.7))


## I pericoli più vicini: posizione, velocità, raggio.
func _threats(s: Sim, d: Duo, me: Vector2) -> Array:
	var out: Array = []
	var safe := d.rule is ShieldRule and (d.rule as ShieldRule).guard == who
	for b in s.enemy_shots:
		if b.age < late or safe:
			continue
		var at := Vector2(b.x, b.y)
		var v := Vector2(b.vx, b.vy)
		var near := _pass(at - me, v, AHEAD)
		if near.x < 100.0:
			out.append([near.x + near.y * 40.0, at, v, b.r])
	for e in Arsenal.targets(s):
		var at := Vector2(e.x, e.y)
		if me.distance_to(at) > 180.0:
			continue
		if e.kind == Enemy.Kind.TENTACLE:
			out.append([4.0, e.to, Vector2.ZERO, 22.0])
			continue
		if e.is_ground():
			continue
		var v := Vector2.from_angle(e.heading) * maxf(60.0, e.v0) if not is_nan(e.heading) else Vector2(0.0, 60.0)
		out.append([me.distance_to(at) * 0.5, at, v, e.r + 3.0])
	if s.boss != null and s.boss.phase == Boss.Phase.FIGHT:
		for p in s.boss.parts:
			if p.alive:
				out.append([6.0, Vector2(p.x, p.y), Vector2.ZERO, p.r + 6.0])
				if p.strike >= 0.0:
					out.append([3.0, p.to, Vector2.ZERO, p.r + 8.0])
		for z in s.boss.zones:
			if z.delay <= 0.0 and z.warn < AHEAD:
				out.append([2.0, z.at, Vector2.ZERO, z.r + 4.0])
	out.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	if out.size() > EYES:
		out.resize(EYES)
	return out


func _danger(s: Sim, me: Vector2, to: Vector2, run: float, threats: Array) -> float:
	var r := s.pilot.hit_radius
	var going := clampf(me.distance_to(to) / run, 0.02, AHEAD)
	var v := (to - me) / going
	var cost := 0.0
	for t: Array in threats:
		var on_way := _pass(t[1] - me, t[2] - v, going)
		var there := _pass(t[1] + t[2] * going - to, t[2], AHEAD - going)
		for near: Vector2 in [on_way, Vector2(there.x, there.y + going)]:
			var gap: float = near.x - t[3] - r
			if gap < 0.0:
				cost += 900.0 * (1.2 - near.y / AHEAD)
			elif gap < 14.0:
				cost += (14.0 - gap) * 9.0
	for m in s.foe.rays:
		if m.distance(to) < FoeFire.RAY_WIDTH * 0.5 + r + 8.0:
			cost += 700.0
	if s.boss == null:
		return cost
	for m in s.boss.beams:
		var from := to - Vector2(s.boss.x, s.boss.y) - m.at
		var way := Vector2.from_angle(m.angle + m.turn * 0.4)
		if from.dot(way) > 0.0 and absf(from.cross(way)) < m.width * 0.5 + r + 12.0:
			cost += 700.0
	for w in s.boss.waves:      # il varco del fronte più vicino
		if w.delay <= 0.0 and _hits_front(w, me, to, r):
			cost += 500.0
	return cost


## Vero se il fronte, quando arriva a quel punto, lo trova fuori dal varco.
static func _hits_front(w: Boss.Wave, me: Vector2, to: Vector2, r: float) -> bool:
	if w.wall:
		return w.y < me.y + 10.0 and me.y - w.y < 260.0 and absf(to.x - w.gap_x) > w.gap_w / 2.0 - r - 4.0
	var d := to.distance_to(w.center)
	var coming := d - w.radius if w.speed > 0.0 else w.radius - d
	if coming < -10.0 or coming > absf(w.speed) * 1.3:
		return false
	return absf(angle_difference(w.gap, (to - w.center).angle())) > w.half - (r + 6.0) / maxf(d, 1.0)


## Distanza minima (x) e momento (y) in cui un punto passa vicino all'origine, entro `until` secondi.
static func _pass(from: Vector2, v: Vector2, until: float) -> Vector2:
	var t := clampf(-from.dot(v) / maxf(v.length_squared(), 0.01), 0.0, until)
	return Vector2((from + v * t).length(), t)
