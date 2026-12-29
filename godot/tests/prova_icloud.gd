extends SceneTree
## Progressi in comune con iCloud: dispositivi finti e un iCloud finto, che porta le copie solo quando glielo si dice (`_carry`), come quello vero.
## godot --headless --path . --script res://tests/prova_icloud.gd   (pochi secondi; usa suoi file di salvataggio)

class Device:
	var id: String
	var here: String
	var profile: Node
	var settings: Node
	var cloud: Node

	func _init(tree: SceneTree, name: String, hardware := "") -> void:
		id = name
		here = hardware if hardware != "" else name
		profile = load("res://scripts/services/profile.gd").new()
		profile.load_from("user://prova_icloud_%s.json" % id)
		settings = load("res://scripts/services/settings.gd").new()
		settings._loading = true
		cloud = load("res://scripts/services/cloud_save.gd").new()
		cloud.profile = profile
		cloud.settings = settings
		cloud._site.free()
		cloud._site = ICloudAccount.new()
		cloud._site.mine_path = "user://prova_icloud_%s_mine.json" % id
		cloud._site.theirs_path = "user://prova_icloud_%s_theirs.json" % id
		cloud.add_child(cloud._site)
		tree.root.add_child(cloud)
		cloud.start()

	func coins(more: int) -> void:
		profile.add_coins(more)
		profile.save()

	func free_all() -> void:
		await cloud.settle()
		await cloud.get_tree().process_frame
		cloud.free()
		profile.free()
		settings.free()


var _errors := 0
## L'iCloud finto: { nome del dispositivo: testo della copia }
var _store := {}
var _all: Array[Device] = []


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	for one: Callable in [_meeting, _apart, _choices, _erase, _new_phone, _copied_phone, _old_backup, _three, _in_flight, _signed_out, _newer_game, _spoiled]:
		_clean()
		print(one.get_method())
		await one.call()
		for d in _all:
			await d.free_all()
		_all.clear()
	_clean()
	print("TUTTO BENE" if _errors == 0 else "ERRORI: %d" % _errors)
	quit(mini(_errors, 1))


func _check(ok: bool, what: String) -> void:
	_errors += 0 if ok else 1
	print("  ok  " if ok else "  NO  ", what)


func _clean() -> void:
	_store.clear()
	for file in DirAccess.get_files_at("user://"):
		if file.begins_with("prova_icloud_"):
			DirAccess.remove_absolute("user://" + file)


func _device(id: String, coins := 0, hardware := "") -> Device:
	var d := Device.new(self, id, hardware)
	if coins > 0:
		d.coins(coins)
	_all.append(d)
	return d


## Il postino: ciò che fa icloud.swift quando c'è rete.
func _carry(d: Device, on := true) -> void:
	await d.cloud.settle()
	_send(d)
	var f := FileAccess.open(d.cloud._site.theirs_path, FileAccess.WRITE)
	f.store_string(JSON.stringify({"here": d.here, "on": on, "copies": _store}))
	f.close()
	d.cloud._site.look()
	await d.cloud.settle()
	await d.cloud.sync()
	await d.cloud.settle()
	_send(d)


func _send(d: Device) -> void:
	var path: String = d.cloud._site.mine_path
	if FileAccess.file_exists(path):
		var copy: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
		if _store.has(copy.me) and JSON.parse_string(_store[copy.me]).n > copy.n:
			return
		for other: String in _store.keys():
			var theirs: Dictionary = d.cloud._site._parse(_store[other])
			if copy.dati and theirs.get("dati") is Dictionary and theirs.dati.get("era", INF) < copy.dati.era:
				_store.erase(other)
		copy.erase("here")
		_store[copy.me] = JSON.stringify(copy, "", true, true)


func _round(times := 1) -> void:
	for i in times:
		for d in _all:
			await _carry(d)


func _coins() -> Array:
	return _all.map(func(d: Device) -> int: return d.profile.total_coins)


