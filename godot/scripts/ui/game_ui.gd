class_name GameUI
extends CanvasLayer
## Tutta l'interfaccia: HUD e schermate dei menu, una sopra l'altra come in una pila.
## Non tocca le regole: avvisa con i segnali e `scripts/core/main.gd` li collega a Game.

signal play_requested(stage: int, pilot: StringName)
signal sortie_requested(id: int)
## Dal volo di una sortita, o dal suo risultato, si torna alla sua mappa.
signal map_requested(id: int)
signal training_requested
signal tutorial_skipped
signal retry_requested
signal boss_retry_requested
signal pause_requested
signal resume_requested
signal menu_requested
signal bomb_pressed
signal missiles_pressed
signal special_pressed
signal story_over
signal scene_over
## Cambia quando il giocatore passa da dito a tastiera, mouse o controller: i suggerimenti si adeguano.
signal device_changed(device: PlayerInput.Device)

const SCREENS := {
	&"main": "res://scenes/menus/main_menu.tscn",
	&"hangar": "res://scenes/menus/hangar.tscn",
	&"workshop": "res://scenes/menus/workshop.tscn",
	&"settings": "res://scenes/menus/settings.tscn",
	&"records": "res://scenes/menus/records.tscn",
	&"controls": "res://scenes/menus/controls.tscn",
	&"credits": "res://scenes/menus/credits.tscn",
	&"pause": "res://scenes/menus/pause.tscn",
	&"finale": "res://scenes/menus/finale.tscn",
	&"story": "res://scenes/menus/story.tscn",
	&"scene": "res://scenes/menus/scene.tscn",
	&"debrief": "res://scenes/menus/debrief.tscn",
	&"confirm": "res://scenes/menus/confirm.tscn",
	&"age": "res://scenes/menus/age.tscn",
	&"survival": "res://scenes/menus/survival.tscn",
	&"difficulty": "res://scenes/menus/difficulty.tscn",
	&"sorties": "res://scenes/menus/sorties.tscn",
	&"sortie_result": "res://scenes/menus/sortie_result.tscn",
	&"duo": "res://scenes/menus/duo.tscn",
	&"duo_result": "res://scenes/menus/duo_result.tscn",
	&"wait": "res://scenes/menus/wait.tscn",
	&"invite": "res://scenes/menus/invite.tscn",
}
## Le schermate con una musica loro. Le altre (campagna, pausa, esito…) tengono quella che c'è.
const MUSIC := {&"main": &"menu", &"hangar": &"hangar", &"workshop": &"hangar", &"credits": &"finale", &"finale": &"finale"}
## Le schermate che sul web aspettano il loro pacco di immagini (vedi ExtraPack). Le altre si aprono subito.
const PACKS: Dictionary[StringName, StringName] = {
	&"hangar": ExtraPack.HANGAR, &"workshop": ExtraPack.HANGAR, &"finale": ExtraPack.CHARTS, &"debrief": ExtraPack.CHARTS,
	&"sorties": ExtraPack.SAGA, &"sortie_result": ExtraPack.CHARTS,
	&"duo": ExtraPack.SAGA, &"duo_result": ExtraPack.CHARTS,
}
const FADE := 0.16
## Le direzioni del controller tenute giù ripetono, come una tastiera: dopo quanto, e ogni quanto (secondi).
const HELD: Array[StringName] = [&"ui_up", &"ui_down", &"ui_left", &"ui_right", &"ui_page_up", &"ui_page_down"]
const HOLD_AFTER := 0.42
const HOLD_EVERY := 0.13
## Per quanto una schermata aperta da sola a fine volo non ascolta «conferma» e «indietro».
const CALM := 0.7
## I tasti del telefono: non vogliono dire che c'è una tastiera collegata.
const PHONE_KEYS: Array[Key] = [KEY_BACK, KEY_MENU, KEY_VOLUMEUP, KEY_VOLUMEDOWN, KEY_VOLUMEMUTE]

