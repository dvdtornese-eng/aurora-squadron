extends SceneTree
## Ogni riga delle impostazioni cambia davvero qualcosa nel gioco? Si apre la schermata vera, si cambia la riga con le frecce e si misura
## l'effetto dove il giocatore lo vede, lo sente o lo prova. Una riga nuova senza misura fa fallire la prova: aggiungerla a PROBES.
## godot --headless --audio-driver Dummy --fixed-fps 60 --path . --script res://tests/ui/prova_impostazioni.gd   (mezzo minuto)

## Riga della schermata → [impostazione salvata (vuota per l'audio, che si salva da sé), misura dell'effetto].
var PROBES := {
	"Sound": ["", _bus.bind(&"Master")],
	"Music": ["", _bus.bind(&"Musica")],
	"Effects": ["", _bus.bind(&"Effetti")],
	"Interface": ["", _bus.bind(&"Interfaccia")],
	"Quality": ["quality", _quality],
	"Full screen": ["fullscreen", Callable()],      # qui non c'è uno schermo: si controlla che la scelta arrivi e resti salvata
	"Show frame rate": ["show_fps", func() -> Variant: return main.ui.hud.fps.is_visible_in_tree()],
	"Plane sensitivity": ["sensitivity", _flight],
	"Aim assist": ["aim_assist", _helped],
	"Left-handed buttons": ["left_handed", func() -> Variant: return main.ui.hud.bomb_button.global_position.x < main.ui.hud.missile_button.global_position.x],
	"Vibration": ["haptics", _rumble],
	"Screen shake": ["screen_shake", _shake],
	"Reduce flashes": ["reduced_flashes", _flash],
	"Reduce motion": ["reduced_motion", _sway],
}
## Salvate ma senza riga: le scrive il gioco.
const INNER: Array[StringName] = [&"auto_level", &"age_confirmed"]
const SLIDERS: Array[String] = ["Music", "Effects", "Interface", "Plane sensitivity", "Screen shake"]
const FILE := "user://settings.cfg"

var _errors := 0
var game: Node
var settings: Node
var vfx: Node
var main: Node
var _felt := 0


func _initialize() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(FILE))
	_run.call_deferred()


func _check(ok: bool, what: String) -> void:
	_errors += 0 if ok else 1
	print("  ok  " if ok else "  NO  ", what)


func _frames(n: int) -> void:
	for i in n:
		if game.sim != null:
			game.sim.inv = 9.0
		await process_frame


