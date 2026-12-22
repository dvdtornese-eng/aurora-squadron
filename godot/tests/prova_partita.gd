extends SceneTree
## Il percorso completo del giocatore nella scena vera: addestramento, pausa, boss, quadro dopo, sconfitta, ripeti, menu,
## ripresa, vittoria finale, salvataggi (anche rovinati). Usa un profilo a parte: non tocca quello vero.
## godot --headless --fixed-fps 60 --path . --script res://tests/prova_partita.gd

const SAVE := "user://prova_profilo.json"

var _errors := 0
var _frames := 0
var game: Node
var profile: Node


func _initialize() -> void:
	for f in ["", ".bak", ".tmp"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE + f))
	_run.call_deferred()


## Se uno script si interrompe per un errore, la prova finisce lo stesso.
func _process(_delta: float) -> bool:
	_frames += 1
	if _frames > 60 * 400:
		print("ERRORI: la prova non è arrivata in fondo")
		quit(1)
	return false


func _check(ok: bool, what: String) -> void:
	print("  ok  " if ok else "  NO  ", what)
	if not ok:
		_errors += 1


## Aspetta che `done` sia vero, facendo `each` a ogni fotogramma. Falso se scade il tempo (secondi di gioco).
func _until(done: Callable, seconds: float, each := Callable()) -> bool:
	for i in int(seconds * 60.0):
		if done.call():
			return true
		if each.is_valid():
			each.call()
		await process_frame
	return done.call()


func _run() -> void:
	game = root.get_node("Game")
	profile = root.get_node("Profile")
	profile.load_from(SAVE)
	_check(not profile.tutorial_done and profile.stage_reached == 1, "profilo nuovo")
	var main: Node = (load("res://scenes/boot/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await process_frame
	var view: Node2D = main.get_node("GameView")

	print("Addestramento")
	game.start(1)
	var seen: Array[StringName] = [game.sim.tutorial.current()]
	game.sim.tutorial_changed.connect(func(step: StringName) -> void: seen.append(step))
	_check(await _until(func() -> bool: return game.sim.tutorial == null, 90.0, _trainee), "si completa usando i comandi")
	_check(seen == [&"move", &"shoot", &"power", &"missiles", &"bomb", &"ready", &""], "passa per tutti i passi: %s" % [seen])
	_check(profile.tutorial_done, "non si ripete la volta dopo")

	print("Pausa")
	game.pause()
	var t: float = game.sim.time
	for i in 10:
		await process_frame
	_check(game.sim.time == t and paused, "il tempo si ferma")
	_check(_loops_paused(true), "motore, mare e nemici tacciono")
	game.resume()
	for i in 10:
		await process_frame
	_check(game.sim.time > t and not paused, "e riparte")
	_check(_loops_paused(false), "con i suoi rumori")
	game.notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT)
	_check(paused, "cambiando finestra o scheda si ferma da solo")
	game.retry_stage()
	_check(_loops_paused(false), "ricominciare dalla pausa riaccende i rumori")

	print("Impostazioni")
	var settings: Node = root.get_node("Settings")
	var vfx: Node = root.get_node("Vfx")
	var before: float = settings.screen_shake
	settings.screen_shake = 0.5
	_check(is_equal_approx(vfx.shake_state.strength, 0.5), "la forza delle scosse si regola")
	settings.screen_shake = before
	settings.reduced_flashes = true
	_check(vfx._screen.flash_strength == 0.0, "senza lampi lo schermo non lampeggia")
	settings.reduced_flashes = false

	print("Boss e quadro dopo")
	_to_boss()
	_check(await _until(func() -> bool: return game.sim.boss != null, 20.0, _survive), "il boss arriva")
	_check(await _until(func() -> bool: return view.boss != null, 1.0, _survive), "e si vede")
	_check(await _until(func() -> bool: return game.sim.level == 2, 60.0, _beat_boss), "sconfitto, si passa al quadro 2")
	_check(profile.stage_reached == 2 and profile.checkpoint.get("stage", 0) == 2, "il quadro raggiunto è salvato")
	_check(profile.stage_best.get(1, 0) > 0, "il punteggio del quadro 1 è salvato")
	_check(view.boss == null and view.player != null, "la scena è pulita")

	print("Sconfitta e ripeti")
	var ended := []
	game.run_ended.connect(func(run: Dictionary) -> void: ended.append(run))
	_check(await _until(func() -> bool: return game.state == game.State.OVER, 30.0, _crash), "senza vite la partita finisce")
	_check(ended.size() == 1 and not ended[0].won and ended[0].stage == 2 and ended[0].score > 0, "il riepilogo è giusto")
	_check(profile.runs_played == 1 and profile.top_runs.size() == 1 and profile.best_score == ended[0].score, "la partita è tra i primati")
	game.retry_stage()
	_check(game.state == game.State.PLAY and game.sim.level == 2 and game.sim.lives > 0, "ripeti riparte dal quadro 2")
	root.get_node("Audio").suona(&"sirena_allarme")
	game.pause()
	game.to_menu()
	await process_frame
	_check(_loops_off() and root.get_node("Audio").voci.attive(&"sirena_allarme") == 0, "dalla pausa al menu: nessun suono della partita resta acceso")
	_check(game.state == game.State.MENU and view.sim == null and view.player == null, "torna al menu")

	print("Salvataggi")
	profile.load_from(SAVE)
	_check(profile.stage_reached == 2 and profile.runs_played == 1 and profile.tutorial_done, "si rileggono dal disco")
	game.resume_checkpoint()
	_check(game.sim.level == 2 and game.sim.tutorial == null, "riprendi parte dal quadro 2")
	var f := FileAccess.open(SAVE, FileAccess.WRITE)
	f.store_string("{ rovinato")
	f.close()
	profile.load_from(SAVE)
	_check(profile.stage_reached == 2, "file rovinato: si usa la copia di riserva")

	print("Storia tra i capitoli")
	var pages: CanvasLayer = main.ui
	var open := func() -> StringName: return pages.top().id if pages.top() != null else &""
	game.start(3)
	await process_frame
	_to_boss()
	_check(await _until(func() -> bool: return open.call() == &"story", 90.0, _beat_boss), "finito il capitolo 1 si apre la storia")
	_check(game.sim.level == 3 and profile.checkpoint.get("stage", 0) == 4, "il gioco aspetta, e il capitolo nuovo è già salvato")
	game.notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT)
	var read := func() -> int:
		var pressed := 0
		while open.call() == &"story" and pressed < 20:
			pages.top().first_focus().pressed.emit()
			pressed += 1
			await process_frame
		return pressed
	_check(await read.call() == 2, "una pagina: un tocco finisce di scriverla e uno la gira")
	_check(paused and open.call() == &"pause", "se intanto si è cambiata finestra, alla fine si trova la pausa")
	game.resume()
	_check(await _until(func() -> bool: return game.sim.stage.number == 12 and open.call() == &"", 20.0), "poi si vola nel bonus")
	_to_boss()
	_check(await _until(func() -> bool: return open.call() == &"story", 60.0, _survive), "finito il bonus si apre il capitolo 2")
	_check(await read.call() == 2, "con la sua pagina")
	_check(await _until(func() -> bool: return game.sim.stage.number == 4 and open.call() == &"", 20.0), "e si vola nel quadro 4")
	game.to_menu()
	await process_frame

	print("Vittoria finale")
	game.start(11)
	await process_frame
	_to_boss()
	_check(await _until(func() -> bool: return game.state == game.State.OVER, 120.0, _beat_boss), "battuto l'ultimo boss la campagna finisce")
	_check(ended[-1].won and profile.campaign_won, "ed è una vittoria")
	_check(root.get_node("Audio").cicli.ciclo(&"motore") == null, "a missione finita il motore si spegne")
	game.to_menu()

	print("Memoria")
	for i in 30:
		await process_frame
	var nodes := int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
	for i in 3:
		game.start(3)
		for j in 240:
			game.sim.lives = 9
			await process_frame
		game.to_menu()
		for j in 30:
			await process_frame
	var after := int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
	_check(after <= nodes + 12, "tre partite in più non lasciano nodi in giro (%d → %d)" % [nodes, after])
	_check(int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)) < 5, "nessun nodo orfano (%d)" % int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)))
	print("TUTTO BENE" if _errors == 0 else "ERRORI: %d" % _errors)
	quit(1 if _errors > 0 else 0)


