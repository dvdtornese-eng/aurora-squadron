class_name Spawner
extends RefCounted
## Fa comparire i nemici chiesti dal copione. `rng` ha il seme della singola comparsa.

const Kind := Enemy.Kind
## Tipi di squadriglia, dal più debole: vita e nome crescono insieme.
const SQUAD_IDS: Array[StringName] = [&"hornet", &"wasp", &"ghost", &"reaper"]
const SQUAD_HP: Array[int] = [1, 2, 2, 3]
## Discesa delle monete in fila.
const TRAIL_SPEED := 105.0
## Vita dell'asso, in tutto e per grado, e secondi prima che se ne vada.
const ACE_HP := 70.0
const ACE_HP_PER_LEVEL := 4.0
const ACE_STAY := 32.0


## Falso se per ora non c'è posto: una nave sopra un'isola, un treno dove il binario non passa.
static func run_cue(s: Sim, c: Screenplay.Cue) -> bool:
	var rng := Mulberry.new(c.rng_seed)
	s.cast = c.cast
	var first_air := s.air.size()
	var first_ground := s.ground.size()
	if c.action == &"train" and c.top and not _rail_ready(s):
		return false
	# Nella campagna i camion possono essere un ordine: aspettano la strada invece di lasciare il posto a un carro.
	if s.sortie != null and c.action == &"ground" and c.arg == &"truck" and not _road_ready(s):
		return false
	match c.action:
		&"formation": formation(s, rng, c.arg, c.arg2, c.tier, c.top)
		&"jet": jet(s, rng)
		&"pair":
			jet(s, rng)
			jet(s, rng)
		&"dart": dart(s, rng)
		&"heli": heli(s, rng, c.tier > 0, c.top)
		&"fighter": fighter(s, rng)
		&"bomber": bomber(s, rng)
		&"ground": ground(s, rng, c.arg, c.tier > 0, c.top)
		&"column": column(s, rng, c.arg, c.arg2, c.tier > 0)
		&"train": train(s, rng)
		&"ship": ship(s, rng, c.arg)
		&"raid": raid(s, rng, c.arg, c.arg2)
		&"rock": rock(s, rng, c.tier > 0)
		&"tentacle": tentacle(s, rng)
		&"pirate": pirate(s, rng, c.arg)
		&"coins":
			coins(s, rng, c.arg)
			return true
		&"twist":
			if c.arg == Twist.ACE:
				ace(s, rng)
			else:
				s.twist.begin(s, c.arg)
			return true
	for i in range(first_air, s.air.size()):
		s.air[i].luck = rng.randf()
	for i in range(first_ground, s.ground.size()):
		s.ground[i].luck = rng.randf()
	return s.air.size() > first_air or s.ground.size() > first_ground


## Ultimo ritocco a chi entra in campo, dopo che il cast gli ha dato il nome (`e.id`) e la parte (`e.role`):
## qui un attore può avere vita, misura o punti suoi.
static func dress(_s: Sim, e: Enemy) -> void:
	Species.dress(e)


static func _pick(rng: Mulberry, a: float, b: float) -> float:
	return rng.randf() * a + b


## Le ondate hanno la loro andatura: lì gli aerei non accelerano.
static func _brisk(s: Sim) -> float:
	return Campaign.briskness(s.level) if s.survival == null else 1.0


# ================= aria =================

