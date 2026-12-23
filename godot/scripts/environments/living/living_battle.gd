class_name LivingBattle
extends LivingLayer
## Le battaglie (e la vita) sullo sfondo: squadre di navi che si cannoneggiano, duelli di aerei molto più in basso, contraerea,
## artiglierie, colonne di carri, incendi, assedi, bordate fra velieri, creature e macchine dei mondi inventati. Che cosa succede in
## ogni posto lo dice `LivingBattlePlaces`; qui ci sono la regia (dove e quando nasce una scena) e gli arnesi comuni alle scene:
## sagome riusate, particelle, colpi. Vedi docs/SCENARI.md, «I quadri vivi».
##
## Niente si tocca: non ferisce, non ferma i colpi, non usa `sim.rng`. Si legge sotto il gioco perché è piccolo, velato, a terra o quasi.
## Il disegno: un solo gruppo di campi di particelle (gli stessi shader di Vfx, già preparati) con le sagome in mezzo, e le sagome
## raccolte per immagine, così ogni immagine è una chiamata di disegno. Durante il volo non nasce nessun nodo nuovo, salvo quando serve
## una sagoma in più di quelle già usate.

## Le immagini che stanno solo qui (tools/environments/vita.py).
const DIR := "res://assets/environments/living/"
## Velo di distanza sulle sagome a terra e in mare, e su chi vola basso: più scuri, meno saturi, un poco trasparenti.
const VEIL := Color(0.83, 0.87, 0.93, 0.96)
const AIR_VEIL := Color(0.80, 0.85, 0.93, 0.95)
## Al più due scene a terra e una in aria: deve arricchire, non confondere.
const MAX_SURFACE := 2
## Dove nasce una scena, ai lati: il centro resta al gioco.
const BANDS: PackedFloat32Array = [88.0, 272.0, 104.0, 256.0, 70.0, 290.0]
## Le voci di una scena che nominano un'immagine: quelle che mancano dagli elenchi del posto si aprono lo stesso.
const ART_KEYS: PackedStringArray = ["a", "b", "ship", "ships", "plane", "beast", "boat", "art", "flyer", "hunter", "prey", "rock"]
## Chi porta un'arma montata a parte, come nel gioco (GroundView).
const MOUNTS: Dictionary[StringName, StringName] = {&"tank_hull": &"tank_turret", &"aa_base": &"aa_top"}

## Quanto il terreno scorre sullo schermo, in unità al secondo.
var drift := 0.0
var field_h := K.H
var low := false
## Con un boss o nell'addestramento si sta quieti: niente scene nuove, si spara poco.
var calm := false
## Quanto è buio (0..1): di notte le sagome si schiariscono un poco e le vampate illuminano.
var night := 0.0
## Il velo del posto, sulle sagome a terra e su chi vola.
var veil := VEIL
var air_veil := AIR_VEIL
## Il caso del disegno (scintille, piccole differenze): a parte, così la regia dà lo stesso volo a ogni fotogramma.
var fx_rng := RandomNumberGenerator.new()
var lines: LivingBattleLines
var beams: LivingBattleBeams
var shots: LivingBattleShots

var _cfg: Dictionary = {}
var _fx: VfxStage
var _wakes: Node2D
var _shadows: Node2D
var _surface: Node2D
var _air: Node2D
var _art: Dictionary[StringName, Dictionary] = {}
var _free: Dictionary[StringName, Array] = {}      ## per immagine, le sagome ferme
var _free_shadows: Dictionary[StringName, Array] = {}      ## le ombre ferme, per immagine
var _shadow_holders: Dictionary[StringName, Node2D] = {}      ## raccolte per immagine come le sagome
var _holders: Dictionary[StringName, Node2D] = {}
var _wake_mat: ShaderMaterial
var _wake_box: Vector2
var _wake_at: Vector2
var _free_wakes: Array[Node2D] = []
var _scenes: Array[LivingBattleScene] = []
var _bag: Array[Dictionary] = []
var _air_bag: Array[Dictionary] = []
var _next_wy := 0.0
var _air_t := 0.0
var _now := 0.0
var _scroll := 0.0
var _born := 0      ## quante scene nate: per le prove