## Vero se i rumori continui della partita ci sono e sono tutti fermi (o tutti accesi).
func _loops_paused(want: bool) -> bool:
	var loops: Node = root.get_node("Audio").cicli
	for id: StringName in [&"motore", &"ambiente", &"nemici"]:
		var c: RefCounted = loops.ciclo(id)
		if c == null or c.fisso.stream_paused != want or (not want and not c.fisso.playing):
			return false
	return true


func _loops_off() -> bool:
	return root.get_node("Audio").cicli.quanti_attivi() == 0


func _trainee() -> void:
	var s: Sim = game.sim
	var goal := Vector2(K.W / 2.0 + 120.0 * sin(s.time * 1.5), s.field_h - 140.0)
	match s.tutorial.current() if s.tutorial != null else &"":
		&"shoot":
			if not s.air.is_empty():
				goal.x = s.air[0].x
		&"power":
			if not s.pickups.is_empty():
				goal = Vector2(s.pickups[0].x, s.pickups[0].y)
		&"missiles":
			if s.air.size() > 0:
				s.use_missiles()
		&"bomb":
			s.use_bomb()
	s.input_target = goal


func _to_boss() -> void:
	var s: Sim = game.sim
	s.scroll = s.stage_origin + s.stage_length - 20.0
	s.next_cue = s.script_cues.size()


func _survive() -> void:
	game.sim.lives = game.sim.max_lives


func _beat_boss() -> void:
	var s: Sim = game.sim
	s.lives = s.max_lives
	if s.boss != null:
		s.input_target = Vector2(s.boss.x, s.field_h - 130.0)
		s.boost = 4
		s.boost_t = 10.0
		for p in s.boss.parts:
			p.hp = minf(p.hp, 3.0)
		s.boss.hp = minf(s.boss.hp, 40.0)


func _crash() -> void:
	var s: Sim = game.sim
	s.lives = 1
	s.inv = 0.0
	s.shield = 0.0
	if s.time > 3.0 and s.enemy_shots.is_empty():
		s.add_enemy_shot(s.player.x, s.player.y - 20.0, 0.0, 60.0)
	s.input_target = Vector2(s.player.x, s.player.y)