func _meeting() -> void:
	_device("phone", 100)
	_device("pad", 40)
	await _round(2)
	_check(_coins() == [140, 140], "al primo incontro le monete si sommano: %s" % [_coins()])
	var before := _store.duplicate()
	await _round(3)
	_check(_coins() == [140, 140] and _store == before, "senza giocare non si conta due volte e non si scrive più niente")


## Tutti e due senza rete, poi la rete torna: nessuno cancella l'altro.
func _apart() -> void:
	var phone := _device("phone", 10)
	var pad := _device("pad")
	await _round(2)
	phone.coins(5)
	phone.profile.reach_stage(6, {"stage": 6, "points": 600, "distance": 1, "bombs": 2, "missiles": 2, "coins": 0, "combo": 0, "mode": "normal"})
	phone.profile.record_run(_run_of(900))
	pad.coins(7)
	pad.profile.reach_stage(4, {"stage": 4, "points": 900, "distance": 1, "bombs": 2, "missiles": 2, "coins": 0, "combo": 0, "mode": "normal"})
	pad.profile.record_run(_run_of(700))
	var sum: int = phone.profile.total_coins + pad.profile.total_coins - 10
	await phone.cloud.sync()
	await pad.cloud.sync()
	await _round(2)
	_check(_coins() == [sum, sum], "tornata la rete le monete si sommano: %s, attese %d" % [_coins(), sum])
	for d in _all:
		_check(d.profile.stage_reached == 6 and d.profile.top_runs.size() == 2, d.id + ": quadro più lontano e partite di tutti e due (%d, %d)" % [d.profile.stage_reached, d.profile.top_runs.size()])


func _run_of(score: int) -> Dictionary:
	return {"score": score, "distance": 10, "gun": 1, "stage": 1, "combo": 2, "coins": 3, "pilot": "vega", "mode": "normal", "won": false}


func _choices() -> void:
	var phone := _device("phone")
	var pad := _device("pad")
	await _round(2)
	phone.profile.select_difficulty(&"ace")
	await _round(2)
	_check(pad.profile.difficulty == &"ace", "la difficoltà scelta sul telefono arriva sull'iPad")
	pad.profile.select_difficulty(&"easy")
	await _round(2)
	_check(phone.profile.difficulty == pad.profile.difficulty and pad.profile.difficulty != &"ace", "e l'ultima scelta torna indietro: %s" % phone.profile.difficulty)


func _erase() -> void:
	var phone := _device("phone", 50)
	var pad := _device("pad", 20)
	await _round(2)
	phone.profile.erase()
	await _round(2)
	_check(_coins() == [0, 0], "azzerare vale anche sull'altro: %s" % [_coins()])
	_check(_store.values().all(func(t: String) -> bool: return JSON.parse_string(t).dati.profile.total_coins == 0.0), "e in iCloud non resta niente di prima")
	pad.coins(3)
	await _round(2)
	_check(_coins() == [3, 3], "da lì si riparte: %s" % [_coins()])
	# Un dispositivo che non si usa più non può azzerare la sua copia: la toglie chi azzera.
	var lost: Device = _all.pop_back()
	phone.profile.erase()
	await _round(2)
	_check(_store.values().all(func(t: String) -> bool: return JSON.parse_string(t).dati.profile.total_coins == 0.0), "nemmeno la copia di un dispositivo che non si usa più")
	_all.append(lost)
	await _round(2)
	_check(_coins() == [0, 0], "e se quello torna si azzera anche lui: %s" % [_coins()])
	lost.coins(4)
	await _round(2)
	_check(_coins() == [4, 4], "poi conta come prima: %s" % [_coins()])


## Il telefono di prima non c'è più: quello nuovo parte da zero e trova tutto, senza poter cancellare niente.
func _new_phone() -> void:
	await _carry(_device("old", 80))
	await _all[0].free_all()
	_all.clear()
	var fresh := _device("new")
	fresh.coins(2)
	await fresh.cloud.sync()
	await _round(2)
	_check(_coins() == [82], "il telefono nuovo ritrova i progressi: %s" % [_coins()])