func _begin() -> void:
	_cfg = LivingBattlePlaces.of(place)
	if _cfg.is_empty():
		return
	low = quality == WorldScenery.Quality.LOW
	fx_rng.seed = hash([rng.seed, "disegno"])
	field_h = sim.field_h
	_scroll = sim.scroll
	_now = 0.0
	calm = false
	_fx = VfxStage.new()
	add_child(_fx)
	_surface = Node2D.new()
	_wakes = Node2D.new()
	_shadows = Node2D.new()
	_air = Node2D.new()
	lines = LivingBattleLines.new()
	beams = LivingBattleBeams.new()
	shots = LivingBattleShots.new(self)
	_surface.add_child(_wakes)
	_surface.add_child(_shadows)
	_fx.add_child(_surface)
	# sotto le sagome segni e anelli, sopra fumo, fuoco e scintille
	_fx.move_child(_surface, 2)
	_fx.add_child(lines)
	_fx.add_child(_air)
	_fx.add_child(beams)
	_art.clear()
	_holders.clear()
	_free.clear()
	_free_shadows.clear()
	_shadow_holders.clear()
	_free_wakes.clear()
	for id: StringName in _cfg.get("art", []):
		_load_art(id, _surface)
	for id: StringName in _cfg.get("air_art", []):
		_load_art(id, _air)
	_load_named(_cfg.get("surface", []), _surface)
	_load_named(_cfg.get("air", []), _air)
	_set_light()
	_scenes.clear()
	_bag.clear()
	_air_bag.clear()
	_born = 0
	# già qualcosa in vista quando si apre il quadro
	_next_wy = world_y(rng.randf_range(170.0, 300.0))
	_air_t = rng.randf_range(3.0, 7.0)


func _end() -> void:
	for s in _scenes:
		s.units.clear()
	_scenes.clear()
	_art.clear()
	_free.clear()
	_free_shadows.clear()
	_shadow_holders.clear()
	_free_wakes.clear()
	_holders.clear()
	_wake_mat = null
	_fx = null
	lines = null
	beams = null
	shots = null


func _update(delta: float) -> void:
	if _fx == null or delta <= 0.0:
		return
	drift = clampf((sim.scroll - _scroll) / delta, -400.0, 400.0)
	_scroll = sim.scroll
	field_h = sim.field_h
	_now += delta
	calm = sim.boss != null or (sim.tutorial != null and sim.tutorial.current() != &"")
	_fx.motion = Vector2(0.0, drift)
	lines.begin()
	beams.begin()
	_direct(delta)
	for i in range(_scenes.size() - 1, -1, -1):
		var s := _scenes[i]
		s.t += delta
		if not s.update(delta) or s.gone():
			s.end()
			_scenes.remove_at(i)
	shots.update(delta)
	lines.commit()
	beams.commit()
	_fx.tick(_now, delta)


# ================= regia =================

func _direct(delta: float) -> void:
	_air_t -= delta
	if calm:
		return
	var surface := 0
	var air := 0
	for s in _scenes:
		if s.airborne:
			air += 1
		else:
			surface += 1
	var at := screen_y(_next_wy)
	if at > field_h * 0.6 + 200.0:      # la strada ha fatto un salto (ripresa dal boss, sortita)
		_next_wy = world_y(-90.0)
	elif at >= -170.0 and surface < (1 if low else MAX_SURFACE):
		if _spawn_surface(_next_wy):
			_next_wy += rng.randf_range(270.0, 390.0) * (1.4 if low else 1.0) * float(_cfg.get("gap", 1.0))
		else:
			_next_wy += 80.0
	if _air_t <= 0.0 and air == 0 and not _cfg.get("air", []).is_empty():
		var recipe := _draw_from(_air_bag, _cfg.air)
		_add(recipe, rng.randf_range(60.0, 300.0), world_y(rng.randf_range(90.0, field_h * 0.6)), true)
		_air_t = rng.randf_range(5.0, 10.0) * (1.6 if low else 1.0)


## La prossima della borsa; finita, si rimescola: così in un volo si vede di tutto e nessuna scena due volte di fila.
func _draw_from(bag: Array[Dictionary], recipes: Array) -> Dictionary:
	if bag.is_empty():
		for r: Dictionary in recipes:
			bag.insert(rng.randi_range(0, bag.size()), r)
	return bag.pop_back()


