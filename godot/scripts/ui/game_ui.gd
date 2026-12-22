class_name GameUI
extends CanvasLayer
## Tutta l'interfaccia: HUD e schermate dei menu, una sopra l'altra come in una pila.
## Non tocca le regole: avvisa con i segnali e `scripts/core/main.gd` li collega a Game.

signal play_requested(stage: int, pilot: StringName)
signal continue_requested
signal training_requested
signal tutorial_skipped
signal retry_requested
signal pause_requested
signal resume_requested
signal menu_requested
signal bomb_pressed
signal missiles_pressed
## Cambia quando il giocatore passa da dito a tastiera, mouse o controller: i suggerimenti si adeguano.
signal device_changed(device: PlayerInput.Device)

const SCREENS := {
	&"main": "res://scenes/menus/main_menu.tscn",
	&"campaign": "res://scenes/menus/campaign.tscn",
	&"hangar": "res://scenes/menus/hangar.tscn",
	&"settings": "res://scenes/menus/settings.tscn",
	&"records": "res://scenes/menus/records.tscn",
	&"credits": "res://scenes/menus/credits.tscn",
	&"pause": "res://scenes/menus/pause.tscn",
	&"debrief": "res://scenes/menus/debrief.tscn",
	&"confirm": "res://scenes/menus/confirm.tscn",
}
## Le schermate con una musica loro. Le altre (campagna, pausa, esito…) tengono quella che c'è.
const MUSIC := {&"main": &"menu", &"hangar": &"hangar", &"credits": &"finale"}
## Le schermate che si possono aprire anche prima che sia arrivato il pacco di volo (vedi ExtraPack).
const LIGHT: Array[StringName] = [&"main", &"settings", &"credits", &"confirm"]
const FADE := 0.16

var device := PlayerInput.Device.TOUCH if OS.has_feature("mobile") else PlayerInput.Device.MOUSE
## La copertina con «tocca per iniziare» si vede una volta sola, all'avvio.
var greeted := false

@onready var hud: Hud = $Hud
@onready var pages: Control = $Pages
@onready var curtain: ColorRect = $Curtain

var _stack: Array[UiScreen] = []
var _curtain_tween: Tween


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().quit_on_go_back = false
	hud.ui = self
	hud.hide()
	device_changed.connect(func(_d: PlayerInput.Device) -> void: hud.update_hints())
	hud.pause_button.pressed.connect(func() -> void: pause_requested.emit())
	hud.bomb_button.pressed.connect(func() -> void: bomb_pressed.emit())
	hud.missile_button.pressed.connect(func() -> void: missiles_pressed.emit())
	hud.tutorial.skipped.connect(func() -> void: tutorial_skipped.emit())
	pause_requested.connect(func() -> void: Audio.suona(&"ui_pausa"))


# ================= chiamate da main.gd =================

func bind_sim(sim: Sim) -> void:
	hud.bind(sim)


func show_menu() -> void:
	hud.hide()
	_clear()
	open(&"main")


func show_hud() -> void:
	_clear()
	hud.show()


func show_pause() -> void:
	if top() == null:
		open(&"pause")


func show_game_over(run: Dictionary) -> void:
	hud.hide()
	_clear()
	open(&"debrief", run)


func show_victory(run: Dictionary) -> void:
	show_game_over(run)


# ================= pila delle schermate =================

func top() -> UiScreen:
	return _stack.back() if not _stack.is_empty() else null


func open(id: StringName, args: Dictionary = {}) -> UiScreen:
	if not LIGHT.has(id) and not ExtraPack.has(ExtraPack.FLIGHT):
		_open_later(id, args)
		return null
	var s: UiScreen = (load(SCREENS[id]) as PackedScene).instantiate()
	s.ui = self
	s.id = id
	s.args = args
	var below := top()
	if below != null:
		below.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_DISABLED
		below.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_DISABLED
	pages.add_child(s)
	_stack.append(s)
	if below != null and not s.overlay:
		below.hide()
	_play_music(id)
	_blink()
	_focus(s)
	return s


