extends SceneTree
## La versione per i negozi ha i contenuti chiusi, quella del sito resta tutta aperta. Una riga per regola, uscita 1 se una è rotta.
## godot --headless --path . --script res://tests/prova_negozi.gd   (pochi secondi; usa un suo file di salvataggio)
## A decidere è la parola «store» in `custom_features` del profilo di esportazione, che spegne `game/everything_open`.

const FILE := "user://prova_negozi.json"
const OPEN := &"game/everything_open"
const SHUT: Array[String] = ["iOS", "Android Play"]

var _errors := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, what: String) -> void:
	_errors += 0 if ok else 1
	print("  ok  " if ok else "  NO  ", what)


func _run() -> void:
	print("Che cosa è aperto")
	_check(ProjectSettings.get_setting_with_override(OPEN) == true, "sul sito tutto aperto")
	_check(ProjectSettings.get_setting_with_override_and_custom_features(OPEN, PackedStringArray(["store"])) == false, "nella versione per i negozi no")
	var file := ConfigFile.new()
	file.load("res://export_presets.cfg")
	for i in 20:
		if file.has_section("preset.%d" % i):
			var title: String = file.get_value("preset.%d" % i, "name")
			var features: PackedStringArray = str(file.get_value("preset.%d" % i, "custom_features", "")).split(",", false)
			_check(("store" in features) == (title in SHUT), "%s: %s" % [title, "chiuso" if title in SHUT else "aperto"])

	print("Chi comincia nella versione chiusa")
	var p := root.get_node("Profile")
	p.load_from(FILE)
	p.erase()
	p.everything_open = false
	var flights := range(1, Sorties.COUNT + 1).filter(func(n: int) -> bool: return p.sortie_open(Sorties.at(n)))
	_check(flights == [1], "un solo quadro aperto: %s" % [flights])
	var planes := Campaign.PILOT_IDS.filter(p.can_fly)
	_check(planes == Garage.STARTERS, "tre aerei: %s" % [planes])
	_check(Campaign.PILOT_IDS.filter(func(id: StringName) -> bool: return p.power_rank(id) > 0) == [Powers.FIRST], "la stella funziona solo sul primo aereo")
	_check(DuoBook.ids().filter(p.sortie_open) == [DuoBook.FIRST], "una sola partita per due")
	for n in range(1, Sorties.COUNT):
		p.record_sortie(Sorties.at(n), 1, 100)
		if not p.sortie_open(Sorties.at(n + 1)):
			_check(false, "vinto il quadro %d il %d resta chiuso" % [n, n + 1])
	_check(Campaign.PILOT_IDS.filter(func(id: StringName) -> bool: return not p.can_fly(id)) == Garage.SPECIAL.keys(), "vincendo la campagna si aprono tutti i quadri e tutti gli aerei, tranne gli speciali")
	p.total_coins = 100000
	_check(Garage.SPECIAL.keys().all(p.hire), "e gli speciali si comprano con le monete raccolte")
	p.erase()
	for end: String in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(FILE + end):
			DirAccess.remove_absolute(FILE + end)
	print("TUTTO BENE" if _errors == 0 else "ERRORI: %d" % _errors)
	quit(mini(_errors, 1))