## Il telefono nuovo riempito dal backup del vecchio, che si usa ancora: due dispositivi con la stessa copia.
func _copied_phone() -> void:
	var old := _device("old", 80)
	await _carry(old)
	_copy_files("old", "new")
	var fresh := _device("new", 0, "altro telefono")
	await _carry(fresh)
	_check(fresh.cloud._site.device() != old.cloud._site.device(), "prende un nome suo")
	old.coins(5)
	fresh.coins(9)
	await _round(3)
	_check(_coins() == [94, 94], "e tutti e due contano: %s" % [_coins()])


## Lo stesso telefono, riportato a un backup vecchio: ciò che aveva già mandato torna da iCloud.
func _old_backup() -> void:
	var phone := _device("phone", 10)
	await _carry(phone)
	_copy_files("phone", "backup")
	phone.coins(30)
	await _carry(phone)
	await phone.free_all()
	_all.clear()
	_copy_files("backup", "phone")
	_device("phone")
	await _round(2)
	_check(_coins() == [40], "le monete fatte dopo il backup ci sono: %s" % [_coins()])


func _copy_files(from: String, to: String) -> void:
	for end: String in ["", "_mine", "_theirs"]:
		DirAccess.copy_absolute("user://prova_icloud_%s%s.json" % [from, end], "user://prova_icloud_%s%s.json" % [to, end])


func _three() -> void:
	for id: String in ["a", "b", "c"]:
		_device(id)
	var sum := 0
	for i in 4:
		for n in 3:
			_all[n].coins([1, 10, 100][n])
			sum += [1, 10, 100][n]
		await _carry(_all[i % 3])
	await _round(3)
	_check(_coins() == [sum, sum, sum], "tre dispositivi in disordine: %s, attese %d" % [_coins(), sum])


func _in_flight() -> void:
	var phone := _device("phone", 10)
	var pad := _device("pad")
	await _round(2)
	phone.cloud.can_adopt = func() -> bool: return false
	pad.coins(5)
	await _carry(pad)
	phone.coins(1)
	await _carry(phone)
	_check(phone.profile.total_coins == 11, "in volo il profilo non cambia: %d" % phone.profile.total_coins)
	phone.cloud.can_adopt = func() -> bool: return true
	await _round(2)
	_check(_coins() == [16, 16], "atterrati arriva tutto: %s" % [_coins()])


func _signed_out() -> void:
	var phone := _device("phone", 10)
	await phone.cloud.sync()
	_check(phone.profile.total_coins == 10 and not phone.cloud.shared, "prima che iCloud risponda si gioca e si salva sul telefono")
	await _carry(phone, false)
	_check(phone.cloud.words().contains("Sign in"), "senza iCloud lo dice")
	await _carry(phone)
	_check(not phone.cloud.words().contains("Sign in") and phone.profile.total_coins == 10, "acceso iCloud, i progressi partono")


func _newer_game() -> void:
	var phone := _device("phone", 10)
	await _carry(phone)
	var copy: Dictionary = JSON.parse_string(_store.values()[0])
	copy.me = "futuro"
	copy.dati.profile.version = 99.0
	_store.futuro = JSON.stringify(copy)
	phone.coins(1)
	await _round(2)
	_check(_coins() == [11] and JSON.parse_string(_store[phone.cloud._site.device()]).dati.profile.total_coins == 11.0, "una copia di una versione più nuova non si tocca e non ferma le altre")


func _spoiled() -> void:
	var phone := _device("phone", 10)
	_store.merge({"x": "non è json", "y": "{\"me\":\"y\"}", "z": "{\"me\":\"z\",\"n\":4,\"seen\":{},\"dati\":{\"parts\":3,\"profile\":[]}}"})
	await _round(2)
	phone.coins(1)
	await _round(2)
	_check(_coins() == [11], "copie rovinate non fanno danni: %s" % [_coins()])
