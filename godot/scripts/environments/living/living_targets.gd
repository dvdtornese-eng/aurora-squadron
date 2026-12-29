class_name LivingTargets
extends LivingLayer
## Cose da distruggere, legate al posto: depositi, hangar, radar, aerei parcheggiati, moli, capanne; uova, cristalli, funghi,
## server, pannelli, lanterne. Sono gli oggetti resi in 3D dell'atlante del teatro, con la loro ombra, raccolti in complessi su
## terra o su piattaforme in mare (LivingTargetsCatalog).
##
## I colpi del giocatore si leggono e basta (`sim.player_shots`, `sim.missiles`): non si consumano e la partita resta identica.
## Un colpo conta nel momento in cui attraversa la mezzeria del bersaglio, quindi una volta sola senza tenere un registro.
## Alla distruzione: punti piccoli con `sim.scenery_bonus` (nel punteggio, non nelle stelle), e un premio se cade tutto il complesso.

const BODY_SHADER := preload("res://scripts/environments/living/living_targets_body.gdshader")
const SHADOW_SHADER := preload("res://scripts/environments/living/living_targets_shadow.gdshader")

const PX := 0.25                    ## unità per pixel dell'atlante, come nello scenario
const PERSP := 0.0014               ## WorldScenery.PERSP
const ZOOM := 1.22                  ## i complessi un po' più grandi degli stessi oggetti sparsi nello scenario: si notano
const SMALL_KINDS: Array[StringName] = [&"barrel", &"ammo", &"toxic", &"lantern"]
## Colore proprio di alcuni bersagli, sopra la resa in 3D: fusti color ruggine, casse verde militare, fusti tossici verdastri.
const PAINT: Dictionary = {&"barrel": Color(1.3, 0.82, 0.62), &"ammo": Color(0.98, 1.04, 0.74), &"toxic": Color(0.82, 1.36, 0.6),
	&"fuel": Color(1.14, 1.04, 0.9)}
const PLANES: Array[StringName] = [&"hornet", &"raptor", &"hornet_mk2", &"raptor_mk2"]
const BOMB_DAMAGE := 30.0
const MISSILE_DAMAGE := 5.0
## Al secondo, col raggio o con la fiammata.
const BEAM_DAMAGE := 16.0
const GAP := Vector2(300.0, 470.0)  ## strada fra un complesso e il successivo
const LOW_GAP := 1.9                ## in qualità bassa i complessi sono circa la metà
const CHUNKS := 48                  ## schegge in volo, al massimo
const SMOKES := 4                   ## colonne di fumo insieme
const SCARS := 24
const BUCKET := 128.0               ## righe in cui si cercano gli oggetti dello scenario
const ROAD_CODES: Array[int] = [7, 8]


class Part extends RefCounted:
	var group: Group
	var kind: StringName
	var spec: Dictionary
	var tex := Rect2()
	var anchor := Vector2.ZERO
	var shadow := Rect2()
	var shadow_anchor := Vector2.ZERO
	var tall := 0.0
	var plane: SpriteLibrary.Entry
	var scale := 1.0
	var x := 0.0
	var wy := 0.0
	var hp := 1.0
	var max_hp := 1.0
	var dead := false
	var gone := false           ## non si disegna più
	var flash := 0.0
	var since_dead := 0.0
	var phase := 0.0
	var angle := 0.0
	var at := Vector2.ZERO      ## centro sullo schermo, come si vede
	var half := Vector2.ONE
	var smoking := false


class Group extends RefCounted:
	var title := ""
	var bonus := 0
	var parts: Array[Part] = []
	var base: Array[Part] = []
	var alive := 0
	var x := 0.0
	var wy := 0.0
	var half := Vector2.ZERO
	var pad := 0.0
	var water := false
	var seen := false


class Chunk extends RefCounted:
	var t := 1.0
	var life := 1.0
	var x := 0.0
	var wy := 0.0
	var z := 0.0
	var v := Vector2.ZERO        ## di lato e in avanti sul terreno
	var vz := 0.0
	var rot := 0.0
	var spin := 0.0
	var src := Rect2()
	var size := Vector2.ONE
	var texture: Texture2D
	var tint := Color.WHITE


class Smoke extends RefCounted:
	var node: Node2D
	var emitter: VfxEmitter
	var part: Part
	var left := 0.0


class Later extends RefCounted:
	var left := 0.0
	var part: Part               ## bersaglio da ferire; nullo: solo uno scoppio di munizioni
	var damage := 0.0
	var x := 0.0
	var wy := 0.0


class Sheet extends Node2D:
	var paint: Callable

	func _draw() -> void:
		paint.call(self)


var groups: Array[Group] = []
var spawned := 0
var destroyed := 0
var cleared := 0

var _atlas: Texture2D
var _shadow_atlas: Texture2D
var _keys: Dictionary = {}                   ## nome dell'atlante -> riga di props.json
var _planes: Array[StringName] = []
var _recipes: Array = []
var _next_recipe := 0
var _fails := 0
var _cursor := 0.0
var _props: Dictionary[int, PackedFloat32Array] = {}
var _chunks: Array[Chunk] = []
var _next_chunk := 0
var _smokes: Array[Smoke] = []
var _later: Array[Later] = []
var _scars: Array[Vector4] = []              ## x, wy, raggio, 1 = sull'acqua
var _bombs := PackedVector2Array()
var _t := 0.0
var _theme_t := 0.0
var _impact_t := 0.0
var _sound_t := 0.0
var _warm := 0
var _warm_light: PointLight2D
var _busy := false
var _space := false

