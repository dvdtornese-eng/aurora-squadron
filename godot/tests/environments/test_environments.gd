extends SceneTree
## Prove degli scenari: godot --headless -s res://tests/environments/test_environments.gd
## Controlla i dati di tutti gli scenari, i percorsi usati da carri, treni e battelli e lo scorrimento della scena.

## Mondi senza mare (il castello sta nell'entroterra, con i soli fossati), e quelli fatti di un suolo solo o quasi: acciaio, asfalto, polvere, vuoto.
const DRY: Array[StringName] = [&"volcano", &"mutant_jungle", &"scrap_desert", &"ruined_city", &"moon", &"alien_shore", &"castle"]
const PLAIN: Array[StringName] = [&"ruined_city", &"machine_core", &"moon", &"deep_space"]

var _checks := 0
var _failures := 0


func _initialize() -> void:
	for level: StringName in SceneryMap.LEVELS:
		_check_map(level)
		_check_mirror(level)
		_check_seam(level)
		_check_objects(level)
		_check_open_sea(level)
	_check_names()
	_check_cloud_shapes()
	await _check_scene()
	print("Scenari: %d controlli, %d falliti" % [_checks, _failures])
	quit(1 if _failures > 0 else 0)


func _expect(ok: bool, what: String) -> void:
	_checks += 1
	if not ok:
		_failures += 1
		printerr("FALLITO: ", what)


func _check_names() -> void:
	_expect(SceneryMap.level_name(&"stage_01") == &"coral_sea", "stage_01 è Coral Sea")
	_expect(SceneryMap.level_name(&"stage_11") == &"ironbottom_sound", "stage_11 è Ironbottom Sound")
	_expect(SceneryMap.level_name(&"midway") == &"midway", "il nome del teatro resta com'è")


func _check_map(level: StringName) -> void:
	var map := SceneryMap.open(level)
	var twin := SceneryMap.open(level)
	var valid: Array = SceneryMap.Ground.values()
	var seen: Dictionary[int, int] = {}
	var bad := 0
	for i in 4000:
		var x: float = fposmod(i * 37.7, 360.0)
		var wy: float = i * 11.3
		var kind: int = map.type_at(x, wy)
		seen[kind] = seen.get(kind, 0) + 1
		if kind not in valid or kind != twin.type_at(x, wy):
			bad += 1
	_expect(bad == 0, "%s: suoli validi e sempre uguali" % level)
	_expect(level in DRY or seen.get(0, 0) > 100, "%s: c'è mare profondo" % level)
	_expect(level in PLAIN or seen.size() >= 4, "%s: almeno quattro tipi di suolo" % level)
	_expect(map.type_at(-400.0, 100.0) in valid and map.type_at(800.0, 100.0) in valid, "%s: fuori mappa non si rompe" % level)
	for path: StringName in [&"road", &"rail", &"river"]:
		_check_path(map, path, level)
	var theme: SceneryTheme = load(WorldScenery.THEMES % level)
	_expect(theme != null and theme.soils.size() == (0 if theme.space else 6) and theme.later != null, "%s: tema completo" % level)


## Un percorso non salta di lato, e il suolo sotto è quello giusto: strada asciutta (o ponte corto), fiume bagnato.
func _check_path(map: SceneryMap, path: StringName, level: StringName) -> void:
	var last := NAN
	var samples := 0
	var jumps := 0
	var wrong := 0
	var y := 0.0
	while y < map.length * 2.0:                    # il secondo giro è specchiato
		var x: float = map.path_at(path, y).x
		if not is_nan(x):
			samples += 1
			if not is_nan(last) and absf(x - last) > 60.0:
				jumps += 1
			if map.is_water(x, y) != (path == &"river"):
				wrong += 1
		last = x
		y += 20.0
	if samples == 0:
		return
	_expect(jumps <= 12, "%s: %s senza salti (%d)" % [level, path, jumps])
	_expect(wrong <= samples * 0.12, "%s: %s sul suolo giusto (%d di %d no)" % [level, path, wrong, samples])
	var start: float = map.next_path(path, 0.0, 200.0, map.length)
	if not is_nan(start):
		_expect(not is_nan(map.path_at(path, start + 100.0).x), "%s: next_path trova un tratto percorribile di %s" % [level, path])


## Il secondo giro è lo stesso teatro specchiato: ogni punto della mappa finisce dalla parte opposta del campo.
func _check_mirror(level: StringName) -> void:
	var map := SceneryMap.open(level)
	var wrong := 0
	for i in 2000:
		var spot: float = fposmod(i * 37.7, 700.0) - 350.0
		var y: float = fposmod(i * 11.3, map.length)
		if map.type_at(map.to_field(spot, 0), y) != map.type_at(map.to_field(spot, 1), y + map.length):
			wrong += 1
	_expect(wrong <= 40, "%s: il giro specchiato è la stessa mappa (%d diversi)" % [level, wrong])
	_expect(SceneryMap.loop_side(0) == 1.0 and SceneryMap.loop_side(1) == -1.0 and SceneryMap.loop_side(-1) == -1.0, "un giro sì e uno no è specchiato")
	_expect(is_equal_approx(map.to_map(map.to_field(77.0, 3), 3), 77.0), "andata e ritorno fra mappa e campo")


