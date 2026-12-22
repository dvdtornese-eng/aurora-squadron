extends SceneTree
## Le tre difficoltà e la ripartenza dal boss: una riga «BENE» o «DIFETTO» per ogni regola, uscita 1 se ne resta almeno una.
## godot --headless --path . --script res://tests/collaudo/difficolta_e_ripresa.gd   (pochi secondi; usa un suo file di salvataggio)

const FILE := "user://collaudo_difficolta.json"
const DT := 1.0 / 60.0

var _difetti := 0
var _prove := 0
var _game: Node
var _profile: Node


func _initialize() -> void:
	_vai.call_deferred()


func _vai() -> void:
	_game = root.get_node("Game")
	_profile = root.get_node("Profile")
	_ritmo()
	_boss()
	_vite()
	_punti()
	_salvataggi_vecchi()
	await _scelta()
	await _ripresa()
	await _ripresa_dopo_chiusura()
	await _premio()
	await _da_capo()
	await _registro()
	await _monete()
	_pulisci()
	print("%s: %d difetti su %d regole" % ["ERRORI" if _difetti else "TUTTO BENE", _difetti, _prove])
	quit(1 if _difetti else 0)


func _regola(vera: bool, testo: String, visto: Variant) -> void:
	_prove += 1
	_difetti += 0 if vera else 1
	print("%s  %s  [%s]" % ["BENE   " if vera else "DIFETTO", testo, visto])


func _pulisci() -> void:
	for fine: String in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(FILE + fine):
			DirAccess.remove_absolute(FILE + fine)


func _profilo_nuovo() -> void:
	_pulisci()
	_profile.load_from(FILE)
	_profile.tutorial_done = true


func _sim(id: StringName, quadro: int, pilota := &"vega") -> Sim:
	var s := Sim.new(Campaign.pilot(pilota))
	s.set_mode(Difficulty.of(id))
	s.rng.seed = 5
	s.start(quadro)
	return s


## Porta la partita in corso all'allarme del boss, senza nemici in giro.
func _al_boss(s: Sim) -> void:
	s.scroll = s.stage_origin + s.stage_length + 1.0
	s.next_cue = s.script_cues.size()
	s.step(DT)


func _batti(s: Sim) -> void:
	var quadro := s.level
	while s.phase != Sim.Phase.CLEAR and s.level == quadro and s.time < 200.0:
		s.lives = s.max_lives
		s.inv = 1.0
		if s.boss != null and s.boss.phase == Boss.Phase.FIGHT:
			BossFight.kill(s, s.boss)
		s.step(DT)


## Fa andare la partita finché il quadro cambia.
func _al_prossimo(s: Sim) -> void:
	var quadro := s.stage.number
	var fino := s.time + 20.0
	while s.stage.number == quadro and s.time < fino:
		s.inv = 1.0
		s.step(DT)


func _perdi(s: Sim) -> void:
	s.step(DT)
	s.lose()
	for i in 90:
		s.step(DT)


# ================= le tre difficoltà =================

func _ritmo() -> void:
	for quadro: int in [1, 11]:
		var colpi := []
		var pause := []
		for id in Difficulty.IDS:
			var s := _sim(id, quadro)
			s.step(DT)
			colpi.append(s.shot_speed)
			pause.append(s.fire_pause)
		var d := Campaign.difficulty_min(quadro)
		_regola(colpi[0] < colpi[1] and colpi[1] < colpi[2] and pause[0] > pause[1] and pause[1] > pause[2],
				"Quadro %d: da facile ad asso i colpi nemici sono più veloci e più fitti" % quadro, "%s, %s" % [colpi, pause])
		_regola(absf(colpi[1] - (90.0 + 95.0 * d)) < 0.5, "Quadro %d: «normale» resta la campagna in crescendo" % quadro, colpi[1])


func _boss() -> void:
	for quadro: int in [1, 2, 3, 6]:
		var vita := []
		var colpo := []
		for id in Difficulty.IDS:
			var s := _sim(id, quadro)
			BossFight.begin(s)
			vita.append(s.boss.max_hp)
			colpo.append(BossBrain.shot_speed(s.boss))
			if s.boss.sum_parts:
				_regola(is_equal_approx(s.boss.parts[0].max_hp + s.boss.parts[1].max_hp, s.boss.max_hp), "La barra della coppia d'assi è la somma dei due", s.boss.max_hp)
		_regola(vita[0] < vita[1] and vita[1] < vita[2] and colpo[0] < colpo[1] and colpo[1] < colpo[2],
				"Quadro %d: da facile ad asso il boss resiste di più e tira più forte" % quadro, "%s, %s" % [vita, colpo])
	var in_volo := []
	for id in Difficulty.IDS:
		var s := _sim(id, 4)
		var n := 0
		BossFight.begin(s)
		s.set_phase(Sim.Phase.BOSS)
		while s.boss.t < 25.0:
			s.inv = 1.0
			s.step(DT)
			n += s.enemy_shots.filter(func(b: Shot) -> bool: return b.boss).size()
			s.enemy_shots.clear()
		in_volo.append(n)
	_regola(in_volo[0] < in_volo[1] and in_volo[1] < in_volo[2], "Da facile ad asso il boss spara più spesso", in_volo)


