extends Node
## Regia della partita (autoload «Game»): stato generale, passaggi tra menu e gioco, simulazione in corso.
## Menu e HUD leggono da qui e chiamano questi comandi; non toccano mai la simulazione direttamente.

signal state_changed(state: State)
## Sta per nascere una partita: chi la disegna si deve far trovare pronto.
signal run_preparing
## Una partita nuova è pronta: `sim` è già quella nuova.
signal run_started
## Partita finita: { score, distance, gun, stage, pilot, combo, coins, mode, boss, won, record }; `boss` è vero se si può ripartire da lì.
## Dalle ondate arrivano anche wave e kills; da un quadro della campagna sortie, stars, new_stars, marks (le tre stelle), orders (com'è andato
## ogni ordine), hits, short (perché è perso), close e stage_points.
signal run_ended(run: Dictionary)
## Tra un capitolo e l'altro c'è una storia da leggere (`Campaign.story`): chi la mostra chiama `end_story` quando ha finito.
signal story_began(pages: Array[Dictionary])

enum State { MENU, PLAY, PAUSE, OVER }

var state := State.MENU
var sim: Sim
var last_run: Dictionary = {}
## Altezza visibile del campo in unità logiche (640..800): la decide lo schermo.
var field_h := K.H
## Monete di questa partita già contate nel profilo.
var _coins_banked := 0
## Punti di questa partita già contati nella carriera, e il grado che si aveva al decollo.
var _score_banked := 0
var _grade_before := 1
## Esperienza presa dall'aereo in questa partita.
var _xp_run := 0
## La riga di questo volo nel registro, se è già finito una volta contro il boss.
var _log_line: Dictionary = {}
## Il quadro dopo il quale la storia è già stata raccontata, e se la si sta ancora leggendo.
var _told_after := 0
var _telling := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_viewport().size_changed.connect(_update_field)
	_update_field()


func _notification(what: int) -> void:
	# Telefonata, altra app, altra finestra o altra scheda del browser.
	if state == State.PLAY and what in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_WM_WINDOW_FOCUS_OUT]:
		pause()


func start(stage: int = 1) -> void:
	_begin(stage, {})


func start_sortie(id: int) -> void:
	_begin(Sorties.place_of(id), {}, id == Sorties.first() and not Profile.tutorial_done, id)


## Il primo quadro della campagna con l'addestramento, anche per chi l'ha già fatto.
func start_training() -> void:
	var id := Sorties.first()
	_begin(Sorties.place_of(id), {}, true, id)


func skip_tutorial() -> void:
	if sim != null:
		sim.skip_tutorial()


## Riparte dall'inizio dell'ultimo quadro raggiunto, o dal suo boss se ci si era arrivati, con quello che si aveva allora.
func resume_checkpoint() -> void:
	var ck := Profile.checkpoint
	_begin(int(ck.get("stage", 1)), ck)


## Ripete dall'inizio il quadro in cui la partita è finita.
func retry_stage() -> void:
	if sim != null and sim.sortie != null:
		var id := sim.sortie.id
		_close_defeat()
		start_sortie(id)
		return
	var ck: Dictionary = sim.checkpoint.duplicate() if sim != null else {}
	ck.erase("boss")
	_close_defeat()
	_begin(int(ck.get("stage", sim.stage.number if sim != null else 1)), ck)


## Ripete solo il boss. Vale come lo stesso volo: nel registro resta una riga sola, la migliore.
func retry_boss() -> void:
	var ck := sim.checkpoint
	_close_defeat()
	var line := _log_line
	await _begin(int(ck.stage), ck)
	_log_line = line


func pause() -> void:
	if state == State.PLAY:
		if sim.tutorial == null:      # dalla pausa si può uscire: quello che si è raccolto fin qui resta
			_bank_coins()
			Profile.save()
		_set_state(State.PAUSE)


func resume() -> void:
	if state == State.PAUSE:
		_set_state(State.PLAY)


func to_menu() -> void:
	_close_defeat()
	_set_state(State.MENU)


## Si esce o si ricomincia mentre l'aereo sta cadendo: la partita vale lo stesso. Quella a ondate vale sempre, perché non si riprende.
func _close_defeat() -> void:
	if sim != null and (sim.take_defeat() or sim.survival != null and state == State.PAUSE):
		_record(false)