## Sul web, appena aperta la pagina: la schermata si apre quando le sue immagini sono arrivate.
func _open_later(id: StringName, args: Dictionary) -> void:
	await ExtraPack.wait(ExtraPack.FLIGHT)
	open(id, args)


func back() -> void:
	if _stack.size() < 2:
		return
	var s: UiScreen = _stack.pop_back()
	s.queue_free()
	var t := top()
	t.show()
	t.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_INHERITED
	t.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_INHERITED
	_play_music(t.id)
	_blink()
	_focus(t)


## Sul web il brano dei crediti è nel secondo pacco: finché non arriva resta la musica del menu.
func _play_music(screen: StringName) -> void:
	if MUSIC.has(screen) and ResourceLoader.exists("res://assets/audio/musica/%s_base.ogg" % MUSIC[screen]):
		Audio.musica(MUSIC[screen], &"sfuma")


func _clear() -> void:
	for s in _stack:
		s.queue_free()
	_stack.clear()


func _focus(s: UiScreen) -> void:
	var c := s.first_focus()
	if c == null:
		return
	UiButton.quiet_focus = true
	# Con il dito la cornice di scelta sarebbe solo rumore.
	c.grab_focus(device == PlayerInput.Device.TOUCH or device == PlayerInput.Device.MOUSE)
	UiButton.quiet_focus = false


## Stacco breve tra una schermata e l'altra.
func _blink() -> void:
	if Settings.reduced_motion:
		return
	if _curtain_tween != null:
		_curtain_tween.kill()
	curtain.show()
	curtain.color.a = 0.55
	_curtain_tween = create_tween()
	_curtain_tween.tween_property(curtain, ^"color:a", 0.0, FADE)
	_curtain_tween.tween_callback(curtain.hide)


# ================= comandi =================

func _input(event: InputEvent) -> void:
	var d := device
	if event is InputEventScreenTouch or event is InputEventScreenDrag:
		d = PlayerInput.Device.TOUCH
	elif event is InputEventKey:
		d = PlayerInput.Device.KEYBOARD
	elif event is InputEventJoypadButton or (event is InputEventJoypadMotion and absf(event.axis_value) > 0.4):
		d = PlayerInput.Device.GAMEPAD
	elif event is InputEventMouse and event.device != InputEvent.DEVICE_ID_EMULATION:
		d = PlayerInput.Device.MOUSE
	if d != device:
		device = d
		device_changed.emit(d)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"mute"):
		Audio.muto(not Audio.e_muto())
	elif event.is_action_pressed(&"toggle_fullscreen"):
		Settings.fullscreen = not Settings.fullscreen
	elif event.is_action_pressed(&"pause") or event.is_action_pressed(&"ui_cancel"):
		if _go_back(event.is_action_pressed(&"pause")):
			get_viewport().set_input_as_handled()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_go_back(true)


## Tasto «indietro» o pausa. Falso se non c'era nulla da fare.
func _go_back(pause_key: bool) -> bool:
	var t := top()
	if t == null:
		if hud.visible and pause_key:
			pause_requested.emit()
			return true
		return false
	if _stack.size() > 1:
		Audio.suona(&"ui_indietro")
		back()
		return true
	if t is PauseScreen:
		resume_requested.emit()
		return true
	return false


## Lo schermo senza tacche né barre di sistema. Solo telefoni e tablet hanno davvero una zona sicura.
func safe_area() -> Rect2:
	var view := get_viewport().get_visible_rect()
	if not OS.has_feature("mobile") or DisplayServer.get_name() == "headless":
		return view
	var win := Rect2(DisplayServer.window_get_position(), DisplayServer.window_get_size())
	var safe := Rect2(DisplayServer.get_display_safe_area()).intersection(win)
	if safe.size.x < 1.0 or win.size.x < 1.0:
		return view
	var k := view.size / win.size
	return Rect2((safe.position - win.position) * k, safe.size * k)
