extends SceneTree
## Controlla le scene fra un luogo e l'altro della campagna: ogni luogo ha la sua, scritta bene e breve, si legge su ogni schermo, si
## salta in qualsiasi momento, parte da sola una volta e poi si vola.
## Non nomina le classi dell'interfaccia: in uno script di prova non si possono compilare prima degli autoload.
## xvfb-run -a godot --path . --script res://tests/ui/prova_scene.gd        (va anche con --headless)

const SAVE := "user://scene_profilo.json"
const SIZES: Array[Vector2i] = [Vector2i(1080, 1920), Vector2i(1080, 2340), Vector2i(1536, 2048), Vector2i(1920, 1080), Vector2i(2340, 1080)]
const MAX_LETTERS := 88
const MAX_LINES := 3
## Battute in una scena, e secondi che dura se nessuno tocca niente.
const MAX_SAID := 6
const SECONDS := Vector2(8.0, 45.0)
const STEP := 1.0 / 30.0

var _errors := 0
var _main: Node
var ui: Node
var profile: Node


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, what: String, more: Variant = "") -> void:
	if not ok:
		_errors += 1
	print("%s  %s %s" % ["OK" if ok else "NO", what, "" if ok else str(more)])


func _run() -> void:
	root.size = SIZES[0]
	profile = root.get_node("Profile")
	for end: String in ["", ".bak"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE + end))
	profile.load_from(SAVE)
	profile.tutorial_done = true
	_main = (load("res://scenes/boot/main.tscn") as PackedScene).instantiate()
	root.add_child(_main)
	ui = _main.ui
	await process_frame
	_scripts()
	_packed()
	await _on_screens()
	await _alone()
	await _still()
	await _then_we_fly()
	await _the_end()
	print("TUTTO BENE" if _errors == 0 else "ERRORI: %d" % _errors)
	quit(mini(_errors, 1))


# ================= i copioni =================

## Sul web ogni sfondo deve stare in un pacco che `GameUI.play_scene` aspetta per quel luogo, se no la scena parte con quello sbagliato.
func _packed() -> void:
	var packs: Node = root.get_node("ExtraPack")
	var plan: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://platforms/web/pacchi.json"))
	var late: Array[String] = []
	for scene in SceneBook.all():
		var ready: Array = packs.packs_for(SceneBook.place_of(scene)) + [packs.SAGA, packs.CHARTS]
		var lines: Array = SceneBook.ENDING if scene == SceneBook.END else SceneBook.PLACES[SceneBook.place_of(scene)]
		for line: String in lines:
			if line.begins_with("over "):
				var file := "assets/ui/saga/place_%02d.webp" % int(line.get_slice(" ", 1))
				var home := ""
				for pack: String in plan:
					if home == "" and plan[pack].any(func(p: String) -> bool: return file.match(p.trim_prefix("~"))):
						home = pack
				if StringName(home) not in ready:
					late.append("%s: %s è in «%s»" % [scene, file.get_file(), home])
	_check(late.is_empty(), "nel browser ogni scena trova i suoi sfondi già arrivati", late)


func _scripts() -> void:
	var sky: GDScript = load("res://scripts/ui/crossing.gd")
	var wrong: Array[String] = []
	var guests: Array[StringName] = []
	for place in Sorties.PLACES:
		if not SceneBook.PLACES.has(place):
			wrong.append("il luogo %d non ha una scena" % place)
	for place: int in SceneBook.PLACES:
		if place not in Sorties.PLACES:
			wrong.append("la scena %d non è di nessun luogo" % place)
	for scene in SceneBook.all():
		for who in Campaign.PILOT_IDS:
			_script(wrong, sky, scene, who)
		for who in SceneBook.guests(scene, &"vega") + SceneBook.guests(scene, &"ooma"):
			if who not in guests:
				guests.append(who)
	_check(wrong.is_empty(), "Ogni luogo ha la sua scena, breve e scritta bene, con ogni pilota", "\n   ".join(wrong.slice(0, 12)))
	var silent := Campaign.PILOT_IDS.filter(func(id: StringName) -> bool: return id not in guests)
	_check(silent.is_empty(), "Ogni pilota ha una scena in cui parla anche se non lo si è scelto", silent)
	var doubled: Array[StringName] = []
	for id in Sorties.ORDER:
		var scene := SceneBook.before(id)
		if scene == &"" and Sorties.of_place(Sorties.place_of(id))[0] == id or scene != &"" and scene in doubled:
			wrong.append(str(id))
		if scene != &"":
			doubled.append(scene)
	_check(doubled.size() == Sorties.PLACES.size() and wrong.is_empty(), "La scena sta solo prima del primo quadro del luogo", [doubled.size(), wrong])
	for id in Campaign.PILOT_IDS:
		if not ResourceLoader.exists("res://assets/ui/saga/wing_%s.webp" % Campaign.pilot(id).sprite) or Speaker.face(id) == null:
			wrong.append(id)
	_check(wrong.is_empty(), "Ogni pilota ha l'aereo da lontano e il volto", wrong)


