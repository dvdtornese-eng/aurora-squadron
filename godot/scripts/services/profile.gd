extends Node
## Salvataggio del giocatore (autoload «Profile»): pilota scelto, progressi, primati e punto di ripresa.
## Scrive prima su un file provvisorio e poi lo sostituisce: un'interruzione non rovina i dati già salvati.

signal changed

const PATH := "user://profile.json"
const VERSION := 1

var pilot: StringName = &"vega"
## Quadro più alto raggiunto: da qui in giù si può scegliere da dove partire.
var stage_reached := 1
var tutorial_done := false
var campaign_won := false
var best_score := 0
var best_distance := 0
var best_combo := 0
var runs_played := 0
var total_coins := 0
## Miglior punteggio fatto dentro ogni quadro: { quadro: punti }.
var stage_best: Dictionary[int, int] = {}
## Migliori partite, dalla più alta: { score, distance, gun, stage, pilot, combo, won }.
var top_runs: Array[Dictionary] = []
## Stato all'inizio dell'ultimo quadro raggiunto, per «riprendi»; vuoto se non c'è nulla da riprendere.
var checkpoint: Dictionary = {}

var _path := PATH


func _ready() -> void:
	load_from(PATH)


## Carica da un percorso dato (le prove usano un file a parte).
func load_from(path: String) -> void:
	_path = path
	var d := _read(path)
	if d.is_empty():
		d = _read(path + ".bak")
	pilot = StringName(str(d.get("pilot", "vega")))
	if not pilot in Campaign.PILOT_IDS:
		pilot = &"vega"
	stage_reached = clampi(int(d.get("stage_reached", 1)), 1, Campaign.STAGE_COUNT)
	tutorial_done = bool(d.get("tutorial_done", false))
	campaign_won = bool(d.get("campaign_won", false))
	best_score = maxi(0, int(d.get("best_score", 0)))
	best_distance = maxi(0, int(d.get("best_distance", 0)))
	best_combo = maxi(0, int(d.get("best_combo", 0)))
	runs_played = maxi(0, int(d.get("runs_played", 0)))
	total_coins = maxi(0, int(d.get("total_coins", 0)))
	stage_best.clear()
	var per_stage: Variant = d.get("stage_best", {})
	if per_stage is Dictionary:
		for k: Variant in per_stage:
			stage_best[int(k)] = int(per_stage[k])
	top_runs.clear()
	var runs: Variant = d.get("top_runs", [])
	if runs is Array:
		for r: Variant in runs:
			if r is Dictionary and r.has("score"):
				top_runs.append(r)
	var ck: Variant = d.get("checkpoint", {})
	checkpoint = ck if ck is Dictionary else {}


func save() -> void:
	var text := JSON.stringify({
		"version": VERSION, "pilot": String(pilot), "stage_reached": stage_reached, "tutorial_done": tutorial_done,
		"campaign_won": campaign_won, "best_score": best_score, "best_distance": best_distance, "best_combo": best_combo,
		"runs_played": runs_played, "total_coins": total_coins, "stage_best": stage_best,
		"top_runs": top_runs, "checkpoint": checkpoint,
	}, "\t")
	var tmp := _path + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		push_warning("Profilo non salvato: %s" % error_string(FileAccess.get_open_error()))
		return
	f.store_string(text)
	f.close()
	if FileAccess.file_exists(_path):
		DirAccess.copy_absolute(_path, _path + ".bak")
	DirAccess.rename_absolute(tmp, _path)
	changed.emit()


## Azzera tutto: progressi, primati e punto di ripresa. Le impostazioni restano.
func erase() -> void:
	for end: String in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(_path + end):
			DirAccess.remove_absolute(_path + end)
	load_from(_path)
	changed.emit()


func select_pilot(id: StringName) -> void:
	if id in Campaign.PILOT_IDS and id != pilot:
		pilot = id
		save()


## Registra una partita finita. Restituisce true se è un nuovo primato di punti.
func record_run(run: Dictionary) -> bool:
	var record: bool = run.score > best_score
	best_score = maxi(best_score, run.score)
	best_distance = maxi(best_distance, run.distance)
	best_combo = maxi(best_combo, run.combo)
	runs_played += 1
	total_coins += int(run.get("coins", 0))
	campaign_won = campaign_won or bool(run.get("won", false))
	top_runs.append(run)
	top_runs.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.score > b.score)
	if top_runs.size() > 10:
		top_runs.resize(10)
	if run.get("won", false):
		checkpoint = {}
	save()
	return record


func reach_stage(n: int, state: Dictionary) -> void:
	stage_reached = maxi(stage_reached, n)
	checkpoint = state
	save()


func record_stage(n: int, points: int) -> void:
	if points > stage_best.get(n, 0):
		stage_best[n] = points
		save()


func finish_tutorial() -> void:
	if not tutorial_done:
		tutorial_done = true
		save()


func _read(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(path)) != OK or not json.data is Dictionary:
		return {}
	return json.data