func _begin(stage: int, ck: Dictionary, training := not Profile.tutorial_done, sortie := 0) -> void:
	if ExtraPack.missing_for(stage):
		if not await ExtraPack.wait_for(stage):
			return
	run_preparing.emit()
	_told_after = 0
	_telling = false
	var card := Upgrades.fitted(Campaign.pilot(Profile.pilot), Profile.levels(), Profile.setup_of(Profile.pilot))
	card.special_rank = Profile.power_rank(Profile.pilot)
	sim = Sim.new(card)
	sim.field_h = field_h
	sim.set_mode(Difficulty.of(Profile.difficulty))
	_log_line = {}
	if sortie == 0:      # una sortita non sposta la campagna
		sim.stage_started.connect(_on_stage_started)
		sim.stage_cleared.connect(func(n: int) -> void:
			_earn(roundi(Powers.STAGE * sim.mode.xp))
			Profile.record_stage(n, sim.stage_points()))
		sim.mission_ended.connect(func(m: Mission) -> void: Profile.record_mission(sim.stage.number, m.saved()))
		sim.phase_changed.connect(_on_phase_changed)
	sim.tutorial_changed.connect(_on_tutorial_changed)
	sim.finished.connect(_on_finished)
	_coins_banked = int(ck.get("boss", ck).get("coins", 0))
	_score_banked = int(ck.get("boss", ck).get("points", 0))
	_grade_before = Profile.grade()
	_xp_run = 0
	run_started.emit()
	if stage == Survival.STAGE:
		sim.start_survival()
		sim.survival.wave_cleared.connect(_on_wave_cleared)
	elif sortie > 0:
		sim.pace = Profile.pace_offset() if not DuoBook.has(sortie) else Profile.pace_offset(DuoBook.TYPE)
		sim.start_sortie(sortie, training)
	else:
		sim.start(stage, ck, training)
	_set_state(State.PLAY)


func _on_stage_started(n: int) -> void:
	if n > 1 and n != Survival.STAGE:
		save_progress(n, sim.checkpoint)


func _on_phase_changed(phase: Sim.Phase) -> void:
	if phase == Sim.Phase.WARN and sim.survival == null:
		save_progress(sim.stage.number, sim.checkpoint)


## A ondate non si riparte da dove si è arrivati: si salvano solo le monete.
func _on_wave_cleared(_n: int) -> void:
	_earn(roundi(Powers.WAVE * sim.mode.xp))
	_bank_coins()
	Profile.save()


## Il punto di ripresa porta con sé le monete, quindi si contano in quel momento e non di nuovo a fine partita.
## Dai bonus non si riparte: chi esce da lì riprende dal quadro della storia che viene dopo.
func save_progress(n: int, ck: Dictionary) -> void:
	_bank_coins()
	if Campaign.is_bonus(n):
		n = Campaign.next_in_story(n)
		ck = ck.merged({"stage": n}, true)
	if n > 0:
		Profile.reach_stage(n, ck)
	else:
		Profile.save()


## A schermo coperto, tra un quadro e il successivo. Vero finché c'è una storia da leggere; senza interfaccia non si racconta niente.
func tell_story(from: int, to: int) -> bool:
	if _told_after != from:
		_told_after = from
		var pages := Campaign.story(from, to)
		_telling = not pages.is_empty() and story_began.has_connections()
		if _telling:
			save_progress(to, sim.next_checkpoint())      # se si chiude il gioco mentre si legge, si riparte da lì
			story_began.emit(pages)
	return _telling


func end_story() -> void:
	_telling = false


## Monete e punti di carriera fatti dall'ultima volta.
func _bank_coins() -> void:
	Profile.add_career(sim.score - _score_banked)
	_score_banked = maxi(_score_banked, sim.score)
	Profile.add_coins(maxi(0, sim.coin_count - _coins_banked))
	_coins_banked = maxi(_coins_banked, sim.coin_count)


## L'esperienza va all'aereo che sta volando.
func _earn(n: int) -> void:
	_xp_run += Profile.earn_xp(sim.pilot.id, n)


func _on_tutorial_changed(step: StringName) -> void:
	if step == &"":
		Profile.finish_tutorial()


func _on_finished(won: bool) -> void:
	_record(won)
	_set_state(State.OVER)
	run_ended.emit(last_run)


