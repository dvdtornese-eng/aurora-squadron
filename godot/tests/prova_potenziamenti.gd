extends SceneTree
## Monete e potenziamenti dell'hangar: prezzi, effetti in volo, borsellino, salvataggio. Una riga per regola, uscita 1 se una è rotta.
## godot --headless --path . --script res://tests/prova_potenziamenti.gd   (pochi secondi; usa un suo file di salvataggio)

const FILE := "user://prova_potenziamenti.json"
const DT := 1.0 / 60.0

var _errors := 0
var _game: Node
var _profile: Node


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_game = root.get_node("Game")
	_profile = root.get_node("Profile")
	_prices()
	_effects()
	_wallet()
	_saves()
	_before_5()
	_special()
	await _in_flight()
	await _banking()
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


func _fresh(coins := 0) -> void:
	_clean()
	_profile.load_from(FILE)
	_profile.tutorial_done = true
	_profile.total_coins = coins


func _write(text: String) -> void:
	_clean()
	var f := FileAccess.open(FILE, FileAccess.WRITE)
	f.store_string(text)
	f.close()
	_profile.load_from(FILE)


## Tutti i potenziamenti allo stesso livello.
func _all(level: int) -> Dictionary:
	var out := {}
	for id in Upgrades.IDS:
		out[id] = level
	return out


## Tutti i potenziamenti di un aereo, come stanno nel profilo.
func _plane(who: StringName, level: int) -> Dictionary:
	var out := {}
	for id in Upgrades.IDS:
		out[Upgrades.key(who, id)] = level
	return out


func _prices() -> void:
	print("Prezzi")
	for id in Upgrades.IDS:
		var steps := range(Upgrades.MAX).map(func(n: int) -> int: return Upgrades.price(id, n))
		_check(steps[0] > 0 and range(1, steps.size()).all(func(n: int) -> bool: return steps[n] > steps[n - 1]), "%s: ogni livello costa più del precedente %s" % [id, steps])
		_check(Upgrades.price(id, Upgrades.MAX) == 0, "%s: finito l'ultimo livello non c'è altro da comprare" % id)
	# Quanto rende la campagna: misurato con tests/collaudo/tara_voli.gd, vedi docs/ARCHITETTURA.md, «Monete e potenziamenti»
	var plane := Upgrades.spent(_plane(&"vega", Upgrades.MAX))
	_check(plane > 25000 and plane < 34000, "un aereo completo costa quasi tutta una campagna (%d monete)" % plane)
	_check(Upgrades.IDS.all(func(id: StringName) -> bool: return Upgrades.price(id, 0) <= 200), "ma il primo livello si compra dopo il primo quadro")
	var dear := Garage.SPECIAL.values()
	_check(dear.min() > Upgrades.price(&"guns", 4) and dear.max() > plane, "gli aerei speciali costano più di ogni livello, il più caro più di un aereo completo %s" % [dear])


func _effects() -> void:
	print("Effetti")
	for pilot_id: StringName in Campaign.PILOT_IDS:
		var base := Campaign.pilot(pilot_id)
		var before := [base.damage, base.start_missiles, base.max_missiles, base.start_bombs, base.max_bombs, base.shield_mult]
		var plain := Sim.new(Upgrades.fitted(base, {}))
		var full := Sim.new(Upgrades.fitted(base, _all(Upgrades.MAX)))
		_check(plain.pilot.damage == base.damage and plain.bombs == base.start_bombs and plain.missile_stock == base.start_missiles,
				"%s: senza acquisti l'aereo è quello di sempre" % pilot_id)
		_check(full.pilot.damage > base.damage and full.bombs > plain.bombs and full.missile_stock > plain.missile_stock and full.shield_time > plain.shield_time,
				"%s: con tutto comprato si parte con più di tutto" % pilot_id)
		_check(full.bombs <= full.pilot.max_bombs and full.missile_stock <= full.pilot.max_missiles, "%s: alla partenza niente supera il posto che c'è" % pilot_id)
		_check(before == [base.damage, base.start_missiles, base.max_missiles, base.start_bombs, base.max_bombs, base.shield_mult], "%s: la scheda del pilota non cambia" % pilot_id)
	for id in Upgrades.IDS:
		var p := Campaign.pilot(&"vega")
		for n in Upgrades.MAX:
			var a := _values(Upgrades.fitted(p, {id: n}))
			var b := _values(Upgrades.fitted(p, {id: n + 1}))
			var grown := range(a.size()).filter(func(i: int) -> bool: return b[i] > a[i])
			_check(not grown.is_empty() and range(a.size()).all(func(i: int) -> bool: return b[i] >= a[i]), "%s, livello %d: si sente e non toglie niente" % [id, n + 1])
	var odd := Upgrades.fitted(Campaign.pilot(&"vega"), {&"guns": 99, &"bombs": -4, &"laser": 2})
	_check(_values(odd) == _values(Upgrades.fitted(Campaign.pilot(&"vega"), {&"guns": Upgrades.MAX})), "livelli impossibili e nomi sconosciuti non danno vantaggi")


