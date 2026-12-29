extends SceneTree
## L'officina (docs/OFFICINA.md): aerei da aprire, grado, allestimento, assetto, salvataggio e vernice in volo.
## godot --headless --path . --script res://tests/prova_officina.gd   (pochi secondi; usa un suo file di salvataggio)

const FILE := "user://prova_officina.json"
const FOLDER := "res://assets/paint/"
## Si carica a gioco avviato: prima, con --script, gli autoload che usa non ci sono ancora.
const PAINT := "res://scripts/view/paint_job.gd"

var _errors := 0
var _game: Node
var _profile: Node


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_game = root.get_node("Game")
	_profile = root.get_node("Profile")
	_profile.everything_open = false      # qui si provano i lucchetti: il gioco in prova li tiene aperti (vedi Profile.everything_open)
	_fleet()
	_old_save()
	_grades()
	_setups()
	_balance()
	_maps()
	await _career()
	# Un errore nel mezzo interrompe la funzione senza contarsi: la sezione vale solo se arriva in fondo.
	_check(await _paint_in_flight() == true, "la prova in volo è arrivata in fondo")
	_clean()
	print("TUTTO BENE" if _errors == 0 else "ERRORI: %d" % _errors)
	quit(mini(_errors, 1))


func _check(ok: bool, what: String) -> void:
	_errors += 0 if ok else 1
	print("  ok  " if ok else "  NO  ", what)


func _clean() -> void:
	for end: String in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(FILE + end):
			DirAccess.remove_absolute(FILE + end)


func _fresh() -> void:
	_clean()
	_profile.load_from(FILE)


func _write(data: Dictionary) -> void:
	_clean()
	var f := FileAccess.open(FILE, FileAccess.WRITE)
	f.store_string(JSON.stringify(data))
	f.close()
	_profile.load_from(FILE)


func _fleet() -> void:
	print("Aerei da aprire")
	_fresh()
	var open := Campaign.PILOT_IDS.filter(func(id: StringName) -> bool: return _profile.can_fly(id))
	_check(open == [&"vega", &"marco", &"kofi"], "chi comincia ha tre aerei %s" % [open])
	_profile.select_pilot(&"sora")
	_check(_profile.pilot == &"vega", "un aereo chiuso non si sceglie")
	for n in range(1, 3):
		_profile.sortie_stars[Sorties.at(n)] = 1
	_check(_profile.can_fly(&"zyx") and not _profile.can_fly(&"aiko"), "al secondo quadro vinto si apre il quarto aereo, non il quinto")
	var needs := Campaign.PILOT_IDS.map(func(id: StringName) -> int: return Garage.fleet_need(id))
	_check(needs == [0, 0, 0, 2, 4, 7, 10, 0, 15, 0, 0, 22, 30, 37, 45], "le soglie sono quelle concordate con la campagna %s" % [needs])


func _old_save() -> void:
	print("Salvataggi di prima")
	_write({"version": 2, "pilot": "sora", "stage_reached": 6, "tutorial_done": true, "runs_played": 9, "upgrades": {"guns": 2},
			"top_runs": [{"score": 40000}, {"score": 30000}], "survival": {"score": 5000}})
	_check(_profile.can_fly(&"colette") and _profile.pilot == &"sora", "chi giocava già tiene tutti gli aerei e il suo pilota")
	_check(_profile.career == 75000, "la carriera parte dai punti già registrati (%d)" % _profile.career)
	_check(_profile.levels(&"sora") == {&"guns": 4}, "i potenziamenti comprati restano")
	_profile.save()
	_profile.load_from(FILE)
	_check(_profile.fleet_all and _profile.career == 75000, "e restano anche dopo aver salvato di nuovo")


