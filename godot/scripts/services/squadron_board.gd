class_name SquadronBoard
extends Node
## Classifica condivisa di Tornil e trofei: la stessa del gioco precedente, con l'accesso già fatto sul sito.
## Vive solo nella versione web. Altrove, o se il sito non risponde, `online` resta falso e bastano i primati sul dispositivo.

signal updated

const BOARD := "/apps/aurora-squadron/classifica.php"
const SESSION := "/api/sessione.php"

var online := false
## Vero finché la partita appena finita è in viaggio.
var sending := false
## Primi dieci: { id, nome, best, maxDist, lvl, pilot, … }.
var rows: Array = []
## Posto in classifica di chi gioca, da 1; zero se non è tra i primi dieci.
var place := 0
## Numero di chi gioca; zero se guarda senza accesso.
var me := 0
## Titoli dei trofei di Aurora già vinti.
var trophies: PackedStringArray = []
## Quelli vinti con l'ultima partita.
var fresh: PackedStringArray = []

var _origin := ""
var _token := ""


## `origin` serve alle prove; nel gioco lo dice la pagina.
func start(origin := "") -> void:
	if origin == "" and OS.has_feature("web"):
		origin = str(JavaScriptBridge.get_interface("location").origin)
	_origin = origin
	refresh()


func refresh() -> void:
	if _origin == "" or sending:
		return
	var session := await _call(SESSION)
	_token = str(session.get("csrf", ""))
	_read(await _call(BOARD))


func submit(run: Dictionary) -> void:
	fresh = []
	# Il volo in due non conta: in classifica si confrontano solo i voli da soli.
	if not online or me == 0 or sending or run.get("duo", false):
		return
	sending = true
	var had := trophies
	var answer := await _call(BOARD, {"punti": run.score, "dist": run.distance, "lvl": mini(run.stage, Campaign.STAGE_COUNT), "pilota": run.pilot, "combo": run.combo, "gun": run.gun})
	sending = false
	_read(answer)
	for t in trophies:
		if t not in had:
			fresh.append(t)
	updated.emit()


func _read(d: Dictionary) -> void:
	online = d.get("ok", false) and d.get("righe") is Array
	if online:
		rows = d.righe
		me = int(d.io.id) if d.get("io") is Dictionary else 0
		place = rows.find_custom(func(r: Dictionary) -> bool: return int(r.id) == me) + 1 if me != 0 else 0
		trophies = []
		for t: Dictionary in d.get("trofei", []):
			if t.get("quando") != null and (str(t.chiave) == "decollo" or str(t.chiave).begins_with("aurora_")):
				trophies.append(str(t.titolo))
	updated.emit()


## Vuoto se il sito non risponde come deve.
func _call(path: String, body: Variant = null) -> Dictionary:
	var http := HTTPRequest.new()
	http.timeout = 12.0
	http.accept_gzip = not OS.has_feature("web")      # il browser consegna i dati già aperti: aprirli di nuovo dà errore
	add_child(http)
	var head := PackedStringArray(["Accept: application/json"])
	var how := HTTPClient.METHOD_GET
	if body != null:
		head.append_array(["Content-Type: application/json", "X-CSRF-Token: " + _token])
		how = HTTPClient.METHOD_POST
	var answer: Array = []
	if http.request(_origin + path, head, how, "" if body == null else JSON.stringify(body)) == OK:
		answer = await http.request_completed
	http.queue_free()
	if answer.is_empty() or answer[0] != HTTPRequest.RESULT_SUCCESS:
		return {}
	# `parse` e non `parse_string`, che scrive un errore se al posto dei dati arriva una pagina.
	var json := JSON.new()
	return json.data if json.parse((answer[3] as PackedByteArray).get_string_from_utf8()) == OK and json.data is Dictionary else {}
