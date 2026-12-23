class_name Mission
extends RefCounted
## Una missione in corso: alleati, bombe che cadono, esito e premio. I dati sono in MissionData, gli assalti li manda il copione.
## Chi la fallisce perde solo il premio: il quadro continua.

enum State { WAITING, RUNNING, OVER }

## Posto dell'ultima nave sullo schermo e distanza tra una e l'altra.
const STATION := 500.0
const GAP := 108.0
## Quanto più in fretta dello scenario le navi risalgono fino al loro posto.
const OVERTAKE := 82.0
## Secondi tra l'inizio e il primo assalto, e tra l'ultimo e la fine.
const LEAD := 6.5
const TAIL := 6.0
## Fascia dello schermo in cui un alleato può essere preso di mira: non sotto gli strumenti, dove non lo si vede.
const AIM_TOP := 100.0
const AIM_BOTTOM := 510.0
const FALL_TIME := 0.95
const TORPEDO_SPEED := 62.0
## Punti per ogni alleato salvato, da moltiplicare per il quadro; se sono tutti salvi valgono il doppio.
const REWARD := 500
const COINS := 5
## Che edifici sono, in una base senza posizioni scritte.
const SITES: Array[StringName] = [&"hangar", &"fuel", &"barracks", &"hangar", &"fuel"]
## Griglia con cui si cerca la rotta: passo lungo la strada e di lato.
const ROW := 16.0
const CELL := 8.0


class Falling extends RefCounted:
	var from: Vector2
	var prey: Ally
	## Dove cade, contando dal centro del bersaglio.
	var offset: Vector2
	var t := 0.0


	func at() -> Vector2:
		return from.lerp(Vector2(prey.x, prey.y) + offset, t / FALL_TIME)


var data: MissionData
var state := State.WAITING
var allies: Array[Ally] = []
var falling: Array[Falling] = []
## Punti dati alla fine.
var reward := 0
var _route := PackedFloat32Array()
var _route_from := 0.0


func _init(mission: MissionData, terrain: TerrainMap) -> void:
	data = mission
	if data.kind == MissionData.Kind.ESCORT:
		_find_route(terrain, data.start - K.MAX_FIELD_H, data.start + data.length + K.H * 2.0)
	elif data.sites.is_empty():
		_find_sites(terrain)


func step(s: Sim, dt: float) -> void:
	# Chi riparte da più avanti (dal boss) non la trova più.
	if state == State.WAITING:
		if s.playing and s.phase == Sim.Phase.RUN and s.scroll >= data.start and s.scroll < data.start + data.length * 0.5:
			_begin(s)
		return
	_move_allies(s, dt)
	_drop(s, dt)
	if state == State.RUNNING and s.playing and (saved() == 0 or (s.scroll >= data.start + data.length and not _threatened(s))):
		_finish(s)


func saved() -> int:
	return allies.reduce(func(n: int, a: Ally) -> int: return n + (0 if a.dead else 1), 0)


## Da 0 a 1.
func progress(s: Sim) -> float:
	return clampf((s.scroll - data.start) / data.length, 0.0, 1.0)


## Il posto degli edifici quando la scheda non lo dice: terra libera a distanze uguali, un po' di qua e un po' di là. Dove non ce n'è, uno in meno.
func _find_sites(terrain: TerrainMap) -> void:
	for i in SITES.size():
		var row := data.start + 690.0 + i * data.length * 0.62 / (SITES.size() - 1)
		var side := 96.0 if i % 2 == 0 else 264.0
		var best := Vector2.INF
		for dy in range(-64, 65, 16):
			for x in range(48, int(K.W) - 47, 12):
				var at := Vector2(x, row + dy)
				if at.distance_to(Vector2(side, row)) < best.distance_to(Vector2(side, row)) and terrain.room_for_vehicle(x, at.y) \
						and terrain.room_for_vehicle(x - 14.0, at.y) and terrain.room_for_vehicle(x + 14.0, at.y):
					best = at
		if best.is_finite():
			data.sites.append(best)
			data.site_ids.append(SITES[i])


# ================= inizio e fine =================

