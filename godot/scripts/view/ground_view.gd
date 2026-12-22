class_name GroundView
extends ActorView
## Mezzi a terra, treni e navi: scafo, torrette che seguono il bersaglio e rinculano, ombra, polvere e tracce,
## fumo della locomotiva, fari di notte, scia in mare, relitto quando esplodono.

const BASE := {&"tank": &"tank_hull", &"flak": &"aa_base", &"torpedo": &"rocket"}
const TURRET := {&"tank": &"tank_turret", &"flak": &"aa_top", &"flak_car": &"aa_top"}
const WRECK := {&"tank": &"tank_dead", &"truck": &"truck_dead", &"flak": &"aa_dead",
		&"loco": &"loco_dead", &"flak_car": &"flak_car_dead"}
## Aspetti diversi dello stesso nemico: cambia solo il disegno, scelto dal suo numero.
const LOOKS := {
	&"truck": [&"truck", &"truck_fuel", &"truck_open"],
	&"wagon": [&"wagon", &"wagon_tank", &"wagon_box", &"wagon_flat"],
	&"gunboat": [&"gunboat", &"gunboat_trawler"],
	&"torpedo_boat": [&"torpedo_boat", &"torpedo_boat_verde"],
	&"destroyer": [&"destroyer", &"destroyer_akizuki"],
}
## Colore della polvere dove il terreno non è sabbia, per numero di quadro.
const DUST := {4: Color(0.78, 0.80, 0.80, 0.62), 5: Color(0.70, 0.57, 0.39, 0.68),
		7: Color(0.70, 0.57, 0.39, 0.68), 10: Color(0.70, 0.57, 0.39, 0.68)}
## Mezzi che alzano polvere e lasciano tracce: distanza dalle tracce al centro, coda del mezzo, larghezza della traccia.
const TREAD := {&"tank": Vector3(6.3, 10.0, 3.0), &"truck": Vector3(5.2, 10.5, 1.6)}
## Dove nascono i fari (distanza davanti al centro).
const LAMPS := {&"tank": 10.0, &"truck": 10.5, &"loco": 12.0}
const HULL_SHADOW := Vector2(2.4, 3.0)
const TURRET_SHADOW := Vector2(1.4, 1.8)
## Di notte mezzi e navi stanno nell'ombra: li segnano la luna, i fari e gli spari.
const DARK := Color(0.66, 0.70, 0.82)
const RECOIL := 1.5
## Quanti soldati girano attorno a un mezzo dei primi quadri, quando si combatte ancora contro uomini.
const CREW := {&"flak": 3, &"tank": 2}
const RECOIL_TIME := 0.2
const TRACK_STEP := 3.4
const DUST_STEP := 4.0

## Suffisso della mimetica dei carri in questo quadro.
static var _beam: ImageTexture
static var _beam_material: CanvasItemMaterial

var enemy: Enemy
var _turrets: Array[Sprite2D] = []
var _crew: Array[Sprite2D] = []
var _turret_at: Array[Vector2] = []
var _turret_shadows: Array[Sprite2D] = []
var _under: Sprite2D
var _wake: ShipWake
var _ground: GroundUnder
var _hull: SpriteLibrary.Entry
var _lamps: Sprite2D
var _stack: VfxEmitter
var _kick := 0.0
var _shot := Vector2i.ZERO
var _last := Vector2(NAN, NAN)
var _track_run := 0.0
var _dust_run := 0.0
var _walked := 0.0
var _chain: BodyChain
var _t := 0.0


## Il disegno di questo nemico: stabile, viene solo dal suo numero.
static func look_of(e: Enemy) -> StringName:
	if not LOOKS.has(e.id):
		return e.id
	var list: Array = LOOKS[e.id]
	# vagoni e navi hanno spesso numeri a due a due: si divide, così i vicini sono diversi
	return list[(e.uid if e.id == &"truck" else e.uid >> 1) % list.size()]


## Il relitto che corrisponde al disegno (vuoto se non ne lascia).
static func wreck_of(e: Enemy) -> StringName:
	var id: StringName = StringName("%s_dead" % look_of(e)) if LOOKS.has(e.id) else WRECK.get(e.id, StringName(e.id + "_dead"))
	return id if SpriteLibrary.has(id) else &""


