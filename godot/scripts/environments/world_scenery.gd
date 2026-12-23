class_name WorldScenery
extends Node2D
## Scenario di un teatro: mare, terra, oggetti, nuvole, luce. Tutto 2D, tutto guidato dalla distanza percorsa.
##
## Uso: aggiungere la scena al mondo di gioco, chiamare setup(&"stage_01", misura_visibile, qualità) durante il caricamento
## e a ogni fotogramma set_scroll(distanza, spostamento_laterale, delta).
## Lavora nelle coordinate del campo storico (x 0..360, y 0..640 verso il basso, wy = distanza + 640 - y) e si centra da solo
## sul campo: se lo schermo mostra di più, basta dichiararlo in view_size. Ordine: terreno a z -200, mezzi a terra e navi in
## mezzo, fumo e nuvole basse a z -10, aerei da 0 in su, nuvole alte a +100.

signal lightning_struck(strength: float)

enum Quality { LOW, MEDIUM, HIGH }

const SHADERS := "res://shaders/environments/"
const GROUND := "res://assets/environments/ground/"
const THEMES := "res://resources/environments/%s.tres"
const PERSP := 0.0014             ## 1 / quota della camera
const SLOTS := 4                  ## tratti di 512 unità sempre pronti: bastano per 1100 unità di altezza
const NO_CHUNK := -999999
const MARGIN := 48.0              ## bordo in più, per le scosse della camera
const FIELD_CENTER := Vector2(180, 320)
const FIELD_HEIGHT := 640.0
const FLARE_SPACING := 1300.0     ## un bengala ogni tanto percorso: mai due accesi insieme
const FLARE_HEIGHT := 190.0
const FLARE_REACH := 330.0        ## raggio di mare illuminato
const SOIL_SIZES: PackedInt32Array = [512, 512, 1024]   ## lato dei suoli per qualità: 2 o 4 pixel per unità di gioco

## Pixel per unità di gioco del terreno, per qualità: metà del lavoro della scheda grafica è qui. Se lo schermo è più fitto, il terreno
## si disegna in piccolo su una tela a parte e si ingrandisce; aerei, oggetti e nuvole restano nitidi. 0: sempre come lo schermo.
const GROUND_DETAIL: PackedFloat32Array = [1.0, 1.3, 0.0]
## La foschia non ha dettagli fini: su una tela a parte bastano pochissimi pixel.
const VEIL_DETAIL: PackedFloat32Array = [0.25, 0.25, 0.0]
## Bordo delle tele a parte. Le scosse più forti vanno oltre per un attimo: lì si ripete l'ultimo pixel.
const CANVAS_EDGE := 16.0

## Falso dove una tela a parte ha già dato problemi (lo dice la pagina web, vedi AutoQuality).
static var small_canvases := true
static var _shaders: Dictionary[String, Shader] = {}

var map: SceneryMap
var theme: SceneryTheme           ## valori attuali, già sfumati fra inizio e fine livello
var distance := 0.0
var lateral := 0.0
var view_size := Vector2(360, 640)
var quality := Quality.HIGH
var reduced_flashes := false      ## accessibilità: niente lampi

var _source: SceneryTheme
var _chunks: SceneryChunks
var _mats: Dictionary[StringName, ShaderMaterial] = {}
var _graded: Array[ShaderMaterial] = []
var _slots: Array[Dictionary] = []
var _strips: Array[Dictionary] = []
var _map_a: Texture2D
var _clock := 0.0
var _px := 0.0
var _progress := -1.0
var _flash := 0.0
var _next_flash := 6.0
var _rng := RandomNumberGenerator.new()
var _flare: MeshInstance2D
var _quads: Array[Polygon2D] = []          ## quello che copre tutto lo schermo: terreno e foschia
var _canvases: Array[SmallCanvas] = []     ## le tele a parte; nessuna se si disegna direttamente

