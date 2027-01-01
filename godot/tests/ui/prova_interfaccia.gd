extends SceneTree
## L'interfaccia nella scena vera: impaginazione su sei formati di schermo, tastiera e controller, tasto indietro, più dita insieme.
## godot --headless --fixed-fps 60 --path . --script res://tests/ui/prova_interfaccia.gd [-- misure=1080x1920,1080x2400 comandi=0]

const SAVE := "user://prova_interfaccia.json"
## Telefono 16:9 e 20:9, iPad in piedi e di lato, monitor 16:9 e ultralargo.
const SIZES := "1080x1920,1080x2400,1440x1920,2560x1920,3413x1920,4587x1920,4155x1920@390"
## «upgrades» e «star» sono pagine dell'hangar.
const PAUSE: Array[String] = ["RESUME", "RESTART", "SETTINGS", "Mission before", "MAP", "Next mission"]
const SCREENS: Array[StringName] = [&"main", &"hangar", &"upgrades", &"star", &"workshop", &"settings", &"controls", &"credits", &"records", &"finale", &"debrief", &"pause", &"confirm", &"age", &"difficulty", &"survival", &"wait", &"story", &"scene", &"invite", &"sorties", &"sortie_result", &"duo", &"duo_result"]
const RUN := {"score": 1236480, "distance": 118250, "gun": 6, "stage": 11, "pilot": "devastator", "combo": 131, "coins": 1084, "mode": "normal", "boss": false, "won": false, "record": true}
## Lato minimo di un pulsante: su un telefono largo 390 punti sono 43 punti, la misura che chiedono Apple e Google per il dito.
const TOUCH := 120.0

var _errors := 0
var _sizes := SIZES
var _controls := true
var _heard: Array[StringName] = []
var main: Node
var ui: CanvasLayer
var game: Node
var profile: Node


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("misure="):
			_sizes = a.trim_prefix("misure=")
		elif a == "comandi=0":
			_controls = false
	for f in ["", ".bak", ".tmp"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE + f))
	_run.call_deferred()


func _check(ok: bool, what: String) -> void:
	if not ok:
		_errors += 1
	print("  ok  " if ok else "  NO  ", what)


func _wait(frames := 3) -> void:
	for i in frames:
		await process_frame


## Il tempo di due giri di controllo dei pacchi: a contare i fotogrammi, su una macchina veloce non basterebbero.
func _polled() -> void:
	await create_timer(root.get_node("ExtraPack").POLL * 2.0 + 0.1).timeout
	await _wait(3)


