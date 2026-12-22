class_name Survival
extends RefCounted
## La modalità a ondate: aerei zombie che tornano finché non li si abbatte, una pausa con un premio da scegliere, un boss ogni cinque.
## Sta accanto a Sim (`sim.survival`, nullo nella campagna) e ne usa armi, colpi e nemici. Qui le regole, in ZombieAI il volo.

signal wave_started(n: int)
signal wave_cleared(n: int)
signal perk_taken(id: StringName)
signal power_started(id: StringName)
## Il colpo che doveva essere l'ultimo ha fatto scattare la seconda vita.
signal revived

enum State { BREAK, WAVE, BOSS }

## Numero del quadro che ospita le ondate: fuori dalla campagna, non è mai «il prossimo».
const STAGE := 20
const BOSS_EVERY := 5
## Zombie in volo insieme, al massimo: oltre, sul telefono calano i fotogrammi e non si legge più lo schermo.
const CROWD := 26
const FIRST_BREAK := 3.6
const BREAK := 7.6
## Velocità a cui scendono le casse della pausa: passano davanti al giocatore prima dell'ondata dopo.
const CRATE_FALL := 92.0
const CRATE_START := -64.0
const CRATE_LANES: Array[float] = [66.0, 180.0, 294.0]
## Sotto questo numero gli ultimi zombie corrono: la fine di un'ondata non si trascina.
const LAST_ONES := 3
## Tra una vita lasciata dagli zombie e la successiva passano almeno tante ondate.
const HEAL_EVERY := 3
## Un gruppo ogni tanti risale dal mare.
const SEA_EVERY := 4
const REVENANT_CHANCE := 0.3
## Abbattimenti tra un aiuto speciale e l'altro.
const POWER_EVERY := Vector2i(16, 26)
const BLAST_RADIUS := 66.0
const BLAST_DAMAGE := 7.0

## Gli zombie: vita alla prima ondata, mezzo lato, punti, velocità, prima ondata in cui compaiono, quanti ogni cento.
const TYPES: Dictionary[StringName, Dictionary] = {
	&"husk": {"hp": 2.0, "r": 12.0, "points": 50, "speed": 58.0, "first": 1, "share": 0},
	&"shrieker": {"hp": 2.0, "r": 12.0, "points": 90, "speed": 90.0, "first": 3, "share": 22},
	&"bloater": {"hp": 11.0, "r": 23.0, "points": 250, "speed": 34.0, "first": 4, "share": 8},
	&"spitter": {"hp": 8.0, "r": 16.0, "points": 200, "speed": 56.0, "first": 6, "share": 10},
	&"wraith": {"hp": 1.0, "r": 12.0, "points": 80, "speed": 104.0, "first": 7, "share": 0},
}
## I premi della pausa: restano fino alla fine della partita e si sommano.
const PERKS: Dictionary[StringName, Dictionary] = {
	&"perk_plating": {"title": "PLATING", "note": "+1 LIFE", "levels": 4},
	&"perk_barrels": {"title": "HOT BARRELS", "note": "FASTER FIRE", "levels": 5},
	&"perk_rounds": {"title": "HEAVY ROUNDS", "note": "HARDER HITS", "levels": 5},
	&"perk_burn": {"title": "LONG BURN", "note": "POWER LASTS", "levels": 3},
	&"perk_scavenger": {"title": "SCAVENGER", "note": "MORE DROPS", "levels": 3},
	&"perk_racks": {"title": "DEEP RACKS", "note": "MORE BOMBS", "levels": 3},
	&"perk_switch": {"title": "DEAD MAN'S SWITCH", "note": "SECOND CHANCE", "levels": 1},
}
## Gli aiuti speciali lasciati dagli zombie: secondi di durata, 0 se fanno effetto subito.
const POWERS: Dictionary[StringName, Dictionary] = {
	&"overkill": {"title": "OVERKILL", "time": 10.0},
	&"payday": {"title": "PAYDAY", "time": 20.0},
	&"purge": {"title": "PURGE", "time": 0.0},
	&"racks": {"title": "FULL RACKS", "time": 0.0},
}
const BOSSES: Array[Dictionary] = [
	{"type": &"hive", "name": "MOTHER ROT", "look": &"mother_rot"},
	{"type": &"carrion", "name": "THE CARRION KING", "look": &"carrion_king"},
]
const COLOR := Color("a6f04d")