func _vite() -> void:
	var s := _sim(&"easy", 1)
	var n := _sim(&"normal", 1)
	_regola(s.lives > n.lives and s.max_lives - s.lives == n.max_lives - n.lives and n.lives == n.pilot.armor, "Su facile si reggono più colpi", [s.lives, n.lives])


func _punti() -> void:
	var fatti := []
	for id in Difficulty.IDS:
		var s := _sim(id, 1)
		Combat.score(s, 100, 100.0, 100.0)
		fatti.append(s.points)
		_regola(s.pops[-1].text == "+%d" % s.points, "La scritta che sale dice i punti veri (%s)" % id, s.pops[-1].text)
	_regola(fatti[0] < 100 and fatti[1] == 100 and fatti[2] > 100, "Lo stesso abbattimento vale meno su facile e di più su asso", fatti)


# ================= salvataggi =================

func _salvataggi_vecchi() -> void:
	_pulisci()
	var f := FileAccess.open(FILE, FileAccess.WRITE)
	f.store_string('{"version": 2, "pilot": "kofi", "stage_reached": 4, "tutorial_done": true, "best_score": 5000, "stage_best": {"2": 900},' \
			+ '"top_runs": [{"score": 5000, "stage": 4, "pilot": "kofi"}], "checkpoint": {"stage": 4, "points": 1200, "boss": "rovinato"}}')
	f.close()
	_profile.load_from(FILE)
	_regola(_profile.difficulty == &"normal" and _profile.best_score == 5000 and _profile.stage_best[2] == 900 and _profile.top_runs[0].mode == "normal",
			"Un salvataggio di prima si legge tutto e vale «normale»", [_profile.difficulty, _profile.best_score, _profile.top_runs])
	_regola(int(_profile.checkpoint.stage) == 4 and not _profile.checkpoint.has("boss"), "Un punto di ripresa del boss rovinato si scarta, il quadro resta", _profile.checkpoint)


func _scelta() -> void:
	_profilo_nuovo()
	_profile.select_difficulty(&"ace")
	_profile.select_difficulty(&"inventata")
	_profile.load_from(FILE)
	await _game._begin(2, {})
	_regola(_profile.difficulty == &"ace" and _game.sim.mode.id == &"ace", "La difficoltà scelta si salva e vale dal decollo dopo", _game.sim.mode.id)
	await _game._begin(3, {"stage": 3, "points": 100, "mode": "easy"})
	_perdi(_game.sim)
	_regola(_game.last_run.mode == "easy", "Una campagna volata in parte su facile resta segnata come facile", _game.last_run.mode)


# ================= ripartenza dal boss =================

## Una partita arrivata al boss del quadro 3 con punti, armi e monete.
func _verso_il_boss() -> Sim:
	_profilo_nuovo()
	await _game._begin(3, {"stage": 3, "points": 21000, "distance": 9000, "bombs": 2, "missiles": 3, "coins": 40, "combo": 12, "mode": "normal"})
	var s: Sim = _game.sim
	s.points += 8000
	s.coin_count += 25
	s.missile_stock = 5
	s.boost = 3
	s.boost_t = 9.0
	_al_boss(s)
	return s


func _ripresa() -> void:
	var s := await _verso_il_boss()
	var strada := s.total_distance()
	_perdi(s)
	_regola(_game.last_run.boss, "Chi cade contro il boss può ripartire da lì", _game.last_run)
	await _game.retry_boss()
	var r: Sim = _game.sim
	_regola(r != s and r.level == 3 and r.phase == Sim.Phase.WARN and r.next_cue == r.script_cues.size(), "Si riparte dall'allarme del boss, senza rifare il quadro",
			[r.level, r.phase, r.next_cue])
	_regola(r.points == 29000 and r.coin_count == 65 and r.missile_stock == 5 and r.gun_level() == 4 and absi(r.total_distance() - strada) < 5,
			"con punti, monete, armi e strada di quando ci si è arrivati", [r.points, r.coin_count, r.missile_stock, r.gun_level(), r.total_distance(), strada])
	_regola(r.lives == r.max_lives and r.stage_points() == 8000, "corazza al massimo, e i punti del quadro contano anche la strada già fatta", [r.lives, r.stage_points()])
	while r.boss == null and r.time < 10.0:
		r.step(DT)
	_regola(r.boss != null and r.air.is_empty() and r.ground.is_empty(), "e il boss arriva da solo", r.boss)
	_regola(r.boost_t >= r.boost_time, "quando arriva, l'arma potenziata è ancora tutta da usare", r.boost_t)
	_perdi(r)
	await _game.retry_boss()
	_regola(_game.sim.points == 29000 and _game.sim.phase == Sim.Phase.WARN, "quante volte si vuole, sempre dallo stesso punto", _game.sim.points)
	# Con l'arma di base il boss sarebbe un muro: chi ci arriva scarico riceve un aiuto.
	s = await _verso_il_boss()
	s.checkpoint.boss.gun = 1
	_perdi(s)
	await _game.retry_boss()
	_regola(_game.sim.gun_level() == Sim.BOSS_RETRY_GUN and Sim.BOSS_RETRY_GUN == 4, "Chi era senza potenziamenti riparte con un'arma decente", _game.sim.gun_level())


