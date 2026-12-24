class_name FoeFire
extends RefCounted
## La varietà del fuoco nemico: di che forma è ogni colpo, come si comporta, e i raggi dei nemici comuni (non solo dei boss).
##
## I colpi restano gli `Shot` di `Sim.enemy_shots`: qui ognuno riceve un aspetto (`Look`) e a volte un modo di fare (`Trait`), secondo
## chi spara. Ogni modo è leale: un colpo svanito non ferisce, una mina lampeggia prima di spaccarsi, un raggio si annuncia con una linea.

## Le righe di `assets/effects/foe_shots.webp`, nello stesso ordine di `strumenti/arte/colpi.py`. ORB è il puntino rosso.
enum Look { DART, MINE, CRYSTAL, COMET, BALL, SLIME, BOLT, SAW, STINGER, VOID, PLASMA, ORB }
## PHASE svanisce e ricompare; BOOST parte piano e accelera; CURVE piega; SPLIT è una mina che si spacca in tre; WAVE serpeggia.
enum Trait { PLAIN, PHASE, BOOST, CURVE, SPLIT, WAVE }
## Tinte dei raggi.
enum Tint { RAIDER, MACHINE, ALIEN, MUTANT }

## Ogni forma fa sempre la stessa cosa: chi l'ha incontrata una volta sa che cosa aspettarsi.
const WAYS: Dictionary[Look, Trait] = {
	Look.ORB: Trait.PLAIN, Look.COMET: Trait.BOOST, Look.DART: Trait.CURVE, Look.MINE: Trait.SPLIT,
	Look.SLIME: Trait.WAVE, Look.STINGER: Trait.BOOST, Look.VOID: Trait.PHASE, Look.BALL: Trait.PLAIN,
	Look.SAW: Trait.CURVE, Look.BOLT: Trait.BOOST, Look.PLASMA: Trait.WAVE, Look.CRYSTAL: Trait.SPLIT,
}
## Tutti sparano puntini rossi. Questa è l'altra forma di ognuno, una sola: la usa ogni tanto, da quando la campagna l'ha insegnata (`Ladder`).
const GUNS: Dictionary[StringName, Look] = {
	&"hornet": Look.DART, &"raptor": Look.DART, &"wasp": Look.DART, &"gunship": Look.DART,
	&"tank": Look.COMET, &"train": Look.COMET, &"flak": Look.MINE,
	&"gunboat": Look.MINE, &"torpedo_boat": Look.MINE, &"destroyer": Look.MINE, &"submarine": Look.MINE,
	&"spore": Look.SLIME, &"serpent": Look.SLIME, &"crawler": Look.SLIME, &"maw": Look.SLIME,
	&"stinger": Look.STINGER, &"bloom": Look.STINGER, &"manta": Look.STINGER,
	&"hornet_mk2": Look.VOID, &"raptor_mk2": Look.VOID, &"sloop": Look.BALL, &"galleon": Look.BALL,
	&"drone": Look.SAW, &"gyro": Look.SAW, &"gyro_heavy": Look.SAW, &"foundry": Look.SAW,
	&"razor": Look.BOLT, &"pylon": Look.BOLT, &"skimmer": Look.BOLT, &"walker": Look.COMET,
	&"wisp": Look.PLASMA, &"saucer": Look.PLASMA, &"orbiter": Look.PLASMA,
	&"obelisk": Look.CRYSTAL, &"lance": Look.CRYSTAL, &"strider": Look.CRYSTAL, &"reaver": Look.VOID,
}
## Gli zombie, fuori dalla campagna, sputano sempre a modo loro: [aspetto, aspetto di una scarica su tre, come si comporta quella, come di solito].
const UNDEAD: Dictionary[StringName, Array] = {
	&"husk": [Look.SLIME, Look.VOID, Trait.PHASE, Trait.PLAIN],
	&"shrieker": [Look.STINGER, Look.VOID, Trait.PHASE, Trait.WAVE],
	&"bloater": [Look.SLIME, Look.SLIME, Trait.WAVE, Trait.PLAIN],
	&"spitter": [Look.SLIME, Look.STINGER, Trait.BOOST, Trait.WAVE],
	&"wraith": [Look.VOID, Look.PLASMA, Trait.WAVE, Trait.PHASE],
}
## I boss alternano puntini rossi e la forma loro; gli attacchi speciali restano quelli disegnati per ognuno.
const BOSS_GUNS: Dictionary[StringName, Look] = {
	&"flagship": Look.MINE, &"land_cruiser": Look.COMET, &"zeppelin": Look.MINE, &"magnatoll": Look.SLIME, &"queen": Look.STINGER,
	&"drowned_king": Look.BALL, &"kraken": Look.VOID, &"hammerhead": Look.BOLT, &"arachne": Look.SAW, &"overseer": Look.BOLT,
	&"harvester": Look.PLASMA, &"hive_mind": Look.CRYSTAL, &"octopus": Look.VOID,
}
## Chi, oltre ai boss, sa sparare un raggio, e di che tinta.
const RAY_OWNERS: Dictionary[StringName, Tint] = {
	&"raptor": Tint.RAIDER, &"raptor_mk2": Tint.MACHINE, &"gunboat": Tint.RAIDER, &"destroyer": Tint.RAIDER, &"flak": Tint.RAIDER,
	&"tank": Tint.RAIDER, &"train": Tint.RAIDER, &"gunship": Tint.MACHINE, &"pylon": Tint.MACHINE, &"gyro": Tint.MACHINE,
	&"gyro_heavy": Tint.MACHINE, &"walker": Tint.MACHINE, &"skimmer": Tint.MACHINE, &"foundry": Tint.MACHINE, &"bloom": Tint.MUTANT,
	&"maw": Tint.MUTANT, &"crawler": Tint.MUTANT, &"serpent": Tint.MUTANT, &"spitter": Tint.MUTANT, &"manta": Tint.ALIEN,
	&"saucer": Tint.ALIEN, &"orbiter": Tint.ALIEN, &"obelisk": Tint.ALIEN, &"strider": Tint.ALIEN, &"reaver": Tint.ALIEN,
	&"wraith": Tint.ALIEN,
}
## Quelli che spazzano: il raggio gira piano, sempre nello stesso verso, e si passa dall'altra parte.
const SWEEPERS: Array[StringName] = [&"pylon", &"saucer", &"orbiter", &"reaver"]

