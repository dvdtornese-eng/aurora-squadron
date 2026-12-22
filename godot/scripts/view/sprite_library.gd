class_name SpriteLibrary
extends RefCounted
## Immagini degli attori con le loro misure, lette dai manifest.json accanto ai file.
## Tutte le misure del manifest sono in unità logiche, con l'origine al centro e il muso verso l'alto.

const FOLDERS: Array[String] = [
	"res://assets/aircraft/", "res://assets/enemies/air/", "res://assets/enemies/ground/",
	"res://assets/enemies/sea/", "res://assets/bosses/", "res://assets/effects/", "res://assets/ui/icons/",
	"res://assets/enemies/rig/", "res://assets/enemies/mutation/", "res://assets/enemies/machines/", "res://assets/enemies/invasion/",
	"res://assets/enemies/rocks/", "res://assets/zombies/",
]


class Entry extends RefCounted:
	var id: StringName
	var texture: Texture2D
	var size: Vector2
	## Quanto rimpicciolire l'immagine per averla in unità logiche.
	var scale: float
	var frames: int
	## Fotogramma con le ali in piano e gradi di rollio di ogni fotogramma.
	var level: int
	var roll: PackedFloat32Array
	var info: Dictionary
	## Fogli in più già caricati (vedi `sheet`).
	var sheets: Dictionary[String, Texture2D] = {}


	func folder() -> String:
		return String(info.path).get_base_dir() + "/"


	func points(key: String) -> Array[Vector3]:
		var out: Array[Vector3] = []
		for p: Variant in info.get(key, []):
			if p is Dictionary:
				out.append(Vector3(p.x, p.y, p.get("z", 0.0)))
			else:
				out.append(Vector3(p[0], p[1], p[2] if p.size() > 2 else 0.0))
		return out


	func point(key: String) -> Vector2:
		var p: Array = info.get(key, [0.0, 0.0])
		return Vector2(p[0], p[1])


static var _entries: Dictionary[StringName, Entry] = {}
## Cartelle ancora da leggere: nel browser quella degli zombie arriva con il suo pacco, anche dopo il primo volo.
static var _unread: Array[String] = FOLDERS.duplicate()
## Livree del quadro in corso: chi chiede il nemico di base riceve il foglio con la vernice del posto (vedi Liveries).
static var _livery: Dictionary = {}
## Immagini lette mentre si vola, che fanno saltare dei fotogrammi: deve restare a zero (vedi `prepare`).
static var late: Array[String] = []
static var _preparing := false


static func get_entry(id: StringName) -> Entry:
	id = _livery.get(id, id)
	if not has(id):
		push_error("Sprite sconosciuto: %s" % id)
		return _entries[&"hornet"]
	var e := _entries[id]
	if e.texture == null:
		_note(e.info.path)
		e.texture = _with_normal(load(e.info.path), e, e.info)
		e.scale = e.size.x * e.frames / float(e.texture.get_width())
	return e


## Un altro foglio dello stesso soggetto, con gli stessi fotogrammi: "damaged" (colpito) o "roll" (il resto del giro). Null se non c'è.
static func sheet(e: Entry, key: String) -> Texture2D:
	var d: Dictionary = e.info.get(key, {})
	if d.is_empty():
		return null
	if not e.sheets.has(key):
		_note(d.file)
		e.sheets[key] = _with_normal(load(e.folder() + String(d.file)), e, d)
	return e.sheets[key]


## Da chiamare a schermo nero, prima di un quadro: legge tutto ciò che può comparire e lascia andare i fogli grandi che non servono più.
static func prepare(ids: Array[StringName]) -> void:
	_preparing = true
	_livery = Liveries.of_stage(Game.sim.stage.number) if Game.sim != null else {}
	var kept: Dictionary[StringName, bool] = {}
	for id in ids:
		var e := get_entry(id)
		kept[e.id] = true
		for key: String in ["roll", "debris", "damaged"]:
			sheet(e, key)
	_preparing = false
	late.clear()
	for id in _entries:
		if not kept.has(id):
			_entries[id].texture = null
			_entries[id].sheets.clear()


## I file che `prepare` leggerà per questi soggetti nel quadro dato.
static func files(ids: Array[StringName], stage: int) -> PackedStringArray:
	var out := PackedStringArray()
	for id in ids:
		var info := info_of(Liveries.of_stage(stage).get(id, id))
		for d: Dictionary in [info, info.get("roll", {}), info.get("debris", {}), info.get("damaged", {})]:
			for key: String in ["file", "normal"]:
				if d.has(key):
					out.append(String(info.path).get_base_dir().path_join(String(d[key])))
	return out


## La voce del manifest, senza leggere l'immagine.
static func info_of(id: StringName) -> Dictionary:
	return _entries[id].info if has(id) else {}


## Un nemico con i suoi pezzi: nelle cartelle dei capitoli torretta, relitto e danni si chiamano come lui (`walker_turret`,
## `walker_dead`), e i pezzi che muove possono venire dalla cartella comune `rig`. Vuoto se il nemico non ha un disegno con il suo nome.
static func set_of(id: StringName) -> Array[StringName]:
	var out: Array[StringName] = []
	if not has(id):
		return out
	out.append(id)
	if not Roster.roles(id).is_empty():
		for other in ids_in(_entries[id].folder()):
			if other.begins_with(id + "_") and Roster.roles(other).is_empty():
				out.append(other)
	return with_pieces(out)


## Gli stessi soggetti e, dopo di loro, i pezzi che muovono (campo `rig` del manifest).
static func with_pieces(ids: Array[StringName]) -> Array[StringName]:
	var out := ids.duplicate()
	for id in ids:
		for piece in Rig.sprites(info_of(id)):
			if piece not in out:
				out.append(piece)
	return out


## Tutti i soggetti di una cartella, per nome.
static func ids_in(folder: String) -> Array[StringName]:
	if folder in _unread:
		_load()
	var out: Array[StringName] = []
	for id in _entries:
		if _entries[id].folder() == folder:
			out.append(id)
	return out


static func _note(file: String) -> void:
	if not _preparing:
		late.append(file)


## Se il manifest dà le normali, esplosioni e lampi illuminano lo sprite dal lato giusto.
static func _with_normal(texture: Texture2D, e: Entry, d: Dictionary) -> Texture2D:
	if not d.has("normal"):
		return texture
	var lit := CanvasTexture.new()
	lit.diffuse_texture = texture
	lit.normal_texture = load(e.folder() + String(d.normal))
	return lit


static func has(id: StringName) -> bool:
	if not _entries.has(id) and not _unread.is_empty():
		_load()
	return _entries.has(id)


static func _load() -> void:
	for folder: String in _unread.duplicate():
		if not FileAccess.file_exists(folder + "manifest.json"):
			continue
		_unread.erase(folder)
		var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(folder + "manifest.json"))
		for id: String in data:
			var d: Dictionary = data[id]
			var e := Entry.new()
			e.id = StringName(id)
			e.size = Vector2(d.w, d.h)
			e.frames = int(d.get("frames", 1))
			e.level = int(d.get("level", 0))
			e.roll = PackedFloat32Array(d.get("roll_deg", [0.0]))
			e.info = d
			e.info.path = folder + String(d.file)
			if not _entries.has(e.id):
				_entries[e.id] = e