## `best` è il tipo più forte ammesso; con `sure` arriva proprio quello.
static func formation(s: Sim, rng: Mulberry, path: StringName, fixed_count := 0, best := 0, sure := false) -> void:
	var d := minf(1.0, s.difficulty)
	var n := fixed_count if fixed_count > 0 else mini(11, 4 + int(d * 6.5 + rng.randf() * 1.6))
	var v := lerpf(72.0, 165.0, d) * _brisk(s)
	var tier := best if rng.randf() < 0.45 or sure else int(rng.randf() * (best + 1))
	s.announce(SQUAD_IDS[tier])
	if path == &"cross":
		for left: bool in [true, false]:
			var c := _new_form(n, v)
			c.from_left = left
			_fill_form(s, rng, path, c, tier)
		return
	if path == &"twin":
		rng.randf()
		for side: int in [-1, 1]:
			var c := _new_form(n, v)
			c.side = side
			_fill_form(s, rng, &"swoop", c, tier)
		return
	rng.randf()
	var f := _new_form(n, v)
	f.cx = 70.0 + rng.randf() * (K.W - 140.0)
	f.amp = _pick(rng, 50.0, 50.0)
	f.freq = _pick(rng, 0.8, 1.6)
	f.split_y = _pick(rng, 120.0, 140.0)
	rng.randf()
	var dir := -1 if rng.randf() < 0.5 else 1
	var edge := -1 if rng.randf() < 0.5 else 1
	rng.randf()
	f.side = dir if path == &"loop" else edge
	match path:
		&"loop":
			f.cx = clampf(f.cx, 40.0, K.W / 2.0) if dir > 0 else clampf(f.cx, K.W / 2.0, K.W - 40.0)
		&"dloop":
			f.cx = K.W / 2.0
		&"spiral":
			f.cx = K.W / 2.0 + (rng.randf() - 0.5) * 80.0
		&"fan", &"split":
			f.cx = K.W / 2.0 + (rng.randf() - 0.5) * 120.0
	_fill_form(s, rng, path, f, tier)


static func _new_form(n: int, v: float) -> Enemy.Formation:
	var f := Enemy.Formation.new()
	f.count = n
	f.speed = v
	return f


static func _fill_form(s: Sim, rng: Mulberry, path: StringName, f: Enemy.Formation, tier: int) -> void:
	var gap := 0.32 if path == &"spiral" else 0.27
	for i in f.count:
		var e := new_enemy(Kind.PROP, SQUAD_IDS[tier], SQUAD_HP[tier], 11.0, 40)
		e.path = path
		e.form = f
		e.form_index = i
		e.t = -i * gap
		e.cd = _pick(rng, 4.0, 2.0)
		s.add_air(e)


static func jet(s: Sim, rng: Mulberry) -> void:
	var e := new_enemy(Kind.JET, &"raptor", 2, 12.0, 60)
	e.x = 60.0 + rng.randf() * (K.W - 120.0)
	e.y = -24.0
	e.v0 = (lerpf(80.0, 160.0, minf(1.0, s.difficulty)) + rng.randf() * 25.0) * _brisk(s)
	e.phase = rng.randf() * 6.0
	e.cd = _pick(rng, 0.6, 0.9)
	s.announce(e.id)
	s.add_air(e)


static func carrier_jet(s: Sim, x: float, y: float, v: float, phase: float) -> void:
	var e := new_enemy(Kind.JET, &"raptor", 2, 12.0, 70)
	e.x = x
	e.y = y
	e.v0 = v
	e.phase = phase
	e.cd = 1.0
	e.from_carrier = true
	s.add_air(e)


static func dart(s: Sim, rng: Mulberry) -> void:
	var e := new_enemy(Kind.DART, &"lancer", 2, 12.0, 120)
	e.x = 50.0 + rng.randf() * 70.0 if rng.randf() < 0.5 else K.W - 50.0 - rng.randf() * 70.0
	e.y = -30.0
	e.v0 = lerpf(110.0, 165.0, minf(1.0, s.difficulty)) * _brisk(s)
	s.announce(e.id)
	s.add_air(e)


static func heli(s: Sim, rng: Mulberry, may_be_heavy := false, sure := false) -> void:
	var heavy := may_be_heavy and (rng.randf() < 0.4 or sure)
	var e := new_enemy(Kind.HELI, &"hammer" if heavy else &"gunship", 16 if heavy else 7, 16.0, 400 if heavy else 200)
	e.heavy = heavy
	e.x = 50.0 + rng.randf() * (K.W - 100.0)
	e.y = -40.0
	e.target_y = _pick(rng, 140.0, 110.0)
	e.vy = 70.0
	e.phase = rng.randf() * 6.0
	e.stay = _pick(rng, 3.0, 7.0)
	e.cd = 1.4
	s.announce(e.id)
	s.add_air(e)


static func fighter(s: Sim, rng: Mulberry) -> void:
	var e := new_enemy(Kind.FIGHTER, &"viper", 4 + s.level, 17.0, 150)
	e.x = 50.0 + rng.randf() * (K.W - 100.0)
	e.y = -30.0
	e.v0 = lerpf(90.0, 145.0, minf(1.0, s.difficulty)) * _brisk(s)
	e.cd = 1.6
	s.announce(e.id)
	s.add_air(e)