func _begin(s: Sim) -> void:
	state = State.RUNNING
	if data.kind == MissionData.Kind.ESCORT:
		for i in data.ships:
			allies.append(Ally.new(&"transport", 0.0, s.scroll + K.H - s.field_h - 60.0 - i * GAP))
	else:
		for i in data.sites.size():
			allies.append(Ally.new(data.site_ids[i], data.sites[i].x, data.sites[i].y))
	_move_allies(s, 0.0)
	# Chi difende parte almeno con un potenziamento: durante la missione i nemici ne lasciano pochi.
	s.add_pickup(&"pow", K.W / 2.0, -10.0)
	s.show_banner(data.title, "ESCORT MISSION" if data.kind == MissionData.Kind.ESCORT else "DEFENCE MISSION", 2.6)
	s.mission_started.emit(self)


## Qualcuno sta ancora per colpire: l'esito aspetta.
func _threatened(s: Sim) -> bool:
	return not falling.is_empty() or s.ground.any(func(e: Enemy) -> bool: return e.kind == Enemy.Kind.TORPEDO) \
			or s.air.any(func(e: Enemy) -> bool: return e.payload > 0 and e.prey != null and not e.prey.dead)


func _finish(s: Sim) -> void:
	state = State.OVER
	var n := saved()
	if n == 0:
		s.show_banner("CONVOY LOST" if data.kind == MissionData.Kind.ESCORT else "BASE LOST", "NONE SAVED", 2.6)
	else:
		var all := n == allies.size()
		reward = s.add_points(REWARD * s.level * n * (2 if all else 1))
		for a in allies:
			if not a.dead:
				Combat.spawn_coins(s, a.x, minf(a.y, s.player.y), COINS)
		if all:
			s.add_pickup(&"pow", K.W / 2.0, -10.0)
		var what := "CONVOY SAFE" if data.kind == MissionData.Kind.ESCORT else "BASE SAFE"
		s.show_banner(what if all else "%d SAVED" % n, "%d OF %d %s · +%s" % [n, allies.size(), data.noun(), K.fmt_int(reward)], 3.0)
	s.mission_ended.emit(self)


## All'allarme del boss gli alleati salvati mandano missili: difenderli ne fa consumare, e senza il boss sarebbe più duro.
func resupply(s: Sim) -> void:
	if state == State.OVER and saved() > 0:
		s.add_pickup(&"msl", K.W / 2.0, -24.0, true)


# ================= alleati =================

func _move_allies(s: Sim, dt: float) -> void:
	for i in allies.size():
		var a := allies[i]
		a.hit_t += dt
		if a.is_ship() and not a.dead:
			# In missione tengono il posto sullo schermo; dopo proseguono per la loro strada e restano indietro.
			var post := s.scroll + K.H - STATION + (allies.size() - 1 - i) * GAP
			a.wy = minf(post, a.wy + (s.speed + OVERTAKE) * dt) if state == State.RUNNING else a.wy + data.speed * dt
			a.x = _route_x(a.wy)
			a.dir = atan2(-ROW * 2.0, _route_x(a.wy + ROW) - _route_x(a.wy - ROW))
		a.y = K.H - (a.wy - s.scroll)


func hit(s: Sim, a: Ally, at: Vector2) -> void:
	if a.dead or state != State.RUNNING:
		return
	a.hp -= 1.0
	a.hit_t = 0.0
	s.ally_hit.emit(a, at)
	if a.hp <= 0.0:
		a.dead = true
		s.say("%s LOST" % ("SHIP" if a.is_ship() else String(a.id).to_upper()), 1.6)
		s.ally_lost.emit(a)


## Il prossimo bersaglio: quello in vista con meno assalitori addosso. Nullo se non ce n'è.
func pick(s: Sim) -> Ally:
	var best: Ally = null
	var fewest := INF
	for a in allies:
		if a.dead or a.y < AIM_TOP or a.y > AIM_BOTTOM:
			continue
		var busy := 0.0
		for e in s.air:
			if e.prey == a and e.payload > 0 and not e.dead:
				busy += 1.0
		if busy < fewest:
			fewest = busy
			best = a
	return best


# ================= siluri e bombe =================