@onready var ground: Node2D = $Ground
@onready var strip_layer: Node2D = $Strips
@onready var shadow_layer: Node2D = $Shadows
@onready var prop_layer: Node2D = $Props
@onready var glow_layer: Node2D = $Glows
@onready var smoke_layer: Node2D = $Smokes
@onready var cloud_shadows: Node2D = $CloudShadows
@onready var veil: Node2D = $Veil
@onready var clouds: SceneryClouds = $Clouds
@onready var above: SceneryClouds = $CloudsAbove


## Prepara il teatro. Da chiamare durante la schermata di caricamento: costruisce tutte le maglie.
## view: quanto campo si vede, in unità di gioco (360 x 640 o più). light: l'ora del giorno (vedi SceneryLight).
func setup(level_id: StringName, view: Vector2 = Vector2(360, 640), level_quality: Quality = Quality.HIGH, light := &"day") -> void:
	var _kept := _mats.duplicate()      # le immagini comuni a due teatri restano in memoria fino in fondo, senza rileggerle
	_clear()
	view_size = view
	quality = level_quality
	map = SceneryMap.open(level_id)
	_source = SceneryLight.on(load(THEMES % map.level), light)
	theme = _source.duplicate()
	_chunks = SceneryChunks.new()
	_chunks.build(map, quality, _source)
	_build_materials()
	_build_nodes()
	_rng.seed = hash(map.level)
	clouds.sky = hash(map.level) % 997
	above.sky = clouds.sky + 401
	clouds.thin_from = INF
	_px = 0.0
	_progress = -1.0
	set_progress(0.0)
	set_scroll(0.0)


## Il tempo di tutto il quadro, dall'inizio alla fine: pioggia, cenere, braci…
func weathers() -> Array[StringName]:
	var out: Array[StringName] = []
	for t in [_source, _source.later]:
		if t != null and t.weather != &"" and t.weather not in out:
			out.append(t.weather)
	return out


## Le risorse di un teatro e, a parte, le immagini che si aprono da sé (SceneryMap.picture): per leggerle prima di `setup`.
static func files(level_id: StringName) -> PackedStringArray:
	var level := SceneryMap.level_name(level_id)
	var out := PackedStringArray([THEMES % level, GROUND + "noise.png", GROUND + "water.png", "res://assets/environments/sky/veil.png"])
	for file: String in ["layout.json", "kind.png"]:
		out.append(SceneryMap.file(level, file))
	var atlas: StringName = (load(THEMES % level) as SceneryTheme).atlas
	for file: String in ["props.json", "props.webp", "props_shadow.png"]:
		out.append(SceneryChunks.folder(atlas) + file)
	return out


static func pictures(level_id: StringName) -> PackedStringArray:
	var level := SceneryMap.level_name(level_id)
	var out := PackedStringArray([SceneryMap.file(level, "map_a.webp"), SceneryMap.file(level, "map_b.webp")])
	for soil in (load(THEMES % level) as SceneryTheme).soils:
		out.append(GROUND + soil + ".webp")
	return out


## Nuova misura visibile (finestra ridimensionata, telefono ruotato): non ricarica nulla.
func set_view(view: Vector2) -> void:
	if view.is_equal_approx(view_size) or map == null:
		return
	view_size = view
	for m: ShaderMaterial in _graded:
		m.set_shader_parameter(&"view_size", view_size)
	for quad in _quads:
		quad.polygon = _outline()
	_px = 0.0      # le tele a parte vanno rifatte su misura
	for layer: Node2D in [strip_layer, shadow_layer, prop_layer, glow_layer, smoke_layer]:
		for n: Node2D in layer.get_children():
			_fix_rect(n)
	set_scroll(distance, lateral)


