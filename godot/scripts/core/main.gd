extends Node
## Scena principale: il mondo di gioco e, sopra, l'interfaccia. Collega i pulsanti dei menu ai comandi di Game.

const INTERFACE := "res://scenes/menus/interface.tscn"

## Il mondo di gioco. Sul web nasce alla prima partita, perché le sue immagini arrivano dopo il menu.
const VIEW := "res://scenes/gameplay/game_view.tscn"
## Come VIEW: si può leggere solo quando le immagini del volo sono arrivate.
const LOADER := "res://scripts/services/stage_loader.gd"
const MAC_POINTER := "res://scripts/native/mac_pointer.gd"

var view: Node2D
var ui: CanvasLayer
var _launching := false


func _ready() -> void:
	if DeviceProfile.ipad_on_mac():
		get_tree().root.add_child.call_deferred((load(MAC_POINTER) as GDScript).new())
	Game.run_preparing.connect(_open_view)
	if ExtraPack.has(ExtraPack.FLIGHT):
		_open_view()
	if not ResourceLoader.exists(INTERFACE):
		Game.start.call_deferred(1)
		return
	ui = (load(INTERFACE) as PackedScene).instantiate()
	add_child(ui)
	ui.play_requested.connect(func(stage: int, pilot: StringName) -> void: Profile.select_pilot(pilot); _launch(stage, Game.start.bind(stage)))
	ui.sortie_requested.connect(_launch_sortie)
	ui.map_requested.connect(func(id: int) -> void: Game.to_menu(); ui.open_map(id))
	ui.training_requested.connect(func() -> void: _launch(Sorties.place_of(Sorties.first()), Game.start_training, Sorties.first()))
	ui.tutorial_skipped.connect(Game.skip_tutorial)
	ui.retry_requested.connect(func() -> void: _launch(Game.sim.stage.number, Game.retry_stage, Game.sim.stage.sortie))
	ui.boss_retry_requested.connect(func() -> void: _launch(Game.sim.stage.number, Game.retry_boss))
	ui.pause_requested.connect(Game.pause)
	ui.resume_requested.connect(Game.resume)
	ui.menu_requested.connect(Game.to_menu)
	ui.bomb_pressed.connect(func() -> void: Game.sim.use_bomb())
	ui.missiles_pressed.connect(func() -> void: Game.sim.use_missiles())
	ui.special_pressed.connect(func() -> void: Game.sim.use_special())
	Game.run_started.connect(func() -> void:
		ui.bind_sim(Game.sim)
		view.bars.strip_end = ui.hud.strip_end)
	Game.state_changed.connect(_on_state)
	Game.run_ended.connect(_on_run_ended)
	Game.story_began.connect(ui.show_story)
	ui.story_over.connect(Game.end_story)
	_on_state(Game.State.MENU)


## Un volo della campagna lunga. Il primo di ogni luogo comincia con la sua scena, una volta sola.
func _launch_sortie(id: int) -> void:
	if _launching:
		return
	var scene := SceneBook.before(id)
	if scene != &"" and scene not in Profile.scenes_seen:
		_launching = true
		_tell_page()
		ui.sortie = id
		if await ui.play_scene(scene):
			Profile.see_scene(scene)
			_launching = false
		else:
			_launching = false
			_tell_page()
			return
	_launch(Sorties.place_of(id), Game.start_sortie.bind(id), id)


## Prima del decollo: sul web i pacchi che mancano, poi le immagini del quadro, a piccoli passi dietro alla schermata d'attesa.
func _launch(stage: int, start: Callable, sortie := 0) -> void:
	if _launching:
		return
	_launching = true
	_tell_page()
	ui.sortie = sortie
	if await _prepare(stage):
		start.call()
	_launching = false
	_tell_page()


## Falso se il giocatore è tornato indietro.
func _prepare(stage: int) -> bool:
	if not await ExtraPack.wait_for(stage):
		return false
	var data := Campaign.stage(stage) if ui.sortie == 0 else Sorties.card(ui.sortie)
	var pilot := Campaign.pilot(Profile.pilot)
	var loader: RefCounted = load(LOADER).new(data, pilot)
	var screen: UiScreen = ui.top() if loader.is_short() else ui.show_loading(stage,
			func() -> float: return loader.progress() * 0.6 + (view.prepared() * 0.4 if view != null else 0.0))
	await get_tree().process_frame
	while loader.step():
		await get_tree().process_frame
		if ui.top() != screen:
			return false
	_open_view()
	if view.visible:      # si riprova un quadro: il mondo si vede e cambia tutto insieme
		return true
	view.show()
	while view.prepare(data, pilot):
		await get_tree().process_frame
		if ui.top() != screen:
			view.forget_prepared()
			view.hide()
			return false
	return true


func _open_view() -> void:
	if view == null:
		view = (load(VIEW) as PackedScene).instantiate()
		view.visible = false
		add_child(view)
		move_child(view, 0)


func _on_run_ended(run: Dictionary) -> void:
	var over: bool = run.has("sortie") and run.won and run.sortie == Sorties.last()
	if over and run.new_stars == run.stars:
		view.hide()
		await ui.play_scene(SceneBook.END)
		Profile.see_scene(SceneBook.END)
	if run.won and (run.sortie == Sorties.last() and run.new_stars == run.stars if run.has("sortie") else run.stage == Campaign.STAGE_COUNT):
		ui.show_victory(run)
	elif run.has("sortie"):
		ui.show_sortie(run)
	else:
		ui.show_game_over(run)


## Sul web la pagina si ricarica per prendere una versione nuova solo quando qui non si sta facendo niente.
func _tell_page() -> void:
	WebPage.busy(_launching or Game.state != Game.State.MENU)


func _on_state(state: Game.State) -> void:
	_tell_page()
	match state:
		Game.State.MENU:
			# Il menu copre tutto: disegnare anche il mondo sotto scalderebbe il telefono per niente.
			if view != null:
				view.hide()
			ui.show_menu()
		Game.State.PLAY:
			view.show()
			ui.show_hud()
		Game.State.PAUSE: ui.show_pause()
