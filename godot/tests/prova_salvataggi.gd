extends SceneTree
## Progressi in comune fra i dispositivi: due giocatori finti (computer e telefono) sullo stesso account di un sito finto.
## godot --headless --path . --script res://tests/prova_salvataggi.gd   (pochi secondi; usa suoi file di salvataggio)

## Un dispositivo: il suo profilo, le sue impostazioni e il suo collegamento all'account.
class Device:
	var profile: Node
	var settings: Node
	var cloud: Node
	var path: String

	func _init(tree: SceneTree, id: String, origin: String) -> void:
		path = "user://prova_salvataggi_%s.json" % id
		profile = load("res://scripts/services/profile.gd").new()
		profile.load_from(path)
		settings = load("res://scripts/services/settings.gd").new()
		settings._loading = true      # non scrive il file delle impostazioni vere
		cloud = load("res://scripts/services/cloud_save.gd").new()
		cloud.profile = profile
		cloud.settings = settings
		tree.root.add_child(cloud)
		cloud.start(origin)

	func sync() -> void:
		await cloud.settle()
		await cloud.sync()

	func free_all() -> void:
		await cloud.settle()
		await cloud.get_tree().process_frame      # non dentro la risposta che si sta ancora leggendo
		cloud.free()
		profile.free()
		settings.free()


var _errors := 0
var _site: Node
var _mac: Device
var _phone: Device


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	if not ResourceLoader.exists("res://scripts/services/cloud_save.gd"):
		_check(false, "manca il collegamento all'account")
		quit(1)
		return
	for pair: Array in [["www.esempio.it", "Esempio"], ["esempio.it", "Esempio"], ["localhost", "this site"], ["192.168.1.20", "this site"], ["", "this site"]]:
		_check(SiteAccount.title_of(pair[0]) == pair[1], "nome del sito da «%s»: %s" % pair)
	for one: Callable in [_every_field_has_a_rule, _first_meeting, _choices, _scenes, _spending, _offline, _lost_answer, _both_at_once, _in_flight,
			_resume_point, _erase, _erase_alone, _two_people, _signed_out, _newer_game, _spoiled, _settings_shared, _quiet]:
		_clean()
		_site = load("res://tests/sito_finto.gd").new()
		root.add_child(_site)
		print(one.get_method())
		await one.call()
		for d: Device in [_mac, _phone]:
			if d != null:
				await d.free_all()
		_mac = null
		_phone = null
		_site.free()
	_clean()
	print("TUTTO BENE" if _errors == 0 else "ERRORI: %d" % _errors)
	quit(mini(_errors, 1))


func _check(ok: bool, what: String) -> void:
	_errors += 0 if ok else 1
	print("  ok  " if ok else "  NO  ", what)


func _clean() -> void:
	for file in DirAccess.get_files_at("user://"):
		if file.begins_with("prova_salvataggi_"):
			DirAccess.remove_absolute("user://" + file)


## Un dispositivo che ha già giocato, prima di conoscere l'account.
func _played(id: String, what: Dictionary) -> Device:
	var p: Node = load("res://scripts/services/profile.gd").new()
	p.load_from("user://prova_salvataggi_%s.json" % id)
	for key: String in what:
		p.set(key, what[key])
	p.save()
	p.free()
	return Device.new(self, id, _site.origin)


func _pair(mac := {}, phone := {}) -> void:
	_mac = _played("mac", mac)
	await _mac.sync()
	_phone = _played("phone", phone)
	await _phone.sync()
	await _mac.sync()


func _run_of(score: int) -> Dictionary:
	return {"score": score, "distance": 10, "gun": 1, "stage": 1, "combo": 2, "coins": 3, "pilot": "vega", "mode": "normal", "won": false}


# ================= le regole =================

## Un campo nuovo nel salvataggio deve dire come si unisce, altrimenti fra due dispositivi vince uno a caso.
func _every_field_has_a_rule() -> void:
	var p: Node = load("res://scripts/services/profile.gd").new()
	var rules: Dictionary = load("res://scripts/services/save_merge.gd").RULES
	for key: String in p.snapshot():
		_check(rules.has(key), "il campo «%s» ha la sua regola in SaveMerge.RULES" % key)
	p.free()