## Cerca una scena della borsa e un posto ai lati dove il terreno le va bene: le navi sul mare, i carri a terra.
func _spawn_surface(wy: float) -> bool:
	var recipes: Array = _cfg.get("surface", [])
	if recipes.is_empty():
		return false
	var first := rng.randi_range(0, BANDS.size() - 1)
	var skipped: Array[Dictionary] = []
	var found := false
	# due giri: finita la borsa si rimescola, così le scene che qui non stanno (una nave all'asciutto) non bloccano le altre
	for attempt in recipes.size() * 2:
		var recipe := _draw_from(_bag, recipes)
		var half: Vector2 = recipe.get("size", Vector2(70.0, 90.0))
		for i in BANDS.size():
			var x := BANDS[(first + i) % BANDS.size()]
			for shift: float in [0.0, 70.0]:
				if not found and _fits(recipe.get("ground", &"any"), x, wy + shift, half):
					_add(recipe, x, wy + shift, false)
					found = true
		if found:
			break
		skipped.append(recipe)
	for recipe in skipped:       # tornano in fondo alla borsa, per quando il terreno cambia
		if not _bag.has(recipe):
			_bag.push_front(recipe)
	return found


## Quanto del rettangolo è del terreno giusto. «sea» e «land» chiedono quasi tutto, «shore» che ce ne sia di tutti e due.
func _fits(kind: StringName, x: float, wy: float, half: Vector2) -> bool:
	if kind == &"any":
		return true
	var water := 0
	for i in 5:
		for j in 5:
			if scenery.map.type_at(x + half.x * (i - 2) * 0.5, wy + half.y * (j - 2) * 0.5) <= SceneryMap.Ground.SHALLOW_WATER:
				water += 1
	if kind == &"sea":
		return water >= 20
	if kind == &"land":
		return water <= 7
	return water >= 4 and water <= 21


func _add(recipe: Dictionary, x: float, wy: float, airborne: bool) -> void:
	var s := LivingBattlePlaces.make(recipe.kind)
	s.bg = self
	s.cfg = recipe
	s.x = x
	s.wy = wy
	s.airborne = airborne
	_scenes.append(s)
	_born += 1
	s.start()


## Fa nascere subito una scena, dove si vuole: serve alle prove e alle foto.
func force(recipe: Dictionary, x: float, wy: float, airborne := false) -> void:
	_add(recipe, x, wy, airborne)


func recipes() -> Dictionary:
	return _cfg


## Scene vive, scene nate, sagome in vista: per le prove.
func stats() -> Dictionary:
	var shown := 0
	for h: Node2D in _holders.values():
		for c: Node2D in h.get_children():
			if c.visible:
				shown += 1
	return {scenes = _scenes.size(), born = _born, sprites = shown, particles = _fx.alive(_now) if _fx != null else 0,
			shots = shots.count() if shots != null else 0}


## La y sullo schermo di un punto del mondo dato come (x, wy).
func at(p: Vector2) -> Vector2:
	return Vector2(p.x, screen_y(p.y))


## Terreno sotto un punto del mondo: vero se è acqua (nei mondi inventati anche lava e liquidi).
func wet(p: Vector2) -> bool:
	return scenery.theme.space or scenery.map.type_at(p.x, p.y) <= SceneryMap.Ground.SHALLOW_WATER


# ================= immagini e sagome =================

## Le immagini si aprono tutte qui, a schermo nero: in volo non si legge niente.
func _load_art(id: StringName, layer: Node2D) -> void:
	if _art.has(id):
		return
	var info := _info(id)
	if info.is_empty():
		push_error("living_battle: immagine sconosciuta %s" % id)
		return
	for d: Dictionary in info.get("rig", []):
		if d.get("sotto", false) and not d.get("somma", false):
			_load_art(StringName(d.sprite), layer)
	var tex: Texture2D = load(info.path)
	var frames := int(info.get("frames", 1))
	_art[id] = {tex = tex, frames = frames, w = float(info.w), h = float(info.h), level = int(info.get("level", 0)),
			scale = float(info.w) * frames / tex.get_width(), rig = info.get("rig", []), pivot = info.get("pivot", [0.0, 0.0])}
	var holder := Node2D.new()
	layer.add_child(holder)
	_holders[id] = holder
	_free[id] = []
	var shade := Node2D.new()
	_shadows.add_child(shade)
	_shadow_holders[id] = shade
	_free_shadows[id] = []
	for d: Dictionary in info.get("rig", []):
		if not d.get("sotto", false) and not d.get("somma", false):
			_load_art(StringName(d.sprite), layer)