var device := PlayerInput.first_device()
## La copertina con «tocca per iniziare» si vede una volta sola, all'avvio.
var greeted := false
## Falso finché non si sa che chi gioca ha almeno 13 anni (`AgeScreen`): prima di allora il menu non si apre.
var old_enough: bool = not OS.has_feature("ios") or Settings.age_confirmed
## La sortita che sta per partire, o 0: la schermata d'attesa parla di lei.
var sortie := 0

@onready var hud: Hud = $Hud
@onready var pages: Control = $Pages
@onready var curtain: ColorRect = $Curtain

## Classifica condivisa e trofei, solo sul sito.
var board := SquadronBoard.new()
## Gli stessi progressi su ogni dispositivo di chi ha fatto l'accesso.
var cloud := CloudSave.new()
var hints := ButtonSigns.new()
var haptics := Haptics.new(self)
## Quanto sono ingrandite le pagine, e sotto quale altezza dello schermo (in punti) succede.
const LENS := 1.25
const SMALL := 520.0
var lens := 1.0
## La pagina che tiene il collegamento con l'amico; nelle prove ce n'è una finta.
var mate_page: Object
var _stack: Array[UiScreen] = []
var _curtain_tween: Tween
var _back_held := false
var _held: StringName
var _hold_t := 0.0
var _open_t := 0.0        # da quanto è aperta la schermata in cima
var _back_again := 0      # millisecondi: prima di allora un altro «indietro» è la stessa pressione


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().quit_on_go_back = false
	Bindings.start()
	add_child(board)
	board.start()
	# I progressi degli altri dispositivi si prendono solo dal menu principale: lì nessuno sta volando né guardando dei numeri.
	cloud.can_adopt = func() -> bool: return top() is MainMenu
	cloud.adopted.connect(_on_adopted)
	add_child(cloud)
	cloud.start()
	hints.ui = self
	add_child(hints)
	move_child(hints, curtain.get_index())
	get_viewport().size_changed.connect(_magnify)
	_magnify()
	hud.ui = self
	hud.hide()
	device_changed.connect(_on_device)
	Input.joy_connection_changed.connect(_on_pad)
	hud.pause_button.pressed.connect(func() -> void: pause_requested.emit())
	hud.bomb_button.pressed.connect(func() -> void: bomb_pressed.emit())
	hud.missile_button.pressed.connect(func() -> void: missiles_pressed.emit())
	hud.special_button.pressed.connect(func() -> void: special_pressed.emit())
	hud.tutorial.skipped.connect(func() -> void: tutorial_skipped.emit())
	pause_requested.connect(func() -> void: Audio.suona(&"ui_pausa"))
	ExtraPack.waiting.connect(func(stage: int) -> void: open(&"wait", {"stage": stage}))
	ExtraPack.wait_over.connect(_on_wait_over)


# ================= chiamate da main.gd =================

func bind_sim(sim: Sim) -> void:
	hud.bind(sim)
	haptics.bind(sim)


## Sono arrivati i progressi di un altro dispositivo: il menu si ridisegna con quelli.
func _on_adopted() -> void:
	if _stack.size() == 1 and top() is MainMenu:
		var at := _way_to_choice()
		_clear()
		open(&"main")
		var same: Node = top()
		for i in at:
			same = same.get_child(i) if same != null and i < same.get_child_count() else null
		if same is BaseButton and greeted:
			top().left_on = same
			_focus(top())


## Dov'è il pulsante scelto, contando i figli dalla schermata in giù: serve a ritrovarlo in una schermata rifatta.
func _way_to_choice() -> Array[int]:
	var way: Array[int] = []
	var c: Node = get_viewport().gui_get_focus_owner()
	if c == null or not top().is_ancestor_of(c):
		return way
	while c != top():
		way.push_front(c.get_index())
		c = c.get_parent()
	return way


func show_menu() -> void:
	hud.hide()
	_clear()
	open(&"main" if old_enough else &"age")


## Chi gioca ha almeno 13 anni.
func let_in() -> void:
	old_enough = true
	Settings.age_confirmed = true
	show_menu()


## Da dove si sceglie questo quadro: la mappa della campagna o le partite per due.
func open_map(id: int) -> void:
	open(&"duo" if DuoBook.has(id) else &"sorties", {"sortie": id})


