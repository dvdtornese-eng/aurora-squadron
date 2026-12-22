class_name SceneryChunks
extends RefCounted
## Costruisce le maglie degli oggetti, tratto per tratto: una chiamata di disegno per tratto e per strato.

const SIZE := 512.0
const PX := 0.25                 ## unità per pixel dell'atlante (4 px per unità)
const STRIP_REPEAT := 256.0
const PROPS := "res://assets/environments/props/"
const GLOW_COLORS: Array[Color] = [Color(1.0, 0.72, 0.36, 0.0), Color(1.0, 0.86, 0.60, 0.33), Color(1.0, 0.50, 0.18, 0.66)]

var count := 0
var strips: Array[Dictionary] = []       ## {mesh, kind, from, to}

var _map: SceneryMap
var _folder := PROPS
var _glow_colors: Array[Color] = GLOW_COLORS
var _quality := 0
var _parts: Array[Dictionary] = []               ## per ogni tratto di mappa: {shadow, props, glow, smoke}
var _turned: Array[Dictionary] = []              ## gli stessi tratti per i giri di mappa specchiati
var _cuts: Dictionary[int, Dictionary] = {}      ## tratti rifatti senza gli oggetti oltre l'ultima costa
var _table: Array[PackedFloat32Array] = []       ## per ogni oggetto: riquadro nell'atlante, ombra, altezza
var _sway := PackedFloat32Array()
var _mirror := PackedInt32Array()                ## per ogni oggetto: lo sprite da usare a mappa specchiata
var _flips := PackedByteArray()                  ## 1 = relitto arenato: la prua deve restare sulla spiaggia, si specchia l'immagine


class Batch:
	var v := PackedVector2Array()
	var uv := PackedVector2Array()
	var c := PackedColorArray()
	var i := PackedInt32Array()

	func quad(r: Rect2, t: Rect2, col: Color) -> void:
		var n: int = v.size()
		# y del mondo verso l'alto, y dell'immagine verso il basso
		v.append(Vector2(r.position.x, r.end.y)); v.append(r.end); v.append(Vector2(r.end.x, r.position.y)); v.append(r.position)
		uv.append(t.position); uv.append(Vector2(t.end.x, t.position.y)); uv.append(t.end); uv.append(Vector2(t.position.x, t.end.y))
		for _k in 4:
			c.append(col)
		i.append_array([n, n + 1, n + 2, n, n + 2, n + 3])

	func mesh() -> ArrayMesh:
		if v.is_empty():
			return null
		var a: Array = []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = v; a[Mesh.ARRAY_TEX_UV] = uv; a[Mesh.ARRAY_COLOR] = c; a[Mesh.ARRAY_INDEX] = i
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, Mesh.ARRAY_FLAG_USE_2D_VERTICES)
		return m


## Un alone singolo, centrato sull'origine.
static func halo(radius: float, color: Color) -> ArrayMesh:
	var b := Batch.new()
	b.quad(Rect2(-radius, -radius, radius * 2.0, radius * 2.0), Rect2(-1, -1, 2, 2), color)
	return b.mesh()


## Dove stanno gli oggetti di un tema (SceneryTheme.atlas).
static func folder(atlas: StringName) -> String:
	return PROPS if atlas == &"" else PROPS + atlas + "/"


func build(map: SceneryMap, quality: int, theme: SceneryTheme) -> void:
	_folder = folder(theme.atlas)
	if not theme.glow_tints.is_empty():
		_glow_colors = []
		_glow_colors.assign(Array(theme.glow_tints))
	_map = map
	_quality = quality
	count = ceili(map.length / SIZE)
	_load_table()
	for parts: Array[Dictionary] in [_parts, _turned]:
		for _k in count:
			parts.append({})
	_build_props(_parts, 1.0)
	_build_lights(_parts, 1.0)
	_build_props(_turned, -1.0)
	_build_lights(_turned, -1.0)
	_build_strips(map)


## Rifà i tratti attraversati dall'ultima costa: di là non resta nessun oggetto. Da chiamare dopo SceneryMap.set_open_sea_from().
func cut_at_open_sea() -> void:
	_cuts.clear()
	for index: int in range(floori(_map.open_sea / SIZE), floori((_map.open_sea + SceneryMap.COAST_REACH) / SIZE) + 1):
		var part: Array[Dictionary] = [{}]
		var side: float = SceneryMap.loop_side(floori(float(index) / count))
		_build_props(part, side, index)
		_build_lights(part, side, index)
		_cuts[index] = part[0]