## I mondi inventati ripetono la mappa a giri specchiati: dove un giro finisce e l'altro comincia il suolo prosegue senza salti.
func _check_seam(level: StringName) -> void:
	var map := SceneryMap.open(level)
	if not map.sewn:
		return
	for loop: int in [1, 2]:
		var broken := 0
		for x in range(0, 361, 4):
			var before: int = map.type_at(x, map.length * loop - 3.0)
			var after: int = map.type_at(x, map.length * loop + 3.0)
			broken += 1 if (before <= 1) != (after <= 1) else 0
		_expect(broken <= 6, "%s: il giro %d si attacca al precedente (%d punti su 91 no)" % [level, loop, broken])


## Gli oggetti della mappa stanno tutti nell'atlante, e una base ha hangar e ripari (i relitti e le basi si contano per nome).
func _check_objects(level: StringName) -> void:
	var theme: SceneryTheme = load(WorldScenery.THEMES % level)
	var index: Dictionary = (load(SceneryChunks.folder(theme.atlas) + "props.json") as JSON).data
	var names: Dictionary[int, String] = {}
	for key: String in index:
		names[int(index[key][0])] = key
	var props := PackedInt32Array(SceneryMap.open(level).layout.props)
	var missing := 0
	var hangars := 0
	for o: int in range(0, props.size(), 6):
		missing += 0 if names.has(props[o]) else 1
		hangars += 1 if names.get(props[o], "").begins_with("hangar") else 0
	_expect(missing == 0, "%s: ogni oggetto ha la sua immagine (%d senza)" % [level, missing])
	if level in [&"coral_sea", &"port_moresby", &"midway", &"guadalcanal", &"henderson_field", &"buna_gona"]:
		_expect(hangars >= 3, "%s: la base ha i suoi hangar (%d)" % [level, hangars])


## Dopo set_open_sea_from: prima del limite non cambia nulla, entro 170 unità più il pendio c'è solo mare profondo, senza percorsi.
func _check_open_sea(level: StringName) -> void:
	var whole := SceneryMap.open(level)
	var map := SceneryMap.open(level)
	for from: float in [3000.0, map.length - 90.0, map.length * 2.0 + 1234.0]:
		map.set_open_sea_from(from)
		var changed := 0
		var land := 0
		for i in 3000:
			var x: float = fposmod(i * 37.7, 1080.0) - 360.0
			if map.type_at(x, from - i * 0.9) != whole.type_at(x, from - i * 0.9):
				changed += 1
			if map.type_at(x, from + SceneryMap.COAST_REACH + 30.0 + i * 5.3) != SceneryMap.Ground.DEEP_WATER:
				land += 1
		_expect(changed == 0, "%s: prima del mare aperto non cambia nulla (%d)" % [level, changed])
		_expect(land == 0, "%s: dopo l'ultima costa solo mare profondo (%d)" % [level, land])
		_expect(map.is_open_water(180.0, from + 600.0, 200.0), "%s: c'è posto per una nave" % level)
		for path: StringName in [&"road", &"rail", &"river"]:
			_expect(is_nan(map.next_path(path, from + SceneryMap.COAST_REACH, 100.0, 9000.0)), "%s: niente %s in mare aperto" % [level, path])


func _check_scene() -> void:
	var world := WorldScenery.new()
	world.free()
	world = (load("res://scenes/environments/world_scenery.tscn") as PackedScene).instantiate()
	root.add_child(world)
	await process_frame
	for level: StringName in SceneryMap.LEVELS:
		for quality: WorldScenery.Quality in WorldScenery.Quality.values():
			if quality != WorldScenery.Quality.HIGH and level != &"coral_sea":
				continue
			world.setup(level, Vector2(360, 800), quality)
			_expect(world.prop_layer.get_child_count() == WorldScenery.SLOTS, "%s: tratti pronti" % level)
	_check_canvases(world)
	var children: int = _count(world)
	var began: int = Time.get_ticks_usec()
	for i in 600:
		world.set_progress(i / 600.0)
		world.set_scroll(i * 21.0, sin(i * 0.05) * 20.0, 1.0 / 60.0)
	var cost: float = (Time.get_ticks_usec() - began) / 600.0
	_expect(_count(world) == children, "in volo non nasce e non muore nessun nodo")
	_expect(cost < 2000.0, "aggiornamento sotto i 2 ms (%d µs)" % cost)
	_expect(world.position.is_equal_approx(Vector2(180.0 + world.lateral, 320.0) - Vector2(180, 400)), "centrato sul campo")
	_expect(world.ground_kind_at(Vector2(180, 640)) == world.map.type_at(180.0, world.distance), "il bordo basso del campo è la distanza percorsa")
	world.set_view(Vector2(1140, 640))
	_expect(world.view_size.x == 1140.0 and _count(world) == children, "cambio di misura senza ricaricare")
	world.set_open_sea_from(9000.0)
	world.set_scroll(9000.0)
	var things := 0
	for slot: Dictionary in world._slots:
		if (slot.props as MeshInstance2D).mesh != null and slot.chunk * SceneryChunks.SIZE > 9000.0:
			things += 1
	_expect(things == 0 and _count(world) == children, "in mare aperto nessun oggetto, e nessun nodo in più")
	var veiled := true
	world.set_scroll(11000.0)
	for c: MeshInstance2D in world.clouds._items:
		veiled = veiled and (not c.visible or c.modulate.a < world.clouds.alpha * 0.31)
	_expect(veiled, "in mare aperto le nuvole basse sono velate e non coprono la nave")
	_expect(world.ground_kind_at(Vector2(180, 100)) == SceneryMap.Ground.DEEP_WATER, "la scena risponde mare profondo")
	world.setup(&"coral_sea", Vector2(1140, 640), WorldScenery.Quality.HIGH)
	_expect(not is_finite(world.map.open_sea) and not is_finite(world.clouds.thin_from), "setup toglie il limite del mare aperto")
	var above: int = world.z_index + world.above.z_index
	var low: int = world.z_index + world.clouds.z_index
	_expect(above > 0 and low < 0 and world.z_index < low, "ordine: terreno, nuvole basse, aerei, nuvole alte")
	world.set_scroll(0.0)
	print("Aggiornamento per fotogramma: %d µs" % cost)
	world.queue_free()
	await process_frame