func _grades() -> void:
	print("Grado")
	_check(Garage.grade(0) == 1 and Garage.grade(7999) == 1 and Garage.grade(8000) == 2, "il secondo grado arriva con un volo")
	_check(Garage.grade(99999999) == Garage.GRADES.size(), "oltre l'ultimo non si va")
	for slot: StringName in Garage.SLOTS:
		var ids := Garage.SLOTS[slot].map(func(e: Array) -> StringName: return e[0])
		var unique := {}
		for id: StringName in ids:
			unique[id] = true
		_check(unique.size() == ids.size() and Garage.SLOTS[slot][0][2] == 1 and Garage.SLOTS[slot].all(func(e: Array) -> bool: return e[2] <= Garage.GRADES.size()),
				"%s: nomi unici, il primo di fabbrica e aperto, tutti raggiungibili" % slot)


func _setups() -> void:
	print("Allestimento")
	_fresh()
	_check(not _profile.fit(&"vega", &"paint", &"crimson"), "un colore di grado 2 non si monta al grado 1")
	_check(_profile.fit(&"vega", &"paint", &"navy"), "uno di grado 1 sì")
	_check(not _profile.tune(&"vega", &"engine", 1), "l'assetto si apre col grado")
	_profile.career = 3000000
	_check(_profile.fit(&"vega", &"pattern", &"flames") and _profile.tune(&"vega", &"engine", 9), "al grado più alto si monta tutto")
	_check(Garage.step(_profile.setup_of(&"vega"), &"engine") == Garage.REACH, "la regolazione si ferma al fondo")
	_profile.save()
	_profile.load_from(FILE)
	_check(_profile.setup_of(&"vega") == {"paint": "navy", "pattern": "flames", "engine": 2}, "l'allestimento torna com'era %s" % [_profile.setup_of(&"vega")])
	_check(_profile.setup_of(&"marco").is_empty(), "ogni aereo ha il suo")
	_profile.fit(&"vega", &"paint", &"factory")
	_check(not _profile.setup_of(&"vega").has("paint"), "di fabbrica non si scrive niente")
	_write({"version": 2, "stage_reached": 1, "fleet": "earned", "garage": {"vega": {"paint": "nope", "engine": 40, "guns": "x"}, "nobody": {}}})
	_check(_profile.setup_of(&"vega") == {"engine": 2} and _profile.garage.size() == 1, "un salvataggio rovinato si ripulisce %s" % [_profile.garage])


func _balance() -> void:
	print("Equilibrio")
	var all := {}
	for id in Upgrades.IDS:
		all[id] = Upgrades.MAX
	var worst := 0.0
	var armor := true
	for id in Campaign.PILOT_IDS:
		var stock := Campaign.pilot(id)
		for e in range(-2, 3):
			for g in range(-2, 3):
				var p := Upgrades.fitted(stock, all, {"engine": e, "guns": g, "frame": 2})
				worst = maxf(worst, (p.damage * p.fire_rate) / (stock.damage * stock.fire_rate))
				armor = armor and p.armor == stock.armor
	_check(worst <= 1.35 and armor, "al massimo l'aereo fa %d%% di danno in più e la stessa corazza" % roundi((worst - 1.0) * 100.0))
	var base := Campaign.pilot(&"vega")
	var fast := Upgrades.fitted(base, {}, {"engine": 2})
	_check(fast.speed > base.speed and fast.fire_rate < base.fire_rate, "il motore dà velocità e costa cadenza")
	var heavy := Upgrades.fitted(base, {}, {"guns": -2})
	_check(heavy.damage > base.damage and heavy.fire_rate < base.fire_rate, "le armi scambiano cadenza e potenza")
	var small := Upgrades.fitted(base, {}, {"frame": 2})
	_check(small.hit_radius < base.hit_radius and small.magnet < base.magnet, "la cellula scambia bersaglio e calamita")
	_check(Upgrades.fitted(base, {}, {"tracer": "cyan"}).bolt_color == Garage.item(&"tracer", &"cyan")[3], "i traccianti prendono il colore scelto")
	_check(base.speed == Campaign.pilot(&"vega").speed, "la scheda originale non cambia")