## L'asso: un caccia con un nome, solo, che regge quanto un mezzo boss e dopo un po' se ne va. Vola l'aereo del momento.
static func ace(s: Sim, rng: Mulberry) -> void:
	var e := new_enemy(Kind.FIGHTER, &"viper" if s.cast.has(&"viper") else &"raptor", roundf((ACE_HP + ACE_HP_PER_LEVEL * s.level) * s.mode.boss_health * Pacer.boss_health(s.pace) / s.hide), 17.0, 1500)
	e.ace = true
	e.purse = 20
	e.x = K.W / 2.0
	e.y = -40.0
	e.phase = rng.randf() * 6.0
	e.target_y = 130.0
	e.stay = ACE_STAY
	e.cd = 1.6
	s.add_air(e)
	s.ace_arrived.emit(e)


static func bomber(s: Sim, rng: Mulberry) -> void:
	var e := new_enemy(Kind.BOMBER, &"titan", 20 + s.level * 6, 30.0, 500)
	e.x = 80.0 + rng.randf() * (K.W - 160.0)
	e.y = -50.0
	e.v0 = 46.0
	e.phase = rng.randf() * 6.0
	e.cd = 2.0
	s.announce(e.id)
	s.add_air(e)


## Assalto a un alleato della missione. Se non ne resta nessuno arrivano gli stessi aerei, ma contro il giocatore.
static func raid(s: Sim, rng: Mulberry, what: StringName, count: int) -> void:
	var left := rng.randf() < 0.5
	for i in count:
		var where := rng.randf()
		var prey := s.mission.pick(s) if s.mission != null and s.mission.state == Mission.State.RUNNING else null
		if prey == null:
			bomber(s, rng) if what == &"heavy" else dart(s, rng)
			continue
		var e: Enemy
		if what == &"heavy":
			e = new_enemy(Kind.BOMBER, &"titan", 8 + s.level * 2, 26.0, 400)
			e.v0 = 50.0
			e.payload = 2
		else:
			e = new_enemy(Kind.DART, &"lancer", 2, 12.0, 120)
			e.v0 = lerpf(66.0, 96.0, minf(1.0, s.difficulty)) + rng.randf() * 8.0
			e.payload = 1
			e.torpedo = what == &"torpedo"
		e.prey = prey
		if e.torpedo:
			# Gli aerosiluranti vengono di fianco, un po' da una parte e un po' dall'altra: bisogna scegliere chi fermare.
			var from_left := left == (i % 2 == 0)
			e.x = -36.0 if from_left else K.W + 36.0      # fuori anche dalla vista spostata di lato (GameView.SWAY)
			e.y = maxf(40.0, prey.y - 40.0 - where * 90.0)
			e.aim = 0.0 if from_left else PI
		else:
			e.x = lerpf(34.0, K.W - 34.0, where)
			e.y = -30.0 - i * 34.0
		e.cd = 0.0
		s.announce(e.id)
		s.add_air(e)


static func new_enemy(kind: Kind, id: StringName, hp: float, r: float, points: int) -> Enemy:
	var e := Enemy.new()
	e.kind = kind
	e.id = id
	e.hp = hp
	e.max_hp = hp
	e.r = r
	e.points = points
	return e


# ================= quadri bonus =================

## Un masso che cade: quello grande si spezza in due. Dove cade e quanto in fretta lo decide il seme, come per tutti.
static func rock(s: Sim, rng: Mulberry, big := false) -> void:
	if s.stage.rocks == &"":
		return
	var e := new_enemy(Kind.ROCK, s.stage.rocks, 5 + s.level if big else 2, 26.0 if big else 15.0, 160 if big else 60)
	e.heavy = big
	e.purse = 5 if big else 2
	e.x = lerpf(e.r, K.W - e.r, rng.randf())
	e.y = -34.0
	e.vy = lerpf(105.0, 165.0, minf(1.0, s.difficulty)) * _pick(rng, 0.35, 0.85) * (0.8 if big else 1.0)
	e.vx = (rng.randf() - 0.5) * 60.0
	_roll(e, rng.randf(), rng.randf())
	s.add_air(e)


