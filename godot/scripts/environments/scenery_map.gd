class_name SceneryMap
extends RefCounted
## Mappa di un teatro: solo dati, nessun nodo. Il gioco la interroga per far nascere e muovere navi, carri e treni.
## Coordinate del gioco storico: x da 0 a 360 (fuori campo da -332 a 692), wy = distanza percorsa, crescente in avanti.

## Codici di suolo, gli stessi di typeAt() nel gioco JavaScript.
enum Ground { DEEP_WATER = 0, SHALLOW_WATER = 1, BEACH = 2, OPEN = 3, ROCK = 6, BUILT = 8, FOREST = 9 }

const FOLDER := "res://assets/environments/levels/%s/"
const LEVELS: Array[StringName] = [&"coral_sea", &"port_moresby", &"midway", &"aleutians", &"guadalcanal", &"eastern_solomons",
	&"henderson_field", &"santa_cruz", &"cape_esperance", &"buna_gona", &"ironbottom_sound",
	&"volcano", &"toxic_bay", &"mutant_jungle", &"dead_fleet", &"glacier", &"scrap_desert", &"ruined_city", &"machine_core", &"moon",
	&"alien_shore", &"hive_world", &"deep_space", &"castle"]
## Teatri con la mappa di un altro e colori loro: cambia solo resources/environments/<nome>.tres.
const SAME_MAP: Dictionary[StringName, StringName] = {&"rotten_skies": &"coral_sea"}
const FIELD := 360.0
const HALF_MAP := 512.0
const KIND_CELL := 4.0
const COAST_REACH := 170.0         ## entro quante unità da open_sea si trova l'ultima costa
## Spostamento laterale a ogni giro della mappa: il secondo passaggio inquadra altre isole.
const LOOP_SHIFTS: PackedFloat32Array = [0.0, 130.0, -130.0, 65.0, -65.0]
## Le mappe cucite (`sewn`) si guardano da due finestre, una per verso: solo così un giro e il successivo, specchiato, combaciano.
const SEWN_SHIFT := 110.0
## Dai valori di kind.png (0..8) ai codici di suolo; 7 e 8 sono strada e ferrovia.
const _CODES: PackedInt32Array = [0, 1, 2, 3, 9, 6, 8, 3, 3]

var level: StringName
var length := 8192.0
var sewn := false                 ## la fine della mappa continua nel suo inizio specchiato, senza bisogno di mare aperto in mezzo
var layout: Dictionary
var open_sea := INF               ## da questa distanza in poi la terra finisce (vedi WorldScenery.set_open_sea_from)
var sea_shape := 0.0              ## disegno dell'ultima costa
static var _ahead: Dictionary[String, Image] = {}
var _kind: PackedByteArray
var _kind_w := 0
var _kind_h := 0
var _paths: Dictionary[StringName, Array] = {&"road": [], &"rail": [], &"river": []}


## Accetta il nome del teatro (&"coral_sea") o il quadro (&"stage_01").
static func level_name(id: StringName) -> StringName:
	if id.begins_with("stage_"):
		return LEVELS[clampi(String(id).trim_prefix("stage_").to_int() - 1, 0, LEVELS.size() - 1)]
	return id


static func file(level_id: StringName, file_name: String) -> String:
	return FOLDER % SAME_MAP.get(level_id, level_id) + file_name


static func open(id: StringName) -> SceneryMap:
	var m := SceneryMap.new()
	m.level = level_name(id)
	m.layout = (load(file(m.level, "layout.json")) as JSON).data
	m.length = m.layout.length
	m.sewn = m.layout.get("sewn", false)
	var img: Image = (load(file(m.level, "kind.png")) as Image).duplicate()
	img.convert(Image.FORMAT_L8)
	m._kind = img.get_data()
	m._kind_w = img.get_width()
	m._kind_h = img.get_height()
	for s: Array in m.layout.strips:
		if m._paths.has(StringName(s[0])) and s[2].size() > 4:
			m._add_path(StringName(s[0]), s[2], 2, s[1])
	for r: Array in m.layout.rivers:
		m._add_path(&"river", r, 3, 0.0)
	return m


## I tratti si salvano come terne [x, y, larghezza] con y crescente. I raccordi corti e trasversali non sono percorsi.
func _add_path(path: StringName, flat: Array, step: int, width: float) -> void:
	var p := PackedVector3Array()
	for i: int in range(0, flat.size(), step):
		p.append(Vector3(flat[i], flat[i + 1], flat[i + 2] if step == 3 else width))
	if p[-1].y - p[0].y >= 150.0:
		_paths[path].append(p)


func texture(file_name: String) -> Texture2D:
	return ImageTexture.create_from_image(picture(file(level, file_name)))


## Suoli e mappe restano nel pacco come file WebP: convertiti da Godot peserebbero il quintuplo da scaricare.
static func picture(path: String) -> Image:
	if _ahead.has(path):
		var ready: Image = _ahead[path]
		_ahead.erase(path)
		return ready
	var img := Image.new()
	var err := img.load_webp_from_buffer(FileAccess.get_file_as_bytes(path))
	assert(err == OK, path)
	return img


## Apre un'immagine prima che serva (vedi StageLoader): la prossima `picture` la prende da qui.
static func read_ahead(path: String) -> void:
	if not _ahead.has(path):
		_ahead[path] = picture(path)


