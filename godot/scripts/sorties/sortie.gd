class_name Sortie
extends RefCounted
## Un quadro della campagna in volo: conta gli ordini e i colpi presi, decide quando è vinto o perso e fa il gran finale.
## Si vola sempre fino in fondo: un ordine finito in anticipo vale punti e la sua stella, non chiude il quadro.
##   prima stella    arrivare in fondo: vivi, con il boss abbattuto o con chi si doveva salvare
##   seconda stella  tutti gli ordini
##   terza stella    pochi colpi presi

enum State { FLYING, WON, LOST }

const STARS := 3
## Punti per un ordine finito, per ogni colpo che l'aereo regge ancora, bomba e missile rimasti. L'ordine vale di più nei quadri duri.
const ORDER_POINTS := 1500
const ARMOR_POINTS := 400
const BOMB_POINTS := 400
const MISSILE_POINTS := 120
## Secondi per leggere l'esito prima degli scoppi, tra uno scoppio e l'altro, e alla fine per guardare le stelle.
const READ_TIME := 1.1
const BOMB_EVERY := 0.55
const MISSILE_EVERY := 0.16
const LAST_LOOK := 2.2
const LOST_TIME := 2.8

var id: int
var goal: Sorties.Plan
var state := State.FLYING
## La scritta di vittoria.
var cheer := "MISSION COMPLETE"
var _wait := READ_TIME
var _over_at := 0.0
## Ordini di cui si è già detto che sono finiti.
var _told := 0
## Durante la lezione di volo non si conta niente.
var _lesson := false


func _init(number: int) -> void:
	id = number
	goal = Sorties.goal(number)


## Da chiamare una volta, prima di decollare. La partita non va legata ai suoi stessi segnali: non se ne andrebbe più dalla memoria.
func watch(s: Sim) -> void:
	_lesson = s.tutorial != null
	for t: Sorties.Task in goal.orders + [goal.main]:
		var add := _count.bind(t)
		match t.kind:
			Sorties.Goal.SQUADS: s.group_destroyed.connect(func(last: Enemy) -> void: if last.form != null: add.call())
			Sorties.Goal.COINS: s.coin_picked.connect(add.unbind(1))
			Sorties.Goal.DOWN: s.enemy_destroyed.connect(func(e: Enemy) -> void: if e.id == t.what: add.call())
			Sorties.Goal.ROCKS: s.enemy_destroyed.connect(func(e: Enemy) -> void: if e.kind == Enemy.Kind.ROCK: add.call())
			Sorties.Goal.ACE: s.ace_left.connect(func(_e: Enemy, down: bool) -> void: if down: add.call())
			Sorties.Goal.PRISONERS: s.prisoners_freed.connect(add.unbind(1))
			Sorties.Goal.BOSS: s.boss_destroyed.connect(add.unbind(1))


func _count(t: Sorties.Task) -> void:
	if state == State.FLYING and not _lesson:
		t.done = mini(t.done + 1, t.amount)


## Perso con poca strada ancora da fare: chi ci è andato vicino deve saperlo.
func is_close(s: Sim) -> bool:
	return state != State.WON and s.progress() > 0.8


func step(s: Sim) -> void:
	_lesson = s.tutorial != null
	if state != State.FLYING or _lesson:
		return
	for t in goal.orders:
		if t.kind == Sorties.Goal.COMBO:
			t.done = clampi(s.combo, t.done, t.amount)
	_tell_orders(s)
	match goal.main.kind:
		Sorties.Goal.ESCORT, Sorties.Goal.DEFEND:
			if s.mission.state == Mission.State.WAITING:
				return
			if s.mission.saved() < goal.main.amount and goal.main.done == 0:      # non ne restano abbastanza: inutile andare avanti
				fall_short(s)
			elif s.mission.state == Mission.State.OVER:
				goal.main.done = goal.main.amount
		Sorties.Goal.BOSS:
			if goal.main.left() == 0:
				win(s)


## Finito un ordine lo si dice, e vale subito i suoi punti. Il volo continua.
func _tell_orders(s: Sim) -> void:
	var finished := goal.orders.filter(func(t: Sorties.Task) -> bool: return t.left() == 0)
	if finished.size() <= _told:
		return
	_told = finished.size()
	var points := s.add_points(ORDER_POINTS * (1.0 + s.level * 0.2))
	s.pop(s.player.x, s.player.y - 44.0, "+" + K.fmt_int(points), Color("ffd36b"), 18, 1.2)
	s.say("ALL ORDERS DONE" if _told == goal.orders.size() else "ORDER DONE", 1.8)
	s.order_done.emit()


func win(s: Sim) -> void:
	state = State.WON
	s.enemy_shots.clear()
	s.foe.clear()
	s.set_phase(Sim.Phase.CLEAR)
	s.add_points(s.lives * ARMOR_POINTS)
	s.show_banner(cheer, goal.name, READ_TIME)


## La strada è finita. Una missione che sta finendo si aspetta.
func reach_end(s: Sim) -> void:
	if goal.main.kind == Sorties.Goal.END:
		goal.main.done = 1
	if goal.main.left() == 0:
		win(s)
	elif s.mission == null or s.mission.state == Mission.State.OVER:
		fall_short(s)


func fall_short(s: Sim) -> void:
	state = State.LOST
	s.enemy_shots.clear()
	s.foe.clear()
	s.set_phase(Sim.Phase.CLEAR)
	s.show_banner(lost_title(), why_lost(), LOST_TIME)


func lost_title() -> String:
	return "MISSION FAILED"


func why_lost() -> String:
	match goal.main.kind:
		Sorties.Goal.ESCORT when state == State.LOST: return "CONVOY LOST"
		Sorties.Goal.DEFEND when state == State.LOST: return "BASE LOST"
	return "SHOT DOWN"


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


## I punti che si confrontano con il primato del quadro: senza il moltiplicatore della difficoltà.
func worth(s: Sim) -> float:
	return (s.stage_points() - s.scenery_points) / s.mode.score


func ace_name(_e: Enemy = null) -> String:
	return Sorties.row(id).get("ace", "ACE")


## Quali stelle sono prese, o lo sarebbero arrivando in fondo adesso.
func marks(s: Sim) -> Array[bool]:
	return [state == State.WON, goal.orders_done(), s.hits <= goal.hits]


## Le stelle di un quadro vinto; perso, nessuna.
func stars(s: Sim) -> int:
	return marks(s).count(true) if state == State.WON else 0
