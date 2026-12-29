extends SceneTree
## Regole della partita che il collaudo ha trovato rotte: una riga «BENE» o «DIFETTO» per ognuna, uscita 1 se ne resta almeno una.
## godot --headless --path . --script res://tests/collaudo/regole_partita.gd   (circa 10 secondi; usa un suo file di salvataggio)

const FILE := "user://collaudo_regole.json"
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
	await _continua()
	await _monete()
	await _primato()
	await _ricomincia_cadendo()
	_dissolvenza()
	_finale()
	_cadenza()
	_dito()
	_salvataggio_rovinato()
	_mezzi_fuori_campo()
	_nave_in_secca()
	_pulisci()
	print("%s: %d difetti su %d regole" % ["ERRORI" if _difetti else "TUTTO BENE", _difetti, _prove])
	quit(1 if _difetti else 0)


func _regola(vera: bool, testo: String, visto: String) -> void:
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


func _sim(quadro: int, terreno := false) -> Sim:
	var s := Sim.new(Campaign.pilot(&"vega"))
	s.rng.seed = 5
	if terreno:
		s.terrain_factory = func(st: StageData) -> TerrainMap: return SceneryTerrain.new(SceneryMap.open(st.scenery_id()))
	s.start(quadro)
	return s


func _continua() -> void:
	_profilo_nuovo()
	_profile.stage_reached = 9
	_profile.checkpoint = {"stage": 9, "points": 400000, "distance": 100000.0, "bombs": 3, "missiles": 6, "coins": 500, "combo": 60}
	await _game._begin(3, {})
	_regola(int(_profile.checkpoint.get("stage", 0)) == 9, "Decollare dalla carta da un quadro più basso non cancella «Continue» più avanti",
			"era al 9, ora al %s" % _profile.checkpoint.get("stage", 0))


func _monete() -> void:
	_profilo_nuovo()
	await _game._begin(4, {"stage": 4, "points": 1000, "coins": 100})
	for i in 3:
		_game.sim.lose()
		for k in 90:
			_game.sim.step(DT)
		await _game.retry_stage()
	_regola(_profile.total_coins <= 100, "Le monete non si contano di nuovo a ogni «Fly again»", "100 raccolte, %d in archivio dopo 3 sconfitte" % _profile.total_coins)


func _primato() -> void:
	_profilo_nuovo()
	await _game._begin(2, {"stage": 2, "points": 50000})
	var s: Sim = _game.sim
	s.scroll = s.stage_length + 10.0
	s.next_cue = s.script_cues.size()
	var superato := [false]
	s.stage_cleared.connect(func(_n: int) -> void: superato[0] = true)
	while not superato[0] and s.time < 120.0:
		s.lives = 5
		s.inv = 1.0
		if s.boss != null and s.boss.phase == Boss.Phase.FIGHT:
			BossFight.kill(s, s.boss)
		s.step(DT)
	var salvato: int = _profile.stage_best.get(2, 0)
	_regola(salvato == s.stage_points(), "Il BEST del quadro è il punteggio di quel quadro, premio del boss compreso",
			"salvati %d, fatti %d, entrato con 50000" % [salvato, s.stage_points()])


## RESTART STAGE mentre l'aereo sta cadendo: la partita appena persa va nel registro come le altre.
func _ricomincia_cadendo() -> void:
	_profilo_nuovo()
	await _game._begin(2, {"stage": 2, "points": 50000})
	var prima: int = _profile.runs_played
	_game.sim.lose()
	await _game.retry_stage()
	_regola(_profile.runs_played == prima + 1, "RESTART STAGE durante la caduta registra la partita", "partite %d → %d" % [prima, _profile.runs_played])


## La dissolvenza dopo STAGE CLEAR dura 0,9 s e i caccia lanciati dalla portaerei sono ancora in volo.
func _dissolvenza() -> void:
	var s := _sim(1)
	s.set_phase(Sim.Phase.CLEAR)
	s.fade_dir = 1
	s.fade = 0.4
	s.inv = 0.0
	s.shield = 0.0
	s.lives = 1
	Combat.hurt_player(s)
	while s.level == 1 and s.time < 10.0:
		s.step(DT)
	_regola(not s.player.dead and s.playing, "Colpiti durante la dissolvenza non si comincia il quadro dopo già morti",
			"quadro %d, aereo distrutto: %s" % [s.level, s.player.dead])


func _finale() -> void:
	var s := _sim(Campaign.STAGE_COUNT)
	var esiti := []
	s.finished.connect(func(vinto: bool) -> void: esiti.append(vinto))
	s.set_phase(Sim.Phase.CLEAR)
	s.fade_dir = 1
	s.fade = 0.5
	s.inv = 0.0
	s.shield = 0.0
	s.lives = 1
	Combat.hurt_player(s)
	for i in 240:
		s.step(DT)
	_regola(esiti == [true], "Dopo l'ultimo boss la partita finisce una volta sola, vinta", "esiti %s" % [esiti])