func _script(wrong: Array[String], sky: GDScript, scene: StringName, pilot: StringName) -> void:
	var beats := SceneBook.beats(scene, pilot)
	var said := 0
	var arrived := false
	for i in beats.size():
		var b := beats[i]
		var where := "%s, passo %d" % [scene, i]
		match b.kind:
			&"over":
				if not ResourceLoader.exists("res://assets/ui/saga/place_%02d.webp" % b.place) or b.id not in SceneryLight.ALL:
					wrong.append("%s: luogo %d o luce «%s»" % [where, b.place, b.id])
				arrived = arrived or b.place == SceneBook.place_of(scene)
			&"see":
				if b.id not in sky.SIGHTS:
					wrong.append("%s: che cos'è «%s»?" % [where, b.id])
			&"card":
				_letters(wrong, where, UiStyle.TITLE, b.words)
				if i + 1 >= beats.size() or beats[i + 1].kind != &"over":
					wrong.append("%s: dopo una scritta sul nero ci vuole uno stacco" % where)
			&"say":
				said += 1
				if not Speaker.CAST.has(b.id) and b.id not in Campaign.PILOT_IDS:
					wrong.append("%s: chi è «%s»?" % [where, b.id])
				_letters(wrong, where, UiStyle.SEMI, b.words)
				if b.words.length() > MAX_LETTERS:
					wrong.append("%s: %d lettere" % [where, b.words.length()])
				if i > 0 and beats[i - 1].kind == &"card":
					wrong.append("%s: si parla sopra al nero" % where)
	if said == 0 or said > MAX_SAID or not arrived or beats.back().kind != &"say":
		wrong.append("%s: %d battute, arrivo %s" % [scene, said, arrived])


func _letters(wrong: Array[String], where: String, font: Font, words: String) -> void:
	for i in words.length():
		if not font.has_char(words.unicode_at(i)):
			wrong.append("%s: manca la lettera «%s»" % [where, words[i]])


# ================= sullo schermo =================

func _open(scene: StringName) -> Control:
	ui.show_menu()
	var s: Control = ui.open(&"scene", {"scene": scene})
	s.set_process(false)      # il tempo lo decide la prova
	return s


## Ogni battuta di ogni scena su ogni misura: tre righe al massimo, dentro lo schermo, lontano da SKIP e sotto l'aereo.
func _on_screens() -> void:
	for wh in SIZES:
		root.size = wh
		await process_frame
		await process_frame
		var bad: Array[String] = []
		for scene in SceneBook.all():
			var s := _open(scene)
			await process_frame
			var view := root.get_visible_rect()
			while true:
				var b: SceneBook.Beat = s._beats[s._at]
				if b.kind == &"say":
					_place(bad, "%s «%s»" % [scene, b.words.left(16)], s, view)
				if s._at + 1 >= s._beats.size():
					break
				s._step()
		_check(bad.is_empty(), "Si legge tutto a %dx%d" % [wh.x, wh.y], "\n   ".join(bad.slice(0, 6)))
	root.size = SIZES[0]
	await process_frame


func _place(bad: Array[String], what: String, s: Control, view: Rect2) -> void:
	var talk: Rect2 = s._talk.get_global_transform() * Rect2(Vector2.ZERO, s._talk.get_combined_minimum_size().max(s._talk.size))
	if s._body.text.split("\n").size() > MAX_LINES:
		bad.append(what + ": troppe righe")
	if not s.area.grow(1.0).encloses(talk):
		bad.append("%s: fuori dallo schermo %s" % [what, talk])
	if talk.intersects(s._skip.get_global_rect()) or not view.encloses(s._skip.get_global_rect()):
		bad.append(what + ": SKIP coperto o fuori")
	var plane: Control = s._sky._hero
	if plane != null and plane.get_global_rect().get_center().y > talk.position.y:
		bad.append(what + ": l'aereo è sotto le parole")


## Senza toccare niente va avanti da sola e finisce; la bocca dei piloti, che non ne hanno una aperta, non si muove.
func _alone() -> void:
	var bad: Array[String] = []
	var longest := 0.0
	for scene in SceneBook.all():
		var s := _open(scene)
		var t := 0.0
		while not s._leaving and t < 120.0:
			s._process(STEP)
			t += STEP
		longest = maxf(longest, t)
		if t < SECONDS.x or t > SECONDS.y:
			bad.append("%s: %.1f s" % [scene, t])
	_check(bad.is_empty(), "Le scene vanno avanti da sole, la più lunga dura %.0f secondi" % longest, bad)
	ui.show_menu()
	await process_frame