func loop_shift(loop: int) -> float:
	if sewn:
		return SEWN_SHIFT * loop_side(loop)
	return LOOP_SHIFTS[posmod(loop, LOOP_SHIFTS.size())]


## Un giro sì e uno no la mappa è specchiata (-1): stessi luoghi, dalla parte opposta del campo.
static func loop_side(loop: int) -> float:
	return -1.0 if posmod(loop, 2) == 1 else 1.0


## Dalla x sulla mappa alla x del campo, e viceversa: x = (mappa - spostamento) * verso + centro.
func to_field(map_x: float, loop: int) -> float:
	return (map_x - loop_shift(loop)) * loop_side(loop) + FIELD * 0.5


func to_map(x: float, loop: int) -> float:
	return (x - FIELD * 0.5) * loop_side(loop) + loop_shift(loop)


## Dopo wy la costa si chiude e resta solo mare profondo, senza strade né fiumi. INF per togliere il limite.
func set_open_sea_from(wy: float) -> void:
	open_sea = wy
	sea_shape = fposmod(wy * 0.0137, TAU) if is_finite(wy) else 0.0


## Quanto manca all'ultima costa: positivo prima, negativo al largo. Stessa formula di sea_margin() in scenery.gdshaderinc.
func sea_margin(x: float, wy: float) -> float:
	var w: float = x - FIELD * 0.5
	return open_sea + 110.0 + 30.0 * sin(w * 0.0123 + sea_shape) + 19.0 * sin(w * 0.031 + sea_shape * 1.7) + 9.0 * sin(w * 0.079 + sea_shape * 2.3) - wy


## Tipo di suolo in un punto (vedi Ground).
func type_at(x: float, wy: float) -> Ground:
	var kind: Ground = _CODES[_raw(x, wy)] as Ground
	if wy <= open_sea or kind == Ground.DEEP_WATER:
		return kind
	var margin: float = sea_margin(x, wy)
	if margin < 0.0:
		return Ground.SHALLOW_WATER if margin > -28.0 else Ground.DEEP_WATER
	return Ground.BEACH if margin < 12.0 and kind != Ground.SHALLOW_WATER else kind


func _raw(x: float, wy: float) -> int:
	var c: int = clampi(int((to_map(x, floori(wy / length)) + HALF_MAP) / KIND_CELL), 0, _kind_w - 1)
	var r: int = _kind_h - 1 - clampi(int(fposmod(wy, length) / KIND_CELL), 0, _kind_h - 1)
	return _kind[r * _kind_w + c]


func is_water(x: float, wy: float) -> bool:
	return type_at(x, wy) <= Ground.SHALLOW_WATER


## Acqua libera tutto intorno: per far nascere navi e sommergibili.
func is_open_water(x: float, wy: float, radius: float) -> bool:
	for o: Vector2 in [Vector2.ZERO, Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
		if not is_water(x + o.x * radius, wy + o.y * radius):
			return false
	return true


func road_on(wy: float) -> bool:
	return not is_nan(road_x(wy))


func rail_on(wy: float) -> bool:
	return not is_nan(rail_x(wy))


func river_on(wy: float) -> bool:
	return not is_nan(river_x(wy))


func road_x(wy: float) -> float:
	return path_at(&"road", wy).x


func rail_x(wy: float) -> float:
	return path_at(&"rail", wy).x


func river_x(wy: float) -> float:
	return path_at(&"river", wy).x


func river_width(wy: float) -> float:
	return path_at(&"river", wy).y


## Centro (x) e larghezza (y) del percorso alla distanza wy; se ce n'è più d'uno, il più vicino al centro del campo. NAN se manca.
func path_at(path: StringName, wy: float) -> Vector2:
	var y: float = fposmod(wy, length)
	var loop: int = floori(wy / length)
	var best := Vector2(NAN, NAN)
	for p: PackedVector3Array in _paths[path]:
		if y < p[0].y or y > p[-1].y:
			continue
		var i: int = _segment(p, y)
		var at: Vector3 = p[i].lerp(p[i + 1], clampf(inverse_lerp(p[i].y, p[i + 1].y, y), 0.0, 1.0))
		var x: float = to_field(at.x, loop)
		if wy > open_sea and sea_margin(x, wy) < 20.0:
			continue
		if is_nan(best.x) or absf(x - FIELD * 0.5) < absf(best.x - FIELD * 0.5):
			best = Vector2(x, at.z)
	return best


static func _segment(p: PackedVector3Array, y: float) -> int:
	var lo := 0
	var hi: int = p.size() - 1
	while hi - lo > 1:
		var mid: int = (lo + hi) >> 1
		if p[mid].y <= y:
			lo = mid
		else:
			hi = mid
	return lo


## Prossima distanza, da wy in avanti, in cui il percorso prosegue dentro il campo per almeno `run` unità; NAN se non c'è entro `reach`.
func next_path(path: StringName, wy: float, run: float, reach: float) -> float:
	var start: float = NAN
	var y: float = wy
	while y <= wy + reach + run:
		var x: float = path_at(path, y).x
		if is_nan(x) or x < 12.0 or x > FIELD - 12.0:
			start = NAN
		elif is_nan(start):
			start = y
		elif y - start >= run:
			return start
		y += 20.0
	return NAN