func _cadenza() -> void:
	var colpi := {}
	for fps: int in [30, 60, 144]:
		var s := Sim.new(Campaign.pilot(&"marco"))
		s.boost = 5
		var n := [0]
		s.player_fired.connect(func(_g: int) -> void: n[0] += 1)
		for i in fps * 60:
			Combat.fire_guns(s, 1.0 / fps)
		colpi[fps] = n[0] / 60.0
	_regola(absf(colpi[30] - colpi[144]) < 0.03 * colpi[144], "Il cannone spara uguale a 30, 60 e 144 fotogrammi al secondo",
			"colpi al secondo %.2f, %.2f, %.2f" % [colpi[30], colpi[60], colpi[144]])


## Dito giù, sconfitta, dito alzato, partita nuova: il tocco nuovo non deve portarsi dietro il vecchio.
func _dito() -> void:
	# caricato qui: lo script nomina gli autoload, che non esistono ancora quando si compila questa prova
	var ingresso: Node = (load("res://scripts/gameplay/player_input.gd") as GDScript).new()
	root.add_child(ingresso)
	ingresso.to_field = func(p: Vector2) -> Vector2: return p
	ingresso.sim = _sim(1)
	_manda(ingresso, _tocco(0, Vector2(180, 500), true))
	ingresso.sim.lose()
	_manda(ingresso, _tocco(0, Vector2(40, 500), false))
	ingresso.sim = _sim(1)
	_manda(ingresso, _tocco(1, Vector2(300, 400), true))
	var guida: int = ingresso._finger
	_regola(guida == 1, "Alzato il dito alla sconfitta, nella partita nuova il dito nuovo guida l'aereo", "guida il dito %d invece di 1" % guida)
	# Il dito resta giù mentre si passa al quadro dopo, che rimette l'aereo al centro: da lì si riparte, senza salti.
	var s: Sim = _sim(1)
	ingresso.sim = s
	_manda(ingresso, _tocco(1, Vector2(300, 400), false))
	_manda(ingresso, _tocco(1, Vector2(300, 400), true))
	s.player.x = 40.0
	s.player.y = 300.0
	_manda(ingresso, _tocco(1, Vector2(300, 400), true))
	s._enter_stage(2)
	var mossa := InputEventScreenDrag.new()
	mossa.index = 1
	mossa.position = Vector2(302, 400)
	mossa.relative = Vector2(2, 0)
	_manda(ingresso, mossa)
	var salto := s.input_target.distance_to(Vector2(s.player.x, s.player.y))
	_regola(salto < 5.0, "Con il dito giù al cambio di quadro l'aereo non salta", "salto di %.0f unità per 2 punti di dito" % salto)
	ingresso.free()


## Come fa il motore: prima _input, poi _unhandled_input.
func _manda(ingresso: Node, evento: InputEvent) -> void:
	ingresso._input(evento)
	ingresso._unhandled_input(evento)


func _tocco(indice: int, dove: Vector2, giu: bool) -> InputEventScreenTouch:
	var e := InputEventScreenTouch.new()
	e.index = indice
	e.position = dove
	e.pressed = giu
	return e


func _salvataggio_rovinato() -> void:
	_pulisci()
	var f := FileAccess.open(FILE, FileAccess.WRITE)
	f.store_string('{"version": 1, "pilot": "kofi", "stage_reached": 4, "tutorial_done": true, "checkpoint": {"points": 10}}')
	f.close()
	_profile.load_from(FILE)
	var ck: Dictionary = _profile.checkpoint
	_regola(ck.is_empty() or ck.has("stage"), "Un punto di ripresa senza quadro si scarta: il menu principale lo legge e resta vuoto", "tenuto %s" % ck)


## Ogni mezzo a terra che nasce deve entrare nello schermo prima di sparire: fuori spara senza essere visto né colpito.
func _mezzi_fuori_campo() -> void:
	for quadro: int in [5, 7, 9, 10]:
		var s := _sim(quadro, true)
		var visti := {}
		s.enemy_added.connect(func(e: Enemy) -> void:
			if e.is_ground():
				visti[e] = false)
		while s.phase == Sim.Phase.RUN and s.time < 900.0:
			s.lives = s.max_lives
			s.inv = 2.0
			s.step(1.0 / 30.0)
			for e in s.ground:
				if e.y > -8.0 and e.y < s.field_h + 8.0 and e.x > -8.0 and e.x < K.W + 8.0:
					visti[e] = true
		var mai := {}
		for e: Enemy in visti:
			if not visti[e] and not s.ground.has(e):
				mai[e.id] = mai.get(e.id, 0) + 1
		_regola(mai.is_empty(), "Quadro %d: ogni mezzo a terra passa dallo schermo" % quadro, "mai visti %s su %d" % [mai, visti.size()])


func _nave_in_secca() -> void:
	var s := _sim(5, true)
	var in_secca := {}
	while s.phase == Sim.Phase.RUN and s.time < 60.0:
		s.lives = s.max_lives
		s.inv = 2.0
		s.step(1.0 / 30.0)
		for e in s.ground:
			if e.is_ship() and not e.dead and e.y > 0.0 and e.y < s.field_h and not s.terrain.is_water(e.x, e.wy):
				in_secca[e] = e.id
	_regola(in_secca.is_empty(), "Quadro 5: le navi restano in acqua", "sulla terra %s" % [in_secca.values()])