## I due pezzi di un masso grande, uno per parte.
static func split_rock(s: Sim, whole: Enemy) -> void:
	for side: float in [-1.0, 1.0]:
		var e := new_enemy(Kind.ROCK, whole.id, 2, 15.0, 60)
		e.purse = 2
		e.x = whole.x + side * 12.0
		e.y = whole.y
		e.vx = side * 55.0 + whole.vx * 0.5
		e.vy = whole.vy * 1.1
		e.luck = whole.luck
		_roll(e, whole.phase + side * 0.2, 0.5 + side * 0.4)
		s.add_air(e)


## Posa di partenza e giri al secondo.
static func _roll(e: Enemy, start: float, how: float) -> void:
	e.phase = start
	e.sway = lerpf(0.25, 0.6, absf(how * 2.0 - 1.0)) * (1.0 if how > 0.5 else -1.0)


## Monete in fila: `line` in verticale, `wave` a serpentina, `arc` ad arco, `wall` da un lato all'altro.
static func coins(s: Sim, rng: Mulberry, path: StringName) -> void:
	const GAP := 24.0
	const EDGE := 40.0
	var x := lerpf(EDGE + 50.0, K.W - EDGE - 50.0, rng.randf())
	var side := -1.0 if rng.randf() < 0.5 else 1.0
	for i in {&"line": 9, &"wave": 16, &"arc": 13, &"wall": 10}[path] as int:
		var at := Vector2(x, -20.0 - i * GAP)
		match path:
			&"wave":
				at.x = K.W / 2.0 + side * sin(i * 0.42) * 105.0
			&"arc":
				var a := PI * i / 12.0
				at = Vector2(K.W / 2.0 - side * cos(a) * 125.0, -20.0 - sin(a) * 110.0)
			&"wall":
				at = Vector2(EDGE + i * (K.W - 2.0 * EDGE) / 9.0, -20.0)
		var c := Coin.new(at.x, at.y, 0.0, TRAIL_SPEED, i * 0.5)
		c.fall = TRAIL_SPEED
		c.life = 14.0
		s.coins.append(c)


# ================= terra =================

static func _vehicle(id: StringName, kind: Kind, hp: float, r: float, points: int, x: float, wy: float, cd: float) -> Enemy:
	var e := new_enemy(kind, id, hp, r, points)
	e.x = x
	e.wy = wy
	e.y = -40.0
	e.cd = cd
	return e


static func _tank(s: Sim, heavy: bool, x: float, wy: float, cd: float, points: int) -> Enemy:
	var id := &"tank_heavy" if heavy else &"tank"
	var e := _vehicle(id, Kind.TANK, 12 if heavy else 5, 16.0 if heavy else 13.0, points, x, wy, cd)
	e.heavy = heavy
	s.announce(id)
	return e


## Strade e binari passano anche fuori dal campo: lì un mezzo non si vedrebbe mai. NAN dove la strada non c'è.
static func _in_sight(x: float) -> bool:
	return x >= 14.0 and x <= K.W - 14.0


static func _road_ready(s: Sim) -> bool:
	return s.terrain.road_dry(s.spawn_line(), 260.0, 40.0 if s.stage.world == StageData.World.ISLANDS else 180.0)


