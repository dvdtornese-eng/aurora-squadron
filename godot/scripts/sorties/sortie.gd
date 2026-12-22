class_name Sortie
extends RefCounted
## Una sortita in volo: conta l'obiettivo, decide quando è vinta o persa e fa il gran finale.
## Raggiunto l'obiettivo il volo finisce subito: la strada e la corazza risparmiate, le bombe e i missili rimasti diventano punti,
## e i punti sono le stelle. Se la strada finisce prima, si torna a casa e si sa quanto mancava.

enum State { FLYING, WON, LOST }

## Punti per ogni secondo risparmiato, colpo che l'aereo regge ancora, bomba e missile rimasti.
const ROAD_POINTS := 40.0
const ARMOR_POINTS := 400
const BOMB_POINTS := 400
const MISSILE_POINTS := 120
## I secondi concessi contro un boss, dall'allarme: quelli che avanzano contano come strada risparmiata.
const BOSS_TIME := 90.0
## Secondi per leggere l'esito prima degli scoppi, tra uno scoppio e l'altro, e alla fine per guardare le stelle.
const READ_TIME := 1.1
const BOMB_EVERY := 0.55
const MISSILE_EVERY := 0.16
const LAST_LOOK := 1.7
const LOST_TIME := 2.8

var id: int
var goal: Sorties.Plan
var done := 0
var state := State.FLYING
var _wait := READ_TIME
var _alarm_at := 0.0
var _over_at := 0.0


func _init(number: int) -> void:
	id = number
	goal = Sorties.goal(number)


## Da chiamare una volta, prima di decollare.
func watch(s: Sim) -> void:
	match goal.kind:
		Sorties.Goal.SQUADS: s.group_destroyed.connect(_on_squad)
		Sorties.Goal.COINS: s.coin_picked.connect(_count.unbind(1))
		Sorties.Goal.DOWN, Sorties.Goal.ANY: s.enemy_destroyed.connect(_on_enemy)
		Sorties.Goal.PRISONERS: s.prisoners_freed.connect(_count.unbind(1))
		Sorties.Goal.BOSS: s.boss_destroyed.connect(_count.unbind(1))


func _on_squad(last: Enemy) -> void:
	if last.form != null:
		_count()


func _on_enemy(e: Enemy) -> void:
	if goal.kind == Sorties.Goal.ANY or e.id == goal.what:
		_count()


func _count() -> void:
	if state == State.FLYING:
		done = mini(done + 1, goal.amount)


func left() -> int:
	return goal.amount - done


func step(s: Sim) -> void:
	if s.phase == Sim.Phase.WARN and _alarm_at == 0.0:
		_alarm_at = s.time
	if state == State.FLYING and left() == 0:
		win(s)


func win(s: Sim) -> void:
	state = State.WON
	var spared := (1.0 - s.progress()) * s.stage.seconds if not s.stage.has_boss() else BOSS_TIME - (s.time - _alarm_at)
	s.enemy_shots.clear()
	s.set_phase(Sim.Phase.CLEAR)
	s.add_points(maxf(0.0, spared) * ROAD_POINTS + s.lives * ARMOR_POINTS)
	s.show_banner("OBJECTIVE COMPLETE", goal.title, READ_TIME)


## La strada è finita prima dell'obiettivo.
func fall_short(s: Sim) -> void:
	state = State.LOST
	s.enemy_shots.clear()
	s.set_phase(Sim.Phase.CLEAR)
	s.show_banner("OUT OF FUEL", goal.missing(left()), LOST_TIME)


## Un pezzo di gran finale. Vero quando non c'è altro da vedere.
func finale(s: Sim, dt: float) -> bool:
	if state == State.LOST:
		return s.phase_t > LOST_TIME
	_wait -= dt
	if _wait > 0.0:
		return false
	var at := Vector2(s.rng.randf_range(0.18, 0.82) * K.W, s.rng.randf_range(0.2, 0.62) * s.field_h)
	if s.bombs > 0:
		s.bombs -= 1
		_wait = BOMB_EVERY
		Combat.blast(s, at, 1.0)
		_pay(s, at, BOMB_POINTS)
	elif s.missile_stock > 0:
		s.missile_stock -= 1
		_wait = MISSILE_EVERY
		s.explosion.emit(at, 1.1, Sim.Blast.MISSILE)
		_pay(s, at, MISSILE_POINTS)
	elif _over_at == 0.0:
		_over_at = s.phase_t
	return _over_at > 0.0 and s.phase_t > _over_at + LAST_LOOK


func _pay(s: Sim, at: Vector2, points: int) -> void:
	s.pop(at.x, at.y, "+" + K.fmt_int(s.add_points(points)), Color("ffd36b"), 18, 0.9)


## I punti che contano per le stelle: senza il moltiplicatore della difficoltà, altrimenti in facile la terza non si prenderebbe mai.
func worth(s: Sim) -> float:
	return s.stage_points() / s.mode.score


## Quante soglie dei punti sono già passate, anche a volo in corso.
func marks(s: Sim) -> int:
	return goal.stars.filter(func(points: int) -> bool: return worth(s) >= points).size()


## Le stelle di una sortita vinta; persa, nessuna.
func stars(s: Sim) -> int:
	return 1 + marks(s) if state == State.WON else 0
