extends SceneTree
## Le gabbie dei prigionieri: una riga «BENE» o «DIFETTO» per regola, uscita 1 se ne resta almeno una.
## godot --headless --path . --script res://tests/collaudo/prova_prigionieri.gd

const DT := 1.0 / 60.0

var _difetti := 0


func _initialize() -> void:
	_vai.call_deferred()


func _vai() -> void:
	for n in range(1, Campaign.STAGE_COUNT + 5):
		if Rescue.CAGES.has(n):
			_quadro(n)
	_regola(not Rescue.CAGES.has(1) and Rescue.of(Campaign.stage(1)) == null, "Al primo quadro non ce ne sono", "")
	_da_lontano()
	_perde_piano()
	print("%s: %d difetti" % ["ERRORI" if _difetti else "TUTTO BENE", _difetti])
	quit(1 if _difetti else 0)


func _regola(vera: bool, testo: String, visto: Variant) -> void:
	_difetti += 0 if vera else 1
	print("%s  %s  [%s]" % ["BENE   " if vera else "DIFETTO", testo, visto])


func _sim(quadro: int, difficolta := &"normal") -> Sim:
	var s := Sim.new(Campaign.pilot(&"vega"))
	s.rng.seed = 5
	s.set_mode(Difficulty.of(difficolta))
	s.terrain_factory = SceneryTerrain.for_stage
	s.start(quadro)
	return s


## Porta la strada a un passo dalla gabbia `i`, senza il copione, e aspetta che entri nello schermo.
func _alla_gabbia(s: Sim, i := 0) -> Captive:
	s.next_cue = s.script_cues.size()
	s.scroll = s.stage_origin + float(Rescue.CAGES[s.stage.number][i]) * s.stage_length - 1.0
	s.rescue._next = i
	var t := 0.0
	while (s.rescue.captives.is_empty() or not s.rescue.captives[-1].seen) and t < 20.0:
		s.lives = s.max_lives
		s.step(DT)
		t += DT
	return s.rescue.captives[-1]


## Insegue la gabbia col dito. Restituisce i secondi fino alla liberazione, -1 se scappa.
func _insegui(s: Sim, c: Captive) -> float:
	var t := 0.0
	while not c.freed and c.y < s.field_h + 60.0 and t < 20.0:
		s.input_target = Vector2(c.x, c.y + 20.0)
		s.lives = s.max_lives
		s.enemy_shots.clear()
		s.step(DT)
		t += DT
	return t if c.freed else -1.0


func _quadro(n: int) -> void:
	var prima := _sim(n)
	var seconda := _sim(n)
	for i in Rescue.CAGES[n].size():
		var s := _sim(n)
		if s.stage.mission != null:
			var at: float = Rescue.CAGES[n][i] * s.stage_length
			var m := s.stage.mission
			# la gabbia resta sullo schermo circa 800 unità di strada
			_regola(at + 800.0 < m.start or at > m.start + m.length, "Quadro %d: la gabbia %d non cade nella missione" % [n, i + 1], int(at))
		var liberati: Array[Captive] = []
		s.prisoners_freed.connect(func(c: Captive) -> void: liberati.append(c))
		var c := _alla_gabbia(s, i)
		_regola(c.x > 40.0 and c.x < K.W - 40.0, "Quadro %d: la gabbia %d sta dentro il campo" % [n, i + 1], "x %d, %s" % [c.x, "zattera" if c.afloat else "a terra"])
		var punti := s.points
		var t := _insegui(s, c)
		_regola(t > 0.0 and t < 5.0 and liberati == [c], "Quadro %d: inseguendola si libera una volta" % n, "%.1f s" % t)
		_regola(s.points - punti >= Rescue.REWARD * s.level, "Quadro %d: i punti arrivano" % n, s.points - punti)
	var a := _alla_gabbia(prima)
	var b := _alla_gabbia(seconda)
	_regola(is_equal_approx(a.x, b.x) and is_equal_approx(a.wy, b.wy), "Quadro %d: stesso posto a ogni partita" % n, a.x)


func _da_lontano() -> void:
	var s := _sim(2)
	var persi: Array[Captive] = []
	s.prisoners_lost.connect(func(c: Captive) -> void: persi.append(c))
	var c := _alla_gabbia(s)
	var lato := 30.0 if c.x > K.W / 2.0 else K.W - 30.0
	while s.rescue.captives.has(c):
		s.input_target = Vector2(lato, 100.0)
		s.lives = s.max_lives
		if c.y < 250.0:
			s.input_target.y = s.field_h
		s.step(DT)
	_regola(not c.freed and persi == [c], "Da lontano non si apre, e uscendo è persa", c.charge)


func _perde_piano() -> void:
	var s := _sim(2)
	var c := _alla_gabbia(s)
	while c.y < 200.0:
		s.lives = s.max_lives
		s.step(DT)
	c.charge = 0.5
	s.input_target = Vector2.INF
	s.player.x = 20.0 if c.x > K.W / 2.0 else K.W - 20.0
	for i in 60:
		s.step(DT)
	_regola(c.charge > 0.1 and c.charge < 0.45, "Allontanandosi il cerchio cala piano", "%.2f" % c.charge)