var _body_material: ShaderMaterial
var _shadow_material: ShaderMaterial
var _flash_material: CanvasItemMaterial
var _blob: ImageTexture
var _decals: Sheet
var _shadows: Sheet
var _bodies: Sheet
var _flashes: Sheet


func _begin() -> void:
	groups.clear()
	spawned = 0
	destroyed = 0
	cleared = 0
	_later.clear()
	_scars.clear()
	_bombs.clear()
	_chunks.clear()
	_smokes.clear()
	_t = 0.0
	_theme_t = 0.0
	_next_recipe = rng.randi_range(0, 7)
	_fails = 0
	_make_materials()
	_space = scenery.theme.space
	var folder := SceneryChunks.folder(scenery.theme.atlas)
	_atlas = load(folder + "props.webp")
	_shadow_atlas = load(folder + "props_shadow.png")
	_keys = (load(folder + "props.json") as JSON).data
	_planes.clear()
	var here := Roster.on_stage(sim.stage)
	for id in PLANES:
		if id in here and SpriteLibrary.has(id):
			_planes.append(id)
	_recipes = LivingTargetsCatalog.groups(place).filter(func(r: Dictionary) -> bool:
		return not _planes.is_empty() or r.parts.all(func(p: Array) -> bool: return p[0] != "@plane"))
	_bucket_props()
	for i in CHUNKS / (2 if quality == WorldScenery.Quality.LOW else 1):
		_chunks.append(Chunk.new())
	_decals = _sheet(_paint_decals, _body_material)
	_shadows = _sheet(_paint_shadows, _shadow_material)
	_bodies = _sheet(_paint_bodies, _body_material)
	_flashes = _sheet(_paint_flashes, _flash_material)
	for i in (1 if quality == WorldScenery.Quality.LOW else SMOKES):
		var s := Smoke.new()
		s.node = Node2D.new()
		add_child(s.node)
		_smokes.append(s)
	_cursor = sim.scroll + K.H * 0.62
	_warm = 2
	# La scheda grafica compila di nuovo ogni shader la prima volta che una luce lo tocca: una lucina sui soli quadretti di prova.
	_warm_light = null
	if Vfx.is_bound() and Vfx.has_lights():
		_warm_light = PointLight2D.new()
		_warm_light.texture = _blob
		_warm_light.texture_scale = 0.1
		_warm_light.energy = 0.01
		_warm_light.position = Vector2(180.0, 320.0)
		add_child(_warm_light)
	_busy = true
	if not sim.bomb_dropped.is_connected(_on_bomb):
		sim.bomb_dropped.connect(_on_bomb)
		sim.rocket_burst.connect(_on_rocket_burst)
		sim.explosion.connect(_on_blast)


func _end() -> void:
	if sim.bomb_dropped.is_connected(_on_bomb):
		sim.bomb_dropped.disconnect(_on_bomb)
		sim.rocket_burst.disconnect(_on_rocket_burst)
		sim.explosion.disconnect(_on_blast)
	for s in _smokes:
		if s.emitter != null:
			s.emitter.stop()
	_smokes.clear()
	groups.clear()
	_later.clear()
	_scars.clear()


func _make_materials() -> void:
	if _body_material != null:
		return
	_body_material = ShaderMaterial.new()
	_body_material.shader = BODY_SHADER
	_shadow_material = ShaderMaterial.new()
	_shadow_material.shader = SHADOW_SHADER
	_flash_material = CanvasItemMaterial.new()
	_flash_material.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_blob = _make_blob()


func _sheet(paint: Callable, mat: Material) -> Sheet:
	var s := Sheet.new()
	s.paint = paint
	s.material = mat
	add_child(s)
	return s


## Una macchia morbida dai bordi irregolari: la terra battuta sotto i complessi e il segno che lasciano.
static func _make_blob() -> ImageTexture:
	const N := 64
	var dice := RandomNumberGenerator.new()
	dice.seed = 77
	var grid := PackedFloat32Array()
	for i in 17 * 17:
		grid.append(dice.randf())
	var img := Image.create_empty(N, N, false, Image.FORMAT_RGBA8)
	for y in N:
		for x in N:
			var r := Vector2((x + 0.5) / N * 2.0 - 1.0, (y + 0.5) / N * 2.0 - 1.0).length()
			var noise := _value(grid, x * 7.0 / N, y * 7.0 / N) * 0.65 + _value(grid, x * 15.0 / N, y * 15.0 / N) * 0.35
			var a := 1.0 - smoothstep(0.45, 1.0, r + (noise - 0.5) * 0.75)
			var grain := 0.86 + 0.28 * _value(grid, x * 15.9 / N, y * 15.3 / N)
			img.set_pixel(x, y, Color(grain, grain, grain, a * smoothstep(1.0, 0.86, r) if r < 1.0 else 0.0))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