## Ciclo di un colpo che svanisce: pieno, poi trasparente (e innocuo). Negli ultimi istanti da trasparente lampeggia.
const PHASE_SOLID := 0.8
const PHASE_CYCLE := 1.28
const PHASE_WARN := 0.18
## Dopo quanto si spacca una mina, per quanto lampeggia prima, e quanto vicino al giocatore rinuncia a spaccarsi.
const SPLIT_AT := 1.15
const SPLIT_WARN := 0.4
const SPLIT_SAFE := 80.0
const BOOST_FOR := 1.2
const CURVE_FOR := 1.3
const RAY_WARN := 1.25
const RAY_LIVE := 0.6
const RAY_WIDTH := 9.0
const RAY_SWEEP := 0.3


class Ray extends RefCounted:
	var from: Enemy
	var angle := PI / 2.0
	var turn := 0.0
	var warn := RAY_WARN
	var live := RAY_LIVE
	var tint := Tint.RAIDER

	func origin() -> Vector2:
		return Vector2(from.x, from.y) + Vector2.from_angle(angle) * from.r * 0.7

	## Distanza di un punto dalla linea del raggio; infinita se è alle spalle di chi spara.
	func distance(p: Vector2) -> float:
		var d := p - origin()
		var along := Vector2.from_angle(angle)
		return INF if d.dot(along) < 0.0 else absf(d.cross(along))


var rays: Array[Ray] = []
## Che cosa la campagna permette in questo quadro (`Ladder`): le forme dei nemici, quella del boss, una scarica su quante è diversa.
var _forms: Array[Look] = []
var _learned: Array[Look] = []
var _one_in := 1
var _ray_wait := 4.0
var _count := 0
## Per ogni nemico: istante dell'ultima scarica e quante ne ha fatte.
var _salvos: Dictionary[int, Vector2] = {}


## Da chiamare entrando in un quadro.
func enter(stage: StageData) -> void:
	_forms = Ladder.fire(stage)
	_learned = Ladder.learned(stage)
	_one_in = Ladder.ONE_IN[Ladder.chapter(stage) - 1]


func clear() -> void:
	rays.clear()


## Le mosse speciali spazzano anche i raggi che partono da dove passano.
func sweep(hit: Callable) -> void:
	for i in range(rays.size() - 1, -1, -1):
		if hit.call(rays[i].origin()):
			rays.remove_at(i)


## Dà aspetto e modo di fare a un colpo appena creato. `shooter` è nullo per i colpi senza un nemico dietro (boss, scoppi).
func dress(s: Sim, b: Shot, shooter: Enemy) -> void:
	b.look = Look.ORB if s.survival == null else Look.SLIME
	if b.boss and s.boss != null:
		var own: Look = BOSS_GUNS.get(s.boss.type, Look.ORB)
		if int(s.time / 1.6) % 2 == 1 and own in _learned:
			b.look = own
		return
	if shooter == null:
		return
	var first := false
	var seen: Vector2 = _salvos.get(shooter.uid, Vector2(-1.0, float(shooter.uid)))
	if not is_equal_approx(seen.x, s.time):
		seen = Vector2(s.time, seen.y + 1.0)
		_salvos[shooter.uid] = seen
		first = true
	var salvo := int(seen.y)
	if UNDEAD.has(shooter.id):
		var gun := UNDEAD[shooter.id]
		var odd := salvo % 3 == 0
		b.look = gun[1] if odd else gun[0]
		_apply(b, gun[2] if odd else gun[3], first, salvo)
		return
	var own: Look = GUNS.get(shooter.id, Look.ORB)
	if own in _forms and salvo % _one_in == 0:
		b.look = own
		_apply(b, WAYS[own], first, salvo)