## Da wy in avanti la terra finisce: ultima costa entro 170 unità, poi solo mare profondo, senza oggetti né strade, fino al prossimo
## setup(). Per i boss navali. Si può chiamare subito dopo setup() o in volo, finché wy è ancora oltre il bordo alto dello schermo.
func set_open_sea_from(wy: float) -> void:
	map.set_open_sea_from(wy)
	_chunks.cut_at_open_sea()
	clouds.thin_from = wy
	for slot: Dictionary in _slots:
		slot.chunk = NO_CHUNK
	set_scroll(distance, lateral)


## new_distance: distanza percorsa (lo scroll del gioco storico). side: spostamento laterale della camera. In unità di gioco.
func set_scroll(new_distance: float, side: float = 0.0, delta: float = 0.0) -> void:
	distance = new_distance
	lateral = side
	_clock += delta
	_lightning(delta)
	position = FIELD_CENTER + Vector2(lateral, 0.0) - view_size * 0.5
	var cam := Vector2(lateral, distance + FIELD_HEIGHT - FIELD_CENTER.y)
	# le coordinate passate agli shader restano piccole: si toglie il giro di mappa del bordo basso
	var loop: int = floori((cam.y - view_size.y * 0.5 - MARGIN) / map.length)
	var wrapped := Vector2(cam.x, cam.y - loop * map.length)
	for m: ShaderMaterial in _graded:
		m.set_shader_parameter(&"cam", wrapped)
		m.set_shader_parameter(&"clock", _clock)
		m.set_shader_parameter(&"flash", _flash)
	_mats[&"ground"].set_shader_parameter(&"loops", Vector4(map.loop_shift(loop), map.loop_side(loop), map.loop_shift(loop + 1), map.loop_side(loop + 1)))
	if is_finite(map.open_sea):
		var coast := Vector2(map.open_sea - loop * map.length, map.sea_shape)
		_mats[&"ground"].set_shader_parameter(&"open_sea", coast)
		for s: Dictionary in _strips:
			((s.node as MeshInstance2D).material as ShaderMaterial).set_shader_parameter(&"open_sea", coast)
	_mats[&"cloud"].set_shader_parameter(&"flash", _flash)
	_mats[&"cloud_high"].set_shader_parameter(&"flash", _flash)
	_update_detail()
	_hold_ground(wrapped)
	_light_flare(cam, loop)
	_place_chunks(wrapped, loop)
	clouds.update(cam, view_size, PERSP)
	above.update(cam, view_size, PERSP)


## Le nuvole alte si aprono attorno a questo punto (coordinate del mondo di gioco): il giocatore non sparisce mai.
func clear_around(point: Vector2) -> void:
	_mats[&"cloud_high"].set_shader_parameter(&"clear_at", point)


## Avanzamento del livello, 0..1: cambia luce e tempo dal tema iniziale a quello finale.
func set_progress(value: float) -> void:
	value = clampf(value, 0.0, 1.0)
	if absf(value - _progress) < 0.004 and _progress >= 0.0:
		return
	_progress = value
	_source.blended(smoothstep(0.0, 1.0, value), theme)
	_apply_theme()


## Suolo sotto un punto del campo (x 0..360, y 0..640): per scegliere spruzzo, polvere o cratere. Codici di SceneryMap.Ground.
func ground_kind_at(point: Vector2) -> SceneryMap.Ground:
	return map.type_at(point.x, distance + FIELD_HEIGHT - point.y)


func _clear() -> void:
	for layer: Node2D in [ground, strip_layer, shadow_layer, prop_layer, glow_layer, smoke_layer, cloud_shadows, veil, clouds, above]:
		for c: Node in layer.get_children():
			c.free()
	clouds._items.clear(); clouds._shades.clear(); above._items.clear()
	_slots.clear(); _strips.clear(); _quads.clear(); _canvases.clear(); _mats.clear(); _graded.clear()


## Gli shader restano in memoria da un livello all'altro: se si liberassero, la scheda grafica dovrebbe ricompilarli ogni volta.
func shader(shader_name: String) -> Shader:
	if not _shaders.has(shader_name):
		_shaders[shader_name] = load(SHADERS + shader_name + ".gdshader")
	return _shaders[shader_name]