static func _value(grid: PackedFloat32Array, x: float, y: float) -> float:
	var ix := int(x)
	var iy := int(y)
	var fx := x - ix
	var fy := y - iy
	var a := lerpf(grid[iy * 17 + ix], grid[iy * 17 + ix + 1], fx)
	var b := lerpf(grid[(iy + 1) * 17 + ix], grid[(iy + 1) * 17 + ix + 1], fx)
	return lerpf(a, b, fy)


## Gli oggetti grandi dello scenario, per riga: i complessi nuovi non ci si posano sopra.
func _bucket_props() -> void:
	_props.clear()
	var table: Dictionary = {}
	for key: String in _keys:
		var e: Array = _keys[key]
		table[int(e[0])] = maxf(e[3], e[4])
	var data := PackedInt32Array(scenery.map.layout.props)
	for o: int in range(0, data.size(), 6):
		var r: float = float(table.get(data[o], 0.0)) * data[o + 3] * 0.01 * PX * 0.5
		if r < 11.0:
			continue
		var y: float = data[o + 2] * 0.25
		var row := int(y / BUCKET)
		var list: PackedFloat32Array = _props.get(row, PackedFloat32Array())
		list.append_array([data[o + 1] * 0.25, y, r])
		_props[row] = list


func _clear_of_props(x: float, wy: float, r: float) -> bool:
	var map := scenery.map
	var loop := floori(wy / map.length)
	var my := wy - loop * map.length
	var mx := map.to_map(x, loop)
	var row := int(my / BUCKET)
	for k in range(row - 1, row + 2):
		if not _props.has(k):
			continue
		var list := _props[k]
		for i in range(0, list.size(), 3):
			var reach := (r + list[i + 2]) * 0.72
			if absf(list[i] - mx) < reach and absf(list[i + 1] - my) < reach:
				return false
	return true


# ================= il giro di ogni fotogramma =================

func _update(delta: float) -> void:
	_t += delta
	_impact_t -= delta
	_sound_t -= delta
	_theme_t -= delta
	if _theme_t <= 0.0:
		_theme_t = 0.5
		_light_up()
	_spawn()
	var busy := _place(delta)
	if sim.playing and delta > 0.0 and busy:
		_read_shots(delta)
		_read_missiles(delta)
		_read_weapon(delta)
	_read_bombs()
	_run_later(delta)
	_age_chunks(delta)
	_age_smokes(delta)
	busy = busy or not _scars.is_empty() or _chunk_alive() or _warm > 0
	# fermi e vuoti: un ultimo disegno per cancellare, poi niente
	if busy or _busy:
		_decals.queue_redraw()
		_shadows.queue_redraw()
		_bodies.queue_redraw()
		_flashes.queue_redraw()
	_busy = busy
	_warm = maxi(0, _warm - 1)
	if _warm == 0 and is_instance_valid(_warm_light):
		_warm_light.queue_free()


func _light_up() -> void:
	var th := scenery.theme
	var lit := th.shade_tint.lerp(th.sun_tint, 0.96) * 1.14
	# di notte non spariscono nel buio: un minimo di luce resta sempre
	_body_material.set_shader_parameter(&"light", Vector3(maxf(lit.r, 0.86), maxf(lit.g, 0.9), maxf(lit.b, 0.98)))
	_body_material.set_shader_parameter(&"haze_color", Vector3(th.haze_color.r, th.haze_color.g, th.haze_color.b))
	_body_material.set_shader_parameter(&"haze", th.haze * 0.5)
	_body_material.set_shader_parameter(&"saturation", th.saturation * 1.08)
	_shadow_material.set_shader_parameter(&"shadow_color", Color(0.03, 0.07, 0.14, minf(0.7, th.shadow_strength + 0.08)))


# ================= nascita =================

func _spawn() -> void:
	var top := sim.scroll + K.H + 30.0
	# Niente complessi nell'addestramento, contro il boss e durante una missione: lì lo schermo deve dire altro.
	if sim.phase != Sim.Phase.RUN or _mission_near():
		_cursor = maxf(_cursor, top + 60.0)
		return
	if _recipes.is_empty() or _cursor > top + 170.0:
		return
	_cursor = maxf(_cursor, top) if spawned > 0 or _fails > 0 else _cursor
	for attempt in 3:
		var recipe: Dictionary = _recipes[_next_recipe % _recipes.size()]
		if _try_group(recipe):
			_next_recipe += 1
			_fails = 0
			return
		_fails += 1
		if _fails % 2 == 0:
			_next_recipe += 1
	_cursor += 36.0


## La missione è in corso, o sta per cominciare dove nascerebbe il prossimo complesso.
func _mission_near() -> bool:
	var m := sim.mission
	if m == null or m.state == Mission.State.OVER:
		return false
	if m.state == Mission.State.RUNNING:
		return true
	return _cursor > m.data.start + 300.0 and sim.scroll < m.data.start + m.data.length * 0.5