func _load_named(recipes_list: Array, layer: Node2D) -> void:
	for recipe: Dictionary in recipes_list:
		for key in ART_KEYS:
			if not recipe.has(key):
				continue
			var value: Variant = recipe[key]
			for id: StringName in (value if value is Array else [value]):
				_load_art(id, layer)


## La voce del manifest, con le torrette (navi, carri, postazioni) scritte come pezzi che prendono la mira.
func _info(id: StringName) -> Dictionary:
	if SpriteLibrary.has(id):
		var info := SpriteLibrary.info_of(id)
		if MOUNTS.has(id):
			info = info.duplicate()
			var mount: StringName = MOUNTS[id]
			var at: Array = info.get("pivot", [0.0, 0.0])
			info.rig = [{sprite = mount, x = at[0], y = at[1], moto = "mira"}]
			info.pivot = [0.0, 0.0]
		elif info.has("turrets"):
			info = info.duplicate()
			info.rig = (info.turrets as Array).map(func(t: Array) -> Dictionary:
				return {sprite = info.get("turret", "small_turret"), x = t[0], y = t[1], moto = "mira"})
		return info
	var data: Dictionary = (load(DIR + "manifest.json") as JSON).data
	if not data.has(String(id)):
		return {}
	var d: Dictionary = (data[String(id)] as Dictionary).duplicate()
	d.path = DIR + String(d.file)
	return d


func has_art(id: StringName) -> bool:
	return _art.has(id)


func art(id: StringName) -> Dictionary:
	return _art[id]


## Una sagoma del posto. `size` è la grandezza rispetto a com'è disegnata; con `shade` porta la sua ombra, con `wake` la scia.
func unit(id: StringName, size: float, shade := false, wake := false) -> LivingBattleUnit:
	var u := LivingBattleUnit.new()
	u.art = id
	u.info = _art[id]
	u.size = size
	u.air = _holders[id].get_parent() == _air
	u.spr = _take(id)
	u.spr.self_modulate = air_veil if u.air else veil
	for d: Dictionary in u.info.rig:
		if d.get("somma", false) or not _art.has(StringName(d.sprite)):
			continue
		var piece := StringName(d.sprite)
		var p := LivingBattleUnit.Piece.new()
		p.spr = _take(piece)
		p.spr.self_modulate = u.spr.self_modulate
		p.art = piece
		p.info = _art[piece]
		p.off = Vector2(d.get("x", 0.0), d.get("y", 0.0))
		p.angle = deg_to_rad(d.get("angolo", 0.0))
		p.flip = -1.0 if d.get("specchio", false) else 1.0
		p.size = float(d.get("scala", 1.0))
		p.move = StringName(d.get("moto", "fermo"))
		p.rate = float(d.get("ritmo", 1.0))
		p.phase = float(d.get("fase", 0.0))
		p.amount = float(d.get("ampiezza", 12.0))
		var pivot: Array = p.info.pivot
		p.spr.offset = -Vector2(pivot[0], pivot[1]) / p.info.scale
		u.pieces.append(p)
	if shade and not low:
		u.shadow = _take_shadow(id, u.info)
	if wake and not low:
		u.wake = _take_wake()
	return u


func release(u: LivingBattleUnit) -> void:
	if u.spr == null:
		return
	_put(u.art, u.spr)
	for p in u.pieces:
		_put(p.art, p.spr)
	u.pieces.clear()
	if u.shadow != null:
		u.shadow.visible = false
		_free_shadows[u.art].append(u.shadow)
		u.shadow = null
	if u.wake != null:
		u.wake.visible = false
		_free_wakes.append(u.wake)
		u.wake = null
	u.spr = null


func _take(id: StringName) -> Sprite2D:
	var pool: Array = _free[id]
	var s: Sprite2D
	if pool.is_empty():
		var a: Dictionary = _art[id]
		s = Sprite2D.new()
		s.texture = a.tex
		s.hframes = a.frames
		s.material = ActorView.surface_material()
		_holders[id].add_child(s)
	else:
		s = pool.pop_back()
	s.visible = true
	s.frame = _art[id].level
	s.offset = Vector2.ZERO
	s.modulate = Color.WHITE
	return s


func _put(id: StringName, s: Sprite2D) -> void:
	s.visible = false
	_free[id].append(s)


func _take_shadow(id: StringName, info: Dictionary) -> Sprite2D:
	var pool: Array = _free_shadows[id]
	var s: Sprite2D
	if pool.is_empty():
		s = Sprite2D.new()
		s.material = ActorView.shadow_material()
		s.texture = info.tex
		s.hframes = info.frames
		s.self_modulate = Color(1, 1, 1, 0.8)
		_shadow_holders[id].add_child(s)
	else:
		s = pool.pop_back()
	s.frame = info.level
	s.visible = true
	return s


