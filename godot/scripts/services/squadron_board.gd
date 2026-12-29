class_name SquadronBoard
extends Node
## Classifica condivisa di Tornil e trofei: la stessa del gioco precedente, con l'accesso già fatto sul sito.
## Vive solo nella versione web. Altrove, o se il sito non risponde, `online` resta falso e bastano i primati sul dispositivo.

signal updated

const BOARD := "/apps/aurora-squadron/classifica.php"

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

var _site := SiteAccount.new()


func _init() -> void:
	add_child(_site)


## `origin` serve alle prove; nel gioco lo dice la pagina.
func start(origin := "") -> void:
	_site.start(origin)
	refresh()


func refresh() -> void:
	if _site.origin == "" or sending:
		return
	await _site.greet()
	_read(await _site.ask(BOARD))


func submit(run: Dictionary) -> void:
	fresh = []
	# Il volo in due non conta: in classifica si confrontano solo i voli da soli.
	if not online or me == 0 or sending or run.get("duo", false):
		return
	sending = true
	var had := trophies
	var answer := await _site.ask(BOARD, {"punti": run.score, "dist": run.distance, "lvl": mini(run.stage, Campaign.STAGE_COUNT), "pilota": run.pilot, "combo": run.combo, "gun": run.gun})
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