## Lettura delle immagini di un quadro. `reading` dice a che punto è, da 0 a 1.
func show_loading(stage: int, reading: Callable) -> UiScreen:
	if not top() is WaitScreen:
		open(&"wait", {"stage": stage})
	(top() as WaitScreen).reading = reading
	return top()


func show_hud() -> void:
	_clear()
	hud.show()


func show_pause() -> void:
	if top() == null:
		open(&"pause")


## Alla classifica del sito vanno solo i voli della campagna.
func show_game_over(run: Dictionary) -> void:
	if run.stage != Survival.STAGE:
		board.submit(run)
	show_report(run)


func show_report(run: Dictionary) -> void:
	if run.has("sortie"):
		show_sortie(run)
		return
	hud.hide()
	_clear()
	open(&"debrief", run)


## Un volo della campagna lunga non va né nella classifica del sito né nel rapporto del volo lungo.
func show_sortie(run: Dictionary) -> void:
	hud.hide()
	_clear()
	open(&"duo_result" if DuoBook.has(run.sortie) else &"sortie_result", run)


## Prima il telegramma del comando, che poi apre il rapporto.
func show_victory(run: Dictionary) -> void:
	if not run.has("sortie"):
		board.submit(run)
	hud.hide()
	_clear()
	open(&"finale", run)


## Tra un capitolo e l'altro, sopra al gioco fermo. Se intanto si è messo in pausa (telefonata, altra app), alla fine si trova la pausa.
func show_story(pages: Array[Dictionary]) -> void:
	open(&"story", {"pages": pages})


func end_story() -> void:
	_drop()
	story_over.emit()
	if Game.state == Game.State.PAUSE:
		show_pause()


## La scena fra due luoghi della campagna, sopra a ciò che c'è: si aspetta che finisca o che la si salti. Sul web prima arrivano le
## immagini del luogo, che poi servono al volo. Falso se il giocatore è tornato indietro mentre le aspettava.
func play_scene(scene: StringName) -> bool:
	var place := SceneBook.place_of(scene)
	if not await ExtraPack.wait_for(place) or not await ExtraPack.wait([ExtraPack.SAGA, ExtraPack.CHARTS], place):
		return false
	hud.hide()
	open(&"scene", {"scene": scene})
	await scene_over
	return true


## Da `SceneScreen`, quando è già tutto nero.
func end_scene() -> void:
	_drop()
	scene_over.emit()


# ================= pila delle schermate =================

func top() -> UiScreen:
	return _stack.back() if not _stack.is_empty() else null


func open(id: StringName, args: Dictionary = {}) -> UiScreen:
	if PACKS.has(id) and not ExtraPack.has(PACKS[id]):
		_open_later(id, args)
		return null
	var s: UiScreen = (load(SCREENS[id]) as PackedScene).instantiate()
	s.ui = self
	s.id = id
	s.args = args
	var below := top()
	if below != null:
		var chosen := get_viewport().gui_get_focus_owner()
		if chosen != null and below.is_ancestor_of(chosen):
			below.left_on = chosen
		below.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_DISABLED
		below.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_DISABLED
	_stack.append(s)
	pages.add_child(s)
	if below != null and not s.overlay:
		below.hide()
	_open_t = 0.0
	_play_music(id)
	_blink()
	_focus(s)
	_tell_page.call_deferred()
	return s


## Sul web: la schermata si apre quando le sue immagini sono arrivate.
func _open_later(id: StringName, args: Dictionary) -> void:
	if await ExtraPack.wait([PACKS[id]]):
		open(id, args)


## Prima di un volo la schermata d'attesa resta finché il mondo di gioco non è pronto: la toglie `show_hud`.
func _on_wait_over(arrived: bool) -> void:
	if not top() is WaitScreen:
		return
	var flying := Game.state == Game.State.PLAY or Game.state == Game.State.PAUSE
	if arrived and top().args.stage > 0 and not flying:
		return
	_drop()
	if Game.state == Game.State.PAUSE:
		show_pause()


func can_go_back() -> bool:
	return _stack.size() > 1


func back() -> void:
	if can_go_back():
		_drop()