## `what`: tank, turret o truck.
static func ground(s: Sim, rng: Mulberry, what: StringName, may_be_heavy := false, sure := false) -> void:
	var wy := s.spawn_line()
	var map := s.terrain
	if what == &"truck":
		if _road_ready(s):
			s.announce(&"truck")
			for i in 3 if rng.randf() < 0.5 else 2:
				var e := _vehicle(&"truck", Kind.TRUCK, 2, 10.0, 70, map.road_x(wy), wy + i * 24.0, 1.0)
				e.on_road = true
				s.add_ground(e)
			return
		what = &"tank"
	for i in 20:
		var x := 24.0 + rng.randf() * (K.W - 48.0)
		if not map.room_for_vehicle(x, wy):
			continue
		if what == &"turret":
			if map.on_road(x, wy):
				continue
			s.announce(&"flak")
			s.add_ground(_vehicle(&"flak", Kind.TURRET, 6 + s.level, 13.0, 180, x, wy, _pick(rng, 1.0, 1.5)))
			return
		var heavy := may_be_heavy and (rng.randf() < 0.3 or sure)
		var dir := rng.randf() * 6.28
		var t := _tank(s, heavy, x, wy, _pick(rng, 1.5, 1.5), 260 if heavy else 120)
		t.dir = dir
		s.add_ground(t)
		return
	if what == &"tank" and _in_sight(map.road_x(wy)) and map.type_at(map.road_x(wy), wy) > TerrainMap.Ground.SHALLOW:
		var t := _tank(s, may_be_heavy, map.road_x(wy), wy, 1.5, 150)
		t.r = 13.0
		t.on_road = true
		s.add_ground(t)
	elif s.stage.world == StageData.World.ISLANDS:
		# Tra un'isola e l'altra non c'è terra: al posto del mezzo passa una motovedetta.
		ship(s, rng, Enemy.Ship.GUNBOAT if what == &"turret" else Enemy.Ship.TORPEDO)


## Colonna sulla strada: camion davanti, carri dietro.
static func column(s: Sim, rng: Mulberry, trucks: int, tanks: int, may_be_heavy := false) -> void:
	var wy := s.spawn_line()
	var map := s.terrain
	if not map.road_dry(wy, 200.0, 120.0):
		for i in tanks + 1:
			ground(s, rng, &"tank", may_be_heavy)
		return
	var x := map.road_x(wy)
	s.announce(&"truck")
	var off := 0.0
	for i in trucks:
		var e := _vehicle(&"truck", Kind.TRUCK, 2, 10.0, 70, x, wy + off, 1.0)
		e.on_road = true
		s.add_ground(e)
		off += 24.0
	for i in tanks:
		var t := _tank(s, may_be_heavy and i == tanks - 1, x, wy + off + 6.0, 1.5 + i * 0.4, 150)
		t.r = 13.0
		t.on_road = true
		s.add_ground(t)
		off += 30.0


static func _train_cars(s: Sim) -> int:
	return 4 + mini(3, s.level / 3)


## Il binario passa in campo, all'asciutto, per tutta la lunghezza del treno.
static func _rail_ready(s: Sim) -> bool:
	var wy := s.spawn_line()
	var x := s.terrain.rail_x(wy)
	return _in_sight(x) and _in_sight(s.terrain.rail_x(wy + (_train_cars(s) - 1) * 25.0)) \
			and s.terrain.type_at(x, wy) > TerrainMap.Ground.SHALLOW


static func train(s: Sim, rng: Mulberry) -> void:
	var wy := s.spawn_line()
	var map := s.terrain
	var n := _train_cars(s)
	if not _rail_ready(s):
		column(s, rng, 2, 1)
		return
	s.announce(&"train")
	var toward := rng.randf() < 0.55
	var tr := Enemy.Train.new()
	tr.v = -_pick(rng, 12.0, 26.0) if toward else _pick(rng, 10.0, 34.0)
	tr.wy = wy if toward else wy + (n - 1) * 25.0
	tr.cars_left = n
	s.trains.append(tr)
	for i in n:
		var id := &"loco" if i == 0 else (&"flak_car" if i % 2 == 1 else &"wagon")
		var hp := {&"loco": 14 + s.level, &"flak_car": 6 + s.level, &"wagon": 5}[id] as int
		var points := {&"loco": 300, &"flak_car": 180, &"wagon": 120}[id] as int
		var at := tr.wy + (i * 25.0 if toward else -i * 25.0)
		var e := _vehicle(id, Kind.RAIL, hp, 11.0, points, map.rail_x(at), at, 1.5 + rng.randf())
		e.train = tr
		e.car_index = i
		if is_nan(e.x):
			e.x = map.rail_x(wy)
		s.add_ground(e)


# ================= pirati e Kraken =================

