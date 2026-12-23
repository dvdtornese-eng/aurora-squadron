class_name Sortie
extends RefCounted
## Un volo della campagna lunga: conta gli obiettivi, decide quando è vinto o perso e fa il gran finale.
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
## Il carico dei voli con regola speciale. Quello che avanza scoppia nel finale ma non vale punti: serve per essere usato.
const LOAD_BOMBS := 8
const LOAD_MISSILES := 24
## Secondi per leggere l'esito prima degli scoppi, tra uno scoppio e l'altro, e alla fine per guardare le stelle.
const READ_TIME := 1.1
const BOMB_EVERY := 0.55
const MISSILE_EVERY := 0.16
const LAST_LOOK := 1.7
const LOST_TIME := 2.8

var id: int
var goal: Sorties.Plan
var state := State.FLYING
var _wait := READ_TIME
var _alarm_at := 0.0
var _over_at := 0.0
## Durante la lezione di volo non si conta niente.
var _lesson := false


func _init(number: int) -> void:
	id = number
	goal = Sorties.goal(number)


## Da chiamare una volta, prima di decollare. La partita non va legata ai suoi stessi segnali: non se ne andrebbe più dalla memoria.
func watch(s: Sim) -> void:
	_lesson = s.tutorial != null
	for t in goal.tasks:
		var add := _count.bind(t)
		match t.kind:
			Sorties.Goal.SQUADS: s.group_destroyed.connect(func(last: Enemy) -> void: if last.form != null: add.call())
			Sorties.Goal.COINS: s.coin_picked.connect(add.unbind(1))
			Sorties.Goal.DOWN: s.enemy_destroyed.connect(func(e: Enemy) -> void: if e.id == t.what: add.call())
			Sorties.Goal.ROCKS: s.enemy_destroyed.connect(func(e: Enemy) -> void: if e.kind == Enemy.Kind.ROCK: add.call())
			Sorties.Goal.ANY: s.enemy_destroyed.connect(add.unbind(1))
			Sorties.Goal.PRISONERS: s.prisoners_freed.connect(add.unbind(1))
			Sorties.Goal.BOSS: s.boss_destroyed.connect(add.unbind(1))


## La regola speciale: che cosa si ha di più al decollo.
func equip(s: Sim) -> void:
	match goal.rule:
		&"guns":
			s.boost = K.MAX_GUN - 1
			s.boost_t = INF
		&"bombs":
			s.bombs = LOAD_BOMBS
		&"missiles":
			s.missile_stock = LOAD_MISSILES


func _count(t: Sorties.Task) -> void:
	if state == State.FLYING and not _lesson:
		t.done = mini(t.done + 1, t.amount)


func left() -> int:
	return goal.left()


func missing() -> String:
	return goal.missing()


## Mancava meno di un quinto: chi ci è andato vicino deve saperlo.
func is_close() -> bool:
	return state != State.WON and goal.tasks.all(func(t: Sorties.Task) -> bool: return t.left() <= t.amount * 0.2)


func step(s: Sim) -> void:
	if s.phase == Sim.Phase.WARN and _alarm_at == 0.0:
		_alarm_at = s.time
	_lesson = s.tutorial != null
	if state != State.FLYING or _lesson:
		return
	for t in goal.tasks:
		match t.kind:
			Sorties.Goal.COMBO:
				t.done = clampi(s.combo, t.done, t.amount)
			Sorties.Goal.ESCORT, Sorties.Goal.DEFEND:
				if s.mission.state == Mission.State.WAITING:
					continue
				if s.mission.saved() < t.amount:      # non ne restano abbastanza: inutile andare avanti
					fall_short(s)
					return
				if s.mission.state == Mission.State.OVER:
					t.done = t.amount
	if left() == 0:
		win(s)


func win(s: Sim) -> void:
	state = State.WON
	var spared := (1.0 - s.progress()) * s.stage.seconds if not s.stage.has_boss() else BOSS_TIME - (s.time - _alarm_at)
	s.enemy_shots.clear()
	s.set_phase(Sim.Phase.CLEAR)
	s.add_points(maxf(0.0, spared) * ROAD_POINTS + s.lives * ARMOR_POINTS)
	s.show_banner("OBJECTIVE COMPLETE", goal.title, READ_TIME)


## La strada è finita. Chi doveva solo arrivarci ha vinto; una missione che sta finendo si aspetta.
func reach_end(s: Sim) -> void:
	for t in goal.tasks:
		if t.kind == Sorties.Goal.END:
			t.done = 1
	if left() == 0:
		win(s)
	elif s.mission == null or s.mission.state == Mission.State.OVER:
		fall_short(s)


func fall_short(s: Sim) -> void:
	state = State.LOST
	s.enemy_shots.clear()
	s.set_phase(Sim.Phase.CLEAR)
	s.show_banner(lost_title(), missing(), LOST_TIME)


## Perché si torna a casa: finita la strada, o perso chi si doveva salvare.
func lost_title() -> String:
	return "MISSION FAILED" if goal.has(Sorties.Goal.ESCORT) or goal.has(Sorties.Goal.DEFEND) else "OUT OF FUEL"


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
		if goal.rule == &"bombs":      # quelle regalate non valgono punti: due scoppi per chiudere in bellezza bastano
			s.bombs = mini(s.bombs, 1)
			s.bomb_dropped.emit(at)
		else:
			Combat.blast(s, at, 1.0)
			_pay(s, at, BOMB_POINTS)
	elif s.missile_stock > 0:
		s.missile_stock -= 1
		_wait = MISSILE_EVERY
		s.explosion.emit(at, 1.1, Sim.Blast.MISSILE)
		if goal.rule == &"missiles":
			s.missile_stock = mini(s.missile_stock, 5)
		else:
			_pay(s, at, MISSILE_POINTS)
	elif _over_at == 0.0:
		_over_at = s.phase_t
	return _over_at > 0.0 and s.phase_t > _over_at + LAST_LOOK


func _pay(s: Sim, at: Vector2, points: int) -> void:
	s.pop(at.x, at.y, "+" + K.fmt_int(s.add_points(points)), Color("ffd36b"), 18, 0.9)


## I punti che contano per le stelle: senza il moltiplicatore della difficoltà, altrimenti in facile la terza non si prenderebbe mai.
func worth(s: Sim) -> float:
	return (s.stage_points() - s.scenery_points) / s.mode.score


## Quante soglie dei punti sono già passate, anche a volo in corso.
func marks(s: Sim) -> int:
	return goal.stars.filter(func(points: int) -> bool: return worth(s) >= points).size()


## Le stelle di un volo vinto; perso, nessuna.
func stars(s: Sim) -> int:
	return 1 + marks(s) if state == State.WON else 0