## Toglie la schermata in cima e torna a quella sotto, se c'è.
func _drop() -> void:
	(_stack.pop_back() as UiScreen).queue_free()
	hints.refresh()
	_tell_page.call_deferred()
	var t := top()
	if t == null:
		return
	t.show()
	t.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_INHERITED
	t.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_INHERITED
	t._relayout()
	_play_music(t.id)
	_blink()
	_focus(t)


## Sul web tutte arrivano dopo, quella del menu per prima: finché manca un'altra resta quella del menu.
func _play_music(screen: StringName) -> void:
	if MUSIC.has(screen):
		Audio.musica(MUSIC[screen], &"sfuma", &"menu")


func _clear() -> void:
	for s in _stack:
		s.queue_free()
	_stack.clear()
	hints.refresh()
	_tell_page.call_deferred()


## Dice a chi tiene il collegamento (platforms/web/due.js nel browser) se si è in un menu. Il suo pulsante tondo non serve: qui si invita da `invite_screen.gd`, che si usa
## anche col controller.
func _tell_page() -> void:
	var page := _mate_page()
	if page != null:
		var t := top()
		page.screen(t != null and t.id in [&"main", &"pause", &"duo", &"invite"], true)


## Il collegamento col telefono dell'amico: la pagina sul web, scripts/native/lan_duo.gd nel gioco installato.
func _mate_page() -> Object:
	if not is_instance_valid(mate_page):
		mate_page = RemotePad.link_page()
	return mate_page


## Nel gioco installato, l'indirizzo che l'amico inquadra: vuoto finché non si chiede il codice.
func mate_link() -> String:
	return _mate_page().link() if invites_nearby() else ""


## Vero se l'invito passa dalla Wi-Fi e non dal sito: l'amico inquadra un QR e non ha bisogno del gioco.
func invites_nearby() -> bool:
	return _mate_page() is Node


## Vero se da qui si può invitare un amico col suo telefono.
func can_invite() -> bool:
	var page := _mate_page()
	return page != null and page.can()


## Vero se il telefono dell'amico è collegato.
func mate_ready() -> bool:
	var page := _mate_page()
	return page != null and str(page.read()) != ""


## A che punto è il collegamento con l'amico: [codice da scrivere sull'altro telefono, stato]. Gli stati sono in `InviteScreen.WORDS`.
func mate_state() -> PackedStringArray:
	var page := _mate_page()
	var told := str(page.state()).split("|") if page != null else PackedStringArray()
	return told if told.size() == 2 and InviteScreen.WORDS.has(told[1]) else PackedStringArray(["", "idle"])


## Chiede un codice per l'altro telefono.
func invite() -> void:
	var page := _mate_page()
	if page != null:
		page.invite()


## Questo telefono diventa il comando del secondo giocatore di un altro.
func join_friend() -> void:
	var page := _mate_page()
	if page != null:
		page.join()


func dismiss_friend() -> void:
	var page := _mate_page()
	if page != null:
		page.leave()


## Vero dal link pubblico: una stanza la apre solo chi è entrato nel sito.
func is_guest() -> bool:
	var page := _mate_page()
	return page != null and page.guest()


func _focus(s: UiScreen) -> void:
	hints.refresh()
	var c := s.left_on if _can_choose(s.left_on) else s.first_focus()
	if c == null:
		return
	UiButton.quiet_focus = true
	# Con il dito la cornice di scelta sarebbe solo rumore.
	c.grab_focus(device == PlayerInput.Device.TOUCH or device == PlayerInput.Device.MOUSE)
	UiButton.quiet_focus = false


