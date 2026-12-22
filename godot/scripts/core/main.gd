extends Node
## Scena principale: il mondo di gioco e, sopra, l'interfaccia. Collega i pulsanti dei menu ai comandi di Game.

const INTERFACE := "res://scenes/menus/interface.tscn"

## Il mondo di gioco. Sul web nasce alla prima partita, perché le sue immagini arrivano dopo il menu.
const VIEW := "res://scenes/gameplay/game_view.tscn"
## Come VIEW: si può leggere solo quando le immagini del volo sono arrivate.
const LOADER := "res://scripts/services/stage_loader.gd"

var view: Node2D
var ui: CanvasLayer
var _launching := false


func _ready() -> void:
	Game.run_preparing.connect(_open_view)
	if ExtraPack.has(ExtraPack.FLIGHT):
		_open_view()
	if not ResourceLoader.exists(INTERFACE):
		Game.start.call_deferred(1)
		return
	ui = (load(INTERFACE) as PackedScene).instantiate()
	add_child(ui)
	ui.play_requested.connect(func(stage: int, pilot: StringName) -> void: Profile.select_pilot(pilot); _launch(stage, Game.start.bind(stage)))
	ui.continue_requested.connect(func() -> void: _launch(int(Profile.checkpoint.get("stage", 1)), Game.resume_checkpoint))
	ui.training_requested.connect(func() -> void: _launch(1, Game.start_training))
	ui.tutorial_skipped.connect(Game.skip_tutorial)
	ui.retry_requested.connect(func() -> void: _launch(Game.sim.level, Game.retry_stage))
	ui.boss_retry_requested.connect(func() -> void: _launch(Game.sim.level, Game.retry_boss))
	ui.pause_requested.connect(Game.pause)
	ui.resume_requested.connect(Game.resume)
	ui.menu_requested.connect(Game.to_menu)
	ui.bomb_pressed.connect(func() -> void: Game.sim.use_bomb())
	ui.missiles_pressed.connect(func() -> void: Game.sim.use_missiles())
	Game.run_started.connect(func() -> void:
		ui.bind_sim(Game.sim)
		view.bars.strip_end = ui.hud.strip_end)
	Game.state_changed.connect(_on_state)
	Game.run_ended.connect(func(run: Dictionary) -> void: ui.show_victory(run) if run.won else ui.show_game_over(run))
	_on_state(Game.State.MENU)


## Prima del decollo: sul web i pacchi che mancano, poi le immagini del quadro, a piccoli passi dietro alla schermata d'attesa.
func _launch(stage: int, start: Callable) -> void:
	if _launching:
		return
	_launching = true
	if await _prepare(stage):
		start.call()
	_launching = false


## Falso se il giocatore è tornato indietro.
func _prepare(stage: int) -> bool:
	if not await ExtraPack.wait_for(stage):
		return false
	var data := Campaign.stage(stage)
	var pilot := Campaign.pilot(Profile.pilot)
	var loader: RefCounted = load(LOADER).new(data, pilot)
	var screen: UiScreen = ui.top() if loader.is_short() else ui.show_loading(stage,
			func() -> float: return loader.progress() * 0.6 + (view.prepared() * 0.4 if view != null else 0.0))
	await get_tree().process_frame
	while loader.step():
		await get_tree().process_frame
		if ui.top() != screen:
			return false
	print("@@ ", Time.get_ticks_msec(), " caricato, apro la vista")
	_open_view()
	print("@@ ", Time.get_ticks_msec(), " vista aperta")
	if view.visible:      # si riprova un quadro: il mondo si vede e cambia tutto insieme
		return true
	view.show()
	while view.prepare(data, pilot):
		print("@@ ", Time.get_ticks_msec(), " passo fatto, ", view.prepared())
		await get_tree().process_frame
		print("@@ ", Time.get_ticks_msec(), " fotogramma dopo")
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


func _on_state(state: Game.State) -> void:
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


var _prima := 0
var _n := 0


## Solo per la prova: quanto dura ogni fotogramma e in che stato è il gioco.
func _process(_dt: float) -> void:
	var ora := Time.get_ticks_msec()
	_n += 1
	if ora - _prima > 700 or _n % 60 == 0:
		print("@@ ", ora, " fotogramma ", _n, " di ", ora - _prima, " ms, stato ", Game.State.keys()[Game.state], ", vista ", view != null and view.visible)
	_prima = ora
