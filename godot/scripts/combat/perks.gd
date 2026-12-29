class_name Perks
extends RefCounted
## Le abilità dei piloti che agiscono da sole in volo. Quanto valgono sta nella scheda (`PilotData`): 0 vuol dire che il pilota non ce l'ha.
## Ognuno ne ha al massimo una che si ricarica, e la carica è `Sim.perk_t`. Le abilità che cambiano solo un numero (bombe, scudi, calamita,
## combo) non passano di qui.


## Fin dove un colpo nemico conta come sfiorato, quanto scalda ogni volta e quanto dura il calore, in secondi.
const NEAR := 15.0
const HEAT := 0.14
const COOL := 5.0


static func step(s: Sim, dt: float) -> void:
	Combat.step_echo(s, dt)
	if s.phase == Sim.Phase.CLEAR:
		return
	var p := s.pilot
	if p.regen > 0.0:
		if s.lives >= _full(s):
			s.perk_t = 0.0
			return
		s.perk_t += dt
		if s.perk_t >= p.regen:
			s.perk_t = 0.0
			s.lives += 1
			_tell(s, "REGROWTH +1")
	elif p.phase_shift > 0.0 and s.perk_t < p.phase_shift:
		s.perk_t += dt
		if s.perk_t >= p.phase_shift:
			s.pop(s.player.x, s.player.y - 34.0, "PHASE READY", p.accent, 13, 0.8)
	elif p.rocket_reload > 0.0:
		if s.missile_stock >= p.start_missiles:
			s.perk_t = 0.0
			return
		s.perk_t += dt
		if s.perk_t >= p.rocket_reload:
			s.perk_t = 0.0
			s.missile_stock += 1
			_tell(s, "ROCKETS READY")
	elif p.graze > 0.0:
		s.perk_t = maxf(0.0, s.perk_t - dt / COOL)


## Un colpo sta per ferire l'aereo: vero se gli passa attraverso.
static func dodge(s: Sim) -> bool:
	if s.pilot.phase_shift <= 0.0 or s.perk_t < s.pilot.phase_shift:
		return false
	s.perk_t = 0.0
	s.inv = 1.2
	_tell(s, "PHASE SHIFT")
	return true


## Un colpo nemico è passato a tanta distanza dall'aereo.
static func brush(s: Sim, b: Shot, gap: float) -> void:
	if s.pilot.graze <= 0.0 or b.grazed or gap > NEAR:
		return
	b.grazed = true
	var before := s.perk_t
	s.perk_t = minf(1.0, s.perk_t + HEAT)
	if before < 1.0 and s.perk_t >= 1.0:
		_tell(s, "DAREDEVIL!")


## Di quanto si moltiplica la cadenza in questo momento.
static func tempo(s: Sim) -> float:
	return 1.0 + s.pilot.graze * s.perk_t if s.pilot.graze > 0.0 else 1.0


static func hurt(s: Sim) -> void:
	if s.pilot.regen > 0.0 or s.pilot.graze > 0.0:
		s.perk_t = 0.0


## Da 0 a 1 quanto è carica l'abilità, o -1 se non c'è niente da mostrare.
static func charge(s: Sim) -> float:
	if not s.playing:
		return -1.0
	if s.pilot.regen > 0.0:
		return s.perk_t / s.pilot.regen if s.lives < _full(s) else -1.0
	if s.pilot.phase_shift > 0.0:
		return s.perk_t / s.pilot.phase_shift
	if s.pilot.rocket_reload > 0.0:
		return s.perk_t / s.pilot.rocket_reload if s.missile_stock < s.pilot.start_missiles else -1.0
	if s.pilot.graze > 0.0:
		return s.perk_t if s.perk_t > 0.0 else -1.0
	return -1.0


## La corazza di partenza: i bonus la portano oltre, la ricrescita no.
static func _full(s: Sim) -> int:
	return s.pilot.armor + s.mode.armor


static func _tell(s: Sim, text: String) -> void:
	s.pop(s.player.x, s.player.y - 34.0, text, s.pilot.accent, 14, 1.0)
	s.perk_used.emit()