func _ripresa_dopo_chiusura() -> void:
	_perdi(await _verso_il_boss())
	_profile.load_from(FILE)
	await _game.resume_checkpoint()
	_regola(_game.sim.phase == Sim.Phase.WARN and _game.sim.points == 29000, "Anche «Continue», riaperto il gioco, riparte dal boss", [_game.sim.phase, _game.sim.points])
	await _game.retry_stage()
	_perdi(_game.sim)
	_regola(_profile.checkpoint.has("boss") and not _game.last_run.boss, "Rifare il quadro e cadere prima del boss non cancella il boss già raggiunto", _profile.checkpoint)
	_profilo_nuovo()
	await _game._begin(1, {})
	_regola(_profile.checkpoint.is_empty(), "All'inizio del primo quadro non c'è niente da riprendere", _profile.checkpoint)
	_al_boss(_game.sim)
	_regola(_profile.checkpoint.get("stage", 0) == 1 and _profile.checkpoint.has("boss") and _profile.stage_reached == 1, "Al boss del primo quadro sì", _profile.checkpoint)


## Il premio di fine quadro è per chi lo vola tutto: così i primati restano onesti.
func _premio() -> void:
	var s := await _verso_il_boss()
	_batti(s)
	var intero := s.points
	s = await _verso_il_boss()
	_perdi(s)
	await _game.retry_boss()
	var r: Sim = _game.sim
	_batti(r)
	_regola(intero - r.points == 5000 * 3, "Il premio STAGE CLEAR va solo a chi vola il quadro intero", [intero, r.points])
	_regola(r.banner == "STAGE 3 CLEAR" and r.banner_sub == "BOSS DESTROYED", "e la scritta non promette punti che non ci sono", r.banner_sub)
	_al_prossimo(r)
	_regola(r.stage.number == Campaign.next_of(3) and not r.checkpoint.has("boss") and _profile.checkpoint.stage == 4 and not _profile.checkpoint.has("boss"),
			"Battuto il boss si riprende dal quadro dopo", _profile.checkpoint)
	if r.stage.bonus:
		_al_boss(r)      # un bonus finisce con la strada: niente boss
		_al_prossimo(r)
	_regola(r.stage.number == 4 and _profile.checkpoint.stage == 4, "e finito il bonus si vola proprio quello", [r.stage.number, _profile.checkpoint])
	_al_boss(r)
	var prima := r.points
	_batti(r)
	_regola(r.points - prima == 7000 * 4, "e nel quadro dopo il premio torna", r.points - prima)


func _da_capo() -> void:
	_perdi(await _verso_il_boss())
	await _game.retry_stage()
	var r: Sim = _game.sim
	_regola(r.phase == Sim.Phase.RUN and r.points == 21000 and r.progress() == 0.0, "Si può sempre rifare il quadro dall'inizio, con i punti di allora", [r.phase, r.points])
	_perdi(await _verso_il_boss())
	await _game.retry_boss()
	await _game.retry_stage()
	r = _game.sim
	_regola(r.phase == Sim.Phase.RUN and r.points == 21000, "anche dopo essere ripartiti dal boss", [r.phase, r.points])


func _registro() -> void:
	var s := await _verso_il_boss()
	_perdi(s)
	for i in 3:
		await _game.retry_boss()
		_game.sim.points += 100 * (i + 1)
		_perdi(_game.sim)
	_regola(_profile.top_runs.size() == 1 and _profile.runs_played == 1, "Le riprese dal boss sono lo stesso volo: una riga sola nel registro", [_profile.top_runs.size(), _profile.runs_played])
	_regola(_profile.top_runs[0].score == _profile.best_score and _profile.best_score == _game.last_run.score, "e resta il punteggio migliore", _profile.top_runs)
	await _game.retry_boss()
	_perdi(_game.sim)
	_regola(_profile.top_runs.size() == 1 and _profile.top_runs[0].score == _profile.best_score, "anche se l'ultimo tentativo va peggio", _profile.top_runs)
	await _game.retry_stage()
	_perdi(_game.sim)
	_regola(_profile.top_runs.size() == 2 and _profile.runs_played == 2, "Rifare il quadro è un volo nuovo", [_profile.top_runs.size(), _profile.runs_played])


func _monete() -> void:
	var s := await _verso_il_boss()
	for i in 3:
		_perdi(_game.sim)
		await _game.retry_boss()
	_regola(_profile.total_coins == 25, "Le monete raccolte prima del boss si contano una volta sola", "%d in archivio, 25 raccolte" % _profile.total_coins)