func setup(e: Enemy, manned := false) -> GroundView:
	enemy = e
	_hull = SpriteLibrary.get_entry(BASE.get(e.id, look_of(e)))
	if LAMPS.has(e.id):
		_add_lamps(LAMPS[e.id])
	sprite = make_sprite(_hull, self)
	sprite.material = surface_material()
	if TURRET.has(e.id):
		_add_turret(TURRET[e.id], _hull.point("pivot"))
	elif _hull.info.has("turrets"):
		var gun := StringName(_hull.info.get("turret", "small_turret"))
		for p in _hull.points("turrets"):
			_add_turret(gun, Vector2(p.x, p.y))
	elif e.id == &"submarine":
		_under = make_sprite(SpriteLibrary.get_entry(&"submarine_under"), self, false)
	rig = Rig.build(_hull, self, sprite, surface_material())
	if manned and CREW.has(e.id):
		var man := SpriteLibrary.get_entry(&"soldier")
		for i in CREW[e.id]:
			var s := make_sprite(man, self, false)
			s.material = surface_material()
			s.scale *= 1.3
			_crew.append(s)
	if ShipWake.HULL.has(e.id):
		_wake = ShipWake.new().setup(e.id, 34.0)
		add_child(_wake)
	return self


func _add_turret(id: StringName, at: Vector2) -> void:
	var entry := SpriteLibrary.get_entry(id)
	# l'ombra della torretta cade sullo scafo: sopra di lui, sotto tutte le torrette
	var s := make_sprite(entry, self, false)
	s.material = shadow_material()
	move_child(s, sprite.get_index() + 1 + _turret_shadows.size())
	_turret_shadows.append(s)
	var t := make_sprite(entry, self)
	t.material = surface_material()
	t.position = at
	_turrets.append(t)
	_turret_at.append(at)


func _add_lamps(ahead: float) -> void:
	if _beam == null:
		_beam = _make_beam()
		_beam_material = CanvasItemMaterial.new()
		_beam_material.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_lamps = Sprite2D.new()
	_lamps.texture = _beam
	_lamps.material = _beam_material
	_lamps.centered = false
	_lamps.offset = Vector2(-_beam.get_width() / 2.0, -_beam.get_height())
	_lamps.position = Vector2(0.0, -ahead + 2.0)
	_lamps.scale = Vector2.ONE * 0.58
	_lamps.visible = false
	add_child(_lamps)


## Due fasci che si aprono dal muso e sfumano: il vertice è in basso al centro. Calcolata una volta sola.
static func _make_beam() -> ImageTexture:
	var w := 72
	var h := 96
	var img := Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	for y in h:
		var far := (h - 0.5 - y) / h
		for x in w:
			var a := 0.0
			var lamp := 0.0
			for side: float in [-1.0, 1.0]:
				var dx := x + 0.5 - w / 2.0 - side * (7.0 + far * 7.0)
				var half := 4.0 + far * 22.0
				var across := clampf(1.0 - absf(dx) / half, 0.0, 1.0)
				a += across * across * pow(maxf(0.0, 1.0 - far), 1.4) * smoothstep(0.0, 0.08, far)
				lamp += clampf(1.0 - Vector2(x + 0.5 - w / 2.0 - side * 7.0, y + 0.5 - h + 4.0).length() / 4.0, 0.0, 1.0)
			img.set_pixel(x, y, Color(1.0, 0.86, 0.58, clampf(a * 0.8 + lamp, 0.0, 1.0)))
	return ImageTexture.create_from_image(img)


## La canna rincula e torna al suo posto.
func recoil() -> void:
	_kick = 1.0


func update() -> void:
	var dt := get_process_delta_time() * Vfx.time_scale
	_t += dt
	position = Vector2(enemy.x, enemy.y)
	rotation = enemy.dir + PI / 2.0
	if enemy.id == &"gunboat" or enemy.id == &"torpedo_boat":
		# le navi piccole non stanno mai ferme sull'acqua
		rotation += sin(_t * 1.6 + enemy.uid * 1.7) * deg_to_rad(1.0)
		scale = Vector2.ONE * (1.0 + 0.01 * sin(_t * 2.3 + enemy.uid))
	_update_turrets(dt)
	_walk_crew()
	if enemy.id == &"serpent":
		_dive()
	if _under != null:
		sprite.modulate.a = enemy.rise
		_under.modulate.a = 1.0 - enemy.rise * 0.8
		if _wake != null:
			_wake.set_strength(enemy.rise)
	if _wake == null:
		_update_ground()
	if rig != null:
		rig.update(dt, 0.0, rotation, enemy.aim, _walked, _kick, enemy.charge)
	var dark := night()
	modulate = Color.WHITE.lerp(DARK, dark)
	surface_material()
	if _lamps != null:
		_lamps.visible = dark > 0.01
		_lamps.modulate.a = dark * 0.8
	if _stack == null and enemy.id == &"loco" and enemy.y > -20.0 and Vfx.is_bound():
		var p := _hull.point("smoke")
		_stack = Vfx.attach(&"smoke_light", self, p, 0.85)


