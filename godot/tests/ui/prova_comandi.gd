extends SceneTree
## L'aereo segue chi gioca? Nella scena vera, con eventi veri: levetta, tasti, mouse e dito, quanto ci mette da un bordo all'altro,
## quanto resta indietro, e se la sensibilità cambia davvero ognuno di loro.
## godot --headless --fixed-fps 60 --path . --script res://tests/ui/prova_comandi.gd   (mezzo minuto)

const LEFT := Player.MARGIN
const RIGHT := K.W - Player.MARGIN
const Y := 420.0
const FPS := 60.0
const NEVER := 99.0

var _errors := 0
var game: Node
var settings: Node
var main: Node
var s: Sim
var _pointer := Vector2.ZERO


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, what: String) -> void:
	_errors += 0 if ok else 1
	print("  ok  " if ok else "  NO  ", what)


## Un fotogramma di volo, senza che un colpo o un quadro nuovo disturbino la misura.
func _frame() -> void:
	s.inv = 9.0
	await process_frame


func _put(x: float, y := Y) -> void:
	s.player.x = x
	s.player.y = y
	s.input_target = Vector2.INF
	await _frame()


func _screen(field: Vector2) -> Vector2:
	var view: Node = main.view
	return (field - view.camera.position) * view.camera.zoom.x + root.get_visible_rect().size / 2.0


## Manda l'evento come farebbe il sistema: in coordinate della finestra.
func _send(e: InputEvent) -> void:
	Input.parse_input_event(e)
	Input.flush_buffered_events()


func _axis(axis: JoyAxis, v: float) -> void:
	var e := InputEventJoypadMotion.new()
	e.axis = axis
	e.axis_value = v
	_send(e)


func _key(code: Key, down: bool) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = code
	e.keycode = code
	e.pressed = down
	_send(e)


func _mouse(to: Vector2) -> void:
	var e := InputEventMouseMotion.new()
	e.position = to
	e.global_position = to
	e.relative = to - _pointer
	_pointer = to
	_send(e)