var state := State.BREAK
var wave := 0
## Secondi dall'inizio di questa ondata o di questa pausa, e quanto dura la pausa.
var t := 0.0
var break_time := FIRST_BREAK
## Zombie dell'ondata che devono ancora arrivare.
var queue: Array[StringName] = []
var perks: Dictionary[StringName, int] = {}
## Aiuti in corso: secondi che restano.
var powers: Dictionary[StringName, float] = {}
var swarm := false

var _next := 0.0
## Gruppi arrivati in questa ondata.
var _groups := 0
var _score_before := 1.0
var _seen: Dictionary[StringName, bool] = {}
var _bag: Array[StringName] = []
var _until_power := 12
## La seconda vita è già servita: non torna tra i premi.
var _switched := false
## Ultima ondata in cui è caduta una vita.
var _healed := 0
## Chi deve comparire o scoppiare tra un momento: [secondi, tipo, x, y]. Fuori dai cicli che scorrono i nemici.
var _soon: Array[Array] = []


# ================= quanto è dura un'ondata =================

static func is_boss(n: int) -> bool:
	return n % BOSS_EVERY == 0


## Ogni tanto arrivano solo urlatori: pochi, velocissimi.
static func is_swarm(n: int) -> bool:
	return n > BOSS_EVERY and n % BOSS_EVERY == 3


static func size_of(n: int) -> int:
	if is_boss(n):
		return 0
	var many := mini(70, 6 + n * 4)
	return roundi(many * 0.6) if is_swarm(n) else many


## Quante volte la vita della prima ondata.
static func toughness(n: int) -> float:
	return pow(1.27, n - 1)


## Volte la vita del primo boss: chi torna è più forte.
static func boss_toughness(n: int) -> float:
	return 0.62 * pow(1.5, n / BOSS_EVERY - 1)


## Gli zombie dell'ondata, nell'ordine in cui arrivano. Chi debutta aspetta che la prima parte sia passata.
static func muster(n: int, rng: RandomNumberGenerator) -> Array[StringName]:
	var out: Array[StringName] = []
	var size := size_of(n)
	if is_swarm(n):
		out.resize(size)
		out.fill(&"shrieker")
		return out
	for i in size:
		var id := &"husk"
		var dice := rng.randf() * 100.0
		for other: StringName in TYPES:
			dice -= TYPES[other].share
			if dice < 0.0:
				id = other if n > TYPES[other].first else &"husk"
				break
		out.append(id)
	for other: StringName in TYPES:
		if TYPES[other].first == n and TYPES[other].share > 0:
			for k: float in [0.3, 0.55, 0.8]:
				out[int(size * k)] = other
	return out


func speed_factor() -> float:
	return minf(2.4, 1.0 + 0.09 * (wave - 1))


# ================= svolgimento =================

func begin(s: Sim) -> void:
	s.pilot = s.pilot.duplicate()      # i premi cambiano la scheda: mai quella vera
	_score_before = s.mode.score
	s.enemy_destroyed.connect(_on_destroyed.bind(weakref(s)))
	s.boss_arrived.connect(_on_boss)
	s.show_banner(s.stage.title, "SURVIVE THE WAVES", 3.4)
	s.orders = s.stage.brief
	s.brief_t = 5.0
	rest(s, FIRST_BREAK)


## Comincia la pausa: dura `seconds`, poi arriva l'ondata dopo.
func rest(s: Sim, seconds: float) -> void:
	state = State.BREAK
	t = 0.0
	break_time = seconds
	queue.clear()
	_soon.clear()
	_set_pace(s)


func step(s: Sim, dt: float) -> void:
	t += dt
	_step_powers(s, dt)
	_step_soon(s, dt)
	match state:
		State.BREAK:
			s.intensity = maxf(0.0, s.intensity - dt * 0.3)
			if t >= break_time:
				_start_wave(s)
		State.WAVE:
			s.intensity = minf(1.0, 0.25 + wave * 0.05)
			_feed(s, dt)
			if left(s) == 0:
				_clear_wave(s, 100 * wave)


## Zombie che mancano alla fine dell'ondata.
func left(s: Sim) -> int:
	var n := queue.size()
	for one in _soon:
		n += 1 if one[1] != &"" else 0
	for e in s.air:
		if not e.dead and not e.gone:
			n += 1
	return n


