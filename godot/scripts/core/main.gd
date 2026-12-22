extends Node
## Scena principale: il mondo di gioco e, sopra, l'interfaccia. Collega i pulsanti dei menu ai comandi di Game.

const INTERFACE := "res://scenes/menus/interface.tscn"

@onready var view: GameView = $GameView
var ui: CanvasLayer


func _ready() -> void:
	if not ResourceLoader.exists(INTERFACE):
		Game.start.call_deferred(1)
		return
	ui = (load(INTERFACE) as PackedScene).instantiate()
	add_child(ui)
	ui.play_requested.connect(func(stage: int, pilot: StringName) -> void: Profile.select_pilot(pilot); Game.start(stage))
	ui.continue_requested.connect(Game.resume_checkpoint)
	ui.training_requested.connect(Game.start_training)
	ui.tutorial_skipped.connect(Game.skip_tutorial)
	ui.retry_requested.connect(Game.retry_stage)
	ui.pause_requested.connect(Game.pause)
	ui.resume_requested.connect(Game.resume)
	ui.menu_requested.connect(Game.to_menu)
	ui.bomb_pressed.connect(func() -> void: Game.sim.use_bomb())
	ui.missiles_pressed.connect(func() -> void: Game.sim.use_missiles())
	Game.run_started.connect(func() -> void: ui.bind_sim(Game.sim))
	Game.state_changed.connect(_on_state)
	Game.run_ended.connect(func(run: Dictionary) -> void: ui.show_victory(run) if run.won else ui.show_game_over(run))
	_on_state(Game.State.MENU)


func _on_state(state: Game.State) -> void:
	match state:
		Game.State.MENU:
			# Il menu copre tutto: disegnare anche il mondo sotto scalderebbe il telefono per niente.
			view.hide()
			ui.show_menu()
		Game.State.PLAY:
			view.show()
			ui.show_hud()
		Game.State.PAUSE: ui.show_pause()
