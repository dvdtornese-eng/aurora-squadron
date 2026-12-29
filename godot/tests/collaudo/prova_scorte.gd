extends SceneTree
## Le scorte e il polso della campagna: bombe e missili non piovono, il gioco stringe su chi vola senza un graffio e molla chi è stato colpito,
## e chi parte con un aereo più armato del previsto trova nemici un po' più duri. Una riga per regola, uscita 1 se una è rotta.
## godot --headless --path . --script res://tests/collaudo/prova_scorte.gd

const Umano := preload("res://tests/collaudo/pilota_umano.gd")
const DT := 1.0 / 60.0

var _errori := 0


func _initialize() -> void:
	_vai.call_deferred()


func _regola(vera: bool, che: String, valore: Variant = "") -> void:
	_errori += 0 if vera else 1
	print("  ok  " if vera else "  NO  ", che, " (" + str(valore) + ")" if str(valore) != "" else "")


func _sim(id: int, modo: StringName = &"normal") -> Sim:
	var s := Sim.new(Campaign.pilot(&"vega"))
	s.set_mode(Difficulty.of(modo))
	s.terrain_factory = SceneryTerrain.for_stage
	s.start_sortie(id)
	return s


func _vai() -> void:
	_attese()
	_polso()
	_corredo()
	_in_volo()
	print("TUTTO BENE" if _errori == 0 else "ERRORI: %d" % _errori)
	quit(mini(_errori, 1))


## Quante volte su mille esce quel regalo.
func _escono(s: Sim, che: StringName) -> int:
	var quante := 0
	for i in 1000:
		quante += 1 if Loot.pick_kind(s, false, Mulberry.new(i * 7919)) == che else 0
	return quante


func _attese() -> void:
	print("Bombe e missili si fanno aspettare")
	for id in [Sorties.at(3), Sorties.at(45)]:
		var s := _sim(id)
		s.time = 500.0
		s.bombs = 0
		s.missile_stock = 0
		_regola(_escono(s, &"bomb") > 50 and _escono(s, &"msl") > 50, "dopo tanto tempo cadono", id)
		s.add_pickup(&"bomb", 100.0, 100.0)
		s.add_pickup(&"msl", 100.0, 100.0)
		s.time += 5.0
		_regola(_escono(s, &"bomb") == 0 and _escono(s, &"msl") == 0, "cinque secondi dopo l'ultima, nessuna")
		_regola(_escono(s, &"") > 50, "e al loro posto non cade niente")
		s.time += 200.0
		_regola(_escono(s, &"bomb") > 50 and _escono(s, &"msl") > 50, "poi tornano")
		s.missile_stock = s.pilot.max_missiles
		s.bombs = s.pilot.max_bombs
		_regola(_escono(s, &"bomb") == 0 and _escono(s, &"msl") == 0, "a stiva piena non ne cadono altre")
	_regola(Pacer.bombs(11.0) > Pacer.bombs(1.0) and Pacer.racks(11.0) > Pacer.racks(1.0), "più avanti si aspetta di più")
	var pieno := Sim.new(Upgrades.fitted(Campaign.pilot(&"vega"), {&"shield": Upgrades.MAX}))
	pieno.start_sortie(Sorties.at(2))
	pieno.add_pickup(&"shield", 100.0, 100.0)
	pieno.time += pieno.shield_time * 1.9
	_regola(_escono(pieno, &"shield") == 0, "nemmeno lo scudo più lungo copre tutto il volo", pieno.shield_time)
	var duro := _sim(Sorties.at(10), &"ace")
	var dolce := _sim(Sorties.at(10), &"easy")
	_regola(duro.mode.supplies < 1.0 and dolce.mode.supplies > 1.0, "meno scorte su ACE, di più su EASY")
	var onde := Sim.new(Campaign.pilot(&"vega"))
	onde.start_survival()
	onde.add_pickup(&"bomb", 100.0, 100.0)
	_regola(_escono(onde, &"") == 0 and _escono(onde, &"bomb") > 0, "contro gli zombie le scorte sono quelle di sempre")