func _record(won: bool) -> void:
	_bank_coins()
	last_run = {
		"score": sim.score, "distance": sim.total_distance(), "gun": sim.gun_level(), "stage": sim.stage.number,
		"pilot": String(sim.pilot.id), "combo": sim.best_combo, "coins": sim.coin_count, "won": won,
		"mode": String(sim.flown_on), "boss": not won and sim.checkpoint.has("boss"), "duo": sim.had_mate,
		"grade_up": Profile.grade() if Profile.grade() > _grade_before else 0,
	}
	if sim.sortie != null:
		var won_with: Dictionary = Profile.sortie_stars if sim.duo == null else Profile.duo_stars
		var got := sim.sortie.stars(sim)
		_earn(Powers.earned(won, got, sim.progress(), won_with.get(sim.sortie.id, 0) >= maxi(1, got), sim.mode.xp))
	last_run.xp = _xp_run
	if sim.survival != null:      # primato a parte: né nel registro della campagna né nella classifica del sito
		last_run.merge(sim.survival.summary(sim), true)
		last_run.record = Profile.record_survival(last_run)
		return
	if sim.sortie != null:
		var stars := sim.sortie.stars(sim)
		var points := roundi(sim.sortie.worth(sim))
		if sim.duo != null:
			_record_duo(won, stars, points)
			return
		var flown := Profile.missions_cleared()
		Profile.learn_pace(Sorties.number(sim.sortie.id), won, Pacer.read(won, sim.hits, sim.pilot.armor, sim.progress()))      # si salva con il quadro
		last_run.merge({"sortie": sim.sortie.id, "stars": stars, "marks": sim.sortie.marks(sim), "hits": sim.hits, "stage_points": points,
			"orders": sim.sortie.goal.orders.map(func(t: Sorties.Task) -> Dictionary: return {"text": t.result(), "done": t.left() == 0}),
			"short": "" if won else sim.sortie.why_lost(), "close": sim.sortie.is_close(sim), "boss": false, "record": won and points > Profile.sortie_best.get(sim.sortie.id, 0), "new_stars": Profile.record_sortie(sim.sortie.id, stars, points)}, true)
		# L'aereo conquistato proprio con questo volo.
		var wings := Garage.unlocked_by(Profile.missions_cleared()) if Profile.missions_cleared() > flown and not Profile.fleet_all and not Profile.everything_open else &""
		last_run.wings = String(wings)
		# Nei primati e nel registro la missione vale con i punti che si leggono nel risultato.
		var line := {"score": points, "sortie": sim.sortie.id}
		for key: String in ["distance", "gun", "stage", "pilot", "combo", "coins", "won", "mode"]:
			line[key] = last_run[key]
		Profile.record_run(line)
		return
	last_run.record = Profile.record_run(last_run, _log_line)
	if _log_line.is_empty() or last_run.score >= _log_line.score:
		_log_line = last_run


## Una partita per due: stelle, primati e passo suoi. Non è una missione della campagna: niente registro, gradi o aerei nuovi.
func _record_duo(won: bool, stars: int, points: int) -> void:
	var d := sim.duo
	Profile.learn_pace(DuoBook.number(d.id) * 5, won, Pacer.read(won, d.falls * 2, sim.pilot.armor, sim.progress()), DuoBook.TYPE)
	last_run.merge({"sortie": d.id, "stars": stars, "marks": d.marks(sim), "hits": d.falls, "stage_points": points,
		"orders": d.goal.orders.map(func(t: Sorties.Task) -> Dictionary: return {"text": t.result(), "done": t.left() == 0}),
		"short": "" if won else d.why_lost(), "close": d.is_close(sim), "boss": false, "record": won and points > Profile.duo_best.get(d.id, 0),
		"new_stars": Profile.record_sortie(d.id, stars, points), "duet": d.report()}, true)


func _set_state(s: State) -> void:
	if s == state:
		return
	state = s
	get_tree().paused = s == State.PAUSE
	state_changed.emit(s)


func _update_field() -> void:
	var size := get_viewport().get_visible_rect().size
	field_h = clampf(size.y / maxf(size.x, 1.0) * K.W, K.H, K.MAX_FIELD_H) if size.x < size.y else K.H
	if sim != null:
		sim.field_h = field_h