func _material(id: StringName, shader_name: String, graded: bool = true) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = shader(shader_name)
	_mats[id] = m
	if graded:
		_graded.append(m)
		m.set_shader_parameter(&"veil_tex", load("res://assets/environments/sky/veil.png"))
		m.set_shader_parameter(&"view_size", view_size)
		m.set_shader_parameter(&"persp", PERSP)
	return m


func _build_materials() -> void:
	var g := _material(&"ground", "ground_space" if _source.space else ("ground_strange_" if _source.strange else "ground_") + ["low", "medium", "high"][quality])
	_map_a = map.texture("map_a.webp")
	g.set_shader_parameter(&"map_a", _map_a)
	g.set_shader_parameter(&"map_b", map.texture("map_b.webp"))
	g.set_shader_parameter(&"noise_tex", load(GROUND + "noise.png"))
	g.set_shader_parameter(&"water_tex", load(GROUND + "water.png"))
	if not _source.space:
		g.set_shader_parameter(&"soil_tex", _soil_array())
	g.set_shader_parameter(&"map_length", map.length)
	var folder := SceneryChunks.folder(_source.atlas)
	_material(&"props", "props").set_shader_parameter(&"atlas", load(folder + "props.webp"))
	_material(&"shadow", "props_shadow").set_shader_parameter(&"atlas", load(folder + "props_shadow.png"))
	_material(&"glow", "glow")
	_material(&"smoke", "smoke_column").set_shader_parameter(&"noise_tex", load(GROUND + "noise.png"))
	_material(&"veil", "veil")
	_material(&"cloud", "cloud", false)
	_material(&"cloud_high", "cloud", false).set_shader_parameter(&"softness", 2.6)
	_material(&"cloud_shadow", "cloud_shadow", false)


## Nitidezza delle texture dei suoli: la vista è ortografica, quindi dipende solo da quanti pixel occupa un'unità di gioco.
func _update_detail() -> void:
	var px: float = maxf((get_viewport().get_final_transform() * get_global_transform_with_canvas()).get_scale().x, 0.5)
	if is_equal_approx(px, _px):
		return
	_px = px
	for canvas in _canvases:
		canvas.fit(view_size, px)
	if not _canvases.is_empty():
		px = minf(px, GROUND_DETAIL[quality])
	var soil: float = SOIL_SIZES[quality] / 256.0
	_mats[&"ground"].set_shader_parameter(&"soil_lod", clampf(log(soil / px) / log(2.0) - 0.35, 0.0, 3.0))
	_mats[&"ground"].set_shader_parameter(&"wave_lod", clampf(log(4.0 / px) / log(2.0), 0.0, 3.0))


## Sulla tela piccola il terreno avanza a pixel interi e il resto lo fa l'immagine ingrandita: così ogni pixel resta attaccato allo stesso
## punto del mondo. Senza, sabbia e onde tremolano mentre si vola.
func _hold_ground(cam: Vector2) -> void:
	if _canvases.is_empty():
		return
	var held := _canvases[0].hold(cam)
	_mats[&"ground"].set_shader_parameter(&"cam", held)


## Sei suoli in un solo campionatore: i telefoni hanno pochi posti per le texture.
func _soil_array() -> Texture2DArray:
	var images: Array[Image] = []
	for soil: String in _source.soils:
		var img: Image = SceneryMap.picture(GROUND + soil + ".webp")
		if img.get_width() != SOIL_SIZES[quality]:
			img.resize(SOIL_SIZES[quality], SOIL_SIZES[quality], Image.INTERPOLATE_BILINEAR)
		img.convert(Image.FORMAT_RGBA8)
		img.generate_mipmaps()
		images.append(img)
	var arr := Texture2DArray.new()
	arr.create_from_images(images)
	return arr