## La durezza generale segue le ondate: colpi, monete e boss usano il livello come nella campagna.
func _set_pace(s: Sim) -> void:
	s.level = clampi(1 + wave / 2, 1, 11)
	s.difficulty = clampf(0.06 + wave * 0.04, 0.0, 1.0)


func _start_wave(s: Sim) -> void:
	wave += 1
	t = 0.0
	_next = 0.0
	_groups = 0
	_set_pace(s)
	for it in s.pickups:
		it.taken = it.taken or PERKS.has(it.kind)
	swarm = is_swarm(wave)
	if is_boss(wave):
		state = State.BOSS
		var b := BOSSES[(wave / BOSS_EVERY - 1) % BOSSES.size()]
		s.stage = s.stage.duplicate()
		s.stage.boss_type = b.type
		s.stage.boss_name = b.name
		s.stage.boss_look = b.look
		s.set_phase(Sim.Phase.WARN)
		s.show_banner("WARNING", b.name + " RISES", 3.2)
	else:
		state = State.WAVE
		queue = muster(wave, s.rng)
		s.show_banner("WAVE %d" % wave, "SCREAMING SKY" if swarm else "%d DEAD INBOUND" % queue.size(), 2.4)
	wave_started.emit(wave)


func _clear_wave(s: Sim, bonus: int) -> void:
	var v := s.add_points(bonus)
	s.enemy_shots.clear()
	s.show_banner("WAVE %d CLEARED" % wave, "+%s POINTS · PICK ONE CRATE" % K.fmt_int(v), 1.9)
	if swarm:
		s.add_pickup(&"racks", K.W / 2.0, -20.0, true)
	rest(s, BREAK)
	_offer(s)
	wave_cleared.emit(wave)


## Il boss è a terra: gli zombie che aveva chiamato cadono con lui.
func boss_down(s: Sim) -> void:
	purge(s)
	s.set_phase(Sim.Phase.RUN)
	swarm = false
	if s.lives < s.max_lives:
		s.add_pickup(&"med", K.W / 2.0 - 40.0, -50.0, true)
	s.add_pickup(&"bomb", K.W / 2.0 + 40.0, -50.0, true)
	_clear_wave(s, 1000 * (wave / BOSS_EVERY))


func _on_boss(b: Boss) -> void:
	var k := boss_toughness(wave)
	b.max_hp = roundf(b.max_hp * k)
	b.hp = b.max_hp
	for p in b.parts:
		p.max_hp = roundf(p.max_hp * k)
		p.hp = p.max_hp


# ================= arrivi =================

## Fa entrare gli zombie a gruppi, mai più di quanti ne regge lo schermo.
func _feed(s: Sim, dt: float) -> void:
	_next -= dt
	if queue.is_empty() or _next > 0.0:
		return
	var crowd := mini(CROWD, 9 + wave * 3)
	var room := crowd - (left(s) - queue.size())
	if room <= 0:
		_next = 0.25
		return
	var n := mini(mini(room, queue.size()), s.rng.randi_range(1, 2 + mini(5, wave / 2)))
	_groups += 1
	var from_sea := wave >= 2 and _groups % SEA_EVERY == 2
	var how := s.rng.randf()
	var side := -1.0 if s.rng.randf() < 0.5 else 1.0
	var gap := s.rng.randi_range(0, n)
	for i in n:
		var id: StringName = queue.pop_front()
		if id == &"husk" and from_sea:
			_from_the_sea(s, id)
		elif how < 0.5 and n >= 4:      # un muro con un varco
			spawn(s, id, lerpf(30.0, K.W - 30.0, (i + (1 if i >= gap else 0)) / float(n)), -30.0)
		elif how < 0.7:                 # in fila da un lato
			spawn(s, id, K.W / 2.0 + side * (150.0 - i * 16.0), -30.0 - i * 26.0)
		else:
			spawn(s, id, s.rng.randf_range(30.0, K.W - 30.0), -30.0 - s.rng.randf() * 50.0)
	_next = n * maxf(0.1, 0.5 - wave * 0.045)


