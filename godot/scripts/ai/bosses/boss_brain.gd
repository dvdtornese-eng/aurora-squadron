class_name BossBrain
extends RefCounted
## Comportamento di un boss: base comune. Ogni tipo ridefinisce setup, move, attack e hull_hit.
## Un cervello non tiene stato: tutto ciò che cambia sta in Boss, così la partita si può esaminare e provare.

## Vita dello scafo rispetto agli altri boss, quota di arrivo e consiglio mostrato all'inizio.
var health := 1.0
## Quanto morde rispetto agli altri: ritmo degli attacchi, velocità dei colpi, colpi in più per ventaglio (il triplo nei cerchi).
## Sono i numeri del crescendo: si cambiano qui, boss per boss, e si misurano con tests/collaudo/prova_difficolta.gd.
var pace := 1.0
var haste := 1.0
var crowd := 0
var hover_y := 150.0
var hint := "TAKE IT DOWN!"
var place := Boss.Place.AIR
## L'attacco che è solo suo: nome mostrato a schermo e secondi di attacchi normali tra uno e l'altro.
var special_name := ""
var special_every := 11.0


static func for_type(type: StringName) -> BossBrain:
	match type:
		# ---- capitolo 1 ----
		&"land_cruiser": return LandCruiserBrain.new()
		&"flagship": return FlagshipBrain.new()
		# ---- capitolo 2 ----
		&"magnatoll": return MagnatollBrain.new()
		&"kraken": return KrakenBrain.new()
		&"queen": return QueenBrain.new()
		&"drowned_king": return DrownedKingBrain.new()
		# ---- capitolo 3 ----
		&"hammerhead": return HammerheadBrain.new()
		&"arachne": return ArachneBrain.new()
		&"overseer": return OverseerBrain.new()
		# ---- capitolo 4 ----
		&"harvester": return HarvesterBrain.new()
		&"hive_mind": return HiveMindBrain.new()
		&"octopus": return OctopusBrain.new()
		_: return ZeppelinBrain.new()


func setup(_b: Boss) -> void:
	pass


func move(_s: Sim, _b: Boss, _dt: float) -> void:
	pass


func attack(_s: Sim, _b: Boss, _dt: float) -> void:
	pass


## Il punto colpisce lo scafo (non il punto debole, non le parti).
func hull_hit(b: Boss, x: float, y: float) -> bool:
	var dx := (x - b.x) / b.half_w
	var dy := (y - b.y) / b.half_h
	return dx * dx + dy * dy < 1.0


## Lancia l'attacco speciale e dice per quanti secondi tiene occupato il boss. Ogni attacco si annuncia e lascia una via d'uscita.
func special(_s: Sim, _b: Boss) -> float:
	return 0.0


## Falso mentre il boss sta facendo una mossa che l'attacco speciale interromperebbe.
func can_special(b: Boss) -> bool:
	return b.beams.is_empty()


# ---- attrezzi per gli attacchi speciali ----

## Un punto del campo dentro i margini e nella parte bassa, dove vola il giocatore.
static func on_field(s: Sim, at: Vector2) -> Vector2:
	return at.clamp(Vector2(26.0, 210.0), Vector2(K.W - 26.0, s.field_h - 30.0))


## Una fila di bombe larga quanto il campo, con una corsia libera di due posti a partire da `lane` (0..4).
static func bomb_row(s: Sim, b: Boss, y: float, from: Vector2, lane: int, delay: float) -> void:
	for i in 6:
		if i != lane and i != lane + 1:
			b.add_zone(Vector2(30.0 + i * 60.0, y), from, 24.0, delay, 1.25)


## La corsia più vicina al giocatore, spostata di un posto: bisogna muoversi, ma ci si arriva.
static func near_lane(s: Sim, turn: int) -> int:
	var here := int(clampf((s.player.x - 30.0) / 60.0, 0.0, 4.0))
	var lane := here + (1 if turn % 2 == 0 else -2)
	return clampi(lane, 0, 4) if clampi(lane, 0, 4) != here else clampi(here - 2 if here > 2 else here + 2, 0, 4)


## Centro del varco di un muro: di lato rispetto al giocatore, verso la metà larga del campo.
static func gap_near(s: Sim, x: float, far: float) -> float:
	var side := 1.0 if x < K.W / 2.0 else -1.0
	return clampf(x + side * far, 70.0, K.W - 70.0)


## Anelli uno dietro l'altro da un centro: il primo varco è poco di fianco al giocatore, poi gira di `turn` a ogni anello.
static func rings(s: Sim, b: Boss, center: Vector2, n: int, speed: float, every: float, turn: float, half: float) -> void:
	var a := aim(s, center.x, center.y)
	var side := 1.0 if s.player.x < K.W / 2.0 else -1.0
	for i in n:
		b.add_ring(center, 30.0, speed * b.shot_speed, a - side * (0.22 + turn * i), half, i * every, 0.9)