## Le maglie di un tratto. index conta i tratti dall'inizio del volo, giri di mappa compresi.
func part_at(index: int) -> Dictionary:
	if _cuts.has(index):
		return _cuts[index]
	if index * SIZE > _map.open_sea:
		return {}
	return (_parts if SceneryMap.loop_side(floori(float(index) / count)) > 0.0 else _turned)[posmod(index, count)]


func _load_table() -> void:
	var index: Dictionary = (load(_folder + "props.json") as JSON).data
	_table.resize(index.size())
	_sway.resize(index.size())
	_mirror.resize(index.size())
	_flips.resize(index.size())
	for key: String in index:
		var e: Array = index[key]
		_table[int(e[0])] = PackedFloat32Array(e)
		_mirror[int(e[0])] = int(index[_mirrored(key, index)][0])
		_flips[int(e[0])] = 1 if key.begins_with("relitto_trasporto") else 0
		_sway[int(e[0])] = 1.0 if key.begins_with("palma") else 0.45 if key.begins_with("albero_0") or key.begins_with("kunai") or key.begins_with("mangrovia") else 0.0


## Nome dello sprite girato dalla parte opposta (la luce resta in alto a sinistra: l'immagine non si può specchiare).
## Le costruzioni con un davanti hanno la rotazione contraria; quelle uguali sui due lati bastano a mezzo giro; il resto resta com'è.
static func _mirrored(key: String, index: Dictionary) -> String:
	var at: int = key.rfind("_r")
	if at < 0 or not key.substr(at + 2).is_valid_int():
		return key
	var turn: int = 360 - key.substr(at + 2).to_int()
	for angle: int in [turn, turn - 180]:
		var other: String = key.substr(0, at) + "_r%03d" % posmod(angle, 360)
		if index.has(other):
			return other
	return key


## Se si rifà un solo tratto (index), dice se un oggetto largo size sta oltre l'ultima costa. at: posizione sulla mappa.
func _beyond_coast(at: Vector2, size: float, index: int) -> bool:
	var loop: int = floori(float(index) / count)
	return _map.sea_margin(SceneryMap.to_field(at.x, loop), at.y + loop * _map.length) < size * 0.5 + 6.0


## Riquadro di un oggetto nell'atlante (first: dove iniziano x, y, larghezza, altezza); turned lo specchia da destra a sinistra.
static func _tile(e: PackedFloat32Array, first: int, size: Vector2, turned: bool) -> Rect2:
	var t := Rect2(Vector2(e[first], e[first + 1]) / size, Vector2(e[first + 2], e[first + 3]) / size)
	return Rect2(t.end.x, t.position.y, -t.size.x, t.size.y) if turned else t


## side: verso della mappa, vedi SceneryMap.loop_side(). index: -1 per tutta la mappa, altrimenti il solo tratto da rifare, tagliato
## all'ultima costa.
func _build_props(parts: Array[Dictionary], side: float, index: int = -1) -> void:
	var size := Vector2((load(_folder + "props.webp") as Texture2D).get_size())
	var ssize := Vector2((load(_folder + "props_shadow.png") as Texture2D).get_size())
	var top: Array[Batch] = []
	var low: Array[Batch] = []
	for _k in parts.size():
		top.append(Batch.new())
		low.append(Batch.new())
	var data := PackedInt32Array(_map.layout.props)
	var only: int = posmod(index, count)
	# In qualità bassa si salta un oggetto piccolo su due: la forma del paesaggio resta la stessa.
	for o: int in range(0, data.size(), 6):
		var x: float = data[o + 1] * 0.25
		var y: float = data[o + 2] * 0.25
		var k: int = clampi(int(y / SIZE), 0, count - 1)
		if index >= 0 and k != only:
			continue
		var e: PackedFloat32Array = _table[data[o] if side > 0.0 else _mirror[data[o]]]
		var s: float = data[o + 3] * 0.01 * PX
		if _quality == 0 and e[3] * s < 11.0 and (o / 6) % 2 == 0:
			continue
		if index >= 0 and _beyond_coast(Vector2(x, y), maxf(e[3], e[4]) * s, index):
			continue
		x *= side
		var turned: bool = side < 0.0 and _flips[data[o]] == 1
		y -= k * SIZE
		if index >= 0:
			k = 0
		var under: bool = data[o + 5] == 1
		var col := Color(minf(data[o + 4] * 0.25, 255.0) / 255.0, minf(e[13] * data[o + 3] * 0.01, 255.0) / 255.0, _sway[data[o]], 0.0 if under else 1.0)
		top[k].quad(Rect2(x - (e[3] - e[5] if turned else e[5]) * s, y - (e[4] - e[6]) * s, e[3] * s, e[4] * s), _tile(e, 1, size, turned), col)
		if not under and e[9] > 2.0:
			var h: float = s * 2.0
			low[k].quad(Rect2(x - (e[9] - e[11] if turned else e[11]) * h, y - (e[10] - e[12]) * h, e[9] * h, e[10] * h), _tile(e, 7, ssize, turned), col)
	for k in parts.size():
		parts[k].props = top[k].mesh()
		parts[k].shadow = low[k].mesh()


