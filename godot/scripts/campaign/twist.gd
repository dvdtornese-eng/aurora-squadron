class_name Twist
extends RefCounted
## Le svolte di un quadro: per un tratto cambia una regola del volo, poi tutto torna com'era. Le fa cominciare e finire il copione (`Screenplay`).
##   rush    la strada corre quasi al doppio
##   dark    si vede solo vicino all'aereo; i colpi si vedono sempre. Le regole non cambiano: cambia quello che si vede (`TwistLayer`)
##   jam     le mitragliatrici si inceppano: vanno piano, mai mute, e arrivano missili
##   bolts   fulmini: una colonna di luce dice dove, un attimo dopo cade. Colpisce chiunque, anche i nemici

const RUSH := &"rush"
const DARK := &"dark"
const JAM := &"jam"
const BOLTS := &"bolts"
const CLEAR := &"clear"
const ACE := &"ace"
const WORD := "@%s"
## Titolo e riga che si leggono quando cominciano.
const TITLES: Dictionary[StringName, Array] = {
	RUSH: ["FULL THROTTLE", "Hold on. Dodge first, shoot later"],
	DARK: ["LIGHTS OUT", "You only see what is near you"],
	JAM: ["GUNS JAMMED", "Slow fire. Use missiles and bombs"],
	BOLTS: ["LIGHTNING", "Leave the glow before it strikes"],
}

const RUSH_SPEED := Screenplay.RUSH_ROAD
## Quanto si vede intorno all'aereo, al buio.
const SIGHT := 150.0
## Quanta cadenza resta al cannone inceppato. Mai zero: un aereo che smette di sparare sembra un guasto del gioco.
const JAM_FIRE := 0.4
## Missili alla prima inceppatura e, ogni tanti secondi, un'altra cassa.
const JAM_MISSILES := 4
const JAM_SUPPLY := 6.0
## Secondi tra l'avviso e il fulmine, quanto dura, e mezza larghezza della colonna.
const WARNING := 1.15
const STRIKE := 0.22
const HALF := 18.0
## Danno di un fulmine a un nemico.
const BURN := 8.0
## Secondi tra un fulmine e l'altro: a inizio campagna e alla fine.
const EVERY := Vector2(2.3, 1.5)


class Bolt extends RefCounted:
	var x: float
	var t := 0.0
	## Per disegnarlo ogni volta diverso.
	var shape: int

	func falling() -> bool:
		return t >= WARNING


var kind := &""
## Secondi dall'inizio.
var t := 0.0
var bolts: Array[Bolt] = []
var _next := 0.0
var _count := 0
var _rng: Mulberry


func _init(seed_number: int) -> void:
	_rng = Mulberry.new(seed_number * 3571 + 11)


func begin(s: Sim, what: StringName) -> void:
	kind = &"" if what == CLEAR else what
	t = 0.0
	bolts.clear()
	_next = 1.6      # il tempo di leggere che cosa succede
	match kind:
		JAM:
			s.missile_stock += JAM_MISSILES
			_next = JAM_SUPPLY
	if kind != &"":
		s.show_banner(TITLES[kind][0], TITLES[kind][1], 2.0)
	s.twist_changed.emit(kind)


func step(s: Sim, dt: float) -> void:
	if kind == &"":
		return
	if not s.playing or s.phase != Sim.Phase.RUN:      # il boss, la fine e la caduta la chiudono
		begin(s, CLEAR)
		return
	t += dt
	_next -= dt
	match kind:
		JAM:
			if _next <= 0.0:
				_next = JAM_SUPPLY
				s.add_pickup(&"msl", lerpf(60.0, K.W - 60.0, _rng.randf()), -10.0, true)
		BOLTS:
			if _next <= 0.0:
				_next = lerpf(EVERY.x, EVERY.y, minf(1.0, s.difficulty)) / s.mode.fire_rate
				_aim(s)
			_strike(s, dt)


## Uno su due cerca l'aereo, gli altri cadono dove capita: stare fermi non basta, scappare sempre dalla stessa parte nemmeno.
func _aim(s: Sim) -> void:
	var b := Bolt.new()
	b.x = clampf(s.player.x + (_rng.randf() - 0.5) * 30.0, HALF, K.W - HALF) if _count % 2 == 0 else lerpf(HALF, K.W - HALF, _rng.randf())
	b.shape = int(_rng.randf() * 100000.0)
	_count += 1
	bolts.append(b)
	s.lightning_warned.emit(b.x)


func _strike(s: Sim, dt: float) -> void:
	for i in range(bolts.size() - 1, -1, -1):
		var b := bolts[i]
		var waited := not b.falling()
		b.t += dt
		if not b.falling():
			continue
		if waited:
			s.lightning_fell.emit(b.x)
			for e in s.air:
				if absf(e.x - b.x) < HALF + e.r * 0.5 and e.y > 0.0 and e.y < s.field_h:
					Combat.hit_enemy(s, e, BURN)
		if absf(s.player.x - b.x) < HALF + s.pilot.hit_radius:
			Combat.hurt_player(s)
		if b.t > WARNING + STRIKE:
			bolts.remove_at(i)
