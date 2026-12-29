extends SceneTree
## Capitoli, quadri bonus, attori e salvataggi: una riga «BENE» o «DIFETTO» per ogni regola, uscita 1 se ne resta almeno una.
## godot --headless --path . --script res://tests/collaudo/prova_campagna.gd   (pochi secondi; usa un suo file di salvataggio)

const FILE := "user://collaudo_campagna.json"
const DT := 1.0 / 60.0
## Parti senza un interprete nel primo capitolo: le chiede il copione, le fa solo un attore dei capitoli dopo.
const PARTI: Array[StringName] = [&"viper", &"lancer", &"titan", &"ghost", &"reaper", &"hammer", &"tank_heavy"]

var _difetti := 0
var _prove := 0
var _game: Node
var _profile: Node


func _initialize() -> void:
	_vai.call_deferred()


func _vai() -> void:
	_game = root.get_node("Game")
	_profile = root.get_node("Profile")
	_profile.everything_open = false      # qui si provano i lucchetti: il gioco in prova li tiene aperti (vedi Profile.everything_open)
	_struttura()
	_bozze()
	Campaign.drafts.clear()
	_ordine()
	_attori()
	_massi()
	_bonus_finito()
	_bonus_caduto()
	_ultimo_bonus()
	_salvataggi()
	await _ripresa_dai_bonus()
	_pulisci()
	print("%s: %d difetti su %d regole" % ["ERRORI" if _difetti else "TUTTO BENE", _difetti, _prove])
	quit(1 if _difetti else 0)


func _regola(vera: bool, testo: String, visto: Variant = "") -> void:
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


func _sim(quadro: int) -> Sim:
	var s := Sim.new(Campaign.pilot(&"vega"))
	s.rng.seed = 5
	s.start(quadro)
	return s


## Porta il quadro alla fine della strada, senza nemici in giro.
func _in_fondo(s: Sim) -> void:
	s.scroll = s.stage_origin + s.stage_length + 1.0
	s.next_cue = s.script_cues.size()
	s.step(DT)


## Fa andare la partita finché il quadro cambia; restituisce il numero di quello nuovo.
func _al_prossimo(s: Sim) -> int:
	var quadro := s.stage.number
	var fino := s.time + 20.0
	while s.stage.number == quadro and s.time < fino and (s.playing or s._swept):
		s.inv = 1.0
		s.step(DT)
	return s.stage.number


func _struttura() -> void:
	var visti: Array[int] = []
	var storti: Array[String] = []
	for c in range(1, Campaign.CHAPTER_COUNT + 1):
		var cap := Campaign.chapter(c)
		if cap.number != c or cap.title == "" or cap.opening == "" or cap.turn_title == "" or cap.turn_text == "":
			storti.append("capitolo %d incompleto" % c)
		for n in cap.stages:
			visti.append(n)
		visti.append(cap.bonus)
	_regola(visti == Campaign.ORDER, "I capitoli contengono tutti i quadri, nell'ordine in cui si volano", visti)
	for n in Campaign.ORDER:
		var q := Campaign.stage(n)
		if q.number != n or q.title.count(" · ") != 1 or q.brief == "" or q.scenery not in SceneryMap.LEVELS:
			storti.append("quadro %d" % n)
		if q.bonus != Campaign.is_bonus(n) or q.has_boss() == q.bonus or q.level() < 1 or q.level() > Campaign.STAGE_COUNT:
			storti.append("quadro %d, boss e grado" % n)
	_regola(storti.is_empty(), "Ogni quadro ha titolo, ordini e scenario; solo i bonus sono senza boss", ", ".join(storti))
	storti.clear()
	for id: StringName in Roster.INFO:
		for role: StringName in Roster.roles(id):
			if role not in PARTI and (not Roster.INFO.has(role) or not Roster.roles(role).is_empty()):
				storti.append("%s: %s" % [id, role])
	_regola(storti.is_empty(), "Gli attori prendono solo parti che esistono", ", ".join(storti))


## Quello che non è ancora pronto non si vola e non si vede: si può pubblicare anche a metà del lavoro.
func _bozze() -> void:
	var saltati := Campaign.drafts.duplicate()
	var volati: Array[int] = [1]
	while Campaign.next_of(volati[-1]) > 0:
		volati.append(Campaign.next_of(volati[-1]))
	_regola(saltati.all(func(n: int) -> bool: return n not in volati) and volati[-1] == Campaign.STAGE_COUNT, "I bonus senza scenario si saltano", volati)
	var fuori: Array[StringName] = []
	for n in Campaign.ORDER:
		for id in Roster.on_stage(Campaign.stage(n)):
			if id in Roster.drafts and id not in fuori:
				fuori.append(id)
	_regola(fuori.is_empty(), "Gli attori non ancora disegnati non compaiono", fuori)