func _outline() -> PackedVector2Array:
	var a := Vector2(-MARGIN, -MARGIN)
	var b: Vector2 = view_size + Vector2(MARGIN, MARGIN)
	return PackedVector2Array([a, Vector2(b.x, a.y), b, Vector2(a.x, b.y)])


## Uno strato grande come lo schermo: direttamente, oppure in piccolo su una tela a parte se `detail` (pixel per unità) non è zero.
func _full_layer(layer: Node2D, mat: ShaderMaterial, detail: float, transparent: bool) -> void:
	var quad := Polygon2D.new()
	quad.polygon = _outline()
	quad.material = mat
	_quads.append(quad)
	if detail == 0.0 or not small_canvases:
		layer.add_child(quad)
		return
	var canvas := SmallCanvas.new(quad, detail, transparent)
	_canvases.append(canvas)
	layer.add_child(canvas)
	layer.add_child(canvas.picture)


func _mesh_node(parent: Node2D, mat: ShaderMaterial) -> MeshInstance2D:
	var n := MeshInstance2D.new()
	n.material = mat
	parent.add_child(n)
	_fix_rect(n)
	return n


## La posizione vera la decide lo shader: senza un riquadro fisso Godot scarterebbe la maglia perché la crede fuori schermo.
func _fix_rect(n: Node2D) -> void:
	RenderingServer.canvas_item_set_custom_rect(n.get_canvas_item(), true, Rect2(Vector2.ONE * -MARGIN, view_size + Vector2.ONE * MARGIN * 2.0))


func _build_nodes() -> void:
	_full_layer(ground, _mats[&"ground"], GROUND_DETAIL[quality], false)
	_full_layer(veil, _mats[&"veil"], VEIL_DETAIL[quality], true)
	# tratti visibili insieme: si riusano sempre gli stessi nodi, cambiando la maglia
	for i in SLOTS:
		var slot: Dictionary = {}
		for l: Array in [[&"shadow", shadow_layer], [&"props", prop_layer], [&"glow", glow_layer], [&"smoke", smoke_layer]]:
			var mat: ShaderMaterial = _mats[l[0]].duplicate()
			_graded.append(mat)
			slot[l[0]] = _mesh_node(l[1], mat)
		slot.chunk = NO_CHUNK
		_slots.append(slot)
	for id: StringName in [&"shadow", &"props", &"glow", &"smoke"]:
		_graded.erase(_mats[id])
	for s: Dictionary in _chunks.strips:
		var id := StringName("strip_" + s.look)
		if not _mats.has(id):
			var m := _material(id, "strip")
			m.set_shader_parameter(&"strip_tex", load(GROUND + id + ".png"))
			m.set_shader_parameter(&"map_a", _map_a)
			m.set_shader_parameter(&"map_length", map.length)
			_graded.erase(m)
		var mat: ShaderMaterial = _mats[id].duplicate()
		_graded.append(mat)
		var n := _mesh_node(strip_layer, mat)
		n.mesh = s.mesh
		_strips.append({node = n, from = s.from, to = s.to, loop = 0})
	var star: ShaderMaterial = _mats[&"glow"].duplicate()
	star.set_shader_parameter(&"height", FLARE_HEIGHT)
	_graded.append(star)
	_flare = _mesh_node(smoke_layer, star)
	_flare.mesh = SceneryChunks.halo(54.0, Color(1.0, 0.94, 0.80, 0.0))
	clouds.build(_mats[&"cloud"], _mats[&"cloud_shadow"], cloud_shadows)
	above.build(_mats[&"cloud_high"], null, null)