## Risale dal mare nella metà alta dello schermo, lontano dal giocatore.
func _from_the_sea(s: Sim, id: StringName) -> void:
	for i in 6:
		var at := Vector2(s.rng.randf_range(34.0, K.W - 34.0), s.rng.randf_range(90.0, s.field_h * 0.46))
		if at.distance_to(Vector2(s.player.x, s.player.y)) > 150.0 and s.terrain.is_water(at.x, s.scroll + K.H - at.y):
			spawn(s, id, at.x, at.y, true)
			return
	spawn(s, id, s.rng.randf_range(34.0, K.W - 34.0), -30.0)


func spawn(s: Sim, id: StringName, x: float, y: float, rising := false) -> Enemy:
	var k: Dictionary = TYPES[id]
	var e := Enemy.new()
	e.kind = Enemy.Kind.ZOMBIE
	e.id = id
	e.max_hp = k.hp * toughness(wave)
	e.hp = e.max_hp
	e.r = k.r
	e.points = k.points
	e.heavy = id == &"bloater"
	e.x = x
	e.y = y
	e.v0 = k.speed * speed_factor() * s.rng.randf_range(0.88, 1.14)
	e.phase = s.rng.randf() * TAU
	e.luck = s.rng.randf()
	e.under = rising
	e.rise = 0.0 if rising else 1.0
	ZombieAI.prepare(s, e)
	if not _seen.has(id):
		_seen[id] = true
		s.new_threat.emit(id)
	s.add_air(e)
	return e


# ================= chi cade =================

func _on_destroyed(e: Enemy, sim: WeakRef) -> void:
	var s: Sim = sim.get_ref()
	if e.kind != Enemy.Kind.ZOMBIE or s == null:
		return
	if e.id == &"bloater":
		_soon.append([0.1, &"", e.x, e.y])
	elif e.id == &"husk" and state == State.WAVE and wave >= TYPES[&"wraith"].first and e.luck < REVENANT_CHANCE:
		_soon.append([0.45, &"wraith", e.x, e.y])
	_drop(s, e)


## Bonus normali di rado; ogni tanti abbattimenti un aiuto speciale, a turno, mai lo stesso due volte di fila.
func _drop(s: Sim, e: Enemy) -> void:
	_until_power -= 1
	if _until_power <= 0 and e.y > 20.0 and e.y < s.field_h * 0.8:
		_until_power = s.rng.randi_range(POWER_EVERY.x, POWER_EVERY.y) + wave
		if _bag.is_empty():
			_bag.assign(POWERS.keys())
			for i in range(_bag.size() - 1, 0, -1):
				var j := s.rng.randi_range(0, i)
				var one := _bag[i]
				_bag[i] = _bag[j]
				_bag[j] = one
		s.add_pickup(_bag.pop_back(), e.x, e.y, true)
		return
	var chance := {&"husk": 0.04, &"wraith": 0.03, &"shrieker": 0.06}.get(e.id, 0.25) as float
	if s.rng.randf() > chance * (1.0 + 0.35 * perks.get(&"perk_scavenger", 0)):
		return
	var kind := Loot.pick_kind(s, false, Mulberry.new(s.rng.randi()))
	# Le vite sono contate, e lo scudo non è di casa: il resto lo fanno i premi.
	if kind == &"med" and wave - _healed < HEAL_EVERY or kind == &"shield" and s.rng.randf() < 0.7:
		kind = &"pow"
	elif kind == &"med":
		_healed = wave
	s.add_pickup(kind, e.x, e.y)


func _step_soon(s: Sim, dt: float) -> void:
	var due: Array[Array] = []
	for one in _soon:
		one[0] -= dt
		if one[0] <= 0.0:
			due.append(one)
	for one in due:
		_soon.erase(one)
		if one[1] == &"":
			_burst(s, one[2], one[3])
		else:
			spawn(s, one[1], clampf(one[2], 20.0, K.W - 20.0), one[3], true)


## Un gonfio scoppia: ferisce gli zombie vicini, che possono scoppiare a loro volta, e lascia un anello di schizzi lenti.
func _burst(s: Sim, x: float, y: float) -> void:
	s.explosion.emit(Vector2(x, y), 1.0, Sim.Blast.TOXIC)
	for e: Enemy in s.air.duplicate():
		if not e.dead and Vector2(e.x - x, e.y - y).length() < BLAST_RADIUS + e.r:
			Combat.hit_enemy(s, e, BLAST_DAMAGE * toughness(wave))
	var a0 := s.rng.randf() * TAU
	for i in 8:
		var a := a0 + i / 8.0 * TAU
		s.add_enemy_shot(x, y, cos(a) * 62.0 * s.mode.shot_speed, sin(a) * 62.0 * s.mode.shot_speed, 5.0)