## Una scia sola per tutti: stessa materia, stirata sulla nave, così le scie insieme sono una chiamata di disegno.
func _take_wake() -> Node2D:
	if not _free_wakes.is_empty():
		var w: Node2D = _free_wakes.pop_back()
		w.visible = true
		return w
	if _wake_mat == null:
		var proto := ShipWake.new().setup(&"destroyer", 12.0)
		_wake_mat = proto.material
		_wake_mat.set_shader_parameter(&"strength", 0.85)
		_wake_box = proto.size
		_wake_at = proto.position
		proto.free()
	var node := Node2D.new()
	var rect := ColorRect.new()
	rect.size = _wake_box
	rect.position = _wake_at
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.material = _wake_mat
	node.add_child(rect)
	_wakes.add_child(node)
	return node


# ================= particelle =================

func _set_light() -> void:
	var light: Color = scenery.theme.actor_light
	night = clampf(maxf((0.93 - light.get_luminance()) * 3.0, scenery.theme.night_lights * 0.8), 0.0, 1.0)
	veil = VEIL.lerp(Color(1.30, 1.34, 1.44, 1.0), night)
	air_veil = AIR_VEIL.lerp(Color(1.34, 1.38, 1.50, 1.0), night)
	_fx.set_param(&"sun_color", Vector3(1.25, 1.15, 1.0) * Vector3(light.r, light.g, light.b))
	_fx.set_param(&"ambient_color", Vector3(0.32, 0.38, 0.46) * Vector3(light.r, light.g, light.b))
	_fx.set_param(&"blend_frames", not low)


## Un flipbook volumetrico (VfxLayer.Book): raggio da `r0` a `r1`, `heat` il fuoco, `vel` in unità al secondo sullo schermo.
func book(kind: int, from: Vector2, r0: float, r1: float, life: float, vel: Vector2, tint: Color, heat := 0.0,
		opacity := 1.0, delay := 0.0) -> void:
	var rot := fx_rng.randf_range(-0.35, 0.35) + (10.0 if fx_rng.randf() < 0.5 else 0.0)
	_fx.spawn(VfxLayer.Field.FLIPBOOK, _now, _now + delay, life, from, vel, Color(r0, r1, rot, kind + opacity * 0.498), Color(tint, heat))


func smoke(from: Vector2, r: float, life: float, vel := Vector2(4.0, -9.0), shade := 0.20, opacity := 0.6, grow := 2.4, delay := 0.0) -> void:
	book(VfxLayer.Book.SMOKE, from, r, r * grow, life, vel, Color(shade, shade * 0.97, shade * 0.95), 0.0, opacity, delay)


func dust(from: Vector2, r: float, life: float, vel := Vector2.ZERO, tint := Color(0.56, 0.47, 0.34), opacity := 0.55) -> void:
	# sempre più spenta del colore chiesto: in pieno sole una fila di sbuffi chiari sembrerebbe una fila di monete
	var grey := tint.get_luminance()
	tint = tint.lerp(Color(grey, grey, grey), 0.35) * 0.72
	book(VfxLayer.Book.DUST, from, r, r * 2.1, life, vel, Color(tint, 1.0), 0.0, opacity)


func flame(from: Vector2, r: float, life: float, vel := Vector2(2.0, -12.0), heat := 0.8, delay := 0.0) -> void:
	if Settings.reduced_flashes:
		heat *= 0.7
	var kind := VfxLayer.Book.FIREBALL_A if fx_rng.randf() < 0.5 else VfxLayer.Book.FIREBALL_B
	book(kind, from, r, r * 1.7, life, vel, Color(0.16, 0.13, 0.11), heat, 0.85, delay)


func ring(from: Vector2, r0: float, r1: float, life: float, color: Color, kind: int = VfxLayer.Ring.FOAM, thick := 0.22, delay := 0.0) -> void:
	_fx.spawn(VfxLayer.Field.RING, _now, _now + delay, life, from, Vector2.ZERO, Color(r0, r1, thick, kind + fx_rng.randf() * 0.98), color)