func _values(p: PilotData) -> Array:
	return [p.damage, p.start_missiles, p.max_missiles, p.start_bombs, p.max_bombs, p.shield_mult]


func _wallet() -> void:
	print("Borsellino")
	var first := Upgrades.price(&"guns", 0)
	_fresh(first - 1)
	_check(not _profile.buy_upgrade(&"guns") and _profile.upgrades.is_empty() and _profile.wallet() == first - 1, "con una moneta in meno non si compra")
	_fresh(first + 5)
	_check(_profile.buy_upgrade(&"guns") and _profile.levels() == {&"guns": 1}, "con le monete giuste si compra")
	_check(_profile.levels(&"marco").is_empty(), "e solo per quell'aereo")
	_check(_profile.wallet() == 5 and _profile.total_coins == first + 5, "si paga una volta e le monete raccolte nel registro restano")
	_check(not _profile.buy_upgrade(&"laser") and _profile.wallet() == 5, "un potenziamento che non esiste non si paga")
	_profile.total_coins += first
	_check(_profile.buy_upgrade(&"guns", &"marco") and _profile.levels(&"marco") == {&"guns": 1} and _profile.levels(&"vega") == {&"guns": 1} and _profile.wallet() == 5,
			"un altro aereo si potenzia a parte, e si paga a parte")
	_profile.everything_open = false
	_profile.total_coins = 1000000
	_check(not _profile.buy_upgrade(&"guns", &"colette"), "un aereo ancora chiuso non si potenzia")
	_profile.everything_open = true
	_fresh(1000000)
	_check(_profile.buy_upgrade(&"guns") and not _profile.buy_upgrade(&"guns") and _profile.wallet() == 1000000 - first, "con un mucchio di monete non si compra tutto subito: il secondo livello vuole il secondo grado del potere di quell'aereo")
	_profile.powers[&"vega"] = 2
	_check(_profile.buy_upgrade(&"guns") and not _profile.buy_upgrade(&"guns"), "e così ogni livello dopo")
	_profile.powers[&"vega"] = Upgrades.MAX
	var bought := 0
	while _profile.buy_upgrade(&"shield"):
		bought += 1
	_check(bought == Upgrades.MAX, "dopo l'ultimo livello non si paga più (%d acquisti)" % bought)


func _saves() -> void:
	print("Salvataggi")
	_fresh(1000000)
	_profile.powers[&"vega"] = 2
	_profile.buy_upgrade(&"bombs")
	_profile.buy_upgrade(&"bombs")
	var left: int = _profile.wallet()
	_profile.load_from(FILE)
	_check(_profile.levels() == {&"bombs": 2} and _profile.wallet() == left, "gli acquisti restano dopo aver chiuso il gioco")
	_profile.erase()
	_check(_profile.upgrades.is_empty() and _profile.wallet() == 0, "azzerare i progressi toglie monete e potenziamenti")
	_write('{"version": 2, "pilot": "kofi", "stage_reached": 4, "tutorial_done": true, "total_coins": 640}')
	_check(_profile.wallet() == 640 and _profile.upgrades.is_empty(), "le monete raccolte prima di questa versione si possono spendere")
	_write('{"version": 5, "stage_reached": 4, "total_coins": 10, "coins_spent": 900, "upgrades": {"vega/guns": 77, "vega/bombs": -3, "vega/shield": "x", "vega/laser": 1, "nobody/guns": 3, "guns": 3, "vega/missiles": 2}, "planes": ["ooma", "vega", 4]}')
	_check(_profile.wallet() == 0 and _profile.upgrades == {&"vega/guns": Upgrades.MAX, &"vega/missiles": 2} and _profile.planes == [&"ooma"], "un salvataggio rovinato non dà debiti né livelli impossibili: %s" % _profile.upgrades)