# ================= premi e aiuti =================

## Tre casse diverse, una per corsia. Prenderne una fa sparire le altre.
func _offer(s: Sim) -> void:
	var free: Array[StringName] = []
	for id: StringName in PERKS:
		if perks.get(id, 0) < PERKS[id].levels and not (id == &"perk_switch" and _switched):
			free.append(id)
	for lane in CRATE_LANES:
		if free.is_empty():
			return
		var id: StringName = free.pop_at(s.rng.randi_range(0, free.size() - 1))
		s.add_pickup(id, lane, CRATE_START, true)      # sotto il titolo della pausa, che intanto se n'è andato
		s.pickups[-1].fall = CRATE_FALL


## Vero se il bonus è di questa modalità.
func take(s: Sim, it: Pickup) -> bool:
	if PERKS.has(it.kind):
		for other in s.pickups:
			other.taken = other.taken or PERKS.has(other.kind)
		grant(s, it.kind)
	elif POWERS.has(it.kind):
		power(s, it.kind)
	else:
		return false
	return true


func grant(s: Sim, id: StringName) -> void:
	if perks.get(id, 0) >= PERKS[id].levels:
		return
	perks[id] = perks.get(id, 0) + 1
	match id:
		&"perk_plating":
			s.max_lives += 1
			s.lives += 1
		&"perk_barrels":
			s.pilot.fire_rate *= 1.12
		&"perk_rounds":
			s.pilot.damage *= 1.2
		&"perk_burn":
			s.boost_time *= 1.25
			s.shield_time *= 1.25
		&"perk_scavenger":
			s.pilot.magnet += 25.0
		&"perk_racks":
			s.pilot.max_bombs += 1
			s.pilot.max_missiles += 1
			s.bombs = s.pilot.max_bombs
			s.missile_stock = s.pilot.max_missiles
	s.show_banner(PERKS[id].title, PERKS[id].note, 1.8)
	perk_taken.emit(id)


func power(s: Sim, id: StringName) -> void:
	match id:
		&"purge":
			purge(s)
			s.flash_t = 0.45
			s.explosion.emit(Vector2(K.W / 2.0, s.field_h * 0.35), 1.6, Sim.Blast.TOXIC)
		&"racks":
			s.bombs = s.pilot.max_bombs
			s.missile_stock = s.pilot.max_missiles
		_:
			powers[id] = POWERS[id].time
	_apply_powers(s)
	s.pop(K.W / 2.0, s.field_h * 0.3, POWERS[id].title, COLOR, 26, 1.4)
	power_started.emit(id)


## Abbatte tutti gli zombie sullo schermo.
func purge(s: Sim) -> void:
	for e: Enemy in s.air.duplicate():
		if not e.dead and not e.under and e.y > 0.0:
			Combat.kill_enemy(s, e)


func _step_powers(s: Sim, dt: float) -> void:
	for id: StringName in powers.keys():
		powers[id] -= dt
		if powers[id] <= 0.0:
			powers.erase(id)
	_apply_powers(s)


func _apply_powers(s: Sim) -> void:
	s.mode.score = _score_before * (2.0 if powers.has(&"payday") else 1.0)
	if powers.has(&"overkill"):
		for e in s.air:
			e.hp = minf(e.hp, 0.01)


## Vero se la seconda vita ha evitato la fine: riparte con due vite e lo schermo si svuota.
func revive(s: Sim) -> bool:
	if perks.get(&"perk_switch", 0) == 0:
		return false
	perks.erase(&"perk_switch")
	_switched = true
	s.lives = 2
	s.inv = 3.0
	s.bomb_t = 1.4
	s.flash_t = 0.45
	s.enemy_shots.clear()
	purge(s)
	s.bomb_dropped.emit(Vector2(s.player.x, s.player.y - 30.0))
	s.show_banner("DEAD MAN'S SWITCH", "NOT TODAY", 2.0)
	revived.emit()
	return true


## Quello che resta di una partita finita, per il primato e la schermata finale.
func summary(s: Sim) -> Dictionary:
	return {"wave": wave, "score": s.score, "kills": s.kills, "combo": s.best_combo, "coins": s.coin_count, "pilot": String(s.pilot.id), "mode": String(s.mode.id)}