## Mac e iPhone hanno giocato ognuno per conto suo: alla prima unione resta tutto di tutti e due.
func _first_meeting() -> void:
	var stars_mac: Dictionary[int, int] = {Sorties.at(1): 3, Sorties.at(2): 1}
	var stars_phone: Dictionary[int, int] = {Sorties.at(2): 2, Sorties.at(3): 1}
	var best_mac: Dictionary[int, int] = {1: 900}
	var best_phone: Dictionary[int, int] = {1: 500, 2: 700}
	var paint: Dictionary[StringName, Dictionary] = {}
	var slot: StringName = Garage.SLOTS.keys()[0]
	paint[&"vega"] = {String(slot): String(Garage.SLOTS[slot][1][0])}
	var runs_mac: Array[Dictionary] = [_run_of(900)]
	var runs_phone: Array[Dictionary] = [_run_of(700)]
	var xp_mac: Dictionary[StringName, int] = {&"vega": 300, &"marco": 40}
	var xp_phone: Dictionary[StringName, int] = {&"vega": 200, &"mei": 60}
	var given: Dictionary[StringName, int] = {&"vega": 500}
	await _pair(
		{"xp": xp_mac, "xp_gifts": given.duplicate(), "total_coins": 100, "career": 1000, "runs_played": 4, "stage_reached": 5, "best_score": 900, "sortie_stars": stars_mac, "stage_best": best_mac,
			"top_runs": runs_mac, "tutorial_done": true, "survival": {"wave": 3, "score": 50, "kills": 20, "runs": 2}},
		{"xp": xp_phone, "xp_gifts": given.duplicate(), "total_coins": 40, "career": 300, "runs_played": 3, "stage_reached": 2, "best_score": 700, "sortie_stars": stars_phone, "stage_best": best_phone,
			"top_runs": runs_phone, "garage": paint, "campaign_won": true, "survival": {"wave": 5, "score": 40, "kills": 30, "runs": 1}})
	for d: Device in [_mac, _phone]:
		var p := d.profile
		var who := "Mac: " if d == _mac else "iPhone: "
		_check(p.total_coins == 140 and p.career == 1300 and p.runs_played == 7, who + "monete, carriera e partite si sommano (%d, %d, %d)" % [p.total_coins, p.career, p.runs_played])
		_check(p.xp == {&"vega": 500, &"marco": 40, &"mei": 60} and p.xp_gifts == given, who + "l'esperienza di ogni aereo si somma, quella avuta in regalo no: %s" % p.xp)
		_check(p.stage_reached == 5 and p.best_score == 900 and p.tutorial_done and p.campaign_won, who + "vale il punto più lontano e il primato più alto")
		_check(p.sortie_stars == {Sorties.at(1): 3, Sorties.at(2): 2, Sorties.at(3): 1}, who + "stelle: %s" % p.sortie_stars)
		_check(p.stage_best == {1: 900, 2: 700}, who + "primati dei quadri: %s" % p.stage_best)
		_check(p.top_runs.size() == 2 and p.top_runs[0].score == 900, who + "le migliori partite sono di tutti e due")
		_check(p.survival == {"wave": 5, "score": 50, "kills": 50, "runs": 3}, who + "zombie: %s" % p.survival)
		_check(p.garage == paint, who + "l'aereo dipinto c'è")
	await _phone.sync()
	await _mac.sync()
	_check(_mac.profile.total_coins == 140 and _phone.profile.total_coins == 140, "ripetere l'unione non conta niente due volte")


func _choices() -> void:
	await _pair()
	var slots := Garage.SLOTS.keys()
	_mac.profile.select_pilot(&"marco" if &"marco" in Campaign.PILOT_IDS else Campaign.PILOT_IDS[1])
	_mac.profile.fit(&"vega", slots[0], Garage.SLOTS[slots[0]][1][0])
	await _mac.sync()
	await _phone.sync()
	_check(_phone.profile.pilot == _mac.profile.pilot and _phone.profile.pilot != &"vega", "il pilota scelto sul Mac è scelto anche sull'iPhone")
	_check(_phone.profile.garage == _mac.profile.garage and not _phone.profile.garage.is_empty(), "e anche il suo allestimento")
	_phone.profile.fit(&"vega", slots[0], Garage.SLOTS[slots[0]][0][0])
	_phone.profile.select_difficulty(&"ace")
	await _phone.sync()
	await _mac.sync()
	_check(_mac.profile.garage.is_empty(), "tornare all'aereo di serie vale anche sull'altro")
	_check(_mac.profile.difficulty == &"ace", "la difficoltà cambia anche sull'altro")