func _try_group(recipe: Dictionary) -> bool:
	var g := Group.new()
	g.title = recipe.name
	g.bonus = recipe.bonus
	g.pad = recipe.pad * ZOOM
	g.water = recipe.on == "water"
	var half := Vector2.ONE * 8.0
	for spec: Array in recipe.get("base", []):
		var b := _part(spec, &"")
		if b != null:
			g.base.append(b)
			half = half.max(Vector2(absf(b.x), absf(b.wy)) + _size_of(b) * 0.5)
	for spec: Array in recipe.parts:
		var p := _part(spec, spec[4])
		if p != null:
			g.parts.append(p)
			half = half.max(Vector2(absf(p.x), absf(p.wy)) + _size_of(p) * 0.5)
	if g.parts.is_empty():
		return false
	g.half = half
	var x := rng.randf_range(half.x + 6.0, maxf(half.x + 7.0, K.W - half.x - 6.0))
	var wy := _cursor + half.y + rng.randf_range(0.0, 30.0)
	if not _fits(g, recipe.on, x, wy):
		return false
	g.x = x
	g.wy = wy
	g.alive = g.parts.size()
	for p: Part in g.base + g.parts:
		p.group = g
		p.x += x
		p.wy += wy
	groups.append(g)
	spawned += 1
	var gap := rng.randf_range(GAP.x, GAP.y) * (LOW_GAP if quality == WorldScenery.Quality.LOW else 1.0)
	_cursor = wy + half.y + gap
	return true


## Il complesso sta sul suo suolo? Dopo qualche rifiuto si accontenta: prima la foresta e le rocce, poi anche stare sopra un albero.
func _fits(g: Group, on: String, x: float, wy: float) -> bool:
	if _space:
		return true
	var map := scenery.map
	var rocky := place == &"moon" or place == &"volcano"
	var roomy := _fails >= 3
	for p: Part in g.parts + g.base:
		var size := _size_of(p) * 0.36
		var px := x + p.x
		var py := wy + p.wy
		for off: Vector2 in [Vector2.ZERO, Vector2(-size.x, -size.y), Vector2(size.x, -size.y), Vector2(-size.x, size.y), Vector2(size.x, size.y)]:
			var kind := map.type_at(px + off.x, py + off.y)
			var water := kind == SceneryMap.Ground.DEEP_WATER or kind == SceneryMap.Ground.SHALLOW_WATER
			if on == "water":
				if not water:
					return false
			elif on == "land":
				if water:
					return false
				if kind == SceneryMap.Ground.ROCK and not (rocky or roomy):
					return false
				if (kind == SceneryMap.Ground.FOREST or kind == SceneryMap.Ground.BUILT) and not roomy:
					return false
		# le strade e i binari restano liberi per chi ci passa
		if on == "land" and map._raw(px, py) in ROAD_CODES and _fails < 8:
			return false
		if _fails < 6 and not _clear_of_props(px, py, maxf(size.x, size.y)):
			return false
	return true


func _size_of(p: Part) -> Vector2:
	return p.plane.size * p.scale if p.plane != null else p.tex.size * PX * p.scale


## Un pezzo di ricetta, ancora con la posizione relativa al centro del complesso.
func _part(spec: Array, kind: StringName) -> Part:
	var p := Part.new()
	var sprite: String = spec[0]
	p.scale = float(spec[3]) * ZOOM * (1.2 if kind in SMALL_KINDS else 1.0)
	p.x = float(spec[1]) * ZOOM
	p.wy = -float(spec[2]) * ZOOM
	p.phase = rng.randf() * TAU
	if sprite == "@plane":
		if _planes.is_empty():
			return null
		p.plane = SpriteLibrary.get_entry(_planes[rng.randi() % _planes.size()])
		p.angle = rng.randf_range(-0.12, 0.12)
	else:
		var key := _key(sprite)
		if key == "":
			push_warning("Bersaglio senza immagine: %s in %s" % [sprite, place])
			return null
		var e: Array = _keys[key]
		p.tex = Rect2(e[1], e[2], e[3], e[4])
		p.anchor = Vector2(e[5], e[6])
		p.shadow = Rect2(e[7], e[8], e[9], e[10])
		p.shadow_anchor = Vector2(e[11], e[12])
		p.tall = e[13]
	p.kind = kind
	if kind != &"":
		p.spec = LivingTargetsCatalog.KINDS[kind]
		p.hp = p.spec.hp
		p.max_hp = p.hp
	return p


func _key(sprite: String) -> String:
	if _keys.has(sprite):
		return sprite
	var turns: Array[String] = []
	for key: String in _keys:
		if key.begins_with(sprite + "_r"):
			turns.append(key)
	return "" if turns.is_empty() else turns[rng.randi() % turns.size()]


# ================= posizione sullo schermo =================

## Muove tutto col terreno e butta ciò che è uscito. Vero se qualcosa si vede.
func _place(delta: float) -> bool:
	var seen := false
	var centre := Vector2(K.W / 2.0 + scenery.lateral, K.H / 2.0)
	for i in range(groups.size() - 1, -1, -1):
		var g := groups[i]
		var y := screen_y(g.wy)
		if y > sim.field_h + g.half.y + 70.0:
			groups.remove_at(i)
			continue
		g.seen = y > -g.half.y - 40.0
		if not g.seen:
			continue
		seen = true
		for p in g.base:
			_project(p, centre)
		for p in g.parts:
			_project(p, centre)
			p.flash = maxf(0.0, p.flash - delta * 7.0)
			if p.dead:
				p.since_dead += delta
				if p.spec.get("sink", false) and p.since_dead > 1.4:
					p.gone = true
	for i in range(_scars.size() - 1, -1, -1):
		if screen_y(_scars[i].y) > sim.field_h + 60.0:
			_scars.remove_at(i)
	return seen