func _can_choose(c: Variant) -> bool:
	return is_instance_valid(c) and (c as Control).is_visible_in_tree() and not (c is BaseButton and c.disabled)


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
	if event is InputEventKey and event.keycode in PHONE_KEYS:
		if event.keycode == KEY_BACK and not event.echo:
			_back_key(event.pressed)
		return
	if top() != null and top().sudden() and _open_t < CALM and (event.is_action(&"ui_accept") or event.is_action(&"ui_cancel")):
		get_viewport().set_input_as_handled()
		return
	var d := device
	if event is InputEventScreenTouch or event is InputEventScreenDrag:
		d = PlayerInput.Device.TOUCH
	elif event is InputEventKey:
		d = PlayerInput.Device.KEYBOARD
	elif event is InputEventJoypadButton or (event is InputEventJoypadMotion and absf(event.axis_value) > 0.4):
		d = PlayerInput.Device.GAMEPAD
	elif event is InputEventMouse and event.device != InputEvent.DEVICE_ID_EMULATION:
		d = PlayerInput.Device.MOUSE
	if d == PlayerInput.Device.GAMEPAD:
		Bindings.pad = event.device
	if d != device:
		device = d
		device_changed.emit(d)
	# Qui e non in `_unhandled_input`: Godot tiene Tab per sé, per spostare la scelta tra i pulsanti.
	if event.is_action_pressed(&"skip_training") and top() == null and hud.visible and hud.tutorial.can_skip():
		hud.tutorial.skip.press()
		get_viewport().set_input_as_handled()


## Tenendo giù croce, levetta, L1 o R1 si continua ad andare: Godot ripete da solo soltanto i tasti della tastiera.
## Se il pulsante scelto è sparito (l'amico si è collegato, una riga in meno), la scelta riparte da quello principale.
func _hold(delta: float) -> void:
	var t := top()
	if t == null or not greeted or not device in [PlayerInput.Device.KEYBOARD, PlayerInput.Device.GAMEPAD]:
		_held = &""
		return
	if get_viewport().gui_get_focus_owner() == null and t.first_focus() != null:
		_focus(t)
	var now: StringName = &""
	if device == PlayerInput.Device.GAMEPAD:
		for a in HELD:
			if Input.is_action_pressed(a):
				now = a
	if now != _held:
		_held = now
		_hold_t = -HOLD_AFTER
	if now == &"":
		return
	_hold_t += delta
	if _hold_t >= 0.0:
		_hold_t -= HOLD_EVERY
		var again := InputEventAction.new()
		again.action = now
		again.pressed = true
		get_viewport().push_input(again)


## La freccia del mouse sparisce con tastiera e controller e mentre si vola, tranne sopra i pulsanti dell'HUD.
func _process(delta: float) -> void:
	_open_t += delta
	_hold(delta)
	# Apple risponde a ogni apertura, anche a menu già aperto: se dice meno di 13 anni vale più di ciò che è stato detto al gioco.
	if old_enough and top() is MainMenu and AgeScreen.answer() == AgeScreen.UNDER:
		old_enough = false
		Settings.age_confirmed = false
		show_menu()
	var hide_it := device == PlayerInput.Device.KEYBOARD or device == PlayerInput.Device.GAMEPAD
	if device == PlayerInput.Device.MOUSE and top() == null and hud.visible:
		hide_it = not hud.button_at(hud.get_global_mouse_position())
	if DeviceProfile.ipad_on_mac():      # Godot su iOS non sa nasconderla: ci pensa platforms/ios/puntatore.swift
		OS.set_environment("AURORA_CURSOR", "0" if hide_it else "1")
		return
	var mode := Input.MOUSE_MODE_HIDDEN if hide_it else Input.MOUSE_MODE_VISIBLE
	if Input.mouse_mode != mode:
		Input.mouse_mode = mode


func _on_device(d: PlayerInput.Device) -> void:
	hud.update_hints()
	hints.refresh()
	if top() != null:
		top()._relayout()
		if (d == PlayerInput.Device.KEYBOARD or d == PlayerInput.Device.GAMEPAD) and get_viewport().gui_get_focus_owner() != null:
			get_viewport().gui_get_focus_owner().grab_focus()


## Controller scollegato o scarico mentre si vola: si va in pausa.
func _on_pad(id: int, connected: bool) -> void:
	Glyph.forget()
	hud.update_hints()
	hints.refresh()
	if connected or id != Bindings.pad or device != PlayerInput.Device.GAMEPAD:
		return
	if top() == null and hud.visible:
		pause_requested.emit()
	device = PlayerInput.first_device()
	device_changed.emit(device)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"mute"):
		Audio.muto(not Audio.e_muto())
	elif event.is_action_pressed(&"toggle_fullscreen"):
		Settings.toggle_fullscreen()
	elif event.is_action_pressed(&"pause") or event.is_action_pressed(&"ui_cancel"):
		if _go_back(event.is_action_pressed(&"pause")):
			get_viewport().set_input_as_handled()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		var now := Time.get_ticks_msec()
		if now < _back_again:
			return
		_back_again = now + (2000 if _back_held else 400)
		# Su Android «indietro» dal menu principale chiude il gioco, come in ogni altra app.
		if top() is MainMenu:
			get_tree().quit()
		else:
			_go_back(true)