func _ordine() -> void:
	_regola(Campaign.next_of(3) == 12 and Campaign.next_of(12) == 4 and Campaign.next_in_story(3) == 4, "Dopo il capitolo 1 c'è il bonus, poi il capitolo 2")
	_regola(Campaign.next_of(11) == 0 and Campaign.next_of(15) == 0 and Campaign.next_of(20) == 0, "Il quadro 11 chiude la storia")
	_regola(Campaign.chapter_of(9) == 3 and Campaign.chapter_of(15) == 4, "Ogni quadro sa il suo capitolo")


## Un copione di prova con due debutti: da lì in poi la parte cambia faccia, prima no.
func _attori() -> void:
	var bozze := Roster.drafts.duplicate()
	Roster.drafts.clear()
	var q := StageData.new()
	q.number = 4
	q.scenery = &"coral_sea"
	q.screenplay = "jets debut:stinger jets foe:raptor:2 jets debut:spore air:zig"
	var cues := Screenplay.build(q)
	var facce: Array[StringName] = []
	for c in cues:
		if c.action == &"jet" and c.beat != &"patrol":
			facce.append(c.cast.get(&"raptor", &"raptor"))
	var primo := facce.find(&"stinger")
	_regola(primo > 0 and facce.slice(0, primo).all(func(f: StringName) -> bool: return f == &"raptor"), "Prima del debutto la parte la fa ancora quello di prima", facce)
	_regola(facce.slice(primo).count(&"raptor") == 2, "«foe:» chiama per nome chi non è più di scena, e solo in quel momento", facce.slice(primo))
	var s := Sim.new(Campaign.pilot(&"vega"))
	s.start(4)
	s.cast = {&"raptor": &"stinger"}
	Spawner.jet(s, Mulberry.new(3))
	_regola(s.air[-1].id == &"stinger" and s.air[-1].role == &"raptor", "In campo arriva l'attore, che ricorda la sua parte", [s.air[-1].id, s.air[-1].role])
	var cast := Roster.cast_at(Campaign.stage(9))
	_regola(cast[&"raptor"] == &"razor" and cast[&"lancer"] == &"manta" and cast[&"titan"] == &"maw", "Il cast passa da un capitolo all'altro", cast)
	var in_scena := Roster.on_stage(Campaign.stage(9))
	_regola(&"razor" in in_scena and &"foundry" in in_scena and &"raptor" not in in_scena and &"stinger" not in in_scena, "Si preparano solo le immagini di chi è in scena", in_scena)
	var ultimo := Roster.on_stage(Campaign.stage(12))
	_regola(&"stinger" not in ultimo and &"raptor" in ultimo, "Nel bonus del capitolo 1 volano solo i nemici del capitolo 1", ultimo)
	Roster.drafts = bozze


## Nei bonus cadono massi e monete; il masso grande si spezza in due e chi lo rompe guadagna monete.
func _massi() -> void:
	for n in [12, 13, 14, 15]:
		var s := _sim(n)
		var visti := {false: 0, true: 0}
		s.enemy_added.connect(func(e: Enemy) -> void:
			if e.kind == Enemy.Kind.ROCK:
				visti[e.heavy] += 1)
		var monete := 0
		var fuori := 0
		for i in 60 * 40:
			s.inv = 9.0
			var prima := s.coins.size()
			s.step(1.0 / 60.0)
			monete += maxi(0, s.coins.size() - prima)
			for e in s.air:
				if e.kind == Enemy.Kind.ROCK and (e.x < -5.0 or e.x > K.W + 5.0):
					fuori += 1
		_regola(visti[false] >= 12 and visti[true] >= 1 and monete >= 30 and fuori == 0, "Bonus %d: in 40 secondi cadono massi e monete, sempre in campo" % n, [visti, monete, fuori])
	var s := _sim(12)
	s.air.clear()
	s.coins.clear()
	Spawner.rock(s, Mulberry.new(5), true)
	Combat.kill_enemy(s, s.air[0])
	_regola(s.air.size() == 3 and s.air.slice(1).all(func(e: Enemy) -> bool: return e.kind == Enemy.Kind.ROCK and not e.heavy) and s.coins.size() >= 5,
			"Un masso grande si spezza in due e lascia monete", [s.air.size(), s.coins.size()])
	var piani := Campaign.stage(1)
	_regola(Screenplay.build(piani).all(func(c: Screenplay.Cue) -> bool: return c.action != &"rock"), "Nei quadri della storia non cadono massi")