## Una scena vista sul Mac non riparte sull'iPhone.
func _scenes() -> void:
	await _pair()
	var all: Array = SceneBook.all()
	_mac.profile.see_scene(all[1])
	_phone.profile.see_scene(all[0])
	await _mac.sync()
	await _phone.sync()
	await _mac.sync()
	_check(_mac.profile.scenes_seen.size() == 2 and _phone.profile.scenes_seen.size() == 2, "le scene viste sono quelle di tutti e due: %s" % [_mac.profile.scenes_seen])


func _spending() -> void:
	await _pair({"total_coins": 300}, {"total_coins": 100})
	_check(_mac.profile.wallet() == 400, "il borsellino è in comune: %d" % _mac.profile.wallet())
	_mac.profile.buy_upgrade(&"guns")
	await _mac.sync()
	await _phone.sync()
	_check(_phone.profile.wallet() == 400 - Upgrades.price(&"guns", 0) and _phone.profile.levels() == {&"guns": 1}, "un acquisto si paga una volta e vale su tutti e due")
	# Lo stesso potenziamento comprato su tutti e due senza rete non si paga due volte
	_mac.profile.buy_upgrade(&"bombs")
	_phone.profile.buy_upgrade(&"bombs")
	await _mac.sync()
	await _phone.sync()
	await _mac.sync()
	var left := 400 - Upgrades.price(&"guns", 0) - Upgrades.price(&"bombs", 0)
	_check(_mac.profile.wallet() == left and _phone.profile.wallet() == left, "comprato due volte, pagato una: %d" % _mac.profile.wallet())
	# Un aereo speciale, e ciò che si ha senza monete
	_mac.profile.everything_open = false
	_mac.profile.add_coins(Garage.SPECIAL[&"sora"])
	_mac.profile.hire(&"sora")
	_phone.profile.planes.append(&"ooma")
	_phone.profile.plane_gifts.append(&"ooma")
	_phone.profile.save()
	await _mac.sync()
	await _phone.sync()
	await _mac.sync()
	_check(_mac.profile.planes.size() == 2 and _phone.profile.planes.size() == 2 and _mac.profile.wallet() == left and _phone.profile.wallet() == left,
			"gli aerei speciali sono di tutti e due, e quello avuto senza monete non si paga: %d" % _mac.profile.wallet())
	# Sul sito c'è ancora il salvataggio di prima, qui il gioco nuovo appena installato
	_site.saves.pilota.dati.profile.merge({"version": 4.0, "upgrades": {"guns": 2.0}, "pilot": "vega", "coins_spent": 300.0}, true)
	for key: String in ["upgrade_gifts", "planes", "plane_gifts"]:
		_site.saves.pilota.dati.profile.erase(key)
	var new := _played("nuovo", {})
	await new.sync()
	_check(new.profile.levels(&"vega") == {&"guns": 4} and new.profile.coins_spent == 0, "un dispositivo nuovo trova i livelli comprati prima: %s" % new.profile.upgrades)
	await new.free_all()


func _offline() -> void:
	await _pair({"total_coins": 10})
	_site.down = true
	_phone.profile.add_coins(5)
	_phone.profile.save()
	await _phone.sync()
	_check(_phone.profile.total_coins == 15, "senza rete si gioca e si salva come sempre")
	# La pagina si chiude e si riapre, ancora senza rete
	await _phone.free_all()
	_phone = Device.new(self, "phone", _site.origin)
	await _phone.sync()
	_check(_phone.profile.total_coins == 15, "chiusa e riaperta senza rete, è tutto lì")
	_mac.profile.add_coins(1)
	_mac.profile.save()
	_site.down = false
	await _mac.sync()
	await _phone.sync()
	await _mac.sync()
	_check(_mac.profile.total_coins == 16 and _phone.profile.total_coins == 16, "tornata la rete, si sommano: %d" % _mac.profile.total_coins)


func _lost_answer() -> void:
	await _pair({"total_coins": 10})
	_phone.profile.add_coins(5)
	_phone.profile.save()
	await _phone.cloud.settle()
	_phone.profile.add_coins(2)
	_phone.profile.save()
	_site.lose_answer = true
	await _phone.sync()
	await _phone.sync()
	await _mac.sync()
	_check(_mac.profile.total_coins == 17 and _phone.profile.total_coins == 17, "una risposta persa non fa contare due volte: %d e %d" % [_mac.profile.total_coins, _phone.profile.total_coins])