## I soldati girano attorno alla piazzola, o camminano ai lati del carro: corrono, si voltano dove vanno.
func _walk_crew() -> void:
	for i in _crew.size():
		var s := _crew[i]
		var way := 1.0 if (enemy.uid + i) % 2 == 0 else -1.0
		var at: Vector2
		var ahead: Vector2
		if enemy.id == &"flak":
			var a := enemy.uid * 1.3 + i * TAU / _crew.size() + _t * (0.8 + 0.2 * i) * way
			var far := 20.0 + 3.0 * sin(_t * 1.7 + i * 2.0)
			at = Vector2.from_angle(a) * far
			ahead = Vector2.from_angle(a + way * PI / 2.0)
		else:
			var side := 1.0 if i % 2 == 0 else -1.0
			var along := sin(_t * 1.1 + i * 2.4 + enemy.uid) * 9.0
			at = Vector2(side * 18.0, along).rotated(rotation)
			ahead = Vector2(0.0, signf(cos(_t * 1.1 + i * 2.4 + enemy.uid))).rotated(rotation)
		# il nodo è girato col mezzo: i soldati restano dritti sul terreno
		s.position = at.rotated(-rotation)
		s.rotation = ahead.angle() + PI / 2.0 - rotation + sin(_t * 13.0 + i) * 0.14


## Un serpente nuota a pelo d'acqua e si immerge: il corpo segue la testa.
func _dive() -> void:
	if _chain == null:
		_chain = BodyChain.new().setup(enemy.id, self)
	_chain.follow(enemy, enemy.rise)
	sprite.modulate.a = lerpf(0.16, 1.0, enemy.rise)
	for p in rig.pieces:
		p.node.modulate.a = lerpf(0.1, 1.0, enemy.rise)
	if _wake != null:
		_wake.set_strength(enemy.rise)


func _update_turrets(dt: float) -> void:
	# ogni colpo cambia il conto delle salve (carri, navi) o della raffica (contraerea)
	var shot := Vector2i(enemy.volley, enemy.burst)
	if shot != _shot:
		_shot = shot
		recoil()
	var back := RECOIL * smoothstep(0.0, 1.0, _kick)
	_kick = maxf(0.0, _kick - dt / RECOIL_TIME)
	for i in _turrets.size():
		var t := _turrets[i]
		t.rotation = enemy.aim + PI / 2.0 - rotation
		t.position = _turret_at[i] + Vector2(0.0, back).rotated(t.rotation)
		_turret_shadows[i].rotation = t.rotation
		_turret_shadows[i].position = t.position + TURRET_SHADOW.rotated(-rotation)


## Ombra a terra, tracce e polvere, tutte nello strato sotto i mezzi.
func _update_ground() -> void:
	if _ground == null:
		_ground = GroundUnder.of(get_parent())
		shadow = make_sprite(_hull, _ground, false)
		shadow.material = shadow_material()
		if rig != null:
			rig.shade(shadow)
	_ground.scroll = enemy.wy + enemy.y - K.H
	shadow.position = position + HULL_SHADOW
	shadow.rotation = rotation
	var at := Vector2(enemy.x, enemy.wy)
	var moved := 0.0 if is_nan(_last.x) else at.distance_to(_last)
	_last = at
	_walked += moved
	if not TREAD.has(enemy.id) or moved <= 0.0 or enemy.y < -20.0:
		return
	var tread: Vector3 = TREAD[enemy.id]
	var ahead := Vector2.from_angle(enemy.dir)
	var rear := position - ahead * tread.y
	_track_run += moved
	if _track_run >= TRACK_STEP:
		_track_run -= TRACK_STEP
		for side: float in [-1.0, 1.0]:
			_ground.track(rear + ahead.orthogonal() * side * tread.x, enemy.dir, Vector2(tread.z, TRACK_STEP + 0.3))
	_dust_run += moved
	if _dust_run >= DUST_STEP:
		_dust_run -= DUST_STEP
		var dust: Color = DUST.get(Game.sim.stage.number, Color(0.82, 0.71, 0.52, 0.7))
		dust.a *= 1.0 - 0.4 * night()
		_ground.puff(rear - ahead * 2.0 + ahead.orthogonal() * randf_range(-tread.x, tread.x), tread.x * 1.7, dust)


func flash() -> void:
	super()
	for t in _turrets:
		Vfx.hit_flash(t)


func remove() -> void:
	if _stack != null:
		_stack.stop()
	if _chain != null:
		_chain.queue_free()
	super()