func _bonus_finito() -> void:
	var s := _sim(12)
	_regola(s.stage.number == 12 and s.level == 3 and s.stage.heading() == "BONUS STAGE", "Il bonus è duro come il quadro che chiude il suo capitolo", s.level)
	_regola(s.stage_length < Campaign.stage_length(3) * 0.75, "e più corto", roundi(s.stage_length))
	var finiti: Array[int] = []
	s.stage_cleared.connect(func(n: int) -> void: finiti.append(n))
	var punti := s.points
	_in_fondo(s)
	_regola(s.phase == Sim.Phase.CLEAR and finiti == [12] and s.points > punti, "Senza boss finisce con la strada, e dà il suo premio", [s.phase, finiti, s.points - punti])
	_regola(_al_prossimo(s) == 4 and s.level == 4 and s.playing, "Poi comincia il capitolo 2", s.stage.number)


func _bonus_caduto() -> void:
	var s := _sim(12)
	var finita := []
	s.finished.connect(func(vinta: bool) -> void: finita.append(vinta))
	var vite := s.lives
	var bombe := s.bombs
	s.bombs = 0
	s.coin_count = 30
	s.points = 5000
	s.lives = 0
	s.lose()
	_regola(not s.take_defeat(), "Cadere in un bonus non è una sconfitta")
	_regola(_al_prossimo(s) == 4 and finita.is_empty() and s.playing and not s.player.dead, "si passa al capitolo dopo", [s.stage.number, finita])
	_regola(s.lives == vite and s.bombs == bombe and s.coin_count == 30 and s.points >= 5000, "con la corazza e le armi di prima, e le monete raccolte",
			[s.lives, s.bombs, s.coin_count, s.points])


func _ultimo_bonus() -> void:
	for cade: bool in [true, false]:
		var s := _sim(15)
		var finita := []
		s.finished.connect(func(vinta: bool) -> void: finita.append(vinta))
		if cade:
			s.lives = 0
			s.lose()
		else:
			_in_fondo(s)
		for i in 60 * 12:
			s.step(DT)
		_regola(finita == [not cade], "L'ultimo bonus è un volo a sé: %s" % ("chi cade ha finito" if cade else "in fondo si vince"), finita)


func _salvataggi() -> void:
	_profilo_nuovo()
	_regola(not _profile.is_open(12) and not _profile.is_open(4) and _profile.is_open(1), "All'inizio è aperto solo il primo quadro")
	_profile.reach_stage(4, {"stage": 4, "points": 100})
	_regola(_profile.chapter_done(1) and _profile.is_open(12) and _profile.is_open(4) and not _profile.is_open(13), "Finito il capitolo 1 si aprono il suo bonus e il capitolo 2")
	_profile.reach_stage(11, {"stage": 11, "points": 200})
	_regola(_profile.is_open(14) and not _profile.is_open(15), "Il bonus del capitolo 4 aspetta la vittoria")
	_profile.record_run({"score": 10, "distance": 10, "combo": 1, "won": true, "pilot": "vega", "stage": 11, "coins": 0, "gun": 1, "mode": "normal"})
	_regola(_profile.is_open(15), "e vincendo si apre")
	_profile.record_stage(13, 777)
	_profile.record_stage(20, 5)
	_profile.load_from(FILE)
	_regola(_profile.stage_best.get(13, 0) == 777 and not _profile.stage_best.has(20) and _profile.stage_reached == 11, "Il primato di un bonus resta salvato", _profile.stage_best)


## Uscire durante un bonus: si riprende dal quadro della storia che viene dopo.
func _ripresa_dai_bonus() -> void:
	_profilo_nuovo()
	_game.start(12)
	await process_frame
	_regola(_game.sim.stage.number == 12 and _profile.checkpoint.stage == 4 and _profile.stage_reached == 4, "Entrando nel bonus il capitolo 2 è già raggiunto", _profile.checkpoint)
	_game.to_menu()
	_profile.load_from(FILE)
	_game.resume_checkpoint()
	await process_frame
	_regola(_game.sim.stage.number == 4, "«Continua» porta al capitolo 2", _game.sim.stage.number)
	_game.to_menu()
