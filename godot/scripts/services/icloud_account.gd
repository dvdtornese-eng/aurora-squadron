class_name ICloudAccount
extends Node
## L'iCloud di chi gioca al posto del sito, con le stesse domande e risposte di SiteAccount. Vive solo su iPhone e iPad.
##
## Ogni dispositivo scrive soltanto la sua copia e legge quelle degli altri: nessuno può cancellare ciò che ha fatto un altro. Una copia è
## { me, here, n, seen, dati }: `n` cresce quando cambiano i dati, `seen` dice fino a quale `n` di ogni altro dispositivo è già qui dentro.
## Il viaggio lo fa platforms/ios/icloud.swift, che porta `mine_path` in iCloud e scrive in `theirs_path` ciò che ci trova.

## È arrivato qualcosa.
signal arrived

const EVERY := 2.0

var origin := "icloud"
var user := ""
var mine_path := "user://icloud_mine.json"
var theirs_path := "user://icloud_theirs.json"
## Una copia scritta da una versione più nuova del gioco non si tocca.
var newest: float = Profile.VERSION
var _mine := {}
var _copies := {}
var _on := false
var _last := ""
## Il dispositivo di cui si sta unendo la copia.
var _reading := ""


func start(_from := "") -> void:
	var timer := Timer.new()
	timer.timeout.connect(look)
	add_child(timer)
	timer.start(EVERY)
	look()


## Guarda se icloud.swift ha portato qualcosa di nuovo.
func look() -> void:
	var text := FileAccess.get_file_as_string(theirs_path) if FileAccess.file_exists(theirs_path) else ""
	if text == _last:
		return
	var all := _parse(text)
	if all.is_empty():
		return
	_last = text
	_on = all.get("on") == true
	_copies = {}
	if all.get("copies") is Dictionary:
		for raw: Variant in all.copies.values():
			var one := _parse(raw) if raw is String else {}
			if one.get("me") is String and one.get("n") is float and one.get("seen") is Dictionary and one.get("dati") is Dictionary:
				_copies[one.me] = one
	_be_someone(str(all.get("here", "")))
	user = "icloud"
	arrived.emit()


func greet() -> void:
	pass


## Il nome di questo dispositivo, che i progressi usano per sapere quante monete ha fatto ognuno.
func device() -> String:
	return _mine.me


func words(_shared: bool) -> String:
	return "Progress shared through your iCloud" if _on else "Progress saved on this device. Sign in to iCloud to share it."


func ask(_path: String, body: Variant = null) -> Dictionary:
	if body == null:
		_reading = _next()
		if _reading == "":
			return {"ok": true, "giro": 0, "dati": _mine.dati}
		var one: Dictionary = _copies[_reading]
		# Chi ha scritto conosceva la mia ultima copia? Se no abbiamo giocato tutti e due per conto nostro.
		return {"ok": true, "giro": 0, "dati": one.dati, "other": true, "apart": one.seen.get(_mine.me, 0.0) != _mine.n}
	var dati: Dictionary = JSON.parse_string(JSON.stringify(body.dati, "", true, true))
	var next := _mine.duplicate(true)
	if _reading != "":
		next.seen[_reading] = _copies[_reading].n
		# Ciò che l'altro aveva già preso da un terzo è qui dentro anche lui.
		for id: String in _copies[_reading].seen:
			if id != _mine.me and _copies[_reading].seen[id] is float:
				next.seen[id] = maxf(next.seen.get(id, 0.0), _copies[_reading].seen[id])
	if dati != next.dati:
		next.dati = dati
		next.n += 1.0
	if not _write(next):
		return {}
	_mine = next
	return {"salvato": true, "more": _next() != ""}


## Un dispositivo con una copia non ancora unita, o "".
func _next() -> String:
	for id: String in _copies:
		var one: Dictionary = _copies[id]
		if id != _mine.me and one.n > _mine.seen.get(id, 0.0) and not _too_new(one.dati):
			return id
	return ""


func _too_new(dati: Dictionary) -> bool:
	var kept: Variant = dati.get("profile")
	return kept is Dictionary and kept.get("version") is float and kept.version > newest


## Un telefono nuovo riempito dal backup di un altro ha anche la sua copia: deve prendere un nome suo, altrimenti i due si cancellano a vicenda.
## Lo stesso se il backup è più vecchio di ciò che questo dispositivo ha già mandato.
func _be_someone(here: String) -> void:
	if _mine.is_empty():
		var kept := _parse(FileAccess.get_file_as_string(mine_path)) if FileAccess.file_exists(mine_path) else {}
		if kept.get("me") is String and kept.get("n") is float and kept.get("seen") is Dictionary and kept.has("dati"):
			_mine = kept
	var moved: bool = here != "" and _mine.get("here", here) not in ["", here]
	if _mine.is_empty() or moved or _copies.get(_mine.me, {"n": 0.0}).n > _mine.n:
		var seen: Dictionary = _mine.get("seen", {})
		if not _mine.is_empty():
			seen[_mine.me] = _mine.n
		_mine = {"me": "%x%08x" % [int(Time.get_unix_time_from_system() * 1e6), RandomNumberGenerator.new().randi()], "n": 0.0, "seen": seen, "dati": null}
	if here != "":
		_mine.here = here


func _write(what: Dictionary) -> bool:
	var f := FileAccess.open(mine_path + ".tmp", FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(what, "", true, true))
	f.close()
	return DirAccess.rename_absolute(mine_path + ".tmp", mine_path) == OK


func _parse(text: String) -> Dictionary:
	var json := JSON.new()
	return json.data if json.parse(text) == OK and json.data is Dictionary else {}