## Con i tre tasti di Android una sola pressione di «indietro» manda due avvisi: uno quando il tasto scende e uno quando risale
## (con il gesto dal bordo ne arriva uno). Il secondo va ignorato, altrimenti la pausa si apre e si richiude.
func _back_key(down: bool) -> void:
	_back_held = down
	if not down:
		_back_again = Time.get_ticks_msec() + 400


## Tasto «indietro» o pausa. Falso se non c'era nulla da fare.
func _go_back(pause_key: bool) -> bool:
	var t := top()
	if t == null:
		if hud.visible and pause_key:
			pause_requested.emit()
			return true
		return false
	if t is SceneScreen:      # «indietro» la salta: il volo che la aspetta parte lo stesso
		(t as SceneScreen).skip()
		return true
	if can_go_back():
		Audio.suona(&"ui_indietro")
		back()
		return true
	if t is PauseScreen:
		resume_requested.emit()
		return true
	if t.leave():
		Audio.suona(&"ui_indietro")
		return true
	if t is MainMenu and greeted and OS.has_feature("pc"):
		ask_quit()
		return true
	return false


## Vero nella pagina di Tornil riservata a chi ha l'accesso; falso dal link pubblico, che del sito non mostra altro.
func on_site() -> bool:
	return OS.has_feature("web") and not str(JavaScriptBridge.get_interface("location").pathname).begins_with("/p/")


func leave_site() -> void:
	JavaScriptBridge.get_interface("location").assign("/dashboard")


func ask_quit() -> void:
	open(&"confirm", {"title": "LEAVE THE SQUADRON?", "text": "Your progress is saved.", "yes": "QUIT", "action": get_tree().quit})


## Sul telefono in orizzontale menu e strumenti disegnati per il monitor diventano minuscoli: lì si ingrandiscono tutti insieme.
func _magnify() -> void:
	var view := get_viewport().get_visible_rect().size
	lens = LENS if view.x > view.y * 1.05 and WebPage.tall() < SMALL else 1.0
	for c: Control in [pages, hints, hud]:
		c.set_anchors_preset(Control.PRESET_TOP_LEFT)
		c.grow_horizontal = Control.GROW_DIRECTION_END
		c.grow_vertical = Control.GROW_DIRECTION_END
		c.scale = Vector2.ONE * lens
		c.position = Vector2.ZERO
		c.size = view / lens


## La zona sicura nelle misure delle pagine, che possono essere ingrandite.
func page_area() -> Rect2:
	var r := safe_area()
	return Rect2(r.position / lens, r.size / lens)


## Lo schermo senza tacche né barre di sistema. Solo telefoni e tablet hanno davvero una zona sicura.
func safe_area() -> Rect2:
	var view := get_viewport().get_visible_rect()
	if OS.has_feature("web"):
		# Margini in frazioni della pagina, da platforms/web/shell.js: sinistra, alto, destra, basso.
		var m := str(JavaScriptBridge.get_interface("auroraDisplay").safe()).split_floats(",")
		return view.grow_individual(-m[0] * view.size.x, -m[1] * view.size.y, -m[2] * view.size.x, -m[3] * view.size.y) if m.size() == 4 else view
	if not OS.has_feature("mobile") or DisplayServer.get_name() == "headless":
		return view
	var win := Rect2(DisplayServer.window_get_position(), DisplayServer.window_get_size())
	var safe := Rect2(DisplayServer.get_display_safe_area()).intersection(win)
	if safe.size.x < 1.0 or win.size.x < 1.0:
		return view
	var k := view.size / win.size
	return Rect2((safe.position - win.position) * k, safe.size * k)