static func launch_torpedo(s: Sim, x: float, y: float, prey: Ally) -> void:
	var e := Enemy.new()
	e.kind = Enemy.Kind.TORPEDO
	e.id = &"torpedo"
	e.hp = 1.0
	e.r = 9.0
	e.points = 80
	e.x = x
	e.y = y
	e.wy = s.scroll + K.H - y
	e.dir = atan2(prey.y - y, prey.x - x)
	e.prey = prey
	e.luck = 1.0
	s.announce(e.id)
	s.add_ground(e)


## Il siluro corre verso la nave; se la nave non c'è più va dritto e si perde.
static func steer_torpedo(s: Sim, e: Enemy, dt: float) -> void:
	e.t += dt
	if not e.prey.dead:
		e.dir = K.lerp_ang(e.dir, atan2(e.prey.y - e.y, e.prey.x - e.x), 1.0 - exp(-dt * 4.0))
	e.x += cos(e.dir) * TORPEDO_SPEED * dt
	e.wy = s.scroll + K.H - (e.y + sin(e.dir) * TORPEDO_SPEED * dt)
	if not e.prey.dead and e.prey.covers(Vector2(e.x, e.y)):
		e.gone = true
		s.mission.hit(s, e.prey, Vector2(e.x, e.y))
	elif e.t > 6.0 or not s.terrain.is_water(e.x, e.wy):
		e.gone = true


static func drop_bomb(s: Sim, x: float, y: float, prey: Ally, offset := Vector2.ZERO) -> void:
	var b := Falling.new()
	b.from = Vector2(x, y)
	b.prey = prey
	b.offset = offset
	s.mission.falling.append(b)
	s.bomb_released.emit(b.from)


func _drop(s: Sim, dt: float) -> void:
	for i in range(falling.size() - 1, -1, -1):
		var b := falling[i]
		b.t += dt
		if b.t >= FALL_TIME:
			falling.remove_at(i)
			s.bomb_landed.emit(b.at(), b.prey)
			hit(s, b.prey, b.at())


# ================= rotta =================

## Il percorso più dritto che resta in acqua, con posto per tutta la larghezza della nave. Si cerca una volta sola, a schermo nero.
func _find_route(terrain: TerrainMap, from: float, to: float) -> void:
	var cols := int((K.W - 48.0) / CELL) + 1
	var rows := ceili((to - from) / ROW) + 1
	var cost := PackedFloat32Array()
	cost.resize(cols)
	var back: Array[PackedInt32Array] = []
	for r in rows:
		var land := PackedInt32Array()
		land.resize(cols)
		for c in cols:
			land[c] = 0 if terrain.is_water(24.0 + c * CELL, from + r * ROW) else 1
		var next := PackedFloat32Array()
		var came := PackedInt32Array()
		next.resize(cols)
		came.resize(cols)
		for c in cols:
			var best := INF
			for d: int in [0, -1, 1]:
				var p := c + d
				if p >= 0 and p < cols and cost[p] + absi(d) * 2.0 < best:
					best = cost[p] + absi(d) * 2.0
					came[c] = p
			var here := absf(24.0 + c * CELL - K.W / 2.0) * 0.01
			for w in range(-4, 5):
				if land[clampi(c + w, 0, cols - 1)] == 1:
					here += 400.0 if absi(w) <= 2 else 3.0
			next[c] = best + here
		cost = next
		back.append(came)
	var at := 0
	for c in cols:
		if cost[c] < cost[at]:
			at = c
	var raw := PackedFloat32Array()
	raw.resize(rows)
	for r in range(rows - 1, -1, -1):
		raw[r] = 24.0 + at * CELL
		at = back[r][at]
	# La griglia fa gli scalini: la media dei vicini li toglie.
	_route_from = from
	_route.resize(rows)
	for r in rows:
		var sum := 0.0
		for k in range(-5, 6):
			sum += raw[clampi(r + k, 0, rows - 1)]
		_route[r] = sum / 11.0


func _route_x(wy: float) -> float:
	var f := clampf((wy - _route_from) / ROW, 0.0, _route.size() - 1.001)
	return lerpf(_route[int(f)], _route[int(f) + 1], f - int(f))
