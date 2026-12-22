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


func _prices() -> void:
	print("Prezzi")
	for id in Upgrades.IDS:
		var steps := range(Upgrades.MAX).map(func(n: int) -> int: return Upgrades.price(id, n))
		_check(steps[0] > 0 and steps[0] < steps[1] and steps[1] < steps[2], "%s: ogni livello costa più del precedente %s" % [id, steps])
		_check(Upgrades.price(id, Upgrades.MAX) == 0, "%s: finito l'ultimo livello non c'è altro da comprare" % id)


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
	_check(_profile.buy_upgrade(&"guns") and _profile.upgrades.get(&"guns") == 1, "con le monete giuste si compra")
	_check(_profile.wallet() == 5 and _profile.total_coins == first + 5, "si paga una volta e le monete raccolte nel registro restano")
	_check(not _profile.buy_upgrade(&"laser") and _profile.wallet() == 5, "un potenziamento che non esiste non si paga")
	_fresh(1000000)
	var bought := 0
	while _profile.buy_upgrade(&"shield"):
		bought += 1
	_check(bought == Upgrades.MAX, "dopo l'ultimo livello non si paga più (%d acquisti)" % bought)


func _saves() -> void:
	print("Salvataggi")
	_fresh(1000000)
	_profile.buy_upgrade(&"bombs")
	_profile.buy_upgrade(&"bombs")
	var left: int = _profile.wallet()
	_profile.load_from(FILE)
	_check(_profile.upgrades == {&"bombs": 2} and _profile.wallet() == left, "gli acquisti restano dopo aver chiuso il gioco")
	_profile.erase()
	_check(_profile.upgrades.is_empty() and _profile.wallet() == 0, "azzerare i progressi toglie monete e potenziamenti")
	_write('{"version": 2, "pilot": "kofi", "stage_reached": 4, "tutorial_done": true, "total_coins": 640}')
	_check(_profile.wallet() == 640 and _profile.upgrades.is_empty(), "le monete raccolte prima di questa versione si possono spendere")
	_write('{"version": 2, "stage_reached": 4, "total_coins": 10, "coins_spent": 900, "upgrades": {"guns": 77, "bombs": -3, "shield": "x", "laser": 1, "missiles": 2}}')
	_check(_profile.wallet() == 0 and _profile.upgrades == {&"guns": Upgrades.MAX, &"missiles": 2}, "un salvataggio rovinato non dà debiti né livelli impossibili: %s" % _profile.upgrades)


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