func _polso() -> void:
	print("Il polso del volo")
	var s := _sim(Sorties.at(20))
	var d := s.director
	for i in 60 * 60:
		d.feel(s, DT)
	_regola(d.edge > 0.9, "un minuto senza un graffio lo porta in cima", snappedf(d.edge, 0.01))
	var stretto := s.edge_fire()
	_regola(stretto > 1.15 and stretto < 1.6, "i nemici sparano più fitto, senza esagerare", snappedf(stretto, 0.01))
	s.inv = 0.0
	s.shield = 0.0
	Combat.hurt_player(s)
	_regola(d.edge < 0.5, "un colpo preso lo fa scendere subito", snappedf(d.edge, 0.01))
	s.lives = 1
	d.feel(s, DT)
	_regola(d.edge == 0.0 and is_equal_approx(s.edge_fire(), 1.0), "all'ultima corazza il gioco molla del tutto")
	var facile := _sim(Sorties.at(20), &"easy")
	var asso := _sim(Sorties.at(20), &"ace")
	for i in 60 * 20:
		facile.director.feel(facile, DT)
		asso.director.feel(asso, DT)
	_regola(facile.director.edge == 0.0, "su EASY non stringe mai")
	s = _sim(Sorties.at(20))
	for i in 60 * 20:
		s.director.feel(s, DT)
	_regola(asso.director.edge > s.director.edge * 1.3, "su ACE stringe prima", [snappedf(asso.director.edge, 0.01), snappedf(s.director.edge, 0.01)])
	var onde := Sim.new(Campaign.pilot(&"vega"))
	onde.start_survival()
	for i in 60 * 60:
		onde.director.feel(onde, DT)
	_regola(onde.director.edge == 0.0, "contro gli zombie non c'entra")


func _corredo() -> void:
	print("Chi è armato più del previsto")
	var tutto := {}
	for che in Upgrades.IDS:
		tutto[che] = Upgrades.MAX
	var pieno := Upgrades.fitted(Campaign.pilot(&"vega"), tutto)
	pieno.special_rank = Powers.MAX
	var nudo := Upgrades.fitted(Campaign.pilot(&"vega"), {})
	_regola(Pacer.lead(pieno, 1) > 1.0, "con tutto montato al primo quadro il grado sale", snappedf(Pacer.lead(pieno, 1), 0.01))
	_regola(Pacer.lead(pieno, 50) < 0.3, "all'ultimo quadro quel corredo è quello giusto", snappedf(Pacer.lead(pieno, 50), 0.01))
	_regola(is_zero_approx(Pacer.lead(nudo, 1)), "chi comincia con l'aereo di serie trova il gioco com'è disegnato")
	_regola(Pacer.lead(nudo, 50) < 0.0 and Pacer.lead(nudo, 50) > -2.5, "chi non compra niente trova un po' di respiro", snappedf(Pacer.lead(nudo, 50), 0.01))
	var prima := _sim(Sorties.at(5))
	var s := Sim.new(pieno)
	s.start_sortie(Sorties.at(5))
	_regola(s.grade > prima.grade, "e si sente nel grado del volo", [snappedf(prima.grade, 0.01), snappedf(s.grade, 0.01)])


func _in_volo() -> void:
	print("Quante ne arrivano davvero, con chi le usa tutte")
	for n in [4, 20, 45]:
		var s := _sim(Sorties.at(n))
		var usate := {"bombe": 0, "missili": 0}
		s.bomb_dropped.connect(func(_at: Vector2) -> void: usate.bombe += 1)
		s.missiles_launched.connect(func() -> void: usate.missili += 1)
		var fine := {"ora": false}
		s.finished.connect(func(_w: bool) -> void: fine.ora = true)
		var u := Umano.new(&"scaltro", 5)
		var t := 0.0
		while not fine.ora and t < 300.0 and s.phase != Sim.Phase.CLEAR:
			u.muovi(s, DT)
			s.step(DT)
			t += DT
		var minuti := maxf(0.5, t / 60.0)
		_regola(usate.bombe <= s.pilot.start_bombs + 2.0 * minuti + 1.0, "bombe, quadro %d" % n, usate.bombe)
		_regola(usate.missili <= s.pilot.start_missiles + 5.0 * minuti + 2.0, "lanci di missili, quadro %d" % n, usate.missili)