func _place_chunks(cam: Vector2, base_loop: int) -> void:
	var low: float = cam.y - view_size.y * 0.5 - 210.0
	var first: int = floori(low / SceneryChunks.SIZE)
	for i in _slots.size():
		var index: int = first + posmod(i - first, _slots.size())
		var slot: Dictionary = _slots[i]
		var whole: int = index + base_loop * _chunks.count
		var turn: int = base_loop + floori(float(index) / _chunks.count)
		var origin := Vector2(-map.loop_shift(turn) * map.loop_side(turn), index * SceneryChunks.SIZE)
		var part: Dictionary = {} if slot.chunk == whole else _chunks.part_at(whole)
		for id: StringName in [&"shadow", &"props", &"glow", &"smoke"]:
			if slot.chunk != whole:
				(slot[id] as MeshInstance2D).mesh = part.get(id)
			((slot[id] as MeshInstance2D).material as ShaderMaterial).set_shader_parameter(&"origin", origin)
		slot.chunk = whole
	var bottom: float = cam.y - view_size.y * 0.5 - MARGIN - 60.0
	var top: float = cam.y + view_size.y * 0.5 + MARGIN + 60.0
	for s: Dictionary in _strips:
		var n: MeshInstance2D = s.node
		var loop: int = 0 if s.to > bottom else 1
		var y: float = loop * map.length
		n.visible = s.from + y < top and s.to + y > bottom
		if n.visible:
			var side: float = map.loop_side(base_loop + loop)
			var m: ShaderMaterial = n.material
			m.set_shader_parameter(&"origin", Vector2(-map.loop_shift(base_loop + loop) * side, y))
			m.set_shader_parameter(&"side", side)


## Bengala a paracadute nelle battaglie notturne: si accende entrando dall'alto e si spegne in basso. Dipende solo dalla distanza.
func _light_flare(cam: Vector2, loop: int) -> void:
	var cell: int = roundi(cam.y / FLARE_SPACING)
	var pick := SceneryClouds.random2(cell * 17 + clouds.sky)
	var at := Vector2((60.0 + 70.0 * pick.y) * (1.0 if cell % 2 == 0 else -1.0), cell * FLARE_SPACING)
	var side: float = (at.y - cam.y) / view_size.y
	var strength: float = theme.flares * (1.0 - smoothstep(0.30, 0.58, side)) * smoothstep(-0.70, -0.30, side) if pick.x < 0.4 + 0.6 * theme.flares else 0.0
	if not reduced_flashes:
		strength *= 0.94 + 0.06 * sin(_clock * 17.0) * sin(_clock * 7.3)
	_flare.visible = strength > 0.01
	var ground_at := Vector2(at.x, at.y - loop * map.length)
	for m: ShaderMaterial in _graded:
		m.set_shader_parameter(&"flare", Vector4(ground_at.x, ground_at.y, FLARE_REACH, strength))
	var star: ShaderMaterial = _flare.material
	star.set_shader_parameter(&"origin", ground_at)
	star.set_shader_parameter(&"power", strength)


const _COMMON: Array[StringName] = [&"sun_tint", &"shade_tint", &"haze_color", &"haze", &"mist", &"cloud_shadow", &"saturation"]
const _GROUND: Array[StringName] = [&"beach_width", &"sand_tint", &"grass_tint", &"grass_tint_b", &"canopy_tint", &"rock_tint", &"snow_line", &"water_absorb",
	&"water_shallow", &"water_deep", &"sky_tint", &"glint_color", &"glint", &"waves", &"whitecaps", &"caustics", &"foam_color"]

const _STRANGE: Array[StringName] = [&"molten", &"crust", &"hot_color", &"core_color", &"crust_color", &"veins", &"vein_color"]

