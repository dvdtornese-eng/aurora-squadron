extends SceneTree
## Il secondo giocatore: entra, vola, spara, ha le sue vite, esce; senza di lui la partita non cambia.
## godot --headless --path . --script res://tests/collaudo/prova_due.gd   (pochi secondi)

const DT := 1.0 / 60.0

var _errors := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var s := _sim()
	# Le misure qui sotto sono a sensibilità di fabbrica.
	root.get_node("Settings").sensitivity = 1.0
	# Caricato qui e non per nome: usa gli autoload, che in uno script di prova arrivano dopo.
	var pad: Node = load("res://scripts/services/remote_pad.gd").new()
	var says := [""]
	pad.source = func() -> String: return says[0]
	pad.feed(s)
	_check(s.mate == null, "senza telefono si vola da soli")
	_check(not s.had_mate, "un volo da soli resta un volo da soli")
	says[0] = _line()
	pad.feed(s)
	_check(s.had_mate, "il volo in due si ricorda: non va in classifica")
	_check(s.mate != null and s.mate_lives == Wingman.LIVES, "il telefono collegato fa entrare il secondo aereo")
	var x := s.mate.x
	var x1 := s.player.x
	# Un quarto di schermo di dito verso il centro: l'aereo fa la stessa strada di quello di chi gioca, un quarto di campo.
	var way := 0.25 if x < K.W / 2.0 else -0.25
	says[0] = _line(way)
	pad.feed(s)
	for i in 30:
		s.step(DT)
	_check(absf(s.mate.x - (x + way * K.W)) < 1.0 and is_equal_approx(s.player.x, x1), "il suo dito muove il suo aereo, di quanto si è mosso, e non il primo")
	pad.feed(s)
	for i in 15:
		s.step(DT)
	_check(absf(s.mate.x - (x + way * K.W)) < 1.0, "dito fermo, aereo fermo")
	s.player_shots.clear()
	for i in 15:
		s.step(DT)
	var mine := s.player_shots.filter(func(b: Shot) -> bool: return absf(b.x - s.mate.x) < 30.0).size()
	_check(mine > 0, "spara da solo")
	_commands(s, pad, says, way)
	_collects(s)
	var lives := s.lives
	for i in Wingman.LIVES:
		s.mate_inv = 0.0
		s.add_enemy_shot(s.mate.x, s.mate.y, 0.0, 0.0)
		Combat.resolve_enemy_shots(s)
	_check(s.mate.dead and s.lives == lives and s.playing, "abbattuto lui, il primo non perde niente")
	for i in int((Wingman.BACK_AFTER + 0.5) / DT):
		s.enemy_shots.clear()
		s.step(DT)
	_check(not s.mate.dead and s.mate_lives == Wingman.LIVES, "rientra dopo poco con tutte le vite")
	says[0] = ""
	pad.feed(s)
	_check(s.mate == null, "se il telefono se ne va, il secondo aereo esce")
	# Vinto o perso che sia, il volo in due non parte verso la classifica.
	var board: Node = load("res://scripts/services/squadron_board.gd").new()
	root.add_child(board)
	board.online = true
	board.me = 1
	board.submit({"duo": true, "score": 1, "distance": 1, "stage": 1, "pilot": "", "combo": 0, "gun": 1})
	_check(not board.sending, "il volo in due non va in classifica")
	board.free()
	pad.free()
	print("TUTTO BENE" if _errors == 0 else "ERRORI: %d" % _errors)
	quit(mini(_errors, 1))


## La riga che manda il telefono: strada del dito e tocchi di bomba, missili, speciale e pausa.
func _line(x := 0.0, bomb := 0, missiles := 0, special := 0, pause := 0) -> String:
	return "%f,0,%d,%d,%d,%d" % [x, bomb, missiles, special, pause]


func _commands(s: Sim, pad: Node, says: Array, way: float) -> void:
	var pauses := [0]
	pad.pause_pressed.connect(func() -> void: pauses[0] += 1)
	s.bombs = 2
	s.missile_stock = 2
	s.charge = 1.0
	s.inv = 0.0
	says[0] = _line(way, 1)
	pad.feed(s)
	pad.feed(s)
	_check(s.bombs == 1 and s.mate_inv >= 1.4 and s.inv == 0.0, "il suo tasto bomba lancia una bomba sola, e protegge lui")
	says[0] = _line(way, 1, 1)
	pad.feed(s)
	_check(s.missile_stock == 1 and s.salvo_by_mate, "il suo tasto missili lancia dal suo aereo")
	says[0] = _line(way, 1, 1, 1)
	pad.feed(s)
	_check(s.special_t > 0.0 and s.special_plane() == s.mate, "il suo tasto speciale parte dal suo aereo")
	Specials.stop(s)
	says[0] = _line(way, 1, 1, 1, 1)
	pad.feed(s)
	pad.feed(s)
	_check(pauses[0] == 1, "il suo tasto pausa vale una volta")


## Il secondo aereo raccoglie: il bonus va dove serve.
func _collects(s: Sim) -> void:
	s.player.x = 60.0
	s.player.y = s.field_h - 60.0
	s.mate.x = 300.0
	s.mate.y = 300.0
	s.mate_goal = Vector2.INF
	var bombs := s.bombs
	_give(s, &"bomb")
	_check(s.bombs == mini(s.pilot.max_bombs, bombs + 1), "raccoglie una bomba per la squadra")
	s.mate_lives = 1
	var lives := s.lives
	_give(s, &"med")
	_check(s.mate_lives == 2 and s.lives == lives, "la vita va a chi la prende")
	_give(s, &"shield")
	_check(s.mate_shield > 0.0 and s.shield == 0.0, "lo scudo va a chi lo prende")
	s.mate_inv = 0.0
	Wingman.hurt(s)
	_check(s.mate_lives == 2 and s.mate_shield == 0.0, "e gli para un colpo")
	_give(s, Arsenal.pickup_of(&"laser"))
	_check(s.weapon == &"laser" and s.weapon_plane() == s.mate and not Arsenal.replaces_gun(s), "l'arma raccolta la usa lui e il primo continua a sparare")
	s.weapon_cd = 0.0
	Arsenal.step(s, DT)
	_check(s.beam_end < s.mate.y and s.pickups.is_empty(), "il suo laser parte dal suo aereo")
	Arsenal.drop_weapon(s)
	s.charge = 1.0
	s.missile_stock = 1
	Wingman.special(s)
	Wingman.missiles(s)
	Wingman.leave(s)
	_check(s.special_t <= 0.0 and s.salvo_left == 0, "se esce a metà, speciale e salva finiscono con lui")
	Wingman.join(s)
	var coins := s.coin_count
	s.coins.append(Coin.new(s.mate.x, s.mate.y, 0.0, 0.0, 0.0))
	Combat.step_coins(s, DT)
	_check(s.coin_count == coins + 1, "raccoglie le monete")


func _give(s: Sim, kind: StringName) -> void:
	s.add_pickup(kind, s.mate.x, s.mate.y)
	Combat.step_pickups(s, DT)


func _check(ok: bool, what: String) -> void:
	_errors += 0 if ok else 1
	print("  ok  " if ok else "  NO  ", what)


func _sim() -> Sim:
	var s := Sim.new(Campaign.pilot(Campaign.PILOT_IDS[0]))
	s.start(1)
	s.script_cues.clear()
	s.fade = 0.0
	s.fade_dir = 0
	return s