func _project(p: Part, centre: Vector2) -> void:
	var y := screen_y(p.wy)
	if p.plane != null:
		p.at = Vector2(p.x, y)
		p.half = p.plane.size * p.scale * 0.5
		return
	var s := PX * p.scale
	var size := p.tex.size * s
	var middle := Vector2(p.x, y) - p.anchor * s + size * 0.5
	var k := 1.0 + p.tall * p.scale * 0.6 * PERSP
	p.at = centre + (middle - centre) * k
	p.half = size * 0.5 * k
	if p.group.water and not Settings.reduced_motion and not p.dead:
		p.at.y += sin(_t * 1.6 + p.group.wy * 0.05) * 0.9


# ================= colpi =================

func _read_shots(delta: float) -> void:
	if sim.player_shots.is_empty():
		return
	var drop := sim.speed * delta
	for g in groups:
		if not g.seen or g.alive == 0:
			continue
		var gy := screen_y(g.wy)
		for b in sim.player_shots:
			if absf(b.x - g.x) > g.half.x + 14.0 or absf(b.y - gy) > g.half.y + 60.0:
				continue
			var from := b.y - b.vy * delta
			if b.vy < 0.0 and b.from_y > 0.0:
				from = minf(from, b.from_y)
			for p in g.parts:
				if p.dead or p.at.y < 6.0 or p.at.y > sim.field_h - 4.0 or absf(b.x - p.at.x) > p.half.x * 0.84 + b.r:
					continue
				if (from - (p.at.y - drop)) * (b.y - p.at.y) <= 0.0:
					_hurt(p, sim.gun.force(b), Vector2(b.x, p.at.y + p.half.y * 0.25))


## Un razzo conta quando entra nel riquadro, una volta.
func _read_missiles(delta: float) -> void:
	for m in sim.missiles:
		var now := Vector2(m.x, m.y)
		var before := now - Vector2(m.vx, m.vy) * delta
		for g in groups:
			if not g.seen or g.alive == 0:
				continue
			for p in g.parts:
				if p.dead or p.at.y < 6.0 or p.at.y > sim.field_h:
					continue
				var box := p.half * 0.9
				var off := now - p.at
				var was := before - p.at
				if absf(off.x) < box.x and absf(off.y) < box.y and not (absf(was.x) < box.x and absf(was.y) < box.y):
					_hurt(p, MISSILE_DAMAGE * (0.5 if m.mini else 1.0), now)


func _on_bomb(at: Vector2) -> void:
	_bombs.append(at)


## Le armi raccolte: il raggio e la fiammata bruciano quello che hanno davanti, come fanno coi nemici.
func _read_weapon(delta: float) -> void:
	if sim.weapon != &"laser" and sim.weapon != &"flame":
		return
	var nose := Vector2(sim.player.x, sim.player.y - 20.0)
	for g in groups:
		if not g.seen or g.alive == 0:
			continue
		for p in g.parts:
			var ahead := nose.y - p.at.y
			if p.dead or ahead < 0.0 or p.at.y < 6.0:
				continue
			var wide := Arsenal.LASER_HALF
			if sim.weapon == &"flame":
				if ahead > Arsenal.FLAME_RANGE:
					continue
				wide = lerpf(Arsenal.FLAME_NEAR, Arsenal.FLAME_FAR, ahead / Arsenal.FLAME_RANGE)
			if absf(p.at.x - nose.x) < wide + p.half.x * 0.7:
				_hurt(p, BEAM_DAMAGE * delta, p.at)


func _on_rocket_burst(at: Vector2, radius: float) -> void:
	_splash(at, radius, MISSILE_DAMAGE * 2.0)


## Gli scoppi delle mosse speciali e dei missili arrivano anche a terra, lì vicino.
func _on_blast(at: Vector2, size: float, kind: Sim.Blast) -> void:
	if kind == Sim.Blast.MISSILE:
		_splash(at, 34.0 * size, MISSILE_DAMAGE)


## In coda, non subito: il segnale arriva a metà del passo della simulazione.
func _splash(at: Vector2, radius: float, damage: float) -> void:
	for g in groups:
		if not g.seen or g.alive == 0:
			continue
		for p in g.parts:
			if not p.dead and p.at.y > -6.0 and p.at.distance_to(at) < radius + p.half.x:
				_after(0.04, p, damage)


## La bomba arriva a tutto ciò che si vede, da vicino a lontano.
func _read_bombs() -> void:
	for at in _bombs:
		for g in groups:
			for p in g.parts:
				if p.dead or not g.seen or p.at.y < -6.0 or p.at.y > sim.field_h + 6.0:
					continue
				_after(0.06 + at.distance_to(p.at) * 0.0007 + rng.randf() * 0.12, p, BOMB_DAMAGE)
	_bombs.clear()


func _hurt(p: Part, damage: float, where: Vector2) -> void:
	if p.dead:
		return
	p.hp -= damage
	p.flash = 1.0
	if p.hp <= 0.0:
		_destroy(p)
		return
	if _impact_t <= 0.0:
		_impact_t = 0.07
		_effect(&"impact_water" if p.group.water and rng.randf() < 0.25 else &"impact_metal", where, 1.0)
	if p.hp < p.max_hp * 0.55 and not p.smoking:
		_smoke(p, &"smoke_light", 0.75, 30.0)