func _touch(at: Vector2, down: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.position = at
	e.pressed = down
	_send(e)


func _drag(at: Vector2, by: Vector2) -> void:
	var e := InputEventScreenDrag.new()
	e.position = at
	e.relative = by
	_send(e)


## Secondi perché l'aereo arrivi a `x`, tenendo fermo quello che c'è già.
func _until(x: float) -> float:
	for i in int(12.0 * FPS):
		await _frame()
		if absf(s.player.x - x) < 5.0:
			return (i + 1) / FPS
	return NEVER


func _stick_time(push: float) -> float:
	await _put(LEFT)
	_axis(JOY_AXIS_LEFT_X, push)
	var t: float = await _until(RIGHT)
	_axis(JOY_AXIS_LEFT_X, 0.0)
	await _frame()
	return t


func _keys_time() -> float:
	await _put(LEFT)
	_key(KEY_RIGHT, true)
	var t: float = await _until(RIGHT)
	_key(KEY_RIGHT, false)
	await _frame()
	return t


## Quanto si sposta l'aereo per un colpetto (cinque fotogrammi, meno di un decimo di secondo): `press` lo comincia e lo finisce.
func _tap(press: Callable, frames := 5) -> float:
	await _put(K.W / 2.0)
	press.call(true)
	for i in frames:
		await _frame()
	press.call(false)
	await _frame()
	await _frame()
	return absf(s.player.x - K.W / 2.0)


func _press_stick(down: bool) -> void:
	_axis(JOY_AXIS_LEFT_X, 1.0 if down else 0.0)


func _press_arrow(down: bool) -> void:
	_key(KEY_RIGHT, down)


func _press_cross(down: bool) -> void:
	_button(JOY_BUTTON_DPAD_RIGHT, down)


func _button(code: JoyButton, down: bool) -> void:
	var e := InputEventJoypadButton.new()
	e.button_index = code
	e.pressed = down
	_send(e)


## Muove il puntatore in `frames` fotogrammi, di un tratto in unità del campo.
func _slide(by: Vector2, frames: int) -> void:
	var zoom: float = main.view.camera.zoom.x
	for i in frames:
		_mouse(_pointer + by * zoom / frames)
		await _frame()


func _settle() -> void:
	for i in 40:
		await _frame()


## Strada dell'aereo quando la mano ne fa `by`, a gesto finito.
func _travel(device: String, by: float) -> float:
	await _put(K.W / 2.0)
	if device == "mouse":
		_mouse(_screen(Vector2(K.W / 2.0, Y)))
		await _put(K.W / 2.0)
		await _slide(Vector2(by, 0), 6)
	else:
		var zoom: float = main.view.camera.zoom.x
		var at := _screen(Vector2(K.W / 2.0, Y + 60.0))
		_touch(at, true)
		for i in 6:
			at.x += by * zoom / 6.0
			_drag(at, Vector2(by * zoom / 6.0, 0))
			await _frame()
		_touch(at, false)
	await _settle()
	return s.player.x - K.W / 2.0


## La vista accompagna l'aereo ai lati: si vede un po' di più, l'aereo resta intero nello schermo e il dito gli resta sopra.
func _camera(finger_slack: float) -> void:
	settings.reduced_motion = false
	var view: Node = main.view
	var half: float = root.get_visible_rect().size.x / view.camera.zoom.x / 2.0
	print("Vista ai lati (si vedono %.0f unità)" % (half * 2.0))
	for side: float in [LEFT, RIGHT]:
		await _put(K.W / 2.0)
		for i in 180:
			await _frame()
		await _put(side)
		var first := 0.0      # quanto scatta appena l'aereo si sposta, e il passo più lungo di tutta la corsa
		var most := 0.0
		var was: float = view.camera.position.x
		for i in 180:
			await _frame()
			var step: float = absf(view.camera.position.x - was)
			was = view.camera.position.x
			first = step if i == 0 else first
			most = maxf(most, step)
		var shift: float = was - K.W / 2.0
		_check(absf(shift) > K.SIDE_VIEW * 0.9 and absf(shift) < K.SIDE_VIEW * 1.55 and signf(shift) == signf(side - K.W / 2.0), "aereo a %.0f: la vista si sposta di %.1f" % [side, shift])
		_check(first < most * 0.6 and absf(view._sway_v) < 0.5, "e parte e arriva piano (primo passo %.2f, il più lungo %.2f)" % [first, most])
		_check(absf(side - view.camera.position.x) + 14.0 < half, "e l'aereo resta dentro lo schermo")
		_check(absf(shift) + half - K.W / 2.0 < K.SHOT_OUT - 6.0 or half > 200.0, "colpi e nemici compaiono e spariscono fuori dalla vista")
	if finger_slack > 0.0:
		# Da un lato all'altro senza toccare i bordi: a vista ferma l'aereo dev'essere ancora sotto il dito.
		await _put(60.0)
		for i in 180:
			await _frame()
		var at := _screen(Vector2(60.0, Y))
		_touch(at, true)
		for i in 15:
			at.x += 200.0 * view.camera.zoom.x / 15.0
			_drag(at, Vector2(200.0 * view.camera.zoom.x / 15.0, 0))
			await _frame()
		for i in 180:
			await _frame()
		var off: float = (_screen(Vector2(s.player.x, Y)).x - at.x) / view.camera.zoom.x
		_touch(at, false)
		_check(absf(off) < finger_slack, "con la vista che si sposta l'aereo resta sotto il dito (%.1f unità)" % off)
	settings.reduced_motion = true
	await _put(K.W / 2.0)
	for i in 180:
		await _frame()
	_check(absf(view.camera.position.x - K.W / 2.0) < 0.5, "con «Reduce motion» la vista sta ferma")


## L'app per iPad sul Mac: puntatore e clic arrivano come da platforms/ios/puntatore.swift, i tocchi come da Godot.
func _mac_pointer() -> void:      # 0 è Device.MOUSE: nominarlo qui caricherebbe PlayerInput prima degli autoload
	OS.set_environment("AURORA_POINTER", "-1 -1 0 0")
	var mac: Node = (load("res://scripts/native/mac_pointer.gd") as GDScript).new()
	root.add_child(mac)
	await _put(K.W / 2.0)
	for i in 21:
		OS.set_environment("AURORA_POINTER", "%.5f 0.50000 0 0" % (0.5 + i * 0.002))
		await _frame()
	await _settle()
	var there := s.player.x
	_check(there > K.W / 2.0 + 20.0 and main.ui.device == 0, "sul Mac l'aereo segue il puntatore senza premere (%.0f unità)" % (there - K.W / 2.0))
	s.missile_stock = 3
	s.bombs = 2
	for button: int in [1, 2]:
		OS.set_environment("AURORA_POINTER", "0.54000 0.50000 %d 0" % button)
		_touch(Vector2(100, 100), true)
		await _frame()
		_touch(Vector2(100, 100), true)      # tenendo premuto Godot lo ripete
		await _frame()
		OS.set_environment("AURORA_POINTER", "0.54000 0.50000 0 0")
		_touch(Vector2(100, 100), false)
		await _frame()
	await _settle()
	_check(s.missile_stock == 2 and s.bombs == 1, "un clic lancia i missili, quello destro la bomba")
	_check(absf(s.player.x - there) < 2.0 and main.ui.device == 0, "e il clic non sposta l'aereo")
	_check(OS.get_environment("AURORA_CURSOR") == "0", "in volo la freccia è nascosta")
	s.special_t = 0.0
	s.charge = 1.0
	var c := InputEventKey.new()
	c.keycode = KEY_C
	c.physical_keycode = KEY_C
	c.pressed = true
	Input.parse_input_event(c)
	await _frame()
	_check(s.special_t > 0.0, "C lancia la mossa della stella")
	main.ui.pause_requested.emit()
	OS.set_environment("AURORA_POINTER", "0.60000 0.50000 0 0")
	await _frame()
	await _frame()
	_check(OS.get_environment("AURORA_CURSOR") == "1", "e in pausa la freccia torna")
	main.ui.open(&"settings")
	await _frame()
	var list: ScrollContainer = main.ui.top()._scroll
	OS.set_environment("AURORA_POINTER", "0.50000 0.50000 0 -0.2000")
	await _frame()
	await _frame()
	_check(list.scroll_vertical > 100, "gli elenchi scorrono con due dita (%d)" % list.scroll_vertical)
	main.ui.back()
	main.ui.resume_requested.emit()
	await _frame()
	mac.free()
	OS.unset_environment("AURORA_POINTER")
	_check(Input.emulate_mouse_from_touch, "senza, il dito resta com'era")


func _start(size: Vector2i) -> void:
	root.size = size
	game.start(3)
	for i in 240:
		await process_frame
		if game.sim != null and game.sim.playing and game.sim.phase == Sim.Phase.RUN:
			break
	s = game.sim
	await _settle()      # i primi fotogrammi preparano gli effetti a schermo nero e il volo è fermo


func _run() -> void:
	game = root.get_node("Game")
	settings = root.get_node("Settings")
	settings.reduced_motion = true      # la vista ferma: le misure sono tutte dell'aereo
	settings.sensitivity = 1.0
	main = (load("res://scenes/boot/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	main.ui.greeted = true
	await process_frame
	await _start(Vector2i(1080, 2400))
	await _stick()
	await _precision()
	await _aim()
	await _finger()
	await _sensitivity()
	await _camera(2.0)
	game.to_menu()
	for i in 40:
		await process_frame
	await _start(Vector2i(3413, 1920))
	await _pointer_test()
	await _mac_pointer()
	await _camera(0.0)
	print("TUTTO BENE" if _errors == 0 else "ERRORI: %d" % _errors)
	quit(mini(_errors, 1))


func _stick() -> void:
	print("Levetta e tasti (aereo %s, agilità %.2f)" % [s.pilot.id, s.pilot.speed])
	var full: float = await _stick_time(1.0)
	_check(full < 0.8, "levetta a fondo: da un bordo all'altro in %.2f s" % full)
	var half: float = await _stick_time(0.6)
	_check(half < 1.5, "levetta a poco più di metà: %.2f s" % half)
	var light: float = await _stick_time(0.35)
	_check(light < 3.5, "levetta appena spinta: %.2f s" % light)
	var keys: float = await _keys_time()
	_check(keys < 0.9, "frecce: %.2f s" % keys)
	# Il più lento di tutti deve restare giocabile.
	var agility := s.pilot.speed
	s.pilot.speed = 0.8
	var slow: float = await _stick_time(1.0)
	_check(slow < 1.0, "con l'aereo più pesante: %.2f s" % slow)
	s.pilot.speed = agility
	# Una levetta tonda non arriva agli angoli: in diagonale si deve andare veloci quanto in orizzontale.
	await _put(LEFT, 200.0)
	_axis(JOY_AXIS_LEFT_X, 0.707)
	_axis(JOY_AXIS_LEFT_Y, 0.707)
	for i in 15:
		await _frame()
	var diagonal := s.player.x - LEFT
	_axis(JOY_AXIS_LEFT_Y, 0.0)
	_axis(JOY_AXIS_LEFT_X, 0.0)
	await _put(LEFT)
	_axis(JOY_AXIS_LEFT_X, 1.0)
	for i in 15:
		await _frame()
	var straight := s.player.x - LEFT
	_axis(JOY_AXIS_LEFT_X, 0.0)
	await _frame()
	_check(diagonal > straight * 0.9, "in diagonale non rallenta (%.0f contro %.0f)" % [diagonal, straight])
	# Lasciata la levetta l'aereo si ferma.
	var stop := s.player.x
	await _settle()
	_check(absf(s.player.x - stop) < 12.0, "lasciata la levetta si ferma (%.1f)" % absf(s.player.x - stop))
	# Una levetta consumata non sta mai proprio a zero: non deve muovere l'aereo né togliere i comandi al dito.
	await _put(K.W / 2.0)
	_axis(JOY_AXIS_LEFT_X, 0.1)
	await _settle()
	_check(absf(s.player.x - K.W / 2.0) < 1.0, "una levetta che non torna a zero non trascina l'aereo")
	_axis(JOY_AXIS_LEFT_X, 0.0)
	await _frame()


## Precisi e veloci insieme: il colpetto sposta di meno di un nemico, tenendo premuto si attraversa lo schermo come prima.
func _precision() -> void:
	print("Colpetti e volo di precisione")
	for d: Array in [["levetta", _press_stick], ["croce direzionale", _press_cross], ["freccia", _press_arrow]]:
		var step: float = await _tap(d[1])
		_check(step > 4.0 and step < 22.0, "un colpetto di %s sposta l'aereo di %.1f unità" % [d[0], step])
	# Cambiare verso è una correzione: riparte piano anche dopo una corsa.
	await _put(LEFT)
	_press_stick(true)
	for i in 25:
		await _frame()
	var turn := s.player.x
	_axis(JOY_AXIS_LEFT_X, -1.0)
	for i in 5:
		await _frame()
	_press_stick(false)
	await _frame()
	_check(turn - s.player.x < 22.0, "tornare indietro di un colpetto dopo una corsa: %.1f unità" % (turn - s.player.x))
	for d: Array in [["L1 e levetta", _press_stick, _button.bind(JOY_BUTTON_LEFT_SHOULDER)], ["Maiuscole e freccia", _press_arrow, _key.bind(KEY_SHIFT)]]:
		var hold: Callable = d[2]
		var free: float = await _tap(d[1], 24)
		_hold(hold, true)
		var slow: float = await _tap(d[1], 24)
		_hold(hold, false)
		_check(slow > 20.0 and slow < free * 0.55, "%s: in 0,4 secondi %.0f unità invece di %.0f" % [d[0], slow, free])


## `bind` mette i suoi valori in coda: qui serve prima il tasto e poi se è giù.
func _hold(what: Callable, down: bool) -> void:
	what.get_object().callv(what.get_method(), what.get_bound_arguments() + [down])


## Con levetta e tasti i colpi che passano di poco accanto a un nemico lo prendono; col dito e col mouse no, lì la mano basta.
func _aim() -> void:
	print("Aiuto alla mira")
	for d: Array in [["levetta", true, true], ["levetta, aiuto spento", false, true], ["dito", true, false]]:
		settings.aim_assist = d[1]
		var near: int = await _shots_on(16.0, d[2])
		var far: int = await _shots_on(60.0, d[2])
		if d[1] and d[2]:
			_check(near > 0, "%s: colpi a segno passando 16 unità accanto: %d" % [d[0], near])
		else:
			_check(near == 0, "%s: passando accanto non si colpisce (%d)" % [d[0], near])
		_check(far == 0, "%s: chi è lontano di lato va cercato (%d)" % [d[0], far])
	settings.aim_assist = true


## Colpi a segno su un nemico fermo, il cui bordo sta a `gap` unità dalla fila dei colpi.
func _shots_on(gap: float, stick: bool) -> int:
	await _put(K.W / 2.0, 560.0)
	if stick:
		_press_stick(true)
		await _frame()
		_press_stick(false)
	else:
		_touch(_screen(Vector2(K.W / 2.0, 600.0)), true)
		_touch(_screen(Vector2(K.W / 2.0, 600.0)), false)
	var hits := [0]
	var count := func(_at: Vector2, e: Enemy) -> void: hits[0] += 1 if e != null and e.has_meta(&"bersaglio") else 0
	s.impact.connect(count)
	var target: Enemy
	for i in 90:
		s.player_shots = s.player_shots if i > 0 else ([] as Array[Shot])
		s.air.clear()
		s.ground.clear()
		if target == null:
			target = Enemy.new()
			target.kind = Enemy.Kind.TURRET
			target.set_meta(&"bersaglio", true)
		target.hp = 999.0
		target.y = 260.0
		target.wy = s.scroll + K.H - 260.0      # quelli a terra scorrono col terreno: questo resta lì
		target.r = 13.0
		s.player.x = K.W / 2.0
		target.x = K.W / 2.0 + gap + target.r + _spread()
		s.ground.append(target)
		await _frame()
	s.impact.disconnect(count)
	s.ground.clear()
	return hits[0]


## Quanto è larga da un lato la fila dei colpi dell'arma, al livello di adesso.
func _spread() -> float:
	var wide := 0.0
	for shot: Array in s.gun.patterns[s.gun_level() - 1]:
		wide = maxf(wide, absf(shot[0]))
	return wide


func _finger() -> void:
	print("Dito")
	# Da un bordo all'altro in un quarto di secondo: l'aereo deve stare con il dito, non arrivare dopo.
	await _put(LEFT)
	var zoom: float = main.view.camera.zoom.x
	var at := _screen(Vector2(LEFT, Y + 60.0))
	_touch(at, true)
	var behind := 0.0
	var way := RIGHT - LEFT
	for i in 15:
		at.x += way * zoom / 15.0
		_drag(at, Vector2(way * zoom / 15.0, 0))
		await _frame()
		behind = maxf(behind, LEFT + way * (i + 1) / 15.0 - s.player.x)
	var t: float = await _until(RIGHT)
	_touch(at, false)
	_check(behind < 60.0, "mentre il dito attraversa lo schermo l'aereo resta indietro di %.0f unità su %.0f" % [behind, way])
	_check(t <= 0.1, "fermo il dito, arriva in %.2f s" % t)


## La stessa impostazione, provata su tutto ciò con cui si gioca.
func _sensitivity() -> void:
	print("Sensibilità")
	var seen := {}
	for v: float in [0.5, 1.0, 2.0]:
		settings.sensitivity = v
		seen[v] = {"levetta": await _stick_time(1.0), "tasti": await _keys_time(), "dito": await _travel("dito", 60.0),
				"colpetto di levetta": await _tap(_press_stick), "colpetto di tasto": await _tap(_press_arrow), "levetta appena spinta": await _stick_time(0.35)}
	settings.sensitivity = 1.0
	# Al minimo si è più fini, non più lenti: chi l'abbassa per mirare meglio deve ancora poter scappare dall'altra parte.
	for d: String in ["levetta", "tasti"]:
		_check(seen[0.5][d] < seen[1.0][d] * 1.35 and seen[0.5][d] < 0.9 and seen[2.0][d] < seen[1.0][d] * 0.65,
				"%s, da un bordo all'altro: al minimo %.2f s, a metà %.2f, al massimo %.2f" % [d, seen[0.5][d], seen[1.0][d], seen[2.0][d]])
	for d: String in ["colpetto di levetta", "colpetto di tasto"]:
		_check(seen[0.5][d] < seen[1.0][d] * 0.62 and seen[2.0][d] > seen[1.0][d] * 1.8,
				"%s: al minimo %.1f unità, a metà %.1f, al massimo %.1f" % [d, seen[0.5][d], seen[1.0][d], seen[2.0][d]])
	var light: String = "levetta appena spinta"
	_check(seen[0.5][light] > seen[1.0][light] * 1.3 and seen[2.0][light] < seen[1.0][light] * 0.65,
			"%s: al minimo %.2f s, a metà %.2f, al massimo %.2f" % [light, seen[0.5][light], seen[1.0][light], seen[2.0][light]])
	_hand("dito", seen[0.5]["dito"], seen[1.0]["dito"], seen[2.0]["dito"])


func _hand(device: String, low: float, middle: float, high: float) -> void:
	_check(absf(low - 30.0) < 3.0 and absf(middle - 60.0) < 3.0 and absf(high - 120.0) < 4.0,
			"%s: per 60 unità di mano l'aereo ne fa %.0f al minimo, %.0f a metà, %.0f al massimo" % [device, low, middle, high])


## Sullo schermo largo il campo è un terzo della finestra, e il puntatore in volo non si vede.
func _pointer_test() -> void:
	print("Mouse e touchpad, schermo largo")
	_mouse(_screen(Vector2(LEFT, Y)))
	await _put(LEFT)
	await _slide(Vector2(RIGHT - LEFT, 0), 9)
	var t: float = await _until(RIGHT)
	_check(t <= 0.1, "gesto da un bordo all'altro: finito il gesto, arriva in %.2f s" % t)
	var seen: Array[float] = []
	for v: float in [0.5, 1.0, 2.0]:
		settings.sensitivity = v
		seen.append(await _travel("mouse", 60.0))
	settings.sensitivity = 1.0
	_hand("mouse e touchpad", seen[0], seen[1], seen[2])
	_mouse(_screen(Vector2(RIGHT, Y)))
	await _put(RIGHT)
	# Il puntatore finisce lontano, fuori dal campo: tornando indietro l'aereo deve rispondere subito.
	await _slide(Vector2(300, 0), 6)
	await _settle()
	var from := s.player.x
	await _slide(Vector2(-60, 0), 6)
	await _settle()
	_check(from - s.player.x > 50.0, "oltre il bordo e ritorno: per 60 unità di mano l'aereo ne fa %.0f" % (from - s.player.x))
	# In pausa il puntatore va dove vuole: ripreso il volo l'aereo non salta.
	await _put(K.W / 2.0)
	game.pause()
	await process_frame
	_mouse(_screen(Vector2(-200.0, Y)))
	await process_frame
	game.resume()
	await _frame()
	_mouse(_pointer + Vector2(4, 0))
	await _settle()
	_check(absf(s.player.x - K.W / 2.0) < 12.0, "dopo la pausa l'aereo non salta (%.0f unità)" % absf(s.player.x - K.W / 2.0))
	# Anche con la sensibilità al minimo, dovunque sia il puntatore, si arriva a tutti e due i bordi.
	settings.sensitivity = 0.5
	for edge: float in [1.0, 0.0, 1.0]:
		var goal := root.get_visible_rect().size.x * edge
		for i in 20:
			_mouse(Vector2(lerpf(_pointer.x, goal, (i + 1) / 20.0), _pointer.y))
			await _frame()
		await _settle()
		var side := RIGHT if edge > 0.5 else LEFT
		_check(absf(s.player.x - side) < 6.0, "al minimo si arriva al bordo %s (%.0f)" % ["destro" if edge > 0.5 else "sinistro", s.player.x])
	settings.sensitivity = 1.0
	# Sopra un pulsante dell'HUD il volo continua.
	await _put(K.W / 2.0, 300.0)
	var button: Control = main.ui.hud.bomb_button
	var centre := button.get_global_transform_with_canvas() * (button.size / 2.0)
	_mouse(centre)
	await _put(K.W / 2.0, 300.0)
	_mouse(centre + Vector2(12, 0))
	await _settle()
	_check(s.player.x > K.W / 2.0 + 1.0, "con il puntatore sopra un pulsante l'aereo segue lo stesso (%.1f)" % (s.player.x - K.W / 2.0))