func _apply(b: Shot, way: Trait, first: bool, salvo: int) -> void:
	match way:
		Trait.PHASE:
			b.phases = true
		Trait.BOOST:
			b.boost = BOOST_FOR
			b.vx *= 0.65
			b.vy *= 0.65
		Trait.CURVE:
			# tutta la scarica piega dalla stessa parte: i varchi restano
			b.turn = 0.32 if salvo % 2 == 0 else -0.32
		Trait.SPLIT:
			if first:      # una mina per scarica, non tutto il ventaglio
				b.split = SPLIT_AT
				b.r = maxf(b.r, 5.0)
				b.vx *= 0.8
				b.vy *= 0.8
		Trait.WAVE:
			b.sway = 9.0 if salvo % 2 == 0 else -9.0
			b.beat = 5.5


## Falso mentre un colpo che svanisce è trasparente.
static func solid(b: Shot) -> bool:
	return not b.phases or fmod(b.age, PHASE_CYCLE) < PHASE_SOLID


## Modi di fare dei colpi in volo, dopo che si sono mossi.
func step_shots(s: Sim, dt: float) -> void:
	var born: Array[Shot] = []
	for i in range(s.enemy_shots.size() - 1, -1, -1):
		var b := s.enemy_shots[i]
		if b.boost > 0.0 and b.age < b.boost:
			var k := exp(0.62 * dt)
			b.vx *= k
			b.vy *= k
		if b.turn != 0.0 and b.age < CURVE_FOR:
			var v := Vector2(b.vx, b.vy).rotated(b.turn * dt)
			b.vx = v.x
			b.vy = v.y
		if b.split > 0.0 and b.age >= b.split:
			b.split = 0.0
			if Vector2(b.x - s.player.x, b.y - s.player.y).length() < SPLIT_SAFE:
				continue
			var v := Vector2(b.vx, b.vy) * 1.15
			for turn: float in [-0.55, 0.0, 0.55]:
				var w := v.rotated(turn)
				var piece := Shot.new(b.x, b.y, w.x, w.y, 3.2)
				piece.look = b.look
				born.append(piece)
			s.enemy_shots.remove_at(i)
			s.impact.emit(Vector2(b.x, b.y), null)
	s.enemy_shots.append_array(born)


## I raggi entrano in scena a un certo quadro; tra gli zombie dalla seconda ondata, cioè da quando `wave` è 1.
static func _rays_known(s: Sim) -> bool:
	return s.survival.wave >= 1 if s.survival != null else Ladder.reached(Ladder.RAYS, s.stage)


## I raggi dei nemici comuni: ne parte uno ogni tanto, da chi è in vista e ne è capace.
func step_rays(s: Sim, dt: float) -> void:
	for i in range(rays.size() - 1, -1, -1):
		var m := rays[i]
		var e := m.from
		if e.dead or e.gone or e.under or m.warn > 0.0 and e.y > s.field_h * 0.62:
			rays.remove_at(i)
			continue
		if m.warn > 0.0:
			m.warn -= dt
			continue
		m.live -= dt
		m.angle += m.turn * dt
		if m.live <= 0.0:
			rays.remove_at(i)
		elif s.playing:
			var reach := RAY_WIDTH * 0.5 + s.pilot.hit_radius
			if s.inv <= 0.0 and m.distance(Vector2(s.player.x, s.player.y)) < reach:
				Combat.hurt_player(s)
			if Wingman.flying(s) and m.distance(Vector2(s.mate.x, s.mate.y)) < reach:
				Wingman.hurt(s)
	if not s.enemies_may_fire or s.boss != null or s.tutorial != null or not _rays_known(s):
		return
	_ray_wait -= dt
	if _ray_wait > 0.0 or rays.size() >= (1 if s.difficulty < 0.65 else 2):
		return
	var ready: Array[Enemy] = []
	for list: Array[Enemy] in [s.air, s.ground]:
		for e in list:
			# solo da in alto e non a ridosso: chi è mirato deve avere il tempo di spostarsi
			if RAY_OWNERS.has(e.id) and not e.dead and not e.under and e.y > 40.0 and e.y < s.field_h * 0.42 \
					and e.x > 24.0 and e.x < K.W - 24.0 and s.player.y - e.y > 170.0:
				ready.append(e)
	if ready.is_empty():
		_ray_wait = 0.5
		return
	_count += 1
	var who := ready[_count % ready.size()]
	add_ray(s, who)
	_ray_wait = lerpf(11.0, 6.5, clampf(s.difficulty, 0.0, 1.0))


func add_ray(s: Sim, who: Enemy) -> Ray:
	var m := Ray.new()
	m.from = who
	s.look_for_prey(who)
	m.tint = RAY_OWNERS.get(who.id, Tint.RAIDER)
	# la mira si fissa adesso: la linea dell'avviso è dove brucerà
	m.angle = atan2(s.prey.y - who.y, s.prey.x - who.x)
	if who.id in SWEEPERS and Ladder.reached(Ladder.SWEEPS, s.stage):
		var side := 1.0 if s.prey.x < K.W / 2.0 else -1.0
		m.angle += side * 0.22
		m.turn = -side * RAY_SWEEP
	rays.append(m)
	return m