func _destroy(p: Part) -> void:
	p.dead = true
	p.flash = 1.0
	destroyed += 1
	var g := p.group
	g.alive -= 1
	var spec := p.spec
	var at := p.at
	var sinks: bool = spec.get("sink", false)
	var size := clampf((p.half.x + p.half.y) / 38.0, 0.6, 1.15)
	_effect(spec.fx, at, float(spec.size) * size)
	var extra: StringName = spec.extra
	if extra != &"":
		_effect(extra, at + Vector2(rng.randf_range(-6.0, 6.0), rng.randf_range(-6.0, 4.0)), size)
	if spec.shock > 0.0:
		if not Settings.reduced_motion and quality != WorldScenery.Quality.LOW and Vfx.is_bound():
			Vfx.shockwave(at, spec.shock, 0.012, 0.45)
		if spec.shock >= 100.0:
			Vfx.shake(0.14)
	_sound(&"esplosione_acqua" if sinks else &"esplosione_media" if spec.shock >= 80.0 else &"esplosione_piccola", at)
	_shatter(p)
	if not spec.ruin and not sinks:
		p.gone = true
	if not _space:
		if not g.water:
			_scar(p.x, p.wy, maxf(p.half.x, p.half.y) * 1.25, false)
		elif not sinks and rng.randf() < 0.6:
			_scar(p.x, p.wy - 6.0, maxf(p.half.x, p.half.y) * 1.3, true)
	if spec.ruin:
		p.smoking = false
		_smoke(p, &"smoke_heavy", clampf(size * 0.8, 0.6, 1.1), 7.0)
	# le munizioni continuano a scoppiettare
	for i in int(spec.get("cook", 0)):
		var l := _after(0.18 + i * 0.16 + rng.randf() * 0.1, null, 0.0)
		l.x = p.x + rng.randf_range(-p.half.x, p.half.x)
		l.wy = p.wy + rng.randf_range(-p.half.y, p.half.y)
	# il deposito vicino salta dietro a questo
	var chain: float = spec.chain
	if chain > 0.0:
		for other in groups:
			for q in other.parts:
				if not q.dead and Vector2(q.x - p.x, q.wy - p.wy).length() < chain:
					_after(0.14 + rng.randf() * 0.18, q, maxf(4.0, q.max_hp * 0.7))
	_pay(p, g, at)


func _pay(p: Part, g: Group, at: Vector2) -> void:
	if not sim.playing:
		return
	var got := sim.scenery_bonus(p.spec.points)
	sim.pop(at.x, at.y - 8.0, "+" + K.fmt_int(got), Color("cfe6ff"), 11, 0.65)
	if g.alive == 0 and g.parts.size() > 1:
		cleared += 1
		var prize := sim.scenery_bonus(g.bonus)
		sim.pop(clampf(g.x, 90.0, K.W - 90.0), screen_y(g.wy) - 10.0, "%s +%s" % [g.title, K.fmt_int(prize)], Color("a8f0b4"), 14, 1.4)


func _effect(id: StringName, at: Vector2, size: float) -> void:
	if Vfx.is_bound():
		Vfx.play(id, at, size)


func _sound(id: StringName, at: Vector2) -> void:
	if _sound_t <= 0.0:
		_sound_t = 0.14
		Audio.suona(id, at, 0.65)


func _after(seconds: float, p: Part, damage: float) -> Later:
	var l := Later.new()
	l.left = seconds
	l.part = p
	l.damage = damage
	_later.append(l)
	return l


func _run_later(delta: float) -> void:
	var i := 0
	while i < _later.size():
		var l := _later[i]
		l.left -= delta
		if l.left > 0.0:
			i += 1
			continue
		_later.remove_at(i)
		if l.part != null:
			if not l.part.dead and sim.playing:
				_hurt(l.part, l.damage, l.part.at)
		else:
			var at := Vector2(l.x, screen_y(l.wy))
			if at.y < sim.field_h + 30.0:
				_effect(&"explosion_small", at, rng.randf_range(0.55, 0.9))
				_sound(&"esplosione_piccola", at)


# ================= schegge, fumo, segni =================

## Quattro o cinque pezzi dell'oggetto stesso, anneriti, che volano e ricadono.
func _shatter(p: Part) -> void:
	if _chunks.is_empty():
		return
	var whole := p.half * 2.0
	var source := p.tex
	var texture := _atlas
	if p.plane != null:
		texture = p.plane.texture
		var frame := Vector2(texture.get_width() / float(p.plane.frames), texture.get_height())
		source = Rect2(Vector2(p.plane.level * frame.x, 0.0), frame)
	var organic := p.kind == &"crystal" or p.kind == &"egg" or p.kind == &"spore"
	var n := (3 if quality == WorldScenery.Quality.LOW else 5) if whole.x > 18.0 else 3
	if Settings.reduced_motion:
		n = 2
	for i in n:
		var c := _chunks[_next_chunk % _chunks.size()]
		_next_chunk += 1
		var part := Vector2(rng.randf_range(0.22, 0.38), rng.randf_range(0.22, 0.38))
		c.src = Rect2(source.position + source.size * Vector2(rng.randf_range(0.12, 0.88 - part.x), rng.randf_range(0.12, 0.88 - part.y)), source.size * part)
		c.size = whole * part
		c.texture = texture
		var a := TAU * (i + rng.randf()) / n
		var speed := rng.randf_range(22.0, 60.0)
		c.x = p.at.x
		c.wy = world_y(p.at.y)
		c.z = 4.0
		c.v = Vector2(cos(a), sin(a)) * speed
		c.vz = rng.randf_range(35.0, 85.0)
		c.rot = rng.randf() * TAU
		c.spin = rng.randf_range(-9.0, 9.0)
		c.t = 0.0
		c.life = rng.randf_range(0.8, 1.35)
		c.tint = Color(0.78, 0.78, 0.82) if organic else Color(0.45, 0.40, 0.36)