func _both_at_once() -> void:
	await _pair()
	for i in 3:
		_mac.profile.add_coins(10)
		_phone.profile.add_coins(100)
		_mac.profile.save()
		_phone.profile.save()
		_mac.cloud.sync()
		_phone.cloud.sync()
		await _mac.cloud.settle()
		await _phone.cloud.settle()
	await _mac.sync()
	await _phone.sync()
	await _mac.sync()
	_check(_mac.profile.total_coins == 330 and _phone.profile.total_coins == 330, "tutti e due insieme, nessuno cancella l'altro: %d e %d" % [_mac.profile.total_coins, _phone.profile.total_coins])


## Mentre si gioca il profilo non cambia sotto le mani, ma ciò che si è fatto parte lo stesso.
func _in_flight() -> void:
	await _pair()
	_mac.profile.add_coins(10)
	_mac.profile.save()
	await _mac.sync()
	_phone.cloud.can_adopt = func() -> bool: return false
	_phone.profile.add_coins(5)
	_phone.profile.save()
	await _phone.sync()
	_check(_phone.profile.total_coins == 5, "in volo il profilo resta fermo: %d" % _phone.profile.total_coins)
	await _mac.sync()
	_check(_mac.profile.total_coins == 15, "ma l'altro dispositivo riceve già tutto: %d" % _mac.profile.total_coins)
	_phone.cloud.can_adopt = func() -> bool: return true
	await _phone.sync()
	_check(_phone.profile.total_coins == 15, "atterrati, arriva il resto: %d" % _phone.profile.total_coins)


func _resume_point() -> void:
	await _pair()
	_mac.profile.reach_stage(4, {"stage": 4, "points": 400, "distance": 1, "bombs": 2, "missiles": 2, "coins": 0, "combo": 0, "mode": "normal"})
	await _mac.sync()
	await _phone.sync()
	_check(int(_phone.profile.checkpoint.get("stage", 0)) == 4, "«Continue» dell'iPhone riparte da dove si era sul Mac")
	_mac.profile.reach_stage(6, {"stage": 6, "points": 600, "distance": 1, "bombs": 2, "missiles": 2, "coins": 0, "combo": 0, "mode": "normal"})
	_phone.profile.reach_stage(5, {"stage": 5, "points": 900, "distance": 1, "bombs": 2, "missiles": 2, "coins": 0, "combo": 0, "mode": "normal"})
	await _mac.sync()
	await _phone.sync()
	await _mac.sync()
	_check(int(_phone.profile.checkpoint.stage) == 6 and int(_mac.profile.checkpoint.stage) == 6, "fra due punti di ripresa resta il più lontano")
	var won := _run_of(5000)
	won.won = true
	_phone.profile.record_run(won)
	await _phone.sync()
	await _mac.sync()
	_check(_mac.profile.checkpoint.is_empty() and _mac.profile.campaign_won, "vinta la campagna, non torna il punto vecchio")


func _erase() -> void:
	await _pair({"total_coins": 50, "stage_reached": 6}, {"total_coins": 20})
	_mac.profile.erase()
	await _mac.sync()
	_check(_mac.profile.total_coins == 0 and _mac.profile.stage_reached == 1, "chi azzera resta azzerato")
	await _phone.sync()
	_check(_phone.profile.total_coins == 0 and _phone.profile.stage_reached == 1, "e si azzera anche l'altro")
	_phone.profile.add_coins(7)
	_phone.profile.save()
	await _phone.sync()
	await _mac.sync()
	_check(_mac.profile.total_coins == 7, "da lì si riparte insieme: %d" % _mac.profile.total_coins)


## Chi azzera prima di aver mai visto l'account non cancella ciò che c'è lì; e chi arriva dopo un azzeramento porta i suoi progressi.
func _erase_alone() -> void:
	_mac = _played("mac", {"total_coins": 50})
	await _mac.sync()
	_site.down = true
	_phone = _played("phone", {"total_coins": 20})
	_phone.profile.erase()
	_site.down = false
	await _phone.sync()
	_check(_phone.profile.total_coins == 50, "un dispositivo mai collegato, azzerato, non azzera l'account: %d" % _phone.profile.total_coins)
	_mac.profile.erase()
	await _mac.sync()
	await _phone.free_all()
	_phone = _played("tablet", {"total_coins": 30})
	await _phone.sync()
	_check(_phone.profile.total_coins == 30, "un dispositivo nuovo, dopo un azzeramento, non perde i suoi: %d" % _phone.profile.total_coins)