## Un anello che si stringe sul giocatore: si esce dal varco.
static func closing_ring(s: Sim, b: Boss, delay: float, speed: float) -> void:
	var at := on_field(s, Vector2(s.player.x, s.player.y))
	var out := (Vector2(K.W / 2.0, s.field_h * 0.62) - at).angle() if at.distance_to(Vector2(K.W / 2.0, s.field_h * 0.62)) > 40.0 else PI / 2.0
	b.add_ring(at, 210.0, -speed * b.shot_speed, out + (s.rng.randf() - 0.5) * 0.9, 0.55, delay, 1.0)


# ---- attrezzi per gli attacchi ----

static func shot_speed(b: Boss) -> float:
	return (110.0 + b.level * 3.0) * (1.12 if b.enraged else 1.0) * b.shot_speed


## Vero quando la ricarica `key` è pronta; la prima volta aspetta metà del tempo.
static func ready(cooldowns: Dictionary[StringName, float], key: StringName, every: float, dt: float) -> bool:
	var left: float = cooldowns.get(key, every * 0.5) - dt
	if left <= 0.0:
		cooldowns[key] = every
		return true
	cooldowns[key] = left
	return false


## Raggio che parte di fianco al giocatore e lo rincorre piano. Lo spinge sempre verso la metà larga del campo: mai contro il bordo.
static func chase_beam(s: Sim, b: Boss, at: Vector2, width: float, live: float) -> void:
	var side := 1.0 if s.player.x > K.W / 2.0 else -1.0
	b.add_beam(at, aim(s, b.x + at.x, b.y + at.y) - side * 0.34, width, 1.0, live, side * 0.3)


static func aim(s: Sim, x: float, y: float) -> float:
	return atan2(s.player.y - y, s.player.x - x)


static func bullet(s: Sim, x: float, y: float, a: float, speed: float, r := 5.0) -> void:
	s.add_enemy_shot(x, y, cos(a) * speed, sin(a) * speed, r, true)


static func fan(s: Sim, x: float, y: float, a: float, n: int, spread: float, speed: float) -> void:
	n += s.boss_brain.crowd
	for i in n:
		bullet(s, x, y, a + (i - (n - 1) / 2.0) * spread, speed)


## Cerchio di `n` colpi; `gap` ne toglie alcuni di fila, a partire da quello più vicino a `gap_at`: il varco da cui passare.
static func ring(s: Sim, x: float, y: float, n: int, phase: float, speed: float, gap := 0, gap_at := PI / 2.0, r := 5.0) -> void:
	n += s.boss_brain.crowd * 3
	for i in n:
		var a := phase + i * TAU / n
		if gap > 0 and absf(K.ang_diff(a, gap_at)) < gap * PI / n:
			continue
		bullet(s, x, y, a, speed, r)


## Il boss insegue `goal` con la sua inerzia: `quick` dice quanto è pronto, `top` quanto è veloce.
static func glide(b: Boss, dt: float, quick: float, top: float) -> void:
	var want := (b.goal - Vector2(b.x, b.y)) * quick
	want = want.limit_length(top)
	var k := 1.0 - exp(-dt * quick * 2.0)
	b.vx += (want.x - b.vx) * k
	b.vy += (want.y - b.vy) * k
	b.x += b.vx * dt
	b.y += b.vy * dt


const WINDUP := 0.8
const STRIKE := 0.34
const HOLD := 0.3


## Un tentacolo o una chela: ondeggia attorno a `rest` (rispetto al boss); quando `may` è vero si carica, si vede dove cadrà,
## colpisce e torna. Chi si sposta in tempo non viene preso.
static func reach(s: Sim, b: Boss, p: Boss.Part, rest: Vector2, may: bool, far: float, dt: float) -> void:
	var home := Vector2(b.x, b.y) + rest
	if p.x < -900.0:
		p.x = home.x
		p.y = home.y
	var goal := home
	var quick := 5.0
	if p.strike < 0.0:
		if may and s.playing:
			p.strike = 0.0
			var root := Vector2(b.x, b.y) + p.root
			p.to = root + (Vector2(s.player.x, s.player.y) - root).limit_length(far)
	else:
		p.strike += dt
		if p.strike < WINDUP:
			goal = home + (home - p.to).normalized() * 20.0 * smoothstep(0.0, WINDUP, p.strike)
		elif p.strike < WINDUP + STRIKE + HOLD:
			goal = p.to
			quick = 13.0
		else:
			p.strike = -1.0
	var at := Vector2(p.x, p.y).lerp(goal, 1.0 - exp(-dt * quick))
	p.x = at.x
	p.y = at.y


## Quale delle parti vive colpisce adesso: una per volta, a turno.
static func next_striker(b: Boss, every: float, dt: float) -> Boss.Part:
	if b.shift_t > 0.0 or b.busy_t > 0.0 or not ready(b.cooldowns, &"strike", every, dt):
		return null
	b.launched += 1
	for i in b.parts.size():
		var p := b.parts[(b.launched + i) % b.parts.size()]
		if p.alive and p.free and p.strike < 0.0:
			return p
	return null
