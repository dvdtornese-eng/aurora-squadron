extends SceneTree
## Quanti disegni separati chiede il gioco alla scheda grafica nel momento più affollato di un volo e contro il boss.
## È il numero che conta sul telefono: il 23/12/2026, con circa 400 disegni a fotogramma, il motore di Safari perdeva la grafica a metà volo.
## xvfb-run -a godot --path . --resolution 197x330 --fixed-fps 60 --script res://tests/platforms/prova_disegni.gd [-- quadri=1,4 voli=11,151 massimo=200]
## Serve uno schermo (anche finto): con --headless non si disegna nulla e la prova fallisce. La misura della finestra non cambia il conto.

const FLIGHT := 540
const BOSS := 640

var _stages: Array[int] = [1, 4]
var _sorties: Array[int] = []
var _limit := 100000
var _worst := 0


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=")
		var numbers := Array(kv[1].split(",", false)).map(func(s: String) -> int: return int(s))
		match kv[0]:
			"quadri": _stages.assign(numbers)
			"voli": _sorties.assign(numbers)
			"massimo": _limit = numbers[0]
	var profile := root.get_node("Profile")
	profile.load_from("user://disegni_%d.json" % OS.get_process_id())
	profile.tutorial_done = true
	root.get_node("Settings").auto_level = 3      # la qualità più ricca: le altre disegnano meno
	change_scene_to_file(ProjectSettings.get_setting("application/run/main_scene"))
	await _frames(30)
	for stage in _stages:
		current_scene.ui.play_requested.emit(stage, profile.pilot)
		await _measure("quadro %d" % stage)
	for sortie in _sorties:
		current_scene.ui.sortie_requested.emit(sortie)
		await _measure("volo %d" % sortie)
	if _worst == 0:
		print("NESSUN DISEGNO: serve uno schermo, anche finto (xvfb-run, senza --headless)")
	elif _worst > _limit:
		print("TROPPI DISEGNI: %d in un fotogramma, il massimo è %d. Come metterli in fila: docs/ARCHITETTURA.md, «Pochi disegni»" % [_worst, _limit])
	else:
		print("TUTTO BENE")
	quit(0 if _worst > 0 and _worst <= _limit else 1)


func _measure(what: String) -> void:
	var game := root.get_node("Game")
	while game.state != game.State.PLAY:
		await process_frame
	game.sim.rng.seed = 100
	var crowd := await _peak(game, FLIGHT, 10.0)
	var fight := 0
	if game.sim != null and game.sim.survival == null:
		# dritti dal boss, senza aspettare tutto il volo
		game.sim.scroll = game.sim.stage_length - 20.0
		game.sim.next_cue = game.sim.script_cues.size()
		fight = await _peak(game, BOSS, 0.0)
	print("%-10s volo %3d disegni   finale %3d" % [what, crowd, fight])
	_worst = maxi(_worst, maxi(crowd, fight))
	game.to_menu()
	await _frames(5)


## `rush` fa correre la strada: più nemici insieme di quanti ne arrivino davvero.
func _peak(game: Node, frames: int, rush: float) -> int:
	var most := 0
	for i in frames:
		if game.sim == null:
			break
		game.sim.lives = game.sim.max_lives
		game.sim.shield = 5.0
		if game.sim.boss == null:
			game.sim.scroll += rush
		await process_frame
		most = maxi(most, int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)))
	return most


func _frames(n: int) -> void:
	for i in n:
		await process_frame