func _maps() -> void:
	print("Mappe di vernice")
	var manifest: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/paint/manifest.json"))
	var spins: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/hangar/manifest.json"))
	var bad: Array[String] = []
	for id in Campaign.PILOT_IDS:
		var sprite := String(Campaign.pilot(id).sprite)
		if not manifest.has(sprite):
			bad.append(sprite + " senza misure")
			continue
		var pairs := [["res://assets/aircraft/%s.webp" % sprite, ""], ["res://assets/aircraft/%s_roll.webp" % sprite, "roll"],
				["res://assets/aircraft/%s_debris.webp" % sprite, "debris"], ["res://assets/ui/art/flight/%s.webp" % sprite, "flight"],
				["res://assets/hangar/" + String(spins[sprite].files[0]), "a"], ["res://assets/hangar/" + String(spins[sprite].files[1]), "b"]]
		for pair: Array in pairs:
			var file: String = FOLDER + sprite + ("_" + pair[1] if pair[1] != "" else "") + ".webp"
			if not ResourceLoader.exists(file):
				bad.append("manca " + file.get_file())
				continue
			var a: Vector2 = (load(pair[0]) as Texture2D).get_size()
			var b: Vector2 = (load(file) as Texture2D).get_size()
			if absf(a.x / a.y - b.x / b.y) > 0.01:
				bad.append("%s ha un'altra forma %s %s" % [file.get_file(), a, b])
		if not FileAccess.get_file_as_string(FOLDER + sprite + ".webp.import").contains("process/fix_alpha_border=false"):
			bad.append(sprite + ": importata ritoccando i bordi trasparenti")
		var packs := root.get_node("ExtraPack")
		if not packs.ON_DEMAND.has("paint_" + sprite):
			bad.append(sprite + " senza pacco web")
	_check(bad.is_empty(), "ogni aereo ha le mappe di ogni foglio, della stessa forma %s" % [bad.slice(0, 6)])
	var paint: GDScript = load(PAINT)
	_check(paint.material(&"wildcat", {}) == null and paint.material(&"wildcat", {"tracer": "cyan"}) == null, "di fabbrica non si ridipinge")
	_check(paint.material(&"wildcat", {"paint": "navy"}) != null, "con un colore scelto sì")


func _career() -> void:
	print("Carriera")
	_fresh()
	_profile.tutorial_done = true
	await _game.start(1)
	var sim: Sim = _game.sim
	sim.score = 9000
	_game.pause()
	_check(_profile.career == 9000, "uscendo dalla pausa i punti restano in carriera (%d)" % _profile.career)
	_game.resume()
	sim.score = 12000
	sim.finished.emit(false)
	_check(_profile.career == 12000 and _game.last_run.grade_up == 2, "a fine volo si contano una volta sola e si sale di grado")
	_game.to_menu()


func _paint_in_flight() -> bool:
	print("In volo")
	_fresh()
	_profile.tutorial_done = true
	_profile.career = 3000000
	for c: Array in [[&"paint", &"crimson"], [&"trail", &"gold"], [&"tracer", &"cyan"]]:
		_profile.fit(&"vega", c[0], c[1])
	var view := (load("res://scenes/gameplay/game_view.tscn") as PackedScene).instantiate()
	root.add_child(view)
	await _game.start(1)
	await process_frame
	var player: Node = view.player
	_check(player.plane.sprite.material is ShaderMaterial and (player.plane.sprite.material as ShaderMaterial).shader == load(PAINT).FLIGHT_SHADER, "l'aereo in volo ha la sua vernice")
	_check(player.plane.paint.get("roll") != null and player.plane.paint.get("debris") != null, "anche per quando cade")
	_check(_game.sim.pilot.bolt_color == Garage.item(&"tracer", &"cyan")[3], "e i suoi traccianti")
	_game.to_menu()
	view.queue_free()
	return true
