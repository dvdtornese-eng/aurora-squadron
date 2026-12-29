class_name StageLoader
extends RefCounted
## Legge in anticipo, poche per fotogramma, le immagini di un quadro. Lette tutte insieme fermerebbero lo schermo per qualche
## secondo proprio quando il giocatore aspetta di partire. Chi le usa le chiede con `load` come sempre e le trova già in memoria:
## vanno tenute (`_kept`) finché il quadro non è cominciato.

const VIEW := "res://scenes/gameplay/game_view.tscn"
## Millisecondi di lettura per fotogramma: il resto serve a tenere viva la schermata d'attesa.
const SLICE := 30

var _files := PackedStringArray()
var _pictures := PackedStringArray()
var _kept: Array[Resource] = []
var _next := 0
var _missing := 0


func _init(stage: StageData, pilot: PilotData) -> void:
	var all: Dictionary[String, bool] = {}
	for path: String in [VIEW, Vfx.LIBRARY, VfxStage.BOOK_LIGHT, VfxStage.BOOK_MOTION]:
		_add(path, all)
	for path in WorldScenery.files(stage.scenery_id()):
		_add(path, all)
	for path in SpriteLibrary.files(GameView.stage_sprites(stage, pilot)):
		_add(path, all)
	if stage.mission != null and stage.mission.kind == MissionData.Kind.DEFEND:      # gli edifici da difendere sono sempre quelli del Pacifico
		for file: String in ["props.json", "props.webp"]:
			_add(SceneryChunks.PROPS + file, all)
	# Anche quelle già in memoria vanno tenute: cambiando quadro lo scenario lascia andare le sue e poi le richiede.
	for path in all:
		_files.append(path)
		if not ResourceLoader.has_cached(path):
			_missing += 1
	_pictures = WorldScenery.pictures(stage.scenery_id())


## Un file dopo quelli di cui ha bisogno: così ogni lettura è corta.
func _add(path: String, all: Dictionary[String, bool]) -> void:
	if all.has(path) or not ResourceLoader.exists(path):
		return
	for needed in ResourceLoader.get_dependencies(path):
		_add(needed.get_slice("::", 2) if "::" in needed else needed, all)
	all[path] = true


## Quanto c'è da leggere: sotto poche immagini non vale la pena di mostrare l'attesa.
func is_short() -> bool:
	return _missing < 12


func progress() -> float:
	return float(_next) / maxi(1, _files.size() + _pictures.size())


## Legge per un fotogramma. Falso quando ha finito.
func step() -> bool:
	var until := Time.get_ticks_msec() + SLICE
	while Time.get_ticks_msec() < until:
		if _next < _files.size():
			_kept.append(load(_files[_next]))
		elif _next < _files.size() + _pictures.size():
			SceneryMap.read_ahead(_pictures[_next - _files.size()])
		else:
			return false
		_next += 1
	return true