func _apply_theme() -> void:
	for m: ShaderMaterial in _graded:
		for p: StringName in _COMMON:
			m.set_shader_parameter(p, _plain(theme.get(p)))
	for p: StringName in _GROUND:
		_mats[&"ground"].set_shader_parameter(p, _plain(theme.get(p)))
	if theme.strange or theme.space:
		for p: StringName in _STRANGE:
			_mats[&"ground"].set_shader_parameter(p, _plain(theme.get(p)))
	for slot: Dictionary in _slots:
		var pm: ShaderMaterial = (slot.props as MeshInstance2D).material
		pm.set_shader_parameter(&"plant_tint", _plain(theme.plant_tint))
		pm.set_shader_parameter(&"underwater", _plain(theme.water_shallow))
		((slot.shadow as MeshInstance2D).material as ShaderMaterial).set_shader_parameter(&"shadow_color", Color(0.03, 0.07, 0.14, theme.shadow_strength))
		((slot.glow as MeshInstance2D).material as ShaderMaterial).set_shader_parameter(&"power", theme.night_lights)
		((slot.smoke as MeshInstance2D).material as ShaderMaterial).set_shader_parameter(&"tint", _plain(theme.smoke_tint))
	glow_layer.visible = theme.night_lights > 0.01
	var v: ShaderMaterial = _mats[&"veil"]
	v.set_shader_parameter(&"amount", theme.veil)
	v.set_shader_parameter(&"color", _plain(theme.veil_color))
	veil.visible = theme.veil > 0.01
	for id: StringName in [&"cloud", &"cloud_high"]:
		_mats[id].set_shader_parameter(&"lit", _plain(theme.cloud_lit))
		_mats[id].set_shader_parameter(&"dark", _plain(theme.cloud_dark))
	clouds.density = theme.clouds
	clouds.alpha = theme.cloud_alpha * 0.85
	above.density = theme.high_clouds
	above.alpha = theme.cloud_alpha * 0.34


## I colori del tema sono già valori di schermo: si passano come numeri, senza conversioni.
static func _plain(v: Variant) -> Variant:
	return Vector3(v.r, v.g, v.b) if v is Color else v


func _lightning(delta: float) -> void:
	_flash = maxf(0.0, _flash - delta * 3.2)
	if theme.lightning <= 0.0 or delta <= 0.0:
		return
	_next_flash -= delta
	if _next_flash > 0.0:
		return
	_next_flash = _rng.randf_range(0.6, 1.4) * 5.0 / theme.lightning
	var strength: float = _rng.randf_range(0.5, 1.0)
	if not reduced_flashes:
		_flash = strength * 0.8
	lightning_struck.emit(strength)


## Una tela piccola dove si disegna uno strato intero, e l'immagine che la mostra ingrandita sul campo.
class SmallCanvas extends SubViewport:
	## Sulla tela trasparente i colori restano già moltiplicati per l'opacità. Condiviso: il suo shader si compila una volta sola.
	static var _see_through := CanvasItemMaterial.new()

	var picture := Sprite2D.new()
	var _detail: float
	var _px := 1.0

	func _init(content: Node2D, detail: float, transparent: bool) -> void:
		_detail = detail
		gui_disable_input = true
		transparent_bg = transparent
		add_child(content)
		picture.texture = get_texture()
		picture.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		picture.region_enabled = true
		picture.centered = false
		picture.position = Vector2.ONE * -MARGIN
		if transparent:
			_see_through.blend_mode = CanvasItemMaterial.BLEND_MODE_PREMULT_ALPHA
			picture.material = _see_through

	## view: quanto campo si vede. px: pixel dello schermo per unità di gioco.
	func fit(view: Vector2, px: float) -> void:
		px = minf(px, _detail)
		size = Vector2i(((view + Vector2.ONE * CANVAS_EDGE * 2.0) * px).ceil())
		canvas_transform = Transform2D(0.0, Vector2.ONE * px, 0.0, Vector2.ONE * CANVAS_EDGE * px)
		picture.region_rect = Rect2(Vector2.ONE * (CANVAS_EDGE - MARGIN) * px, (view + Vector2.ONE * MARGIN * 2.0) * px)
		picture.scale = Vector2.ONE / px
		_px = px

	## Il punto più vicino a `cam` che cade su un pixel intero della tela; l'immagine si sposta di quello che manca.
	func hold(cam: Vector2) -> Vector2:
		var held := (cam * _px).round() / _px
		picture.position = Vector2.ONE * -MARGIN + Vector2(held.x - cam.x, cam.y - held.y)
		return held
