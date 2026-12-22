extends SceneTree
## Ogni quadro deve trovare tutto nei pacchi che la versione web ha già scaricato quando lo si gioca (tools/pacchi_web.gd).
## Vola un pezzo di ogni quadro e il suo boss aprendo i pacchi nell'ordine vero: un file nel pacco sbagliato dà un errore «ERROR» o «WARNING».
## godot --headless --path . --export-pack Web <cartella>/index.pck
## godot --headless --path . --script res://tools/pacchi_web.gd -- <cartella>
## godot --headless --main-pack <cartella>/index.pck --fixed-fps 60 --script <percorso completo di questo file> -- <cartella>

const FLIGHT_SECONDS := 25.0
const BOSS_SECONDS := 20.0

var _folder: String
var _game: Node


func _initialize() -> void:
	_folder = OS.get_cmdline_user_args()[0]
	_run.call_deferred()


func _open(pack: String) -> void:
	print("pacco ", pack)
	if not ProjectSettings.load_resource_pack(_folder.path_join(pack + ".pck"), false):
		printerr("ERROR: il pacco %s non si apre" % pack)
	root.get_node("ExtraPack").mounted.emit(StringName(pack))


func _run() -> void:
	_game = root.get_node("Game")
	root.get_node("Profile").load_from("user://prova_pacchi.json")
	root.get_node("Profile").tutorial_done = true
	await process_frame
	for pack: String in ["hangar", "flight"]:
		_open(pack)
	root.add_child((load("res://scenes/boot/main.tscn") as PackedScene).instantiate())
	await process_frame
	for stage in range(1, 12):
		if stage == 2:
			_open("charts")
			_open("front")
		elif stage == 7:
			_open("far_front")
		print("quadro ", stage)
		_game.start(stage)
		await _fly(FLIGHT_SECONDS)
		var sim: Object = _game.sim
		sim.scroll = sim.stage_length - 20.0
		sim.next_cue = sim.script_cues.size()
		await _fly(BOSS_SECONDS)
		if sim.boss == null:
			printerr("ERROR: quadro %d, il boss non è arrivato" % stage)
		_game.to_menu()
		await process_frame
	print("FINE")
	quit()


## Scorre il copione più in fretta del vero, per incontrare tutti i nemici.
func _fly(seconds: float) -> void:
	for i in int(seconds * 60.0):
		var sim: Object = _game.sim
		sim.lives = sim.max_lives
		sim.shield = 5.0
		if sim.boss == null:
			sim.scroll += 6.0
		await process_frame
