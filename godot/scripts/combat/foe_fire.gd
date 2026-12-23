class_name FoeFire
extends RefCounted
## La varietà del fuoco nemico: di che forma è ogni colpo, come si comporta, e i raggi dei nemici comuni (non solo dei boss).
##
## I colpi restano gli `Shot` di `Sim.enemy_shots`: qui ognuno riceve un aspetto (`Look`) e a volte un modo di fare (`Trait`), secondo
## chi spara. Ogni modo è leale: un colpo svanito non ferisce, una mina lampeggia prima di spaccarsi, un raggio si annuncia con una linea.

## Le righe di `assets/effects/foe_shots.webp`, nello stesso ordine di `strumenti/arte/colpi.py`.
enum Look { DART, MINE, CRYSTAL, COMET, BALL, SLIME, BOLT, SAW, STINGER, VOID, PLASMA }
## PHASE svanisce e ricompare; BOOST parte piano e accelera; CURVE piega; SPLIT è una mina che si spacca in tre; WAVE serpeggia.
enum Trait { PLAIN, PHASE, BOOST, CURVE, SPLIT, WAVE }
## Tinte dei raggi.
enum Tint { RAIDER, MACHINE, ALIEN, MUTANT }

## Chi spara: [aspetto, aspetto di una scarica su tre, come si comporta quella, come si comporta di solito].
const GUNS: Dictionary[StringName, Array] = {
	&"hornet": [Look.DART, Look.PLASMA, Trait.PHASE],
	&"raptor": [Look.BOLT, Look.SAW, Trait.CURVE],
	&"gunboat": [Look.BALL, Look.MINE, Trait.SPLIT],
	&"torpedo_boat": [Look.DART, Look.DART, Trait.BOOST],
	&"destroyer": [Look.BALL, Look.MINE, Trait.SPLIT],
	&"submarine": [Look.MINE, Look.PLASMA, Trait.PHASE],
	&"gunship": [Look.BOLT, Look.DART, Trait.BOOST],
	&"flak": [Look.MINE, Look.COMET, Trait.BOOST, Trait.SPLIT],
	&"tank": [Look.COMET, Look.BALL, Trait.PLAIN],
	&"train": [Look.BALL, Look.COMET, Trait.BOOST],
	&"wasp": [Look.STINGER, Look.PLASMA, Trait.WAVE],
	&"hornet_mk2": [Look.BOLT, Look.VOID, Trait.PHASE],
	&"raptor_mk2": [Look.SAW, Look.BOLT, Trait.PLAIN, Trait.CURVE],
	&"spore": [Look.SLIME, Look.VOID, Trait.PHASE, Trait.WAVE],
	&"stinger": [Look.STINGER, Look.SLIME, Trait.WAVE, Trait.BOOST],
	&"serpent": [Look.SLIME, Look.MINE, Trait.SPLIT, Trait.WAVE],
	&"manta": [Look.VOID, Look.CRYSTAL, Trait.PLAIN, Trait.PHASE],
	&"crawler": [Look.SAW, Look.SLIME, Trait.WAVE, Trait.CURVE],
	&"bloom": [Look.SLIME, Look.STINGER, Trait.BOOST],
	&"maw": [Look.VOID, Look.SLIME, Trait.WAVE, Trait.PHASE],
	&"drone": [Look.BOLT, Look.PLASMA, Trait.PHASE],
	&"gyro": [Look.SAW, Look.BOLT, Trait.PLAIN, Trait.CURVE],
	&"razor": [Look.DART, Look.SAW, Trait.CURVE, Trait.BOOST],
	&"walker": [Look.COMET, Look.MINE, Trait.SPLIT],
	&"pylon": [Look.BOLT, Look.CRYSTAL, Trait.BOOST],
	&"gyro_heavy": [Look.SAW, Look.DART, Trait.BOOST, Trait.CURVE],
	&"foundry": [Look.SAW, Look.MINE, Trait.SPLIT, Trait.CURVE],
	&"skimmer": [Look.BOLT, Look.DART, Trait.BOOST],
	&"wisp": [Look.PLASMA, Look.BOLT, Trait.WAVE, Trait.PHASE],
	&"saucer": [Look.PLASMA, Look.CRYSTAL, Trait.BOOST, Trait.WAVE],
	&"strider": [Look.CRYSTAL, Look.VOID, Trait.PHASE, Trait.BOOST],
	&"obelisk": [Look.CRYSTAL, Look.VOID, Trait.PHASE],
	&"orbiter": [Look.PLASMA, Look.SAW, Trait.CURVE],
	&"lance": [Look.CRYSTAL, Look.VOID, Trait.PHASE, Trait.BOOST],
	&"reaver": [Look.VOID, Look.CRYSTAL, Trait.BOOST, Trait.PHASE],
	&"sloop": [Look.BALL, Look.COMET, Trait.PLAIN],
	&"galleon": [Look.BALL, Look.COMET, Trait.BOOST],
	&"husk": [Look.SLIME, Look.VOID, Trait.PHASE],
	&"shrieker": [Look.STINGER, Look.VOID, Trait.PHASE, Trait.WAVE],
	&"bloater": [Look.SLIME, Look.SLIME, Trait.WAVE],
	&"spitter": [Look.SLIME, Look.STINGER, Trait.BOOST, Trait.WAVE],
	&"wraith": [Look.VOID, Look.PLASMA, Trait.WAVE, Trait.PHASE],
}
## I boss alternano due forme loro, una scarica ciascuna; i loro attacchi speciali restano quelli disegnati per ognuno.
const BOSS_GUNS: Dictionary[StringName, Array] = {
	&"flagship": [Look.BALL, Look.DART], &"land_cruiser": [Look.COMET, Look.BALL], &"zeppelin": [Look.MINE, Look.BOLT],
	&"magnatoll": [Look.COMET, Look.SLIME], &"queen": [Look.STINGER, Look.SLIME], &"drowned_king": [Look.VOID, Look.BALL],
	&"hammerhead": [Look.BOLT, Look.SAW], &"arachne": [Look.SLIME, Look.SAW], &"overseer": [Look.BOLT, Look.MINE],
	&"harvester": [Look.SAW, Look.CRYSTAL], &"hive_mind": [Look.CRYSTAL, Look.PLASMA], &"octopus": [Look.VOID, Look.PLASMA],
	&"kraken": [Look.VOID, Look.SLIME],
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
## Dal quale quadro i nemici comuni sparano raggi: il primo della campagna è senza.
const RAY_FROM := 2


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
var _ray_wait := 4.0
var _count := 0
## Per ogni nemico: istante dell'ultima scarica e quante ne ha fatte.
var _salvos: Dictionary[int, Vector2] = {}


func clear() -> void:
	rays.clear()


## Le mosse speciali spazzano anche i raggi che partono da dove passano.
func sweep(hit: Callable) -> void:
	for i in range(rays.size() - 1, -1, -1):
		if hit.call(rays[i].origin()):
			rays.remove_at(i)


## Dà aspetto e modo di fare a un colpo appena creato. `shooter` è nullo per i colpi senza un nemico dietro (boss, scoppi).
func dress(s: Sim, b: Shot, shooter: Enemy) -> void:
	var gun: Array
	var first := false
	if b.boss and s.boss != null and BOSS_GUNS.has(s.boss.type):
		var pair: Array = BOSS_GUNS[s.boss.type]
		b.look = pair[int(s.time / 1.6) % 2]
		return
	if shooter == null:
		b.look = Look.SLIME if s.survival != null else Look.MINE
		return
	gun = GUNS.get(shooter.id, [Look.DART, Look.PLASMA, Trait.PHASE])
	var seen: Vector2 = _salvos.get(shooter.uid, Vector2(-1.0, float(shooter.uid)))
	if not is_equal_approx(seen.x, s.time):
		seen = Vector2(s.time, seen.y + 1.0)
		_salvos[shooter.uid] = seen
		first = true
	var odd := int(seen.y) % 3 == 0
	b.look = gun[1] if odd else gun[0]
	var way: Trait = gun[2] if odd else (gun[3] if gun.size() > 3 else Trait.PLAIN)
	_apply(b, way, first, int(seen.y))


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
			else:
				b.look = Look.MINE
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


## Quadro a cui si è arrivati, per decidere se i raggi sono già in scena.
static func _grade(s: Sim) -> int:
	if s.survival != null:
		return s.survival.wave + 1
	return Sorties.number(s.stage.sortie) if s.stage.sortie > 0 else s.stage.number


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
	if not s.enemies_may_fire or s.boss != null or s.tutorial != null or _grade(s) < RAY_FROM:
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
	m.tint = RAY_OWNERS.get(who.id, Tint.RAIDER)
	# la mira si fissa adesso: la linea dell'avviso è dove brucerà
	m.angle = atan2(s.player.y - who.y, s.player.x - who.x)
	if who.id in SWEEPERS:
		var side := 1.0 if s.player.x < K.W / 2.0 else -1.0
		m.angle += side * 0.22
		m.turn = -side * RAY_SWEEP
	rays.append(m)
	return m