func _chunk_alive() -> bool:
	for c in _chunks:
		if c.t < c.life:
			return true
	return false


func _age_chunks(delta: float) -> void:
	for c in _chunks:
		if c.t >= c.life:
			continue
		c.t += delta
		c.vz -= 190.0 * delta
		c.z += c.vz * delta
		if c.z <= 0.0:
			c.z = 0.0
			c.vz = 0.0
			c.v = c.v * maxf(0.0, 1.0 - delta * 12.0)
			c.spin *= maxf(0.0, 1.0 - delta * 12.0)
		c.x += c.v.x * delta
		c.wy += c.v.y * delta
		c.rot += c.spin * delta


## Fumo agganciato a un bersaglio: una colonna alla volta per pezzo, poche in tutto.
func _smoke(p: Part, id: StringName, size: float, seconds: float) -> void:
	if not Vfx.is_bound():
		return
	var free: Smoke
	for s in _smokes:
		if s.part == p:
			free = s
			break
		if s.part == null and free == null:
			free = s
	if free == null:
		# una rovina fresca ruba il posto a chi fumava da più tempo
		if id != &"smoke_heavy":
			return
		for s in _smokes:
			if free == null or s.left < free.left:
				free = s
	if free.emitter != null:
		free.emitter.stop()
	p.smoking = true
	free.part = p
	free.left = seconds
	free.node.position = p.at
	free.emitter = Vfx.attach(id, free.node, Vector2.ZERO, size)


func _age_smokes(delta: float) -> void:
	for s in _smokes:
		if s.part == null:
			continue
		s.left -= delta
		s.node.position = s.part.at
		if s.emitter != null:
			s.emitter.intensity = clampf(s.left / 3.0, 0.15, 0.7)
		if s.left <= 0.0 or s.part.gone or not s.part.group.seen or s.part.at.y > sim.field_h + 40.0:
			if s.emitter != null:
				s.emitter.stop()
			s.emitter = null
			s.part = null


func _scar(x: float, wy: float, radius: float, water: bool) -> void:
	_scars.append(Vector4(x, wy, radius, 1.0 if water else 0.0))
	if _scars.size() > SCARS:
		_scars.remove_at(0)


# ================= disegno =================

## I primi due disegni compilano gli shader mentre il mondo ancora si prepara: la scheda grafica li vuole in due forme,
## per un quadretto solo e per tanti insieme, e la prima volta di ognuna sarebbe uno scatto in volo.
func _warm_up_shader(on: Node2D, texture: Texture2D) -> void:
	for k in _warm:
		on.draw_texture_rect_region(texture, Rect2(178.0 + k * 2.0, 319.0, 2.0, 2.0), Rect2(0, 0, 2, 2), Color(1, 1, 1, 0.01))

func _paint_decals(on: Node2D) -> void:
	_warm_up_shader(on, _blob)
	var earth := LivingTargetsCatalog.pad_color(place)
	for g in groups:
		if not g.seen or g.pad <= 0.0 or g.water or earth.a <= 0.0:
			continue
		var r := Vector2(maxf(g.pad, g.half.x), maxf(g.pad * 0.8, g.half.y)) * 1.22
		on.draw_texture_rect(_blob, Rect2(Vector2(g.x, screen_y(g.wy)) - r, r * 2.0), false, earth)
	for s in _scars:
		var water := s.w > 0.5
		var r := Vector2(s.z, s.z * (0.7 if water else 0.85))
		var at := Vector2(s.x, screen_y(s.y))
		on.draw_texture_rect(_blob, Rect2(at - r, r * 2.0), false, Color(0.02, 0.03, 0.03, 0.42) if water else Color(0.07, 0.055, 0.04, 0.72))
		if not water:
			on.draw_texture_rect(_blob, Rect2(at - r * 0.55, r * 1.1), false, Color(0.02, 0.018, 0.016, 0.8))


func _paint_shadows(on: Node2D) -> void:
	_warm_up_shader(on, _shadow_atlas)
	if _space:
		return
	for i in range(groups.size() - 1, -1, -1):
		var g := groups[i]
		if not g.seen:
			continue
		for p in g.base:
			_shadow_of(on, p, 1.0)
		for p in g.parts:
			if not p.gone:
				_shadow_of(on, p, clampf(1.0 - p.since_dead, 0.0, 1.0) if p.dead and p.spec.get("sink", false) else 0.65 if p.dead else 1.0)