## Sullo stesso dispositivo entra un'altra persona: ognuno ritrova i suoi progressi, e nessuno prende quelli dell'altro.
func _two_people() -> void:
	_mac = _played("mac", {"total_coins": 50})
	await _mac.sync()
	_mac.settings.reduced_flashes = true
	_site.user = "ospite"
	await _mac.free_all()
	_mac = Device.new(self, "mac", _site.origin)
	await _mac.sync()
	_check(_mac.profile.total_coins == 0, "chi entra con un altro account parte dai suoi progressi: %d" % _mac.profile.total_coins)
	_mac.profile.add_coins(3)
	_mac.profile.save()
	await _mac.sync()
	_site.user = "pilota"
	await _mac.free_all()
	_mac = Device.new(self, "mac", _site.origin)
	await _mac.sync()
	_check(_mac.profile.total_coins == 50, "tornando al primo account, tornano i suoi: %d" % _mac.profile.total_coins)
	_check(not JSON.stringify(_site.saves).contains("pilota\":{\"dati\":null"), "i due salvataggi restano separati sul sito")


func _signed_out() -> void:
	_site.user = ""
	_mac = _played("mac", {"total_coins": 50})
	await _mac.sync()
	_check(_mac.profile.total_coins == 50 and not _mac.cloud.shared and _site.writes == 0, "senza accesso resta tutto sul dispositivo")
	_site.user = "pilota"
	await _mac.sync()
	_check(_mac.cloud.shared and _site.writes == 1, "con l'accesso si collega da solo")


## La pagina di un telefono può essere rimasta indietro di una versione: non deve rovinare ciò che ha scritto quella nuova.
func _newer_game() -> void:
	await _pair({"total_coins": 50})
	_site.saves.pilota.dati.profile.version = 99.0
	var before := JSON.stringify(_site.saves)
	_mac.profile.add_coins(5)
	_mac.profile.save()
	await _mac.sync()
	_check(JSON.stringify(_site.saves) == before and _mac.profile.total_coins == 55, "un salvataggio di una versione più nuova non si tocca")
	_site.saves.pilota.dati.profile.version = float(_mac.profile.VERSION)
	_site.saves.pilota.dati.profile.surprise = 7.0
	await _mac.sync()
	_mac.profile.add_coins(5)
	_mac.profile.save()
	await _mac.sync()
	_check(_site.saves.pilota.dati.profile.get("surprise") == 7.0, "un campo che questa versione non conosce resta sul sito")


func _spoiled() -> void:
	_site.saves.pilota = {"dati": {"profile": "rotto", "parts": [], "era": "x", "settings": 4}, "giro": 3}
	_mac = _played("mac", {"total_coins": 50})
	await _mac.sync()
	_check(_mac.profile.total_coins == 50 and _site.saves.pilota.giro == 4, "un salvataggio rovinato sul sito non rovina quello buono")


func _settings_shared() -> void:
	await _pair()
	_mac.settings.reduced_flashes = true
	_mac.settings.screen_shake = 0.3
	_mac.settings.sensitivity = 1.7
	_mac.settings.quality = 1
	await _mac.sync()
	await _phone.sync()
	_check(_phone.settings.reduced_flashes and is_equal_approx(_phone.settings.screen_shake, 0.3), "lampi, movimenti e scosse sono in comune")
	_check(_phone.settings.sensitivity == 1.0 and _phone.settings.quality == 0, "sensibilità e qualità restano di ogni dispositivo")


## Fermi nel menu non si scrive niente, e un salvataggio parte da solo.
func _quiet() -> void:
	await _pair({"total_coins": 5})
	var writes: int = _site.writes
	await _mac.sync()
	await _phone.sync()
	_check(_site.writes == writes, "se non cambia niente non si scrive niente")
	_mac.profile.add_coins(1)
	_mac.profile.save()
	var limit := Time.get_ticks_msec() + 4000
	while _site.writes == writes and Time.get_ticks_msec() < limit:
		await process_frame
	_check(_site.writes == writes + 1, "un salvataggio parte da solo")