func _build_strips(map: SceneryMap) -> void:
	for s: Array in map.layout.strips:
		var p := PackedVector2Array()
		var flat: Array = s[2]
		for i: int in range(0, flat.size(), 2):
			p.append(Vector2(flat[i], flat[i + 1]))
		var half: float = float(s[1]) * 0.5
		var b := Batch.new()
		var run := 0.0
		var total := 0.0
		for i in p.size() - 1:
			total += p[i].distance_to(p[i + 1])
		var fade: float = minf(half * (0.9 if half > 20.0 else 5.0), total * 0.25)
		# estremità sfumate: due punti in più all'inizio e alla fine
		var pts := PackedVector2Array([p[0], p[0].move_toward(p[1], fade)])
		for i in range(1, p.size() - 1):
			pts.append(p[i])
		pts.append(p[-1].move_toward(p[-2], fade)); pts.append(p[-1])
		for i in pts.size():
			var dir: Vector2 = (pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)]).normalized()
			var side: Vector2 = dir.orthogonal() * -half
			if i > 0:
				run += pts[i].distance_to(pts[i - 1])
			var col := Color(1, 1, 1, 0.0 if i == 0 or i == pts.size() - 1 else 1.0)
			b.v.append(pts[i] - side); b.v.append(pts[i] + side)
			b.uv.append(Vector2(0.0, -run / STRIP_REPEAT)); b.uv.append(Vector2(1.0, -run / STRIP_REPEAT))
			b.c.append(col); b.c.append(col)
			if i > 0:
				var n: int = i * 2
				b.i.append_array([n - 2, n - 1, n + 1, n - 2, n + 1, n])
		strips.append({mesh = b.mesh(), kind = StringName(s[0]), look = StringName(s[3] if s.size() > 3 else s[0]), from = minf(p[0].y, p[-1].y) - half, to = maxf(p[0].y, p[-1].y) + half})
	# prima le strade, poi le ferrovie, poi le piste: gli incroci restano puliti
	var order: Array[StringName] = [&"road", &"rail", &"coral", &"steel"]
	strips.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return order.find(a.kind) < order.find(b.kind))


func _build_lights(parts: Array[Dictionary], side: float, index: int = -1) -> void:
	var glow: Array[Batch] = []
	var smoke: Array[Batch] = []
	for _k in parts.size():
		glow.append(Batch.new())
		smoke.append(Batch.new())
	var only: int = posmod(index, count)
	var full := Rect2(-1, -1, 2, 2)
	for l: Array in _map.layout.lights:
		var k: int = clampi(int(l[1] / SIZE), 0, count - 1)
		if index >= 0 and (k != only or _beyond_coast(Vector2(l[0], l[1]), 60.0, index)):
			continue
		var r: float = l[2]
		glow[k if index < 0 else 0].quad(Rect2(l[0] * side - r, l[1] - k * SIZE - r, r * 2.0, r * 2.0), full, _glow_colors[int(l[3])])
	for l: Array in _map.layout.smokes:
		var k: int = clampi(int(l[1] / SIZE), 0, count - 1)
		if index >= 0 and (k != only or _beyond_coast(Vector2(l[0], l[1]), 100.0, index)):
			continue
		var y: float = l[1] - k * SIZE
		if index >= 0:
			k = 0
		if l[3] > 0.5:
			glow[k].quad(Rect2(l[0] * side - 90.0, y - 90.0, 180.0, 180.0), full, Color(1.0, 0.46, 0.14, 1.0))
		# colonna piegata dal vento verso destra e indietro
		var b: Batch = smoke[k]
		var n: int = b.v.size()
		var tall: float = 230.0 if l[2] > 0.8 else 170.0
		var axis := Vector2(0.72, 0.69) * tall
		var wide := Vector2(-0.69, 0.72) * 74.0
		var foot := Vector2(l[0] * side, y)
		b.v.append_array([foot - wide, foot + wide, foot + axis + wide, foot + axis - wide])
		b.uv.append_array([Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)])
		for _k in 4:
			b.c.append(Color(fposmod(l[0] * 0.013 + y * 0.007, 1.0), l[3], 0.0, l[2]))
		b.i.append_array([n, n + 1, n + 2, n, n + 2, n + 3])
	for k in parts.size():
		parts[k].glow = glow[k].mesh()
		parts[k].smoke = smoke[k].mesh()