func mark(from: Vector2, r: float, grow: float, life: float, color: Color, kind: int = VfxLayer.Mark.SCORCH) -> void:
	_fx.spawn(VfxLayer.Field.DECAL, _now, _now, life, from, Vector2.ZERO, Color(r, grow, fx_rng.randf() * TAU, kind + fx_rng.randf() * 0.98), color)


## Scintille additive (poche e spente: non devono sembrare monete né colpi).
func sparks(from: Vector2, n: int, speed: float, color: Color) -> void:
	if low:
		n = ceili(n / 2.0)
	for i in n:
		var v := Vector2.from_angle(fx_rng.randf() * TAU) * fx_rng.randf_range(0.35, 1.0) * speed
		_fx.spawn(VfxLayer.Field.SPARK, _now, _now, fx_rng.randf_range(0.25, 0.55), from, v,
				Color(fx_rng.randf_range(0.4, 0.8), 0.05, 3.2, fx_rng.randf() * 0.98), color)


func scraps(from: Vector2, n: int, speed: float) -> void:
	if low:
		n = ceili(n / 2.0)
	for i in n:
		var v := Vector2.from_angle(fx_rng.randf() * TAU) * fx_rng.randf_range(0.3, 1.0) * speed
		_fx.spawn(VfxLayer.Field.DEBRIS, _now, _now, fx_rng.randf_range(0.4, 0.9), from, v,
				Color(fx_rng.randf_range(0.8, 1.5), fx_rng.randf_range(1.0, 3.0), 3.0, fx_rng.randf() * 0.98), Color(0.14, 0.12, 0.11))


## Vampata di una bocca da fuoco, con il suo sbuffo. `dir` è la direzione del colpo sullo schermo.
func muzzle(from: Vector2, dir: Vector2, r: float, color := Color(1.0, 0.56, 0.24)) -> void:
	if not Settings.reduced_flashes:
		_fx.spawn(VfxLayer.Field.FLASH, _now, _now, 0.13, from + dir * r * 0.3, Vector2.ZERO,
				Color(r, r * 1.2, dir.angle() + PI / 2.0, VfxLayer.Flash.MUZZLE + fx_rng.randf() * 0.98), Color(color, 0.85))
	if night > 0.2:
		glow(from, r * 2.4, 0.16, Color(1.0, 0.55, 0.22, 0.45 * night))
	smoke(from + dir * r * 0.5, r * 0.45, fx_rng.randf_range(0.9, 1.5), dir * 9.0, 0.55, 0.42)


func glow(from: Vector2, r: float, life: float, color: Color) -> void:
	if Settings.reduced_flashes:
		return
	_fx.spawn(VfxLayer.Field.FLASH, _now, _now, life, from, Vector2.ZERO, Color(r * 0.7, r, 0.0, VfxLayer.Flash.GLOW), color)


## Colonna d'acqua con il suo anello di schiuma.
func splash(from: Vector2, r: float, tint := Color(0.50, 0.62, 0.68)) -> void:
	book(VfxLayer.Book.WATER, from, r * 0.7, r * 1.35, fx_rng.randf_range(0.8, 1.1), Vector2.ZERO, tint, 0.0, 0.66)
	ring(from, r * 0.6, r * 2.6, 1.4, Color(0.62, 0.76, 0.80, 0.36))


## Uno scoppio piccolo, lontano: senza scosse, senza suoni, senza fermare il tempo. Sull'acqua alza la colonna, a terra lascia il segno.
func blast(from: Vector2, r: float, on_water: bool) -> void:
	for i in (2 if low else 3):
		var off := Vector2(fx_rng.randf_range(-r, r), fx_rng.randf_range(-r, r)) * 0.45
		flame(from + off, r * fx_rng.randf_range(0.55, 0.8), fx_rng.randf_range(0.55, 0.85), off * 1.5, 0.82, i * 0.05)
	smoke(from, r * 0.8, 2.4, Vector2(5.0, -10.0), 0.14, 0.6, 2.6, 0.2)
	glow(from, r * 3.2, 0.22, Color(1.0, 0.5, 0.18, 0.30))
	scraps(from, 5, r * 7.0)
	if scenery.theme.space:
		return
	if on_water:
		splash(from, r * 0.9)
	else:
		ring(from, r * 0.6, r * 2.8, 0.8, Color(0.50, 0.43, 0.32, 0.5), VfxLayer.Ring.DUST, 0.3)
		mark(from, r * 1.3, 1.1, 7.0, Color(0.05, 0.04, 0.03, 0.62))