func _run() -> void:
	game = root.get_node("Game")
	profile = root.get_node("Profile")
	profile.everything_open = false      # qui si provano i lucchetti: il gioco in prova li tiene aperti (vedi Profile.everything_open)
	profile.load_from(SAVE)
	profile.fleet_all = true       # ogni aereo va provato: chi comincia ne ha tre (tests/prova_officina.gd)
	Campaign.drafts.clear()      # sulla mappa ci devono stare anche i bonus che aspettano lo scenario
	profile.tutorial_done = true
	profile.scenes_seen.assign(SceneBook.all())
	profile.stage_reached = 11
	profile.best_score = 1236480
	profile.total_coins = 98765
	profile.checkpoint = {"stage": 7, "points": 21000}
	for i in 5:
		profile.top_runs.append({"score": 1236480 - i * 7300, "pilot": Campaign.PILOT_IDS[i], "stage": 11 - i})
	for n in 11:
		profile.stage_best[n + 1] = 912500 + n
	main = (load("res://scenes/boot/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	ui = main.ui
	ui.greeted = true
	game.start(3)          # la pausa parla della partita in corso: ce ne vuole una
	await _wait()
	game.to_menu()
	await _wait(40)
	for m: String in _sizes.split(",", false):
		await _layout(m)
	if _controls:
		await _keys()
		await _pad()
		await _still()
		await _console()
		await _friend()
		await _rebind()
		await _back()
		await _fingers()
		await _settings()
		await _modes()
		await _waves()
		await _sorties()
		await _duets()
		await _same_menus()
		await _upgrades()
		await _powers()
		await _flight_signs()
		await _packs()
	print("TUTTO BENE" if _errors == 0 else "ERRORI: %d" % _errors)
	quit(mini(_errors, 1))


# ================= impaginazione =================

func _layout(m: String) -> void:
	print("Schermo ", m)
	var wh := m.get_slice("@", 0).split("x")
	WebPage.tall_as = float(m.get_slice("@", 1)) if "@" in m else 0.0      # un telefono in orizzontale: pagine ingrandite
	root.size = Vector2i(int(wh[0]), int(wh[1]))
	await _wait()
	var view := root.get_visible_rect().size
	_check(view.is_equal_approx(Vector2(int(wh[0]), int(wh[1]))), "la misura è quella giusta")
	for id in SCREENS:
		var bad: Array[String] = []
		var variants: Array = Campaign.PILOT_IDS if id in [&"hangar", &"upgrades", &"star"] else (range(6) if id == &"story" else (range(4) if id == &"controls" else (range(-1, 10) if id == &"wait" else ([false, true, "wave"] if id == &"debrief" else (Sorties.ORDER.filter(func(n: int) -> bool: return Sorties.number(n) % 6 == 1 or Ladder.PRIZES.has(n) or n == Sorties.last() or Sorties.goal(n).orders_text().length() > 50) if id == &"sorties" else (range(4) if id == &"sortie_result" else (range(6) if id == &"workshop" else (["1", "4", "8", "end"] if id == &"scene" else (DuoBook.ids() if id == &"duo" else (range(4) if id == &"duo_result" else ([&"credits", &"licenses", &"privacy"] if id == &"credits" else (["ask", "under", "wait"] if id == &"age" else [0]))))))))))))
		for v: Variant in variants:
			if id in [&"hangar", &"upgrades", &"star"]:
				profile.pilot = StringName(v)
			ui.show_menu()
			var s: Control = _open(id, v)
			if id == &"controls":
				s._show(v)
			elif id == &"workshop":
				s._open_tab(s.TABS[v][0])
			elif id == &"wait":
				s._index = v
				s._say()
			await _wait(2)
			_measure(s, view, bad)
			if id in [&"hangar", &"upgrades"] and s._names.position.y > s._plane.get_rect().get_center().y:
				# l'aereo è disegnato attorno al centro del suo riquadro: a grandezza 1 scende di 139 (assets/hangar)
				var low: float = s._plane.get_rect().get_center().y + 139.0 * s._plane.zoom - s._names.position.y
				if low > 12.0:
					bad.append("%s: il nome copre l'aereo di %d" % [v, low])
			if id == &"star" and s._show_case.get_global_rect().intersects(s._head.get_global_rect()):
				bad.append("%s: la foto del potere copre il titolo" % v)
			if id in [&"sorties", &"duo"]:
				var free: Rect2 = s._map.clear_area
				if not free.grow(-60.0).has_point(s._map.pin_at(v)):
					bad.append("volo %d nascosto (%s, zona %s)" % [v, s._map.pin_at(v), free])
		_check(bad.is_empty(), "%s%s" % [id, "" if bad.is_empty() else ": " + "; ".join(bad.slice(0, 4))])
	game.start(3)
	await _wait()
	var bad: Array[String] = []
	_measure(ui.hud, view, bad)
	_check(bad.is_empty(), "volo%s" % ("" if bad.is_empty() else ": " + "; ".join(bad)))
	game.to_menu()
	await _wait(40)


func _open(id: StringName, v: Variant) -> Control:
	match id:
		&"main":
			return ui.top()
		&"upgrades", &"star":
			return ui.open(&"hangar", {"tab": id})
		&"debrief":
			return ui.open(id, RUN.merged({"stage": Survival.STAGE, "wave": 104, "kills": 12873} if v is String else {"boss": v}, true))
		&"credits":
			return ui.open(id, {"page": v if v is StringName else &"credits", "policy": "https://example.com/privacy"})
		&"age":
			return ui.open(id, {"word": v if v is String else "ask"})
		&"finale":
			return ui.open(id, RUN)
		&"scene":
			return ui.open(id, {"scene": StringName(v if v is String else "1")})
		&"sorties", &"duo":
			return ui.open(id, {"sortie": v})
		&"duo_result":
			return ui.open(id, _duet_run(DuoBook.FIRST + v * 3, v))
		&"sortie_result":      # quante stelle; due è il quadro che dà insieme aereo e arma, tre l'ultimo
			return ui.open(id, _sortie_run(Sorties.last() if v == 3 else 252 if v == 2 else 122, v))
		&"story":
			var ended := Campaign.chapter(v % 3 + 1)
			var s: Control = ui.open(id, {"pages": Campaign.story(ended.last(), ended.last() + 1)})
			if v >= 3:      # la pagina che apre un capitolo
				s._turn(1)
			s._shown = INF
			return s
		&"confirm":
			return ui.open(id, {"title": "ERASE ALL PROGRESS?", "text": "Stages, records and medals go back to zero. This cannot be undone.", "yes": "ERASE", "action": func() -> void: pass})
		&"wait":
			return ui.open(id, {"stage": v + 2})      # il primo consiglio è -1: vengono i quadri da 1 a 11
	return ui.open(id)


func _sortie_run(n: int, stars: int) -> Dictionary:
	var goal := Sorties.goal(n)
	return RUN.merged({"sortie": n, "stage": Sorties.place_of(n), "won": stars > 0, "stars": stars, "new_stars": stars, "close": stars == 0, "wings": "zyx" if stars == 2 else "", "grade_up": 3 if stars == 2 else 0,
		"short": "" if stars > 0 else "SHOT DOWN", "marks": [stars > 0, stars > 1, stars > 2], "hits": 2,
		"orders": goal.orders.map(func(t: Sorties.Task) -> Dictionary: return {"text": t.result(), "done": false}), "stage_points": 123456}, true)


func _duet_run(n: int, stars: int) -> Dictionary:
	return _sortie_run(n, stars).merged({"duet": {"kills": [134, 128], "coins": [212, 45], "saves": [3, 3], "falls": 3 - stars, "friend": stars == 1,
		"medals": [{"title": "SHARPSHOOTER", "who": 0}, {"title": "COIN KING", "who": 0}, {"title": "GUARDIAN ANGEL", "who": 1}, {"title": "UNSINKABLE PAIR", "who": Duo.BOTH}] if stars == 3 else []}}, true)


## Nome della schermata in cima. Qui non si nominano le classi dell'interfaccia: usano gli autoload, che in una prova nascono dopo.
func _top() -> String:
	return ui.top().scene_file_path.get_file().get_basename() if ui.top() != null else ""


## Pulsanti e scritte dentro lo schermo, abbastanza grandi e non uno sopra l'altro.
func _measure(s: Control, view: Vector2, bad: Array[String]) -> void:
	var screen := Rect2(Vector2.ZERO, view).grow(1.0)
	var taps: Array[Control] = []
	for c: Control in _visible_controls(s):
		var words: String = c.text if c is Label or c is Button else ""
		var r := _rect(c)
		var tap := c is BaseButton or c.has_signal(&"pressed")
		if not tap and words == "":
			continue
		var who := "%s «%s»" % [c.name, words.left(24).replace("\n", " ")]
		# In una lista che scorre conta solo la larghezza: il resto si raggiunge scorrendo.
		if not screen.encloses(Rect2(r.position.x, 0.0, r.size.x, 1.0) if _scrolls(c) else r):
			bad.append("%s esce dallo schermo %s" % [who, r])
		if c.size.x + 1.0 < c.get_combined_minimum_size().x or c.size.y + 1.0 < c.get_combined_minimum_size().y:
			bad.append("%s non ci sta %s < %s" % [who, c.size, c.get_combined_minimum_size()])
		if tap:
			if minf(r.size.x, r.size.y) < TOUCH - 1.0:
				bad.append("%s è piccolo %s" % [who, r.size])
			for other in taps:
				if _rect(other).grow(-1.0).intersects(r):
					bad.append("%s sta sopra a %s" % [who, other.name])
			taps.append(c)


func _scrolls(c: Node) -> bool:
	while c != null and not c is ScrollContainer:
		c = c.get_parent()
	return c != null


func _visible_controls(from: Node) -> Array[Control]:
	var out: Array[Control] = []
	for c in from.get_children():
		if c is Control and not c.visible:
			continue
		if c is Control:
			out.append(c)
		out.append_array(_visible_controls(c))
	return out


func _rect(c: Control) -> Rect2:
	return c.get_global_transform() * Rect2(Vector2.ZERO, c.size)


# ================= tastiera e controller =================

func _press(action: StringName) -> void:
	for down in [true, false]:
		var e := InputEventAction.new()
		e.action = action
		e.pressed = down
		Input.parse_input_event(e)
		await _wait(1)


func _key(code: Key) -> void:
	for down in [true, false]:
		var e := InputEventKey.new()
		e.keycode = code
		e.physical_keycode = code
		e.pressed = down
		Input.parse_input_event(e)
		await _wait(1)


## Un pulsante vero del controller, non l'azione: così si scopre se nessuno glielo ha assegnato.
func _button(b: JoyButton) -> void:
	for down in [true, false]:
		var e := InputEventJoypadButton.new()
		e.button_index = b
		e.pressed = down
		Input.parse_input_event(e)
		await _wait(2)


func _axis(a: JoyAxis, v: float) -> void:
	var e := InputEventJoypadMotion.new()
	e.axis = a
	e.axis_value = v
	Input.parse_input_event(e)
	await _wait(1)


## Da `first_focus`, con le sole quattro frecce, si deve arrivare a ogni pulsante acceso.
func _keys() -> void:
	print("Tastiera e controller")
	root.size = Vector2i(1080, 1920)
	for id in SCREENS:
		if id == &"wait":
			continue      # apposta senza scelta: chi preme ancora Invio non deve tornare indietro senza volerlo
		ui.show_menu()
		var s: Control = _open(id, 3)
		await _wait(4)
		var start := root.gui_get_focus_owner()
		if start == null or not s.is_ancestor_of(start):
			_check(false, "%s: nessun pulsante scelto all'apertura" % id)
			continue
		var seen: Array[Control] = [start]
		var next: Array[Control] = [start]
		while not next.is_empty():
			var c: Control = next.pop_back()
			for side: Side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
				var n := c.find_valid_focus_neighbor(side)
				if n != null and n not in seen:
					seen.append(n)
					next.append(n)
		var lost: Array[String] = []
		for c in _visible_controls(s):
			if c is BaseButton and not c.disabled and c.focus_mode == Control.FOCUS_ALL and c not in seen:
				lost.append(String(c.name) + " " + c.text)
		_check(lost.is_empty(), "%s: %d pulsanti raggiunti%s" % [id, seen.size(), "" if lost.is_empty() else ", persi: " + ", ".join(lost)])
	ui.show_menu()
	await _wait()
	var before := root.gui_get_focus_owner()
	await _press(&"ui_down")
	_check(root.gui_get_focus_owner() != before, "la freccia giù sposta la scelta")
	before.grab_focus()
	profile.checkpoint = {}
	ui.show_menu()
	await _wait()
	await _press(&"ui_accept")
	_check(_top() == "sorties", "Invio sul prossimo volo apre la mappa")


## Tutto il giro con il controller: menu, hangar, volo, pausa, uscita.
func _pad() -> void:
	print("Controller")
	profile.checkpoint = {}
	profile.tutorial_done = true
	ui.show_menu()
	await _wait()
	await _button(JOY_BUTTON_DPAD_DOWN)
	_check(ui.hints.visible and _signs().has(JOY_BUTTON_A), "con il controller la croce sta sul pulsante scelto")
	_named(ui.top(), "CAMPAIGN").grab_focus()
	await _button(JOY_BUTTON_A)
	_check(_top() == "sorties", "A su CAMPAIGN apre la mappa dei voli")
	_check(_named(ui.top(), "NON-STOP") == null, "dalla mappa non si torna alla campagna di prima")
	_named(ui.top(), "HANGAR").pressed.emit()
	await _wait()
	_check(_top() == "hangar", "HANGAR apre l'hangar")
	var plane: StringName = ui.top().pilot().id
	await _button(JOY_BUTTON_RIGHT_SHOULDER)
	_check(ui.top().pilot().id != plane, "RB cambia aereo")
	_check(root.gui_get_focus_owner() == ui.top()._go, "e il pulsante di decollo resta scelto")
	# Su uno schermo corto i volti lasciano il posto all'aereo: salendo si va alle linguette.
	_check(not ui.top()._roster.visible, "a 1080x1920 la fila di volti lascia il posto all'aereo")
	await _button(JOY_BUTTON_DPAD_UP)
	_check(root.gui_get_focus_owner() in ui.top()._tabs.values(), "senza volti, salendo si arriva alle linguette")
	ui.top()._go.grab_focus()
	root.size = Vector2i(1080, 2400)
	await _wait()
	_check(ui.top()._roster.visible, "a 1080x2400 i volti ci sono")
	plane = ui.top().pilot().id
	await _button(JOY_BUTTON_DPAD_UP)
	_check(ui.top().pilot().id == plane and root.gui_get_focus_owner() != ui.top()._go, "salendo ai volti si trova quello scelto")
	await _button(JOY_BUTTON_DPAD_RIGHT)
	_check(ui.top().pilot().id != plane, "spostandosi tra i volti cambia il pilota")
	plane = ui.top().pilot().id
	await _button(JOY_BUTTON_A)
	_check(_top() == "hangar" and ui.top().pilot().id == plane and root.gui_get_focus_owner() == ui.top()._go, "A sul volto passa al decollo, senza partire")
	root.size = Vector2i(1080, 1920)
	await _wait()
	for i in 2:
		await _button(JOY_BUTTON_B)
	_check(_top() == "main_menu", "B torna al menu, un passo alla volta")
	ui.open(&"settings")
	await _wait()
	await _button(JOY_BUTTON_DPAD_DOWN)
	var row := root.gui_get_focus_owner()
	row._set_value(0.5)      # la prova può trovare un volume già a zero, lasciato da quella prima
	var was: float = row.value
	for v: float in [0.4, 0.7, 0.72, 0.9, 1.0, 0.98, 0.0]:
		await _axis(JOY_AXIS_LEFT_X, -v)
	_check(is_equal_approx(was - row.value, 0.1), "una spinta della levetta sposta il cursore di un passo solo (%s, %s)" % [was, row.value])
	game.start(3)
	await _wait(30)
	var s: Sim = game.sim
	s.playing = true
	s.bombs = 3
	s.missile_stock = 3
	s.lives = 99
	for v: float in [0.2, 0.4, 0.6, 0.8, 1.0]:
		await _axis(JOY_AXIS_TRIGGER_LEFT, v)
	s.bomb_t = 0.0
	for v: float in [0.97, 0.99, 1.0]:
		await _axis(JOY_AXIS_TRIGGER_LEFT, v)
	_check(s.bombs == 2, "un grilletto tirato lancia una bomba sola (ne restano %d su 3)" % s.bombs)
	await _axis(JOY_AXIS_TRIGGER_LEFT, 0.0)
	await _button(JOY_BUTTON_A)
	_check(s.missile_stock == 2, "A lancia i missili")
	await _button(JOY_BUTTON_START)
	_check(paused and _top() == "pause", "MENU mette in pausa")
	await _button(JOY_BUTTON_A)
	await _wait()
	_check(not paused and s.missile_stock == 2, "A su RESUME riprende senza lanciare niente")
	Input.joy_connection_changed.emit(0, false)
	await _wait()
	_check(paused and _top() == "pause", "controller scollegato: pausa")
	game.to_menu()
	await _wait(40)


## I segni che si vedono adesso sopra ai pulsanti.
func _signs() -> Array:
	return ui.hints._shown.map(func(s: Array) -> Variant: return s[0])


## Prendere in mano il controller, la tastiera o il mouse non sposta niente: i segni stanno sopra ai pulsanti.
func _still() -> void:
	print("Segni sopra ai pulsanti")
	for m: String in ["1080x2340", "4155x1920@390", "3413x1920"]:
		WebPage.tall_as = float(m.get_slice("@", 1)) if "@" in m else 0.0
		root.size = Vector2i(int(m.get_slice("x", 0)), 1920 if m != "1080x2340" else 2340)
		await _wait()
		for id in SCREENS:
			ui.show_menu()
			var s: Control = _open(id, 3)
			await _wait(50)
			if id == &"wait":
				s._tip_t = -INF
			var spots: Array[Array] = []
			for d in 4:
				ui.device = d
				ui.device_changed.emit(d)
				await _wait(2)
				var now := []
				for c in _visible_controls(s):
					if c is Button or c is PanelContainer:
						now.append(Rect2i(_rect(c)))
				spots.append(now)
				if d == 3:
					var screen := Rect2(Vector2.ZERO, ui.hints.size)
					var out: Array = ui.hints._shown.filter(func(g: Array) -> bool: return not screen.grow(-g[2] / 2.0).has_point(g[1]))
					if not out.is_empty():
						_check(false, "%s %s: segni fuori dallo schermo %s" % [m, id, out])
				elif d == 0 and ui.hints.visible:
					_check(false, "%s: col dito i segni non devono vedersi" % id)
			if spots.any(func(one: Array) -> bool: return one != spots[0]):
				_check(false, "%s %s si sposta cambiando comando: %s" % [m, id, spots])
	WebPage.tall_as = 0.0
	root.size = Vector2i(1080, 1920)
	await _wait()
	_check(true, "%d schermate su tre formati guardate con dito, mouse, tastiera e controller" % SCREENS.size())


## Quello che ci si aspetta da un menu da console.
func _console() -> void:
	print("Menu da console")
	ui.show_menu()
	await _wait()
	await _button(JOY_BUTTON_DPAD_DOWN)
	_named(ui.top(), "RECORDS").grab_focus()
	await _button(JOY_BUTTON_A)
	await _button(JOY_BUTTON_B)
	_check(root.gui_get_focus_owner() == _named(ui.top(), "RECORDS"), "tornando indietro la scelta è sul pulsante da cui si era partiti")
	ui.open(&"sorties", {"sortie": Sorties.first()})
	await _wait()
	var hold := InputEventJoypadButton.new()
	hold.button_index = JOY_BUTTON_RIGHT_SHOULDER
	hold.pressed = true
	Input.parse_input_event(hold)
	await _wait(80)      # 1,3 secondi
	hold = hold.duplicate()
	hold.pressed = false
	Input.parse_input_event(hold)
	await _wait()
	var far := Sorties.number(ui.top().sortie)
	_check(far >= 6 and far <= 10, "R1 tenuto giù continua a scorrere i quadri (dal primo al %d in 1,3 secondi)" % far)
	await _wait(30)
	_check(Sorties.number(ui.top().sortie) == far, "e lasciandolo si ferma")
	var chapter := Sorties.chapter_of(ui.top().sortie)
	for v: float in [0.3, 0.6, 0.8, 1.0, 0.0]:
		await _axis(JOY_AXIS_TRIGGER_RIGHT, v)
	_check(Sorties.chapter_of(ui.top().sortie) == chapter + 1, "R2 passa al capitolo dopo, uno solo per volta")
	for v: float in [0.3, 0.6, 0.8, 1.0, 0.0]:
		await _axis(JOY_AXIS_TRIGGER_LEFT, v)
	_check(Sorties.chapter_of(ui.top().sortie) == chapter, "e L2 a quello prima")
	ui.show_menu()
	var s: Control = ui.open(&"settings")
	await _wait()
	var fps := _row(s, "Show frame rate")
	fps.grab_focus()
	await _button(JOY_BUTTON_DPAD_RIGHT)
	await _button(JOY_BUTTON_DPAD_RIGHT)
	_check(fps.value == 1.0, "a destra un interruttore si accende e resta acceso")
	await _button(JOY_BUTTON_DPAD_LEFT)
	_check(fps.value == 0.0, "e a sinistra si spegne")
	_row(s, "Music").grab_focus()
	await _wait()
	_check(_signs().has(105), "su un cursore si vede la croce direzionale")
	# Fine volo: chi sta ancora premendo i tasti dell'aereo non deve partire né uscire senza volerlo.
	var asked: Array[int] = []
	var heard := func(id: int) -> void: asked.append(id)
	ui.map_requested.connect(heard)
	ui.sortie_requested.connect(heard)
	ui.show_sortie(_sortie_run(Sorties.first(), 1))
	await _wait(5)
	await _button(JOY_BUTTON_A)
	await _button(JOY_BUTTON_B)
	_check(asked.is_empty() and _top() == "sortie_result", "appena finito il volo una pressione a vuoto non sceglie niente")
	await _wait(50)
	await _button(JOY_BUTTON_B)
	_check(asked == [Sorties.first()] and _top() == "sorties", "poi il cerchio torna alla mappa")
	ui.map_requested.disconnect(heard)
	ui.sortie_requested.disconnect(heard)
	await _wait(40)


## L'invito all'amico si fa dal gioco, anche col controller.
class FriendPage extends RefCounted:
	var now := "|idle"
	var calls: Array[String] = []
	func can() -> bool: return true
	func guest() -> bool: return false
	func read() -> String: return "0" if now.ends_with("linked") else ""
	func state() -> String: return now
	func screen(_menu: bool, _own: bool) -> void: pass
	func invite() -> void:
		calls.append("invite")
		now = "4827|waiting"
	func join() -> void: calls.append("join")
	func leave() -> void:
		calls.append("leave")
		now = "|idle"


## Lo stesso nel gioco installato (scripts/native/lan_duo.gd).
class NearFriend extends Node:
	var now := "|idle"
	func can() -> bool: return true
	func guest() -> bool: return false
	func read() -> String: return "0" if now.ends_with("linked") else ""
	func state() -> String: return now
	func link() -> String: return "" if now == "|idle" else "HTTP://192.168.100.123:8042/K7QX"
	func screen(_menu: bool, _own: bool) -> void: pass


func _friend() -> void:
	print("Invito al secondo giocatore")
	var page := FriendPage.new()
	ui.mate_page = page
	ui.show_menu()
	ui.open(&"duo")
	await _wait(3)
	_named(ui.top(), "INVITE").grab_focus()
	await _button(JOY_BUTTON_A)
	_check(_top() == "invite" and _named(ui.top(), "JOIN AS PLAYER 2") != null, "INVITE apre l'invito: " + _words(ui.top()))
	await _button(JOY_BUTTON_A)
	await _wait(3)
	_check(page.calls == ["invite"] and _words(ui.top()).contains("4827") and _words(ui.top()).replace("\n", " ").contains("TWO PLAYERS"), "la croce chiede il codice, che si legge: " + _words(ui.top()))
	page.now = "4827|linked"
	await _wait(30)
	_check(_words(ui.top()).contains("ON BOARD") and _named(ui.top(), "DISCONNECT") != null, "quando l'amico arriva lo dice: " + _words(ui.top()))
	await _button(JOY_BUTTON_B)
	await _wait(35)
	_check(_top() == "duo" and _named(ui.top(), "ON BOARD") == root.gui_get_focus_owner(), "il cerchio torna alle partite")
	ui.open(&"invite")
	await _wait(3)
	_named(ui.top(), "DISCONNECT").pressed.emit()
	await _wait(3)
	_check(page.calls == ["invite", "leave"] and _words(ui.top()).contains("GET A CODE"), "DISCONNECT chiude il collegamento")
	var near := NearFriend.new()
	ui.mate_page = near
	ui.show_menu()
	ui.open(&"invite")
	await _wait(3)
	_check(_named(ui.top(), "JOIN AS PLAYER 2") == null and _words(ui.top()).contains("hotspot"), "nel gioco installato l'amico non deve avere il gioco: " + _words(ui.top()))
	near.now = "K7QX|waiting"
	await _wait(30)
	_check(_words(ui.top()).contains("192.168.100.123:8042/K7QX") and _words(ui.top()).contains("SCAN"), "c'è l'indirizzo da inquadrare: " + _words(ui.top()))
	var square: TextureRect = ui.top().find_children("*", "TextureRect", true, false).filter(func(t: TextureRect) -> bool: return t.texture is ImageTexture)[0]
	_check(square.is_visible_in_tree() and square.size.x >= square.texture.get_width() * 10.0, "e il QR è grande abbastanza: %s" % square.size)
	near.now = "K7QX|linked"
	await _wait(30)
	_check(not square.visible and _words(ui.top()).contains("ON BOARD"), "arrivato l'amico il QR sparisce")
	ui.mate_page = null
	near.free()


## Un tasto nuovo per la bomba, lo scambio, i tasti occupati e il ritorno ai comandi di partenza.
func _rebind() -> void:
	print("Comandi da cambiare")
	await _key(KEY_DOWN)
	var s: Control = ui.open(&"controls")
	s._show(2)
	await _wait()
	var bomb: Control = s._list.get_children().filter(func(c: Node) -> bool: return c.get("action") == &"bomb")[0]
	bomb.grab_focus()
	await _key(KEY_ENTER)
	_check(bomb.waiting, "Invio su una riga aspetta il tasto nuovo")
	await _key(KEY_M)
	_check(bomb.waiting and Bindings.key(&"bomb") == KEY_SPACE, "M ha già un compito: non si prende")
	await _key(KEY_X)
	_check(Bindings.key(&"bomb") == KEY_X and Bindings.key(&"missiles") == KEY_SPACE, "X alla bomba: i missili prendono il tasto lasciato libero")
	_check(ui.hud.bomb_button.hint == "X", "l'HUD mostra il tasto nuovo")
	Bindings.start()
	_check(Bindings.key(&"bomb") == KEY_X, "il tasto nuovo resta salvato")
	Bindings.set_button(&"bomb", -1 - JOY_AXIS_TRIGGER_RIGHT)
	_check(Bindings.button(&"bomb") == -1 - JOY_AXIS_TRIGGER_RIGHT, "un grilletto si può assegnare")
	s._reset()
	_check(Bindings.key(&"bomb") == KEY_SPACE and Bindings.button(&"bomb") == JOY_BUTTON_B, "RESET rimette i comandi di partenza")
	_check(InputMap.action_has_event(&"ui_accept", Bindings._pad_event(JOY_BUTTON_A)), "e A conferma ancora nei menu")
	Bindings.windows = true
	Bindings.start()
	_check(Bindings.key(&"precise") == KEY_Z and not InputMap.action_has_event(&"precise", Bindings._key_event(KEY_SHIFT)), "su Windows il volo di precisione è Z, non Maiuscole")
	Bindings.windows = false
	Bindings.start()
	_check(Bindings.key(&"precise") == KEY_SHIFT, "altrove resta Maiuscole")
	profile.stage_reached = 11
	profile.save()
	ui.show_menu()
	ui.open(&"settings")._erase()
	await _wait()
	_check(profile.stage_reached == 1 and profile.best_score == 0 and _top() == "main_menu", "ERASE PROGRESS azzera e torna al menu")
	profile.tutorial_done = true


# ================= indietro e pausa =================

func _listen(id: StringName) -> void:
	ui.connect(id, func() -> void: _heard.append(id))


## Vero quando il brano suona davvero (al massimo due secondi: si carica in secondo piano).
# Il brano si carica a parte, a tempo vero: con --fixed-fps i fotogrammi volano, e a macchina carica 120 finivano prima di lui
func _music(track: StringName) -> bool:
	for i in 120:
		if root.get_node("Audio").musica_corrente() == track:
			return true
		OS.delay_msec(20)
		await process_frame
	return false


func _back() -> void:
	print("Indietro e pausa")
	for id: StringName in [&"pause_requested", &"resume_requested", &"bomb_pressed", &"missiles_pressed", &"special_pressed", &"tutorial_skipped"]:
		_listen(id)
	ui.show_menu()
	ui.open(&"sorties")
	ui.open(&"hangar", {"stage": 2})
	await _wait()
	_check(await _music(&"hangar"), "l'hangar ha la sua musica")
	await _key(KEY_ESCAPE)
	_check(ui._stack.size() == 2, "Esc dall'hangar torna alla mappa")
	await _press(&"ui_cancel")
	_check(ui._stack.size() == 1, "il tasto B del controller torna al menu")
	_check(await _music(&"menu"), "e torna la musica del menu")
	await _key(KEY_ESCAPE)
	_check(_top() == ("confirm" if OS.has_feature("pc") else "main_menu"), "Esc sul menu chiede conferma prima di uscire, solo su computer")
	game.start(1)
	await _wait(60)
	await _key(KEY_ESCAPE)
	_check(paused and _top() == "pause", "Esc in volo mette in pausa")
	ui.open(&"settings")
	await _wait()
	await _key(KEY_ESCAPE)
	_check(paused and _top() == "pause", "Esc dalle impostazioni torna alla pausa")
	await _key(KEY_ESCAPE)
	await _wait(5)
	_check(not paused and _top() == "", "Esc dalla pausa riprende il volo")
	_check(_heard.count(&"pause_requested") == 1 and _heard.count(&"resume_requested") == 1, "una pausa e una ripresa, senza doppioni")
	# Android: il gesto dal bordo manda un avviso, il tasto ne manda due (quando scende e quando risale). Contano una volta sola.
	var before: int = ui.device
	for how: String in ["gesto", "tasto"]:
		for pausing: bool in [true, false]:
			OS.delay_msec(450)
			if how == "tasto":
				await _phone_key()
			else:
				await _phone_swipe()
			_check(paused == pausing and ui.device == before, "indietro del telefono (%s): %s" % [how, "pausa" if pausing else "riprende"])


func _phone_swipe() -> void:
	root.propagate_notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	await _wait(5)


## Come fa Godot 4.8 (platform/android/android_input_handler.cpp).
func _phone_key() -> void:
	for down in [true, false]:
		var e := InputEventKey.new()
		e.keycode = KEY_BACK
		e.physical_keycode = KEY_BACK
		e.pressed = down
		if down:
			Input.parse_input_event(e)
			await _wait(1)
			root.propagate_notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
			OS.delay_msec(600)      # il dito resta sul tasto
		else:
			root.propagate_notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
			Input.parse_input_event(e)
		await _wait(3)


# ================= più dita =================

func _touch(finger: int, at: Vector2, down: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = finger
	e.position = at
	e.pressed = down
	root.push_input(e, true)


func _drag(finger: int, at: Vector2, by: Vector2) -> void:
	var e := InputEventScreenDrag.new()
	e.index = finger
	e.position = at
	e.relative = by
	root.push_input(e, true)


## La mossa speciale parte dal suo pulsante e da ogni comando, senza spostare l'aereo.
func _special(s: Sim) -> void:
	_check(ui.hud.special_button.is_visible_in_tree(), "in volo c'è il pulsante della mossa speciale")
	var before := s.input_target
	s.charge = 1.0
	_touch(3, _rect(ui.hud.special_button).get_center(), true)
	_touch(3, Vector2.ZERO, false)
	_check(_heard.has(&"special_pressed") and s.special_t > 0.0, "un tocco lancia la mossa speciale")
	_check(s.input_target == before, "e l'aereo non si sposta")
	var events: Array[InputEvent] = []
	for code: Key in [KEY_C, KEY_V]:
		var key := InputEventKey.new()
		key.physical_keycode = code
		key.keycode = code
		events.append(key)
	var middle := InputEventMouseButton.new()
	middle.button_index = MOUSE_BUTTON_MIDDLE
	events.append(middle)
	for button: JoyButton in [JOY_BUTTON_Y, JOY_BUTTON_RIGHT_SHOULDER]:
		var pad := InputEventJoypadButton.new()
		pad.button_index = button
		events.append(pad)
	var worked: Array[String] = []
	for e in events:
		Specials.stop(s)
		s.charge = 1.0
		for down in [true, false]:
			var one: InputEvent = e.duplicate()
			one.set("pressed", down)
			Input.parse_input_event(one)
			await _wait(1)
		if s.special_t > 0.0:
			worked.append(e.as_text())
	_check(worked.size() == events.size(), "C, V, tasto centrale, triangolo e R1 lanciano la mossa (%d su %d)" % [worked.size(), events.size()])
	Specials.stop(s)


func _fingers() -> void:
	print("Più dita")
	_heard.clear()
	var s: Sim = game.sim
	s.missile_stock = 3
	s.bombs = 2
	var at := Vector2(540, 1200)
	_touch(0, at, true)
	for i in 10:
		at.x += 12.0
		_drag(0, at, Vector2(12, 0))
		await process_frame
	var x: float = s.player.x if "player" in s else 0.0
	_touch(1, _rect(ui.hud.bomb_button).get_center(), true)
	_touch(2, _rect(ui.hud.missile_button).get_center(), true)
	_check(_heard.has(&"bomb_pressed") and _heard.has(&"missiles_pressed"), "bomba e missili con il secondo e il terzo dito, mentre il primo guida")
	_touch(1, Vector2.ZERO, false)
	_touch(2, Vector2.ZERO, false)
	for i in 10:
		at.x -= 12.0
		_drag(0, at, Vector2(-12, 0))
		await process_frame
	_check(_heard.count(&"bomb_pressed") == 1 and _heard.count(&"missiles_pressed") == 1, "un tocco, un lancio")
	_check(x > 0.0, "l'aereo risponde ancora al primo dito")
	await _special(s)
	_touch(0, at, false)
	game.to_menu()
	await _wait(40)
	profile.tutorial_done = false
	game.start_training()
	await _wait(90)
	_check(game.sim.sortie != null and game.sim.sortie.id == Sorties.first(), "l'addestramento apre il primo quadro della campagna")
	_heard.clear()
	_touch(0, _rect(ui.hud.tutorial.skip).get_center(), true)
	_touch(0, Vector2.ZERO, false)
	await _wait()
	_check(_heard == [&"tutorial_skipped"], "SKIP salta l'addestramento: %s" % [_heard])


# ================= impostazioni =================

## Un dito vero: Godot ne ricava anche gli eventi del mouse, ed è da quelli che leggono i pulsanti e le liste.
func _swipe(from: Vector2, by: Vector2, steps := 12) -> void:
	for i in steps + 2:
		var e: InputEvent
		if i == 0 or i > steps:
			e = InputEventScreenTouch.new()
			e.pressed = i == 0
			e.position = from if i == 0 else from + by
		else:
			e = InputEventScreenDrag.new()
			e.relative = by / steps
			e.position = from + by * i / steps
		Input.parse_input_event(e)
		await _wait(1)


func _row(s: Control, title: String) -> Control:
	for c in s.find_children("*", "Control", true, false):
		if c.get("title") == title or c.get("text") == title:
			return c
	return null


func _settings() -> void:
	print("Impostazioni")
	Input.emulate_touch_from_mouse = true      # senza schermo tattile Godot non fa scorrere le liste con il dito
	game.to_menu()
	await _wait()
	var s: Control = ui.open(&"settings")
	await _wait(4)
	var scroll: ScrollContainer = s._scroll
	for title: String in ["Music", "Show frame rate", "SHOW AND CHANGE CONTROLS"]:
		scroll.scroll_vertical = 0
		await _wait()
		var r := _row(s, title)
		var was: Variant = r.get("value")
		await _swipe(_rect(r).get_center() + Vector2(200, 0), Vector2(0, -300))
		_check(scroll.scroll_vertical > 150 and r.get("value") == was and _top() == "settings",
				"dito su «%s» verso l'alto: la lista scorre (%d) e non cambia niente" % [title, scroll.scroll_vertical])
		await _wait(60)
	scroll.scroll_vertical = 0
	await _wait()
	var music := _row(s, "Music")
	music._set_value(1.0)
	await _swipe(_rect(music).end - Vector2(40, 48), Vector2(-250, 10))
	_check(music.value < 0.6 and scroll.scroll_vertical == 0, "dito di lato sul cursore: cambia il volume (%s) e la lista sta ferma" % music.value)
	var fps := _row(s, "Show frame rate")
	var on: float = fps.value
	await _swipe(_rect(fps).get_center(), Vector2(6, 4), 2)
	_check(fps.value != on, "un tocco cambia l'interruttore")
	await _swipe(_rect(fps).get_center(), Vector2(6, 4), 2)
	_check(fps.value == on, "e un altro lo rimette com'era")
	Input.emulate_touch_from_mouse = false

	var audio := root.get_node("Audio")
	audio.muto(false)
	await _key(KEY_M)
	await _wait()
	_check(audio.e_muto() and _row(s, "Sound").value == 0.0, "M toglie l'audio e «Sound» lo mostra")
	music._set_value(0.0)
	_check(audio.e_muto(), "abbassare un volume non riaccende l'audio")
	music._set_value(0.8)
	await _wait()
	_check(not audio.e_muto() and _row(s, "Sound").value == 1.0, "alzarne uno sì")
	music._set_value(1.0)
	var full: bool = root.get_node("Settings").fullscreen
	await _key(KEY_F)
	_check(root.get_node("Settings").fullscreen != full and _row(s, "Full screen").value == (0.0 if full else 1.0), "F cambia anche l'interruttore")
	await _key(KEY_F)

	for i in 4:
		var by_data := Campaign.PILOT_IDS.map(func(id: StringName) -> PilotData: return Campaign.pilot(id))
		var field: String = ["speed", "fire_rate", "damage", "armor"][i]
		by_data.sort_custom(func(a: PilotData, b: PilotData) -> bool: return a.get(field) < b.get(field))
		var marks := by_data.map(func(p: PilotData) -> int: return p.stats[i])
		var sorted := marks.duplicate()
		sorted.sort()
		_check(marks == sorted, "hangar: le tacche di %s seguono i dati %s" % [field, marks])


# ================= difficoltà e ripartenza dal boss =================

## Tutto ciò che c'è scritto in una schermata.
func _words(s: Control) -> String:
	var out: Array[String] = []
	for c in _visible_controls(s):
		if (c is Label or c is Button) and c.text != "":
			out.append(c.text)
	return " | ".join(out)


## I pulsanti a due righe scritti di un colore che non è il loro: scuro su scuro, sembrano spenti.
func _dim(s: Control) -> Array:
	var out: Array = []
	for c in _visible_controls(s):
		var title: Variant = c.get("_main") if c is Button and not c.disabled else null
		if title != null and title.get_theme_color(&"font_color") != c.get_theme_color(&"font_color"):
			out.append(title.text)
	return out


## Il pulsante con quella scritta, sua o di una delle sue due righe.
func _named(s: Control, words: String) -> BaseButton:
	for c in _visible_controls(s):
		if c is BaseButton and (c.text == words or c.find_children("*", "Label", true, false).any(func(l: Label) -> bool: return l.text == words)):
			return c
	return null


## I nomi dei pulsanti, nell'ordine in cui si leggono: la scritta, la riga grande o, per le frecce, il suggerimento.
func _buttons(s: Control) -> Array[String]:
	var out: Array[String] = []
	for c in _visible_controls(s):
		if c is Button:
			var lines := c.find_children("*", "Label", true, false)
			out.append(c.text if c.text != "" else lines[0].text if not lines.is_empty() else c.tooltip_text)
	return out


## In due si leggono gli stessi nomi, sugli stessi pulsanti e nello stesso ordine della campagna da soli (docs/INTERFACCIA.md, «Nomi comuni»).
func _same_menus() -> void:
	print("Nomi uguali dappertutto")
	profile.difficulty = &"normal"
	ui.mate_page = null
	ui.show_menu()
	ui.open(&"sorties", {"sortie": Sorties.first()})
	await _wait(2)
	var alone := _buttons(ui.top()).filter(func(b: String) -> bool: return b not in ui.top().ROMAN)
	ui.open(&"duo", {"sortie": DuoBook.FIRST})
	await _wait(2)
	var both := _buttons(ui.top()).filter(func(b: String) -> bool: return b not in ui.top().ROMAN and b != "INVITE")
	_check(alone == both, "la mappa in due è quella della campagna, con INVITE in più: %s, %s" % [alone, both])
	for stars in [0, 1]:
		ui.open(&"sortie_result", _sortie_run(122, stars))
		await _wait(2)
		alone = _buttons(ui.top())
		ui.open(&"duo_result", _duet_run(DuoBook.FIRST + 3, stars))
		await _wait(2)
		_check(alone == _buttons(ui.top()), "il risultato con %d stelle ha gli stessi pulsanti: %s, %s" % [stars, alone, _buttons(ui.top())])
	ui.open(&"debrief", RUN.merged({"stage": Survival.STAGE, "wave": 4, "kills": 12, "boss": false}, true))
	await _wait(2)
	_check(_buttons(ui.top()) == ["FLY AGAIN", "MENU", "HANGAR", "NORMAL"], "e gli zombie seguono lo stesso ordine: %s" % [_buttons(ui.top())])
	_check(_words(ui.top()).count("Best score") == 1 and _words(ui.top()).contains("Flight XP"), "una riga sola per il primato: " + _words(ui.top()))
	for page: Array in [[&"main", null], [&"sorties", Sorties.ORDER[0]], [&"duo", DuoBook.FIRST], [&"duo", DuoBook.FIRST + 8], [&"duo_result", 0], [&"duo_result", 3], [&"sortie_result", 1], [&"records", null], [&"survival", null], [&"hangar", null]]:
		ui.show_menu()
		var words := _words(_open(page[0], page[1])).to_upper().replace("DUET STRIKE", "")
		for old: String in ["MATCH", "DUET", "SORTIE", "STAGE"]:
			_check(not words.contains(old), "%s non dice «%s»: %s" % [page[0], old, words])
	ui.show_menu()


func _modes() -> void:
	print("Difficoltà e ripartenza dal boss")
	profile.difficulty = &"normal"
	profile.checkpoint = {}
	ui.show_menu()
	await _wait()
	var menu: Control = ui.top()
	_check(_named(menu, "NORMAL") != null, "il menu dice la difficoltà: " + _words(menu))
	if _named(menu, "NORMAL") == null:
		return
	_named(menu, "NORMAL").pressed.emit()
	await _wait()
	var s: Control = ui.top()
	_check(_top() == "difficulty" and root.gui_get_focus_owner() == _named(s, "NORMAL"), "toccandola si sceglie, partendo da quella di adesso")
	_check(_words(s).contains("x0.5") and _words(s).contains("x1.5"), "si legge quanto valgono i punti: " + _words(s))
	await _key(KEY_ESCAPE)
	_check(_top() == "main_menu" and profile.difficulty == &"normal", "Esc non cambia niente")
	_named(menu, "NORMAL").pressed.emit()
	await _wait()
	_named(ui.top(), "ACE").pressed.emit()
	await _wait()
	_check(_top() == "main_menu" and profile.difficulty == &"ace" and _named(menu, "ACE") != null, "scelto ACE si torna al menu, che lo mostra")

	game.start(3)
	await _wait(20)
	game.pause()
	await _wait()
	_check(_words(ui.top()).contains("ACE"), "la pausa dice la difficoltà del volo")
	game.resume()
	var sim: Sim = game.sim
	sim._meet_boss()
	_check(not profile.checkpoint.is_empty() and profile.checkpoint.has("boss"), "l'allarme del boss salva")
	sim.lose()
	for i in 200:
		await process_frame
		if _top() == "debrief":
			break
	s = ui.top()
	_check(_top() == "debrief" and _words(s).contains("ACE") and _named(s, "RETRY THE BOSS") != null and _named(s, "RESTART STAGE") != null,
			"caduti contro il boss si può rifare solo lui o tutto il quadro: " + _words(s))
	if _named(s, "RETRY THE BOSS") == null:
		return
	_check(root.gui_get_focus_owner() == _named(s, "RETRY THE BOSS"), "la prima scelta è il boss")
	_named(s, "RETRY THE BOSS").pressed.emit()
	await _until_flying()
	_check(game.sim != sim and game.sim.from_boss and game.sim.level == 3, "RETRY THE BOSS riparte dal boss")
	_check(await _music(&"allarme"), "con la sirena e la musica d'allarme")
	ui.show_report(game.last_run)
	await _wait()
	_named(ui.top(), "HANGAR").pressed.emit()
	await _wait()
	sim = game.sim
	_named(ui.top(), "LAUNCH").pressed.emit()
	await _until_new(sim)
	_check(game.sim != sim and game.sim.from_boss, "anche passando dall'hangar, per cambiare aereo")
	ui.show_report(game.last_run)
	await _wait()
	sim = game.sim
	_named(ui.top(), "RESTART STAGE").pressed.emit()
	await _until_new(sim)
	_check(game.sim != sim and not game.sim.from_boss and game.sim.level == 3, "RESTART STAGE rifà il quadro")
	game.to_menu()
	await _wait(40)
	ui.open(&"records")
	await _wait()
	_check(_words(ui.top()).contains("ACE"), "il registro dice la difficoltà dei voli")
	profile.difficulty = &"normal"
	profile.checkpoint = {}


## La modalità a ondate: dal menu al rapporto, senza toccare la campagna.
func _waves() -> void:
	print("Ondate di zombie")
	profile.checkpoint = {"stage": 7, "points": 21000}
	profile.survival = profile.NO_SURVIVAL.duplicate()
	ui.show_menu()
	await _wait()
	_check(_named(ui.top(), "ZOMBIE") != null and not _words(ui.top()).contains("BEST"), "la voce sta nel menu: " + _words(ui.top()))
	if _named(ui.top(), "ZOMBIE") == null:
		return
	_named(ui.top(), "ZOMBIE").pressed.emit()
	await _wait()
	_check(_top() == "survival" and root.gui_get_focus_owner() == _named(ui.top(), "LAUNCH"), "si apre la sua pagina, pronta a partire")
	var before: Array = [profile.best_score, profile.stage_reached, profile.top_runs.size(), profile.checkpoint.duplicate()]
	var coins: int = profile.total_coins
	_named(ui.top(), "LAUNCH").pressed.emit()
	await _until_flying()
	var sim: Sim = game.sim
	_check(sim.survival != null and sim.stage.number == Survival.STAGE and _top() == "", "LAUNCH fa partire le ondate")
	_check(await _music(&"teatro_20"), "con la loro musica")
	sim.lives = 5
	sim.survival._start_wave(sim)
	sim.survival.queue.clear()
	sim.coin_count += 25
	await _wait(10)
	_check(sim.survival.wave == 1 and sim.survival.state == Survival.State.BREAK and profile.total_coins == coins + 25, "a fine ondata le monete sono già al sicuro")
	sim.survival.grant(sim, &"perk_plating")
	sim.survival.grant(sim, &"perk_plating")
	game.pause()
	await _wait()
	_check(_words(ui.top()).contains("ZOMBIE WAVES") and _words(ui.top()).contains("PLATING x2"), "la pausa dice dove si è e che cosa si è preso: " + _words(ui.top()))
	game.resume()
	sim.lose()
	for i in 200:
		await process_frame
		if _top() == "debrief":
			break
	var s: Control = ui.top()
	_check(_top() == "debrief" and _words(s).contains("OVERRUN") and _words(s).contains("WAVE 1") and _words(s).contains("Zombies down"), "il rapporto parla di ondate: " + _words(s))
	_check(_named(s, "CHAPTERS") == null, "e non porta alla campagna di prima")
	_check(before == [profile.best_score, profile.stage_reached, profile.top_runs.size(), profile.checkpoint], "la campagna, i suoi primati e «Continue» restano com'erano")
	_check(profile.survival.wave == 1 and profile.survival.runs == 1, "il primato è a parte")
	_check(not ui.board.sending, "e alla classifica del sito non va niente")
	_named(s, "FLY AGAIN").pressed.emit()
	await _until_new(sim)
	_check(game.sim != sim and game.sim.survival != null and game.sim.survival.wave == 0, "FLY AGAIN ricomincia dalla prima ondata")
	game.sim.survival.wave = 6
	game.pause()
	game.to_menu()
	await _wait(40)
	_check(profile.survival.wave == 6 and profile.survival.runs == 2, "chi esce dalla pausa tiene l'ondata raggiunta")
	_check(_words(ui.top()).contains("BEST 6") and profile.checkpoint.get("stage") == 7, "e il menu la mostra, senza toccare il volo lungo: " + _words(ui.top()))
	ui.open(&"records")
	await _wait()
	_check(_words(ui.top()).contains("WAVE 6"), "come il registro")
	sim = game.sim
	ui.show_menu()
	ui.open(&"hangar", {"stage": Survival.STAGE})
	await _wait()
	_named(ui.top(), "LAUNCH").pressed.emit()
	await _until_new(sim)
	_check(game.sim.survival != null, "si parte anche passando dall'hangar")
	game.to_menu()
	await _wait(40)
	profile.checkpoint = {}


## La campagna lunga: dal menu alla mappa, al volo, al risultato e di nuovo in volo, senza toccare il volo lungo.
func _sorties() -> void:
	print("Campagna")
	profile.scenes_seen.assign(SceneBook.all())
	var a := Sorties.first()
	var b := Sorties.after(a)
	profile.sortie_stars = {} as Dictionary[int, int]
	profile.sortie_best = {} as Dictionary[int, int]
	ui.show_menu()
	await _wait()
	var play: Button = _named(ui.top(), "CAMPAIGN")
	_check(play != null and root.gui_get_focus_owner() == play and _words(play).contains("MISSION 1"), "il pulsante più grande del menu è la campagna e porta al prossimo volo: " + _words(ui.top()))
	_check(_named(ui.top(), "ZOMBIE") != null and _named(ui.top(), "LONG FLIGHT") == null and _named(ui.top(), "STAGES") == null, "nel menu tre modi, campagna, zombie e partite per due: " + _words(ui.top()))
	if play == null:
		return
	_check(_dim(ui.top()).is_empty(), "nessun pulsante del menu sembra spento: " + str(_dim(ui.top())))
	for words: String in ["CAMPAIGN", "ZOMBIE", "TWO PLAYERS"]:
		var button: Button = _named(ui.top(), words)
		var wide: float = button._main.get_minimum_size().x
		_check(wide < button.size.x - 40.0, "«%s» sta dentro il suo pulsante: %d in %d" % [words, wide, button.size.x])
	play.pressed.emit()
	await _wait()
	_check(_top() == "sorties" and root.gui_get_focus_owner() == _named(ui.top(), "LAUNCH"), "si apre la mappa, pronta a partire")
	_check(_dim(ui.top()).is_empty(), "nessun pulsante della mappa sembra spento: " + str(_dim(ui.top())))
	_check(_words(ui.top()).contains(Sorties.goal(a).name) and _words(ui.top()).contains(Sorties.goal(a).brief.get_slice(" ", 0)) and _words(ui.top()).contains(Sorties.goal(a).hits_text()), "e dice storia e ordini prima di decollare: " + _words(ui.top()))
	await _map_by_hand()
	await _arrows()
	ui.top()._select(b)
	_check(_named(ui.top(), "LOCKED") != null and _named(ui.top(), "LOCKED").disabled, "il secondo volo è ancora chiuso")
	ui.top()._select(a)
	var before: Array = [profile.stage_reached, profile.checkpoint.duplicate()]
	var flights: int = profile.runs_played
	_named(ui.top(), "LAUNCH").pressed.emit()
	await _until_flying()
	var sim: Sim = game.sim
	_check(sim.sortie != null and sim.sortie.id == a and _top() == "", "LAUNCH fa partire il volo")
	game.pause()
	await _wait()
	_check(_words(ui.top()).contains("MISSION 1") and _words(ui.top()).contains(Sorties.goal(a).hits_text()) and _buttons(ui.top()).slice(0, PAUSE.size()) == PAUSE, "la pausa parla del volo: " + _words(ui.top()))
	_check(_tip(ui.top(), "Mission before").disabled and _tip(ui.top(), "Next mission").disabled, "dal primo non si va indietro, e avanti è ancora chiuso")
	game.resume()
	sim.sortie.win(sim)
	await _until_result()
	var s: Control = ui.top()
	_check(_top() == "sortie_result" and _words(s).contains("MISSION COMPLETE") and _words(s).contains(Sorties.goal(a).name), "vinto, si vede il risultato: " + _words(s))
	_check(before == [profile.stage_reached, profile.checkpoint], "il volo lungo resta dov'era")
	_check(profile.runs_played == flights + 1, "e la missione conta fra i voli")
	_check(not ui.board.sending, "e alla classifica del sito non va niente")
	_check(root.gui_get_focus_owner() == _named(s, "NEXT MISSION"), "NEXT MISSION è già scelto")
	_named(s, "NEXT MISSION").pressed.emit()
	await _until_new(sim)
	_check(game.sim.sortie != null and game.sim.sortie.id == b, "e porta al secondo")
	await _until_flying()
	game.pause()
	await _wait()
	sim = game.sim
	_tip(ui.top(), "Mission before").pressed.emit()
	await _until_new(sim)
	await _until_flying()
	_check(game.sim.sortie != null and game.sim.sortie.id == a and game.state == game.State.PLAY, "dalla pausa la freccia porta al quadro prima, già in volo")
	game.pause()
	await _wait()
	sim = game.sim
	_tip(ui.top(), "Next mission").pressed.emit()
	await _until_new(sim)
	_check(game.sim.sortie != null and game.sim.sortie.id == b, "e l'altra a quello dopo")
	sim = game.sim
	sim.lives = 1
	sim.lose()
	await _until_result()
	s = ui.top()
	_check(_tip(s, "Mission before") != null and not _tip(s, "Mission before").disabled and _tip(s, "Next mission") != null, "anche alla fine del quadro ci sono le frecce")
	_check(_top() == "sortie_result" and _words(s).contains("SHOT DOWN"), "perso, dice perché: " + _words(s))
	_named(s, "FLY AGAIN").pressed.emit()
	await _until_new(sim)
	_check(game.sim.sortie != null and game.sim.sortie.id == b, "FLY AGAIN riparte subito dallo stesso")
	game.sim.lose()
	await _until_result()
	_named(ui.top(), "MAP").pressed.emit()
	await _wait(40)
	_check(_top() == "sorties" and _words(ui.top()).contains(Sorties.goal(b).name), "MAP torna alla mappa, sullo stesso volo: " + _words(ui.top()))
	sim = game.sim
	_named(ui.top(), "HANGAR").pressed.emit()
	await _wait()
	_named(ui.top(), "LAUNCH").pressed.emit()
	await _until_new(sim)
	_check(game.sim.sortie != null and game.sim.sortie.id == b, "si parte anche passando dall'hangar")
	await _new_wings()
	await _chapter_turn()
	profile.sortie_stars = {} as Dictionary[int, int]
	game.to_menu()
	await _wait(40)


## Le partite per due: dal menu al risultato, coi loro primati a parte.
func _duets() -> void:
	print("Partite per due")
	profile.duo_stars = {} as Dictionary[int, int]
	profile.duo_best = {} as Dictionary[int, int]
	ui.show_menu()
	await _wait()
	_named(ui.top(), "TWO PLAYERS").pressed.emit()
	await _wait()
	var s: Control = ui.top()
	_check(_top() == "duo" and root.gui_get_focus_owner() == _named(s, "LAUNCH"), "TWO PLAYERS apre la scelta, pronta a partire")
	_check(_words(s).contains("LIVE WIRE") and _words(s).contains(DuoBook.row(DuoBook.FIRST).how[0].get_slice(" ", 0)), "e dice come si gioca: " + _words(s))
	_check(_words(s).contains("COMPUTER"), "e che senza amico il secondo aereo lo guida il computer")
	_tip(s, "Next mission").pressed.emit()
	_check(_words(s).contains("TWO KEYS"), "la freccia passa alla seconda")
	_check(_named(s, "LAUNCH") == null, "che si apre vincendo la prima")
	_key(KEY_PAGEUP)
	await _wait()
	_check(_words(s).contains("LIVE WIRE"), "PAG SU torna indietro")
	_tip(s, "Watch the scene").pressed.emit()
	await _wait(2)
	_check(s._demo.visible and s._demo.match_id == DuoBook.FIRST and s._map.quiet, "il pulsante della scena fa vedere come si gioca")
	_tip(s, "Watch the scene").pressed.emit()
	await _wait(2)
	_check(not s._demo.visible and not s._map.quiet, "e la richiude")
	var missions: int = profile.missions_cleared()
	var flights: int = profile.runs_played
	_named(s, "LAUNCH").pressed.emit()
	await _until_flying()
	var sim: Sim = game.sim
	_check(sim.duo != null and sim.duo.id == DuoBook.FIRST and sim.mate != null and _top() == "", "LAUNCH fa partire la partita con tutti e due gli aerei")
	game.pause()
	await _wait()
	_check(_words(ui.top()).contains("MISSION 1") and _buttons(ui.top()).slice(0, PAUSE.size()) == PAUSE, "la pausa parla della partita: " + _words(ui.top()))
	game.resume()
	sim.sortie.win(sim)
	await _until_result()
	s = ui.top()
	_check(_top() == "duo_result" and _words(s).contains("MISSION COMPLETE"), "vinta, il risultato è di tutti e due: " + _words(s))
	_check(_words(s).contains("P1") and _words(s).contains("P2") and _words(s).contains("PLANES DOWN"), "coi numeri di ognuno")
	_check(profile.duo_stars.get(DuoBook.FIRST, 0) > 0 and not profile.sortie_stars.has(DuoBook.FIRST), "le stelle stanno a parte")
	_check(profile.missions_cleared() == missions and profile.runs_played == flights, "e non contano come missioni della campagna")
	_named(s, "NEXT MISSION").pressed.emit()
	await _until_new(sim)
	_check(game.sim.duo != null and game.sim.duo.id == DuoBook.FIRST + 1, "NEXT MISSION porta alla seconda")
	game.sim.lose()
	_check(game.sim.playing and game.sim.duo.down[Duo.ONE], "cade uno solo: si continua")
	game.sim.lose()
	await _until_result()
	_named(ui.top(), "MAP").pressed.emit()
	await _wait(40)
	_check(_top() == "duo" and _words(ui.top()).contains("TWO KEYS"), "MAP torna alla mappa, sulla stessa partita: " + _words(ui.top()))
	sim = game.sim
	_named(ui.top(), "HANGAR").pressed.emit()
	await _wait()
	_named(ui.top(), "LAUNCH").pressed.emit()
	await _until_new(sim)
	_check(game.sim.duo != null and game.sim.duo.id == DuoBook.FIRST + 1, "si parte anche passando dall'hangar")
	profile.duo_stars = {} as Dictionary[int, int]
	game.to_menu()
	await _wait(40)


## Un aereo si conquista con un volo preciso: la mappa lo mostra prima, la scheda lo dice, il risultato lo consegna. Una volta sola.
func _new_wings() -> void:
	var first: int = Garage.FLEET_AT[0]
	var who := Campaign.pilot(Garage.unlocked_by(first))
	profile.fleet_all = false
	profile.sortie_stars = {} as Dictionary[int, int]
	for n in range(1, first):
		profile.sortie_stars[Sorties.at(n)] = 1
	var here := Sorties.at(first)
	var s: Control = ui.open(&"sorties", {"sortie": here})
	await _wait()
	_check(_words(s).contains(who.plane_name), "la scheda del volo %d dice quale aereo si vince: %s" % [first, _words(s)])
	_check(s._map.prize(here) == who.id and s._map.prize(Sorties.after(here)) == &"", "e la mappa lo mostra accanto al volo")
	s._select(Sorties.before(here))
	_check(not _words(s).contains(who.plane_name), "gli altri voli non promettono niente")
	for turn in 2:
		var old: Sim = game.sim
		ui.sortie_requested.emit(here)
		await _until_new(old)
		game.sim.sortie.win(game.sim)
		await _until_result()
		var told := _words(ui.top())
		if turn == 0:
			_check(told.contains(who.plane_name) and profile.can_fly(who.id), "vinto, l'aereo è suo e il risultato lo dice: " + told)
		else:
			_check(not told.contains(who.plane_name), "rifacendo il volo non lo regala un'altra volta: " + told)
	s = ui.open(&"sorties", {"sortie": here})
	await _wait()
	_check(s._map.prize(here) == &"", "e dalla mappa sparisce")
	profile.fleet_all = true
	s = ui.open(&"sorties", {"sortie": Sorties.at(Garage.FLEET_AT[1])})
	await _wait()
	_check(s._map.prize(Sorties.at(Garage.FLEET_AT[1])) == &"", "chi ha già tutti gli aerei non vede premi che possiede")


## Un tocco sceglie un quadro della scena, una strisciata di lato porta a quello dopo, e l'immagine segue il dito.
func _map_by_hand() -> void:
	var map: Control = ui.top()._map
	var third := Sorties.at(3)
	var pin: Vector2 = map.pin_at(third)
	var at: Vector2 = map.clear_area.get_center()
	_finger(map, at, true)
	for i in 6:
		var m := InputEventMouseMotion.new()
		m.relative = Vector2(-30.0, 0.0)
		m.button_mask = MOUSE_BUTTON_MASK_LEFT
		map._gui_input(m)
	_check(map.pin_at(third).x < pin.x - 40.0, "l'illustrazione segue il dito: %d" % (map.pin_at(third).x - pin.x))
	_finger(map, at + Vector2(-180.0, 0.0), false)
	_check(ui.top().sortie == Sorties.at(2), "una strisciata porta al quadro dopo: %d" % ui.top().sortie)
	_finger(map, map.pin_at(third), true)
	_finger(map, map.pin_at(third), false)
	_check(ui.top().sortie == third, "un tocco sceglie il quadro: %d" % ui.top().sortie)
	ui.top()._select(Sorties.first())
	await _wait(90)
	_check(map.pin_at(third).distance_to(pin) < 30.0, "e l'immagine, finito di rimbalzare, torna al suo posto")


## Avanti e indietro fra i quadri senza uscire: con le frecce sullo schermo, la tastiera e il controller. A fine scena si va nella prossima.
func _arrows() -> void:
	var s: Control = ui.top()
	var map: Control = s._map
	var go: Control = _named(s, "LAUNCH")
	var many: int = map.pages[0].size()
	for i in many:
		_tip(s, "Next mission").pressed.emit()
	await _wait(2)
	_check(s.sortie == Sorties.at(many + 1) and map._page == 1, "le frecce passano da sole alla scena dopo: quadro %d, scena %d" % [Sorties.number(s.sortie), map._page + 1])
	_tip(s, "Mission before").pressed.emit()
	_check(s.sortie == Sorties.at(many) and map._page == 0, "e indietro a quella prima")
	s._select(Sorties.first())
	_tip(s, "Mission before").pressed.emit()
	_check(s.sortie == Sorties.last(), "prima del primo c'è l'ultimo")
	_tip(s, "Next mission").pressed.emit()
	_check(s.sortie == Sorties.first(), "e dopo l'ultimo il primo")
	go.grab_focus()
	await _press(&"ui_right")
	_check(s.sortie == Sorties.at(2) and root.gui_get_focus_owner() == go, "con LAUNCH scelto, destra va avanti e LAUNCH resta scelto")
	await _button(JOY_BUTTON_DPAD_RIGHT)
	_check(s.sortie == Sorties.at(3) and root.gui_get_focus_owner() == go, "anche con la croce del controller")
	await _axis(JOY_AXIS_LEFT_X, 1.0)
	await _axis(JOY_AXIS_LEFT_X, 0.9)
	_check(s.sortie == Sorties.at(4), "la levetta vale un passo per spinta: %d" % Sorties.number(s.sortie))
	await _axis(JOY_AXIS_LEFT_X, 0.0)
	await _button(JOY_BUTTON_LEFT_SHOULDER)
	_check(s.sortie == Sorties.at(3), "L1 torna indietro")
	s._open_chapter(3)
	_check(Sorties.chapter_of(s.sortie) == 3 and map._page == 6, "i numeri romani aprono il capitolo")
	s._select(Sorties.first())
	await _wait(2)


## Il pulsante con questo suggerimento: le frecce non hanno parole.
func _tip(s: Control, words: String) -> BaseButton:
	for c in _visible_controls(s):
		if c is BaseButton and c.tooltip_text == words:
			return c
	return null


func _finger(c: Control, at: Vector2, down: bool) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = down
	e.position = at
	c._gui_input(e)


## Il primo volo di un luogo comincia con la sua scena, una volta sola (tutte: `prova_scene.gd`). L'ultimo di tutti porta il telegramma.
func _chapter_turn() -> void:
	var closed := Sorties.ORDER.filter(func(id: int) -> bool: return Sorties.chapter_of(id) == 1).size()      # i quadri del capitolo 1, nell'ordine della mappa
	var first := Sorties.at(closed + 1)
	for n in range(1, closed + 1):
		profile.sortie_stars[Sorties.at(n)] = 1
	var reached: int = profile.stage_reached
	profile.scenes_seen.erase(SceneBook.before(first))
	var sim: Sim = game.sim
	ui.sortie_requested.emit(first)
	await _wait(40)
	_check(_top() == "scene", "prima del volo %d c'è la scena del luogo: %s" % [first, _top()])
	if _top() == "scene":
		ui.top().skip()
	await _until_new(sim)
	_check(game.sim.sortie != null and game.sim.sortie.id == first, "e poi si vola")
	game.sim.sortie.win(game.sim)
	await _until_result()
	sim = game.sim
	ui.sortie_requested.emit(first)
	await _until_new(sim)
	_check(game.sim != sim and game.sim.sortie.id == first, "rifacendolo la scena non torna")
	sim = game.sim
	ui.sortie_requested.emit(Sorties.last())
	await _until_new(sim)
	game.sim.sortie.win(game.sim)
	for i in 1200:
		await process_frame
		if _top() == "scene":
			ui.top().skip()
		elif _top() == "finale":
			break
	_check(_top() == "finale" and not ui.board.sending, "vinto l'ultimo arriva il telegramma: " + _top())
	_named(ui.top(), "CONTINUE").pressed.emit()
	await _wait()
	_check(_top() == "sortie_result" and _named(ui.top(), "MAP") != null, "e poi il risultato: " + _top())
	_check(profile.stage_reached == reached, "e il volo lungo non va avanti")
	for step: Array in [[0, "ROOKIE"], [4, "ROOKIE"], [5, "VETERAN"], [20, "FLIGHT ACE"], [35, "ACE COMMANDER"], [49, "ACE COMMANDER"], [50, "SQUADRON LEGEND"]]:
		profile.sortie_stars = {} as Dictionary[int, int]
		for n in range(1, step[0] + 1):
			profile.sortie_stars[Sorties.at(n)] = 1
		ui.show_menu()
		ui.open(&"records")
		await _wait()
		_check(_words(ui.top()).contains("CURRENT RANK | %s |" % step[1]), "con %d missioni vinte il grado è %s" % [step[0], step[1]])
	_check(_words(ui.top()).contains("| M1 |") or _words(ui.top()).contains("| M11 |"), "e il registro dei voli nomina le missioni: " + _words(ui.top()))


func _until_result() -> void:
	for i in 1200:
		await process_frame
		if _top() in ["sortie_result", "duo_result"]:
			return


func _until_new(old: Sim) -> void:
	for i in 600:
		if game.sim != old:
			return
		await process_frame


# ================= potenziamenti =================

func _shop_row(id: StringName) -> Control:
	return ui.top()._upgrades.rows[id]


## Il pulsante con la moneta dice che nell'hangar c'è qualcosa che ci si può permettere.
func _calls(id: StringName, args: Dictionary = {}) -> bool:
	ui.show_menu()
	var s: Control = ui.top() if id == &"main" else ui.open(id, args)
	return (s._tabs[&"upgrades"] if id == &"hangar" else s._shop).icon != null


func _upgrades() -> void:
	print("Potenziamenti")
	var cost := Upgrades.price(&"guns", 0)
	profile.load_from(SAVE)
	profile.fleet_all = true
	profile.upgrades.clear()
	profile.powers.clear()
	profile.xp.clear()
	profile.coins_spent = 0
	profile.total_coins = 0
	_check(not _calls(&"main") and not _calls(&"hangar") and not _calls(&"debrief", RUN), "senza monete nessun pulsante chiama nell'hangar")
	profile.total_coins = cost
	_check(_calls(&"main") and _calls(&"hangar") and _calls(&"debrief", RUN), "con le monete giuste lo fanno menu, hangar e rapporto")
	ui.show_menu()
	ui.open(&"hangar")
	await _wait()
	ui.top()._tabs[&"upgrades"].grab_focus()
	await _key(KEY_ENTER)
	await _wait(4)
	var guns := _shop_row(&"guns")
	_check(_top() == "hangar" and guns.is_visible_in_tree() and ui.top()._plane.is_visible_in_tree(), "i potenziamenti sono nell'hangar, accanto all'aereo")
	ui.show_menu()
	ui.open(&"hangar", {"tab": &"upgrades"})
	await _wait(4)
	guns = _shop_row(&"guns")
	_check(guns.buy.has_focus() and not guns.buy.disabled, "aprendo da lì la scelta parte dal primo che ci si può permettere")
	await _key(KEY_ENTER)
	await _wait()
	_check(profile.levels().get(&"guns", 0) == 1 and profile.wallet() == 0, "Invio compra e toglie le monete")
	_check(Upgrades.IDS.all(func(id: StringName) -> bool: return _shop_row(id).buy.disabled), "finite le monete i prezzi si spengono")
	await _key(KEY_ENTER)
	_check(profile.levels().get(&"guns", 0) == 1, "e Invio non compra a debito")
	var hangar: Control = ui.top()
	_check(hangar._tabs[&"upgrades"].has_focus(), "e la scelta non resta su un prezzo spento")
	profile.total_coins = cost * 9
	hangar._show()
	_check(guns.buy.disabled and guns.buy.text == "NEEDS II" and not _shop_row(&"missiles").buy.disabled, "il secondo livello aspetta il secondo grado della stella, e c'è scritto")
	profile.total_coins = cost
	while hangar.pilot().id != &"kofi":
		hangar._step(1)
	await _wait(4)
	_check(profile.pilot != &"kofi" and _shop_row(&"missiles").now.text.contains(" 4 "), "i numeri sono dell'aereo che si sta guardando: %s" % _shop_row(&"missiles").now.text)
	_check(_words(ui.top()).contains(Campaign.pilot(&"kofi").plane_name) and _shop_row(&"guns").pips.value == 0, "c'è scritto quale, e ha i suoi livelli")
	await _key(KEY_ESCAPE)
	_check(_top() == "main_menu", "Esc torna al menu")
	profile.total_coins = 1000000
	profile.powers[profile.pilot] = Upgrades.MAX
	ui.open(&"hangar", {"tab": &"upgrades"})
	await _wait(4)
	for i in Upgrades.MAX:
		_shop_row(&"guns").buy.pressed.emit()
	await _wait()
	_check(profile.levels()[&"guns"] == Upgrades.MAX and _shop_row(&"guns").buy.disabled and _shop_row(&"guns").buy.text == "MAX", "all'ultimo livello il pulsante dice MAX")
	Input.emulate_touch_from_mouse = true
	await _swipe(_rect(_shop_row(&"bombs").buy).get_center(), Vector2(3, 2), 2)
	_check(profile.levels().get(&"bombs", 0) == 1, "si compra anche con il dito")
	Input.emulate_touch_from_mouse = false
	# Un aereo speciale, nel gioco chiuso: si vede, si compra dall'hangar e poi si sceglie
	profile.load_from(SAVE)
	profile.fleet_all = false
	var was: bool = profile.everything_open
	profile.everything_open = false
	profile.planes.clear()
	profile.coins_spent = 0
	profile.total_coins = Garage.SPECIAL[&"sora"] - 1
	hangar = ui.open(&"hangar")
	await _wait()
	hangar._choose(Campaign.PILOT_IDS.find(&"sora"))
	_check(hangar._go.disabled and K.fmt_int(Garage.SPECIAL[&"sora"]) in hangar._go.text, "di un aereo speciale si legge il prezzo: %s" % hangar._go.text)
	profile.total_coins += 1
	hangar._show()
	hangar._go.pressed.emit()
	await _wait()
	_check(profile.can_fly(&"sora") and profile.wallet() == 0 and _top() == "hangar" and hangar._go.text == "SELECT", "con le monete giuste si compra e resta lì: %s" % hangar._go.text)
	profile.everything_open = was
	profile.load_from(SAVE)
	profile.fleet_all = true
	ui.show_menu()


func _powers() -> void:
	print("Potere della stella")
	var cost := Powers.price(1)
	var give := func(who: StringName, free: int) -> void: profile.xp[who] = Powers.spent(who, profile.powers.get(who, 0), who in profile.power_gifts) + free
	profile.load_from(SAVE)
	profile.powers.clear()
	profile.xp.clear()
	profile.xp_gifts.clear()
	profile.total_coins = 0
	profile.power_gifts.assign(Campaign.PILOT_IDS)
	var mine: StringName = profile.pilot
	give.call(mine, cost - 1)
	ui.show_menu()
	_check(ui.top()._shop.icon == null, "senza abbastanza esperienza il menu non chiama")
	give.call(mine, cost + 5)
	ui.show_menu()
	_check(ui.top()._shop.icon == UiStyle.icon(&"ui_star") and ui.top().shop_tab() == &"star", "quando basta, HANGAR ha la stella")
	ui.open(&"hangar", {"tab": &"star"})
	await _wait(4)
	var page: Control = ui.top()
	var star: Control = page._star
	_check(page.pilot().id == mine and star.is_visible_in_tree() and not page._upgrades.is_visible_in_tree(), "il potere è una pagina dell'hangar, sull'aereo scelto")
	_check(star.buy.has_focus() and K.fmt_int(cost) in star.buy.text and star.pips.have == 1, "la scelta parte dal grado che si può comprare")
	_check(star.next.text.replace("\n", " ") == Powers.card(page.pilot().special, 2), "si legge che cosa aggiunge")
	await _key(KEY_ENTER)
	await _wait()
	_check(profile.power_rank(mine) == 2 and profile.xp_free(mine) == 5, "Invio compra e toglie l'esperienza")
	_check(star.buy.disabled and page._tabs[&"star"].has_focus() and star.pips.have == 2 and K.fmt_int(Powers.price(2) - 5) in star.note.text, "finita l'esperienza la scelta passa alla linguetta e si legge quanta ne manca")
	await _key(KEY_ENTER)
	_check(profile.power_rank(mine) == 2, "e Invio non compra a debito")
	give.call(&"kofi", 100000)
	while page.pilot().id != &"kofi":
		page._step(1)
	for i in Powers.MAX:
		star.buy.pressed.emit()
	_check(profile.power_rank(&"kofi") == Powers.MAX and star.buy.disabled and star.buy.text == "MAX", "all'ultimo grado il pulsante dice MAX")
	var was: bool = profile.everything_open
	profile.fleet_all = false
	profile.everything_open = false
	while page.pilot().id != &"colette":
		page._step(1)
	_check(star.buy.disabled and str(Garage.fleet_need(&"colette")) in page._go.text, "di un aereo chiuso si legge quando si apre")
	profile.power_gifts.clear()
	give.call(&"marco", Powers.price(0))
	while page.pilot().id != &"marco":
		page._step(1)
	_check(star.pips.have == 0 and K.fmt_int(Powers.price(0)) in star.buy.text and not star.buy.disabled, "dove il primo grado manca si compra da lì")
	profile.fleet_all = true
	profile.everything_open = was
	var seen: Array[StringName] = []
	for i in Campaign.PILOT_IDS.size():
		seen.append(page.pilot().id)
		_check(page._picture.texture != null and page._plane_name.text == page.pilot().special_name, "%s ha la sua immagine e il suo nome" % page.pilot().id)
		await _key(KEY_PAGEDOWN)
	_check(Campaign.PILOT_IDS.all(func(id: StringName) -> bool: return id in seen), "sfogliando si vedono tutti gli aerei")
	var on: StringName = page.pilot().id
	Input.emulate_touch_from_mouse = true
	var spot := _rect(page._picture)
	await _swipe(spot.position + spot.size * Vector2(0.7, 0.85), Vector2(-260, 0), 6)
	_check(page.pilot().id != on, "trascinando l'immagine si passa all'aereo dopo")
	Input.emulate_touch_from_mouse = false
	on = page.pilot().id
	page._tabs[&"upgrades"].pressed.emit()
	_check(page.pilot().id == on and page._upgrades.is_visible_in_tree() and page._plane.is_visible_in_tree(), "cambiando pagina l'aereo resta quello")
	await _key(KEY_ESCAPE)
	_check(_top() == "main_menu", "Esc torna al menu")
	profile.load_from(SAVE)
	profile.fleet_all = true
	ui.show_menu()


# ================= strumenti in volo =================

func _flight_signs() -> void:
	print("Strumenti in volo")
	# Come si presentano davvero: Safari su iPhone, Chrome, e chi non dice niente.
	for pad: Array in [["DualSense Wireless Controller Extended Gamepad", Glyph.Family.PLAYSTATION], ["DUALSHOCK 4 Wireless Controller Extended Gamepad", Glyph.Family.PLAYSTATION],
			["Wireless Controller (STANDARD GAMEPAD Vendor: 054c Product: 09cc)", Glyph.Family.PLAYSTATION], ["Pro Controller (STANDARD GAMEPAD Vendor: 057e Product: 2009)", Glyph.Family.NINTENDO],
			["Xbox Wireless Controller Extended Gamepad", Glyph.Family.XBOX], ["", Glyph.Family.XBOX]]:
		_check(Glyph.family_of(pad[0]) == pad[1], "tasti giusti per «%s»" % pad[0])
	for how: String in ["VIEW", "TAB", "pausa"]:
		profile.tutorial_done = false
		game.start_training()
		await _wait(60)
		_heard.clear()
		match how:
			"TAB": await _key(KEY_TAB)
			"VIEW": await _button(JOY_BUTTON_BACK)
			"pausa":
				game.pause()
				await _wait()
				await _button(JOY_BUTTON_DPAD_DOWN)
				await _button(JOY_BUTTON_A)
		await _wait()
		_check(_heard.count(&"tutorial_skipped") == 1 and game.sim.tutorial == null and not paused, "SKIP con %s %s" % [how, _heard])
		await _key(KEY_TAB)
		_check(_heard.count(&"tutorial_skipped") == 1, "in volo quel comando non fa altro")
		game.to_menu()
		await _wait(40)
	var gauges: Control = ui.hud.gauges
	var w: float = gauges._digits.get_string_size("8,888,888", HORIZONTAL_ALIGNMENT_LEFT, -1, 88).x / 2.0
	_check(w <= gauges.SCORE_HALF, "le icone degli aerei si fermano prima di un punteggio di sette cifre (%d)" % w)
	game.start(9)
	await _wait(10)
	var s: Sim = game.sim
	s.new_threat.emit(&"gunship")
	var early := false
	while s.banner_t > 0.0 or ui.hud.radio.busy():
		s.inv = 9.0
		early = early or ui.hud.cards._card != &""
		await process_frame
	await _wait(30)
	_check(not early and ui.hud.cards._card != &"", "la scheda del nemico aspetta il titolo del quadro e chi sta parlando")
	for b: Control in [ui.hud.bomb_button, ui.hud.missile_button]:
		var at := _rect(b).get_center()
		s.input_target = root.get_canvas_transform().affine_inverse() * at
		for i in 90:
			s.inv = 9.0
			await process_frame
		_check(b.modulate.a < 0.5, "l'aereo nell'angolo si vede sotto il pulsante (%.2f)" % b.modulate.a)
	s.input_target = Vector2(K.W / 2.0, 300)
	for i in 60:
		s.inv = 9.0
		await process_frame
	_check(ui.hud.bomb_button.modulate.a == 1.0 and ui.hud.missile_button.modulate.a == 1.0, "e poi il pulsante torna pieno")
	game.to_menu()
	await _wait(40)


# ================= pacchi del web =================

## Al posto di platforms/web/shell.js: i pacchi arrivano quando lo dice la prova.
class FakePage extends RefCounted:
	var arrived: Array[String] = []
	var wanted: Array[String] = []
	## Pacco guasto al primo tentativo, pacco sparito dal sito e quante volte la pagina si è ricaricata.
	var broken := ""
	var lost := ""
	var renewed := 0

	func status(pack: String) -> int:
		return 3 if lost == pack else (1 if arrived.has(pack) else 0)

	func received(pack: String) -> float:
		return size(pack) * (1.0 if arrived.has(pack) else 0.4)

	func size(_pack: String) -> float:
		return 2e7

	func want(pack: String) -> void:
		wanted.push_front(pack)

	func mount(pack: String) -> String:
		return "user://manca.pck" if broken == pack else "user://prova_pacco.pck"

	func again(pack: String) -> void:
		broken = ""
		arrived.erase(pack)

	func renew() -> bool:
		renewed += 1
		return true


## Le immagini del quadro si leggono in più fotogrammi, quanti dipende dal computer.
func _until_flying() -> void:
	for i in 600:
		if game.state == game.State.PLAY:
			return
		await process_frame


func _packs() -> void:
	print("Pacchi del web")
	var file := PCKPacker.new()
	file.pck_start("user://prova_pacco.pck")
	file.add_file("res://prova_pacco.txt", "res://project.godot")
	file.flush()
	var packs := root.get_node("ExtraPack")
	var page := FakePage.new()
	packs._page = page
	packs._missing.assign(packs.PACKS + packs.ON_DEMAND)
	packs.complete = false
	packs.set_process(true)
	game.to_menu()
	ui.open(&"hangar")
	await _wait()
	_check(_top() == "wait" and page.wanted[0] == "hangar", "l'hangar senza immagini apre l'attesa e passa davanti")
	await _key(KEY_ESCAPE)
	_check(_top() == "main_menu" and not packs.is_waiting(), "Esc rinuncia e torna al menu")
	ui.open(&"hangar")
	page.lost = "hangar"
	await _polled()
	_check(_top() == "wait" and page.renewed == 1, "se i pezzi sul sito non ci sono più, la pagina si ricarica una volta")
	page.lost = ""
	page.arrived.append("hangar")
	await _polled()
	_check(_top() == "hangar" and ui._stack.size() == 2, "arrivate le immagini si apre l'hangar, una volta sola: %s %s %s" % [_top(), ui._stack.size(), packs._awaited])
	ui.play_requested.emit(2, &"vega")
	await _wait()
	_check(_top() == "wait" and page.wanted.slice(0, 2) == ["flight", "chapter_1"], "il decollo aspetta il volo e poi il quadro")
	var pilot: StringName = root.get_node("Profile").pilot
	root.get_node("Profile").pilot = &"marco"
	_check(packs.packs_for(1) == [&"flight", &"planes"], "con un altro pilota si aspetta anche il suo aereo")
	root.get_node("Profile").pilot = &"sora"
	_check(packs.packs_for(1) == [&"flight", &"shinden"], "un aereo con il suo pacco aspetta solo quello")
	_check(not page.wanted.has("shinden"), "e finché nessuno lo sceglie non si scarica")
	root.get_node("Profile").pilot = pilot
	await _key(KEY_ENTER)
	page.arrived.append("flight")
	await _polled()
	_check(_top() == "wait" and game.state == game.State.MENU, "con un pacco solo non si parte")
	page.broken = "chapter_1"
	page.arrived.append("chapter_1")
	await _polled()
	_check(_top() == "wait" and not packs.has(&"chapter_1") and page.arrived == ["hangar", "flight"], "un pacco che non si apre si richiede di nuovo")
	page.arrived.append("chapter_1")
	await _until_flying()
	_check(_top() == "" and game.state == game.State.PLAY and ui.hud.visible, "con tutti e due si vola")
	page.arrived.append_array(["menu", "saga", "music", "planes", "gallery", "music_1"])
	await _polled()
	_check(packs.has(&"music") and not packs.has(&"music_1"), "le prime musiche entrano anche in volo, le altre dopo")
	packs.open_songs(2)
	_check(packs.has(&"music_1") and packs.songs_for(8) == &"music_3" and packs.songs_for(Survival.STAGE) == &"music_zombies",
			"quelle del quadro dopo si aprono a schermo nero, fra un quadro e l'altro")
	_check(packs.packs_for(Survival.STAGE) == [&"flight", &"zombies"], "le ondate vogliono solo il volo e gli zombie")
	packs.wait_for(8)
	await _wait()
	_check(_top() == "wait" and not ui.can_go_back(), "a fine quadro si aspetta il teatro dopo, senza tasto indietro")
	await _key(KEY_ESCAPE)
	_check(_top() == "wait", "ed Esc non lascia la partita a metà")
	game.pause()
	page.arrived.append_array(["chapter_2", "music_2", "chapter_3", "music_3", "chapter_4", "music_4", "zombies", "music_zombies"])
	await _polled()
	_check(_top() == "pause" and paused, "se intanto è scattata la pausa, si trova la pausa")
	game.resume()
	ui.show_game_over(RUN)
	await _wait()
	_check(_top() == "wait", "il rapporto aspetta la sua illustrazione")
	page.arrived.append("charts")
	await _polled()
	_check(_top() == "debrief" and ui._stack.size() == 1 and packs.complete, "poi si apre, e non manca più niente")
	game.to_menu()
	await _wait()
	var hangar: Control = ui.open(&"hangar")
	hangar._choose(Campaign.PILOT_IDS.find(&"sora"))
	hangar._choose(Campaign.PILOT_IDS.find(&"mei"))
	await _wait(60)
	_check(page.wanted.has("warhawk") and not page.wanted.has("shinden"), "si scarica l'aereo su cui ci si ferma, non quelli di passaggio")
	page.arrived.append("warhawk")
	await _polled()
	_check(packs.has(&"warhawk") and not packs.has(&"shinden"), "e si apre anche quando tutto il resto è già arrivato")
	game.to_menu()
	await _wait()
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://prova_pacco.pck"))
