class_name Wingman
extends RefCounted
## Il secondo giocatore: un aereo in più nella stessa partita, guidato da un altro telefono.
## Ha le sue tre vite e non tocca quelle del primo: quando le finisce esce dal campo e dopo poco rientra. Spara da solo,
## con l'arma del primo ma meno forte. Senza secondo giocatore `Sim.mate` è nullo e la partita è quella di sempre.
## Raccoglie monete, bonus, armi e prigionieri come il primo: potenziamenti, bombe, missili e carica sono in comune, l'arma,
## la vita e lo scudo vanno a chi li prende. Ha i suoi tasti bomba, missili e speciale, che partono dal suo aereo.
## Bersagli dei nemici, urti coi boss e primati restano del primo giocatore.

const LIVES := 3
const BACK_AFTER := 6.0
const DAMAGE := 0.6
const SIDE := 62.0


static func join(s: Sim) -> void:
	if s.mate != null:
		return
	s.mate = Player.new()
	s.had_mate = true
	_enter(s)


static func leave(s: Sim) -> void:
	s.mate = null
	s.mate_goal = Vector2.INF
	s.mate_shield = 0.0
	_drop(s)


## Rientra accanto al primo aereo, dalla parte dove c'è più posto.
static func _enter(s: Sim) -> void:
	var side := SIDE if s.player.x < K.W / 2.0 else -SIDE
	s.mate.x = s.player.x + side
	s.mate.y = s.field_h - 110.0
	s.mate.bank = 0.0
	s.mate.dead = false
	s.mate_lives = LIVES
	s.mate_inv = 2.5
	s.mate_back_t = 0.0
	s.mate_shield = 0.0
	s.mate_goal = Vector2.INF


## Il dito del secondo giocatore ha fatto `step` unità di campo: l'aereo va dove lo porta.
static func drag(s: Sim, step: Vector2) -> void:
	if not flying(s) or step == Vector2.ZERO:
		return
	var from := s.mate_goal if s.mate_goal.is_finite() else Vector2(s.mate.x, s.mate.y)
	s.mate_goal = (from + step).clamp(Vector2(Player.MARGIN, Player.TOP), Vector2(K.W - Player.MARGIN, s.field_h - Player.BOTTOM))


static func bomb(s: Sim) -> bool:
	return flying(s) and Combat.use_bomb(s, true)


static func missiles(s: Sim) -> bool:
	return flying(s) and Combat.use_missiles(s, true)


static func special(s: Sim) -> bool:
	return flying(s) and Specials.use(s, true)


## Se il suo aereo esce, quello che era suo finisce con lui: arma, mossa speciale e salva non passano al primo.
static func _drop(s: Sim) -> void:
	if s.special_by_mate:
		Specials.stop(s)
		s.special_by_mate = false
	if s.salvo_by_mate:
		s.salvo_left = 0
		s.salvo_by_mate = false
	if s.weapon_by_mate:
		Arsenal.drop_weapon(s)
		s.weapon_by_mate = false


static func flying(s: Sim) -> bool:
	return s.mate != null and not s.mate.dead and not (s.duo != null and s.duo.down[Duo.TWO])


## Un quadro nuovo: di nuovo al suo posto, con tutte le vite.
static func new_stage(s: Sim) -> void:
	if s.mate != null:
		_enter(s)


static func step(s: Sim, dt: float) -> void:
	if s.mate == null or s.duo != null and s.duo.down[Duo.TWO]:
		return
	if s.mate.dead:
		s.mate_back_t -= dt
		if s.mate_back_t <= 0.0:
			_enter(s)
		return
	s.mate_inv = maxf(0.0, s.mate_inv - dt)
	s.mate_shield = maxf(0.0, s.mate_shield - dt)
	s.mate.move(dt, Vector2.ZERO, s.mate_goal, s.pilot.speed, s.field_h)
	s.mate_gun_cd -= dt
	var share := DAMAGE if s.duo == null else s.duo.guns(Duo.TWO)
	if share <= 0.0:
		s.mate_gun_cd = maxf(s.mate_gun_cd, 0.0)
		return
	if s.mate_gun_cd <= 0.0 and s.phase != Sim.Phase.CLEAR and not Arsenal.replaces_gun(s, true):
		var gun := s.gun_level()
		s.mate_gun_cd = maxf(s.mate_gun_cd, -dt) + (0.13 if gun >= 5 else 0.16 if gun >= 3 else 0.19) / s.pilot.fire_rate
		for b in s.gun.burst(s.mate.x, s.mate.y - 20.0, gun, s.pilot.damage * share):
			b.by = 1
			s.player_shots.append(b)
		s.mate_fired.emit()


## Vero se qualcosa di raggio `r` in quel punto lo sta toccando e lo può ferire.
static func touched(s: Sim, at: Vector2, r: float) -> bool:
	return flying(s) and s.mate_inv <= 0.0 and at.distance_to(Vector2(s.mate.x, s.mate.y)) < r


static func hurt(s: Sim) -> void:
	if not flying(s) or s.mate_inv > 0.0 or s.phase == Sim.Phase.CLEAR:
		return
	if s.mate_shield > 0.0:
		s.mate_shield = 0.0
		s.mate_inv = 1.0
		s.mate_hurt.emit(Vector2(s.mate.x, s.mate.y))
		return
	s.mate_lives -= 1
	s.mate_inv = 2.2
	if s.duo != null and s.mate_lives <= 0:      # nelle partite per due resta in campo, nella bolla
		_drop(s)
		if not s.duo.fall(s, Duo.TWO):
			s.lose()
	elif s.mate_lives <= 0:
		s.mate.dead = true
		_drop(s)
		s.mate_back_t = BACK_AFTER
		s.mate_downed.emit(Vector2(s.mate.x, s.mate.y))
	else:
		s.mate_hurt.emit(Vector2(s.mate.x, s.mate.y))