## Prima della versione 5 i potenziamenti erano tre livelli, uguali per tutti gli aerei: nessuno deve perdere ciò che aveva comprato.
func _before_5() -> void:
	print("Salvataggi di quando i potenziamenti erano di tutti gli aerei")
	_write('{"version": 4, "pilot": "kofi", "stage_reached": 4, "total_coins": 900, "coins_spent": 640, "upgrades": {"guns": 1, "bombs": 2, "shield": 3}}')
	_check(_profile.levels(&"kofi") == {&"guns": 2, &"bombs": 4, &"shield": 5}, "i livelli restano, sull'aereo che si usava: %s" % _profile.levels(&"kofi"))
	_check(_profile.levels(&"vega").is_empty(), "gli altri partono da zero")
	_check(_profile.wallet() == 900, "e le monete spese tornano tutte (%d)" % _profile.wallet())
	for turn in 2:
		_profile.save()
		_profile.load_from(FILE)
	_check(_profile.wallet() == 900 and _profile.levels(&"kofi").size() == 3, "una volta sola")
	_profile.total_coins += 600
	_check(not _profile.buy_upgrade(&"guns", &"kofi"), "il livello dopo aspetta il grado della stella, come per tutti")
	_profile.powers[&"kofi"] = 3
	_check(_profile.buy_upgrade(&"guns", &"kofi") and _profile.wallet() == 0, "poi si paga il prezzo del livello che manca")
	var flown := {}
	for n in range(1, 23):
		flown[str(Sorties.at(n))] = 1
	_write(JSON.stringify({"version": 4, "fleet": "earned", "stage_reached": 4, "sortie_stars": flown}))
	_check(_profile.planes == [&"sora", &"marsh"] and _profile.wallet() == 0, "chi aveva già vinto un aereo che ora è speciale lo tiene %s" % [_profile.planes])


## Gli aerei speciali si comprano; ciò che si ha senza monete non pesa sul borsellino.
func _special() -> void:
	print("Aerei speciali")
	var cost: int = Garage.SPECIAL[&"sora"]
	_fresh(cost - 1)
	_profile.everything_open = false
	_check(not _profile.can_fly(&"sora") and not _profile.hire(&"sora"), "con una moneta in meno non si compra")
	_profile.total_coins = cost + 3
	_check(not _profile.hire(&"aiko") and not _profile.hire(&"vega"), "gli altri aerei non sono in vendita")
	_check(_profile.hire(&"sora") and _profile.can_fly(&"sora") and _profile.wallet() == 3 and not _profile.hire(&"sora"), "con le monete giuste è suo, e si paga una volta")
	_profile.load_from(FILE)
	_check(_profile.can_fly(&"sora") and _profile.wallet() == 3, "e resta dopo aver chiuso il gioco")
	for n in range(1, Sorties.COUNT + 1):
		_profile.sortie_stars[Sorties.at(n)] = 1
	var shut := Campaign.PILOT_IDS.filter(func(id: StringName) -> bool: return not _profile.can_fly(id))
	_check(shut == [&"marsh", &"ooma"], "finita la campagna restano da comprare solo gli altri speciali %s" % [shut])
	_profile.everything_open = true
	# Un livello o un aereo avuto senza monete
	_check(Upgrades.spent({&"vega/guns": 3}, {&"vega/guns": 2}) == Upgrades.price(&"guns", 2), "di ciò che è avuto senza monete non si paga niente")


func _in_flight() -> void:
	print("In volo")
	_fresh(1000000)
	await _game._begin(3, {})
	var before: Array = [_game.sim.bombs, _game.sim.missile_stock, _game.sim.shield_time, _game.sim.pilot.damage]
	for id in Upgrades.IDS:
		_profile.buy_upgrade(id)
	_game.sim.lose()
	await _game.retry_stage()
	var after: Array = [_game.sim.bombs, _game.sim.missile_stock, _game.sim.shield_time, _game.sim.pilot.damage]
	_check(range(4).all(func(i: int) -> bool: return after[i] > before[i]), "comprato dopo una sconfitta, vale già riprovando il quadro: %s → %s" % [before, after])
	_check(_game.sim.pilot.id == _profile.pilot, "il pilota resta lui")


func _banking() -> void:
	print("Monete in archivio")
	_fresh()
	await _game._begin(4, {"stage": 4, "points": 1000, "coins": 100})
	_game.sim.coin_count += 30
	_game.pause()
	_game.to_menu()
	_check(_profile.wallet() == 30, "uscendo dalla pausa le monete raccolte non si perdono (%d su 30)" % _profile.wallet())
	_profile.load_from(FILE)
	_check(_profile.wallet() == 30, "e sono già salvate")
	await _game._begin(4, {"stage": 4, "points": 1000, "coins": 100})
	_game.sim.coin_count += 20
	_game.pause()
	_game.resume()
	_game.sim.lose()
	for i in 90:
		_game.sim.step(DT)
	_check(_profile.wallet() == 50, "pausa e poi sconfitta: contate una volta sola (%d su 50)" % _profile.wallet())
	await _game._begin(1, {}, true)
	_game.sim.coin_count += 40
	_game.pause()
	_game.to_menu()
	_check(_profile.wallet() == 50, "le monete dell'addestramento non contano (%d)" % _profile.wallet())