## Sui telefoni terreno e foschia si disegnano in piccolo su tele a parte: devono coprire lo schermo, e sparire con la qualità alta o dove danno problemi.
func _check_canvases(world: WorldScenery) -> void:
	for quality: WorldScenery.Quality in WorldScenery.Quality.values():
		world.setup(&"coral_sea", Vector2(360, 800), quality)
		_expect(world._canvases.size() == (0 if quality == WorldScenery.Quality.HIGH else 2), "tele a parte con qualità %d" % quality)
	world.setup(&"coral_sea", Vector2(360, 800), WorldScenery.Quality.MEDIUM)
	for view: Vector2 in [Vector2(360, 800), Vector2(1140, 640)]:
		world.set_view(view)
		for canvas in world._canvases:
			var shown := Rect2(canvas.picture.position, canvas.picture.region_rect.size * canvas.picture.scale)
			var inner := Vector2(canvas.size) * canvas.picture.scale
			_expect(shown.encloses(Rect2(Vector2.ZERO, view)) and inner.x >= view.x and inner.y >= view.y, "la tela di %s copre %s" % [canvas.get_parent().name, view])
	WorldScenery.small_canvases = false
	world.setup(&"coral_sea", Vector2(360, 800), WorldScenery.Quality.MEDIUM)
	_expect(world._canvases.is_empty() and world.ground.get_child_count() == 1 and world.veil.get_child_count() == 1, "senza tele a parte si disegna direttamente")
	WorldScenery.small_canvases = true
	world.setup(&"coral_sea", Vector2(360, 800), WorldScenery.Quality.HIGH)


## Delle nuvole si disegna solo la sagoma: non deve tagliare niente che si veda, e deve far risparmiare almeno un terzo del riquadro.
func _check_cloud_shapes() -> void:
	var sheet: Image = SceneryClouds.SHEET.get_image()
	if sheet.is_compressed():
		sheet.decompress()
	var cell := Vector2(sheet.get_size()) / Vector2(4.0, 2.0)
	var area := 0.0
	for k in SceneryClouds.SHAPES.size():
		var arrays: Array = SceneryClouds.shapes()[k].surface_get_arrays(0)
		var outline := PackedVector2Array()
		for uv: Vector2 in arrays[Mesh.ARRAY_TEX_UV]:
			outline.append((uv * Vector2(4.0, 2.0) - Vector2(k % 4, k / 4)) * SceneryClouds.CELL)
		var points: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		for i in range(0, points.size(), 3):
			area += absf((outline[points[i + 1]] - outline[points[i]]).cross(outline[points[i + 2]] - outline[points[i]])) * 0.5
		var cut := 0
		for y in range(0, int(cell.y), 4):
			for x in range(0, int(cell.x), 4):
				var at := Vector2(x + 0.5, y + 0.5) / cell
				if sheet.get_pixelv(Vector2i((Vector2(k % 4, k / 4) + at) * cell)).a > 0.01 and not Geometry2D.is_point_in_polygon(at * SceneryClouds.CELL, outline):
					cut += 1
		_expect(cut == 0, "nuvola %d intera (%d punti fuori dalla sagoma)" % [k, cut])
	area /= SceneryClouds.SHAPES.size() * SceneryClouds.CELL * SceneryClouds.CELL
	_expect(area < 0.66, "le sagome delle nuvole lasciano fuori il vuoto (si disegna il %d%%)" % roundi(area * 100.0))


func _count(node: Node) -> int:
	var n := 1
	for c: Node in node.get_children():
		n += _count(c)
	return n
