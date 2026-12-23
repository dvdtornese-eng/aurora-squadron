extends SceneTree
## Il secondo giocatore (in prova): entra, vola, spara, ha le sue vite, esce; senza di lui la partita non cambia.
## godot --headless --path . --script res://tests/collaudo/prova_due.gd   (pochi secondi)

const DT := 1.0 / 60.0

var _errors := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var s := _sim()
	var pad := RemotePad.new()
	var says := [""]
	pad.source = func() -> String: return says[0]
	pad.feed(s)
	_check(s.mate == null, "senza telefono si vola da soli")
	says[0] = "1,0"
	pad.feed(s)
	_check(s.mate != null and s.mate_lives == Wingman.LIVES, "il telefono collegato fa entrare il secondo aereo")
	var x := s.mate.x
	var x1 := s.player.x
	for i in 15:
		s.step(DT)
	_check(s.mate.x > x + 20.0 and is_equal_approx(s.player.x, x1), "la sua levetta muove il suo aereo e non il primo")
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
