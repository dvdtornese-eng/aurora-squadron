extends SceneTree
## Ogni quadro deve trovare tutto nei pacchi che la versione web ha già scaricato quando lo si gioca (tools/pacchi_web.gd).
## Vola un pezzo di ogni quadro e il suo boss aprendo i pacchi nell'ordine vero: un file nel pacco sbagliato dà un errore «ERROR» o «WARNING».
## Si lancia con tests/platforms/prova_pacchi.sh, che prepara i pacchi.

const FLIGHT_SECONDS := 25.0
const BOSS_SECONDS := 20.0
## Piloti con un aereo che ha un pacco suo.
const PLANES: Array = [[&"archie", "spitfire"], [&"sora", "shinden"], [&"mei", "warhawk"], [&"marsh", "flyingfish"],
	[&"ooma", "crescent"], [&"greta", "pfeil"], [&"misha", "sturmovik"], [&"arjan", "hurricane"], [&"colette", "dewoitine"]]

var _folder: String
var _game: Node
var _pilots: Array = load("res://scripts/campaign/campaign.gd").PILOT_IDS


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
	var missing: Array = root.get_node("ExtraPack")._missing
	missing.append(&"flight")      # senza, il mondo di gioco nasce subito
	var main := (load("res://scenes/boot/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await process_frame
	await _menus(main.ui)
	_open("flight")
	missing.clear()
	# Subito dopo il quadro 1 si possono volare le ondate: devono bastare il volo e gli zombie, arrivati a elenco degli sprite già letto.
	_game.start(1)
	await _fly(1.0)
	_game.to_menu()
	await process_frame
	await _flights(1, 1)      # e anche i voli del primo posto, che non aspettano il capitolo
	_open("zombies")
	_open("music_zombies")
	await _waves()
	var campaign: GDScript = load("res://scripts/campaign/campaign.gd")
	var chapter := 0
	for stage: int in campaign.ORDER:
		if campaign.chapter_of(stage) != chapter and chapter > 0:
			await _flights(chapter)
		if stage == 2:
			for pack: String in ["music", "planes", "charts", "chapter_1", "music_1"]:
				_open(pack)
		elif campaign.chapter_of(stage) > maxi(chapter, 1):
			_open("chapter_%d" % campaign.chapter_of(stage))
			_open("music_%d" % campaign.chapter_of(stage))
		chapter = campaign.chapter_of(stage)
		print("quadro ", stage)
		_game.start(stage)
		await _fly(FLIGHT_SECONDS)
		var sim: Object = _game.sim
		if sim.stage.bonus:      # finisce con la strada, e dopo comincerebbe il quadro di un altro pacco
			_game.to_menu()
			await process_frame
			continue
		sim.scroll = sim.stage_length - 20.0
		sim.next_cue = sim.script_cues.size()
		await _fly(BOSS_SECONDS)
		if sim.boss == null:
			printerr("ERROR: quadro %d, il boss non è arrivato" % stage)
		_game.to_menu()
		await process_frame
	await _flights(chapter)
	for turn: Array in PLANES:
		print("aereo ", turn[1])
		root.get_node("Profile").pilot = turn[0]
		_game.start(1)
		await _fly(2.0)
		_game.sim.charge = 1.0
		if not _game.sim.use_special():
			printerr("ERROR: la mossa di %s non parte" % turn[0])
		await _fly(5.0)
		var late: Array = load("res://scripts/view/sprite_library.gd").late
		if not late.is_empty():
			printerr("ERROR: aereo %s, immagini lette mentre si vola: %s" % [turn[1], late])
			late.clear()
		_game.to_menu()
		await process_frame
	# In volo la musica può mancare, perché arriva dopo: alla fine però ci devono essere tutti gli strati.
	var songs: Dictionary = load("res://assets/audio/musica_web/musica.json").data
	for song: String in songs:
		for layer: String in songs[song].strati:
			if not FileAccess.file_exists("res://assets/audio/musica_web/%s_%s.ogg" % [song, layer]):
				printerr("ERROR: in nessun pacco c'è la musica %s_%s" % [song, layer])
	print("FINE")
	quit()


## I voli della campagna lunga nei posti di un capitolo, o in uno solo: la strada, e poi il boss se c'è.
func _flights(chapter: int, place := 0) -> void:
	var sorties: GDScript = load("res://scripts/sorties/sorties.gd")
	var duets: GDScript = load("res://scripts/duo/duo_book.gd")
	for id: int in sorties.ORDER + duets.ids():
		if sorties.chapter_of(id) != chapter or (place > 0 and sorties.place_of(id) != place) or (place == 0 and sorties.place_of(id) == 1):
			continue
		print("volo ", id)
		_game.start_sortie(id)
		await _fly(FLIGHT_SECONDS / 5.0)
		var sim: Object = _game.sim
		if sim.stage.has_boss() and sim.sortie.state == 0:
			sim.scroll = sim.stage_origin + sim.stage_length - 20.0
			sim.next_cue = sim.script_cues.size()
			await _fly(BOSS_SECONDS / 4.0)
			if sim.boss == null:
				printerr("ERROR: volo %d, il boss non è arrivato" % id)
		var late: Array = load("res://scripts/view/sprite_library.gd").late
		if not late.is_empty():
			printerr("ERROR: volo %d, immagini lette mentre si vola: %s" % [id, late])
			late.clear()
		_game.to_menu()
		await process_frame


## Il menu e l'hangar mentre i pacchi arrivano uno alla volta: l'aereo che manca non deve fermare niente, e poi deve comparire.
func _menus(ui: Node) -> void:
	_open("menu")
	_open("saga")
	ui.open(&"duo")      # senza il pacco del volo la scenetta non c'è ancora, e la scelta si apre lo stesso
	await process_frame
	ui.back()
	for side: String in ["v", "h"]:
		if not ResourceLoader.exists("res://assets/ui/art/chapter_1_%s.webp" % side):
			printerr("ERROR: la campagna si apre senza l'illustrazione del capitolo 1")
	# Le altre illustrazioni possono non esserci ancora: si gira lo stesso fra i capitoli, col cielo del menu.
	var trail: Control = ui.open(&"sorties")
	for chapter in [2, 4, 1]:
		trail._open_chapter(chapter)
		await process_frame
	ui.back()
	_open("hangar")
	var hangar: Object = ui.open(&"hangar")
	for id: StringName in _pilots:
		hangar._step(1)
		await process_frame
		var plane: Object = hangar._plane
		if plane._sheets.is_empty() and plane._still == null:
			printerr("ERROR: nell'hangar non si vede ", plane._sprite)
	for turn: Array in [[&"marco", "gallery"]] + PLANES:
		hangar._choose(_pilots.find(turn[0]))
		if not hangar._plane._sheets.is_empty():
			printerr("ERROR: la giostra di %s è già nei primi pacchi" % turn[0])
		_open(turn[1])
		await process_frame
		if hangar._plane._sheets.is_empty() or hangar._portrait.texture.get_width() < 400:
			printerr("ERROR: la giostra o il ritratto di %s non è entrato quando è arrivato" % turn[0])
	for id: StringName in _pilots:
		if not ResourceLoader.exists("res://assets/ui/art/powers/%s.webp" % id):
			printerr("ERROR: il negozio dei poteri si apre senza l'immagine di ", id)
	ui.open(&"hangar", {"tab": &"star"})
	await process_frame
	_game.to_menu()
	await process_frame
	root.get_node("Profile").pilot = &"vega"      # girando l'hangar il pilota cambia, e gli altri aerei arrivano dopo


## Ogni zombie, e una marea.
func _waves() -> void:
	print("ondate")
	_game.start(20)
	var sim: Object = _game.sim
	for first: int in [6, 9]:      # l'ondata 7 con tutti, poi la marea
		sim.survival.wave = first
		sim.survival.rest(sim, 0.1)
		for i in 60 * 14:
			sim.lives = sim.max_lives
			sim.shield = 5.0
			await process_frame
	_game.to_menu()
	await process_frame


## Scorre il copione più in fretta del vero, per incontrare tutti i nemici.
func _fly(seconds: float) -> void:
	for i in int(seconds * 60.0):
		var sim: Object = _game.sim
		if sim.stage.bonus and sim.progress() > 0.95:
			return
		sim.lives = sim.max_lives
		sim.shield = 5.0
		if sim.boss == null:
			sim.scroll += 6.0
		else:      # si infuria ma non cade: dopo comincerebbe il quadro di un altro pacco
			sim.boss.hp = maxf(sim.boss.hp, sim.boss.max_hp * 0.25)
		await process_frame
