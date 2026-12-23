extends SceneTree
## Il secondo giocatore: entra, vola, spara, ha le sue vite, esce; senza di lui la partita non cambia.
## godot --headless --path . --script res://tests/collaudo/prova_due.gd   (pochi secondi)

const DT := 1.0 / 60.0

var _errors := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var s := _sim()
	# Caricato qui e non per nome: usa gli autoload, che in uno script di prova arrivano dopo.
	var pad: Node = load("res://scripts/services/remote_pad.gd").new()
	var says := [""]
	pad.source = func() -> String: return says[0]
	pad.feed(s)
	_check(s.mate == null, "senza telefono si vola da soli")
	_check(not s.had_mate, "un volo da soli resta un volo da soli")
	says[0] = "1,0"
	pad.feed(s)
	_check(s.had_mate, "il volo in due si ricorda: non va in classifica")
	_check(s.mate != null and s.mate_lives == Wingman.LIVES, "il telefono collegato fa entrare il secondo aereo")
	var x := s.mate.x
	var x1 := s.player.x
	for i in 15:
		s.step(DT)
	_check(s.mate.x > x + 20.0 and is_equal_approx(s.player.x, x1), "la sua levetta muove il suo aereo e non il primo")
	# Da fermo: in volo l'aereo è più veloce dei comandi di una volta e si allontana dai suoi colpi.
	says[0] = "0,0"
	pad.feed(s)
	s.player_shots.clear()
	for i in 15:
		s.step(DT)
	var mine := s.player_shots.filter(func(b: Shot) -> bool: return absf(b.x - s.mate.x) < 30.0).size()
	_check(mine > 0, "spara da solo")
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