func _shadow_of(on: Node2D, p: Part, strength: float) -> void:
	if p.plane != null or p.shadow.size.x <= 2.0:
		return
	var s := PX * p.scale * 2.0
	on.draw_texture_rect_region(_shadow_atlas, Rect2(Vector2(p.x, screen_y(p.wy)) - p.shadow_anchor * s, p.shadow.size * s), p.shadow, Color(1, 1, 1, strength))


func _paint_bodies(on: Node2D) -> void:
	_warm_up_shader(on, _atlas)
	var alive := not Settings.reduced_motion and quality != WorldScenery.Quality.LOW
	# dal più lontano (in alto) al più vicino
	for i in range(groups.size() - 1, -1, -1):
		var g := groups[i]
		if not g.seen:
			continue
		for p in g.base:
			_body(on, p, p.at, 0.0, 1.0, Color(0.88, 0.88, 0.9))
		for p in g.parts:
			if p.gone:
				continue
			var at := p.at
			var angle := p.angle
			var grow := 1.0
			var tint: Color = PAINT.get(p.kind, Color.WHITE)
			if p.dead:
				if p.spec.get("sink", false):
					var k := clampf(p.since_dead / 1.4, 0.0, 1.0)
					angle += 0.35 * k
					grow = 1.0 - 0.3 * k
					tint = Color(0.45, 0.5, 0.55, 1.0 - k)
				else:
					tint = Color(0.27, 0.235, 0.21)
					grow = 0.93
			else:
				if p.flash > 0.5 and not Settings.reduced_motion:
					at.x += 1.2 if int(_t * 40.0) % 2 == 0 else -1.2
				if p.hp < p.max_hp * 0.55:
					tint = tint * Color(0.72, 0.65, 0.6)
				if alive:
					if p.kind == &"egg" or p.kind == &"spore":
						grow = 1.0 + 0.045 * sin(_t * 2.3 + p.phase)
					elif p.kind == &"radar":
						angle += 0.05 * sin(_t * 0.9 + p.phase)
					elif p.kind == &"boat":
						angle += 0.04 * sin(_t * 1.3 + p.phase)
			_body(on, p, at, angle, grow, tint)
	on.draw_set_transform(Vector2.ZERO)
	for c in _chunks:
		if c.t >= c.life:
			continue
		var fade := clampf((c.life - c.t) * 3.0, 0.0, 1.0)
		on.draw_set_transform(Vector2(c.x, screen_y(c.wy) - c.z), c.rot)
		on.draw_texture_rect_region(c.texture, Rect2(-c.size * 0.5, c.size), c.src, Color(c.tint, fade))
	on.draw_set_transform(Vector2.ZERO)


func _body(on: Node2D, p: Part, at: Vector2, angle: float, grow: float, tint: Color) -> void:
	var half := p.half
	if p.plane != null:
		var texture := p.plane.texture
		var frame := Vector2(texture.get_width() / float(p.plane.frames), texture.get_height())
		var src := Rect2(Vector2(p.plane.level * frame.x, 0.0), frame)
		# l'ombra attaccata alle ruote dice che l'aereo è a terra
		on.draw_set_transform(at + Vector2(3.5, 4.5), angle, Vector2.ONE * grow)
		on.draw_texture_rect_region(texture, Rect2(-half, half * 2.0), src, Color(0.0, 0.0, 0.02, 0.38 * tint.a))
		on.draw_set_transform(at, angle, Vector2.ONE * grow)
		on.draw_texture_rect_region(texture, Rect2(-half, half * 2.0), src, tint * Color(0.9, 0.9, 0.88))
		return
	on.draw_set_transform(at, angle, Vector2.ONE * grow)
	on.draw_texture_rect_region(_atlas, Rect2(-half, half * 2.0), p.tex, tint)


func _paint_flashes(on: Node2D) -> void:
	_warm_up_shader(on, _atlas)
	var force := 0.28 if Settings.reduced_flashes else 0.75
	var shimmer := not Settings.reduced_flashes and quality != WorldScenery.Quality.LOW
	for g in groups:
		if not g.seen:
			continue
		for p in g.parts:
			if p.gone or p.dead:
				continue
			# Il complesso intero luccica piano, tutto insieme: si capisce che cosa si può colpire anche dove somiglia allo scenario.
			var light := p.flash * force
			if shimmer:
				var glint := 0.17 if p.kind == &"crystal" or p.kind == &"egg" or p.kind == &"vent" or p.kind == &"tech" else 0.13
				light += glint * maxf(0.0, sin(_t * 2.4 + g.x * 0.05))
			if light <= 0.02:
				continue
			if p.plane != null:
				var texture := p.plane.texture
				var frame := Vector2(texture.get_width() / float(p.plane.frames), texture.get_height())
				on.draw_set_transform(p.at, p.angle)
				on.draw_texture_rect_region(texture, Rect2(-p.half, p.half * 2.0), Rect2(Vector2(p.plane.level * frame.x, 0.0), frame), Color(1, 0.96, 0.9, light))
			else:
				on.draw_set_transform(p.at, p.angle)
				on.draw_texture_rect_region(_atlas, Rect2(-p.half, p.half * 2.0), p.tex, Color(1, 0.96, 0.9, light))
	on.draw_set_transform(Vector2.ZERO)