## Con «meno movimento» lo sfondo sta fermo e le parole ci sono subito; senza lampi il Lampo non abbaglia.
func _still() -> void:
	var settings := root.get_node("Settings")
	settings.reduced_motion = true
	settings.reduced_flashes = true
	var s := _open(&"4")
	s._step()
	await process_frame
	s._process(STEP)
	var before: float = s._sky._t
	await process_frame
	await process_frame
	_check(s._sky._t == before and s._body.visible_characters == -1, "Con meno movimento lo sfondo è fermo e la battuta è già scritta", [s._sky._t, s._body.visible_characters])
	settings.reduced_motion = false
	settings.reduced_flashes = false
	ui.show_menu()
	await process_frame


# ================= e poi si vola =================

func _top() -> String:
	return String(ui.top().id) if ui.top() != null else ""


func _until(done: Callable) -> bool:
	for i in 1500:
		if done.call():
			return true
		await process_frame
	return false


func _flying(id: int) -> bool:
	var game := root.get_node("Game")
	return game.state == game.State.PLAY and game.sim.sortie != null and game.sim.sortie.id == id


func _then_we_fly() -> void:
	var game := root.get_node("Game")
	for how: String in ["SKIP", "indietro", "tocchi"]:
		var place: int = {"SKIP": 1, "indietro": 4, "tocchi": 9}[how]
		var first: int = Sorties.of_place(place)[0]
		game.to_menu()
		ui.open(&"sorties", {"sortie": first})
		ui.sortie_requested.emit(first)
		ui.sortie_requested.emit(first)      # un doppio tocco su LAUNCH non deve far partire due scene
		await _until(func() -> bool: return _top() == "scene")
		var s: Control = ui.top()
		_check(_top() == "scene", "Il primo volo del luogo %d comincia con la scena" % place, _top())
		if _top() != "scene":
			return
		match how:
			"SKIP":
				s._skip.pressed.emit()
				s.skip()
			"indietro":
				var e := InputEventAction.new()
				e.action = &"ui_cancel"
				e.pressed = true
				ui._unhandled_input(e)
			"tocchi":
				for i in 40:      # chi ha fretta tocca a raffica, anche mentre si fa nero
					if is_instance_valid(s):
						s._next.pressed.emit()
					await process_frame
		await _until(_flying.bind(first))
		_check(_flying(first), "Chiusa con %s si vola" % how, _top())
		game.to_menu()
		ui.sortie_requested.emit(first)
		var again := false
		for i in 1500:
			again = again or _top() == "scene"
			if _flying(first):
				break
			await process_frame
		_check(_flying(first) and not again, "e la seconda volta si parte subito")
	profile.load_from(SAVE)
	_check(profile.scenes_seen.size() == 3 and &"9" in profile.scenes_seen, "Le scene viste restano nel salvataggio", profile.scenes_seen)
	game.to_menu()
	# Dalla mappa si rivede quando si vuole, e dopo si torna lì.
	var first: int = Sorties.of_place(9)[0]
	ui.open(&"sorties", {"sortie": first})
	var page: Control = ui.top()
	page._scene.pressed.emit()
	await _until(func() -> bool: return _top() == "scene")
	_check(_top() == "scene", "Dalla mappa la scena si rivede", _top())
	if _top() == "scene":
		ui.top().skip()
	await _until(func() -> bool: return _top() == "sorties")
	_check(ui.top() == page, "e poi si torna alla mappa", _top())
	page._select(Sorties.after(first))
	_check(not page._scene.visible, "Il pulsante c'è solo sul primo quadro del luogo")


func _the_end() -> void:
	var game := root.get_node("Game")
	game.to_menu()
	profile.see_scene(SceneBook.before(Sorties.last()) if SceneBook.before(Sorties.last()) != &"" else &"11")
	ui.sortie_requested.emit(Sorties.last())
	await _until(_flying.bind(Sorties.last()))
	game.sim.sortie.win(game.sim)
	await _until(func() -> bool: return _top() == "scene")
	_check(_top() == "scene" and ui.top().args.scene == SceneBook.END, "Vinto l'ultimo quadro c'è la scena finale", _top())
	if _top() == "scene":
		ui.top().skip()
	await _until(func() -> bool: return _top() == "finale")
	_check(_top() == "finale", "e poi il telegramma del comando", _top())