func _run() -> void:
	game = root.get_node("Game")
	settings = root.get_node("Settings")
	vfx = root.get_node("Vfx")
	root.size = Vector2i(1080, 2400)
	main = (load("res://scenes/boot/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	main.ui.greeted = true
	main.ui.haptics.phone = func(_ms: int, _strength: float) -> void: _felt += 1
	main.ui.haptics.pad = func(_index: int, _ms: int, _strength: float) -> void: _felt += 1
	await process_frame
	game.start(3)
	await _frames(120)

	var titles := {}
	for r in await _open_rows():
		titles[r.title] = true
	game.resume()
	await _frames(2)
	for t: String in titles:
		_check(PROBES.has(t), "la riga «%s» ha la sua misura" % t)
	var covered := {}
	for t: String in PROBES:
		_check(titles.has(t), "la riga «%s» c'è" % t)
		covered[StringName(PROBES[t][0])] = true
	for key: StringName in settings._KEYS:
		_check(covered.has(key) or key in INNER, "«%s» si salva e ha una riga nella schermata" % key)

	for t: String in PROBES:
		if titles.has(t) and PROBES.has(t):
			await _probe(t)
	print("TUTTO BENE" if _errors == 0 else "ERRORI: %d" % _errors)
	quit(mini(_errors, 1))


## Le righe della schermata, aperta dalla pausa come farebbe chi sta giocando.
func _open_rows() -> Array:
	game.pause()
	await process_frame
	var s: Control = main.ui.open(&"settings")
	await _frames(3)
	return s.find_children("*", "Control", true, false).filter(func(c: Node) -> bool: return c.has_method(&"show_value"))      # nominare la classe cercherebbe gli autoload prima che esistano


## Sposta la riga con le frecce, `by` volte, e torna in volo.
func _turn(title: String, by: int) -> void:
	for r: Control in await _open_rows():
		if r.title == title:
			r.grab_focus()
			for i in absi(by):
				for down: bool in [true, false]:
					var e := InputEventAction.new()
					e.action = &"ui_right" if by > 0 else &"ui_left"
					e.pressed = down
					Input.parse_input_event(e)
					await process_frame
	game.resume()
	await _frames(3)


func _probe(title: String) -> void:
	var key: String = PROBES[title][0]
	var measure: Callable = PROBES[title][1]
	var was: Variant = settings.get(key) if key != "" else null
	var before: Variant = await measure.call() if measure.is_valid() else was
	# Un cursore già in cima può solo scendere; un interruttore si spegne a sinistra e si accende a destra.
	var on: bool = title == "Sound" or was is bool and was
	var by := -3 if title in SLIDERS else -1 if on else 1
	await _turn(title, by)
	var after: Variant = await measure.call() if measure.is_valid() else settings.get(key)
	_check(before != after, "«%s»: prima %s, dopo %s" % [title, before, after])
	if key != "":
		var file := ConfigFile.new()
		file.load(FILE)
		_check(file.get_value("settings", key, null) == settings.get(key) and settings.get(key) != was, "«%s» resta salvata (%s)" % [title, settings.get(key)])
	await _turn(title, -by)
	var again: Variant = await measure.call() if measure.is_valid() else settings.get(key)
	_check(again == before, "«%s» rimessa com'era: %s" % [title, again])


# ================= misure =================

func _bus(id: StringName) -> Variant:
	var i := AudioServer.get_bus_index(id)
	return -80.0 if AudioServer.is_bus_mute(i) else snappedf(AudioServer.get_bus_volume_db(i), 0.1)


func _quality() -> Variant:
	return vfx.quality


## Unità percorse in 12 fotogrammi con la levetta a fondo.
func _flight() -> Variant:
	var s: Sim = game.sim
	s.input_target = Vector2.INF
	s.player.x = 60.0
	_stick(1.0)
	await _frames(12)
	_stick(0.0)
	var way := roundi(s.player.x - 60.0)
	await _frames(2)
	return way


## Con la levetta in mano, i colpi si piegano verso chi sta quasi davanti?
func _helped() -> Variant:
	_stick(1.0)
	await _frames(2)
	_stick(0.0)
	await _frames(1)
	return game.sim.aim_help


func _stick(v: float) -> void:
	var e := InputEventJoypadMotion.new()
	e.axis = JOY_AXIS_LEFT_X
	e.axis_value = v
	Input.parse_input_event(e)
	Input.flush_buffered_events()


func _rumble() -> Variant:
	OS.delay_msec(800)      # più della vibrazione più lunga: niente deve essere ancora in corso
	_felt = 0
	game.sim.bomb_dropped.emit(Vector2(180, 300))
	return _felt


## Quanto si sposta al massimo la camera dopo una scossa piena.
func _shake() -> Variant:
	vfx.shake_state.reset()
	vfx.shake_state._time = 0.0      # sempre la stessa scossa: si confronta la forza, non il caso
	vfx.shake(1.0)
	var most := 0.0
	for i in 12:
		await _frames(1)
		most = maxf(most, main.view.camera.offset.length())
	return roundi(most)


## Quanto è forte un lampo a tutto schermo.
func _flash() -> Variant:
	await _frames(40)
	vfx._screen._flash.color.a = 0.0
	vfx._screen._since_flash = 9.0
	vfx.flash(Color(1, 1, 1, 0.8))
	return vfx._screen._flash.color.a > 0.4


## Quanto la vista si sposta di lato seguendo l'aereo.
func _sway() -> Variant:
	game.sim.input_target = Vector2(K.W - 20.0, 400.0)
	await _frames(150)
	return absf(main.view._sway) > 3.0