## Esce dal mare vicino al giocatore, mai proprio sotto di lui. Sulla terra aspetta.
static func tentacle(s: Sim, rng: Mulberry) -> void:
	for i in 16:
		var side := 1.0 if rng.randf() < 0.5 else -1.0
		var x := s.player.x + side * _pick(rng, 88.0, 62.0)
		if x < 34.0 or x > K.W - 34.0:
			x = s.player.x - (x - s.player.x)
		x = clampf(x, 34.0, K.W - 34.0)
		var y := clampf(s.player.y - 10.0 - rng.randf() * 170.0, 210.0, s.field_h - 135.0)
		if not s.terrain.is_water(x, s.scroll + K.H - y):
			continue
		var e := new_enemy(Kind.TENTACLE, &"tentacle", 5 + s.level / 2, 18.0, 220)
		e.purse = 3
		e.root = Vector2(x, y)
		e.to = e.root
		e.phase = -side
		TentacleAI.shape(e)
		e.under = true
		s.announce(e.id)
		s.add_air(e)
		return


## Le navi dei pirati: il veliero corsaro va come una motovedetta, il galeone come un cacciatorpediniere.
static func pirate(s: Sim, rng: Mulberry, id: StringName) -> void:
	var big := id == &"galleon"
	var wy := s.spawn_line() + (50.0 if big else 0.0)
	for i in 16:
		var a := 0.0 if big else _pick(rng, 18.0, 16.0)
		var x := 80.0 + rng.randf() * (K.W - 160.0) if big else 2.0 * a + 30.0 + rng.randf() * (K.W - 60.0 - 4.0 * a)
		if not s.terrain.open_water(x, wy, 40.0 if big else 22.0):
			continue
		var e := _vehicle(id, Kind.SHIP, 30 + s.level * 3 if big else 6, 27.0 if big else 15.0, 800 if big else 150, x, wy, 1.8)
		e.ship = Enemy.Ship.DESTROYER if big else Enemy.Ship.GUNBOAT
		e.heavy = big
		e.purse = 6 if big else 0
		e.vy = 10.0 if big else -_pick(rng, 10.0, 14.0)
		e.sway = a
		e.phase = rng.randf() * 6.0
		e.x0 = e.x
		e.dir = -PI / 2.0
		s.announce(e.id)
		s.add_ground(e)
		return


# ================= mare =================

static func ship(s: Sim, rng: Mulberry, cls: Enemy.Ship) -> void:
	var wy := s.spawn_line()
	var map := s.terrain
	for i in 16:
		var e: Enemy
		match cls:
			Enemy.Ship.GUNBOAT:
				var a := _pick(rng, 16.0, 14.0)
				var x := 2.0 * a + 30.0 + rng.randf() * (K.W - 60.0 - 4.0 * a)
				if not map.open_water(x, wy, 22.0):
					continue
				e = _vehicle(&"gunboat", Kind.SHIP, 5, 14.0, 130, x, wy, 1.6)
				e.vy = -_pick(rng, 10.0, 14.0)
				e.sway = a
				e.phase = rng.randf() * 6.0
			Enemy.Ship.TORPEDO:
				var a := _pick(rng, 22.0, 18.0)
				var x := 2.0 * a + 24.0 + rng.randf() * (K.W - 48.0 - 4.0 * a)
				if not map.open_water(x, wy, 16.0):
					continue
				e = _vehicle(&"torpedo_boat", Kind.SHIP, 3, 11.0, 110, x, wy, 1.2)
				e.vy = -_pick(rng, 14.0, 34.0)
				e.sway = a
				e.phase = rng.randf() * 6.0
			Enemy.Ship.DESTROYER:
				var x := 80.0 + rng.randf() * (K.W - 160.0)
				if not map.open_water(x, wy + 40.0, 40.0):
					continue
				e = _vehicle(&"destroyer", Kind.SHIP, 24 + s.level * 3, 24.0, 700, x, wy + 40.0, 2.0)
				e.vy = 14.0
				e.phase = rng.randf() * 6.0
			Enemy.Ship.SUBMARINE:
				var x := 60.0 + rng.randf() * (K.W - 120.0)
				if not map.open_water(x, wy, 26.0):
					continue
				e = _vehicle(&"submarine", Kind.SHIP, 10 + s.level, 16.0, 400, x, wy, 1.0)
				e.vy = -8.0
				e.phase = rng.randf() * 7.0
		e.ship = cls
		e.x0 = e.x
		e.dir = -PI / 2.0
		s.announce(e.id)
		s.add_ground(e)
		return
