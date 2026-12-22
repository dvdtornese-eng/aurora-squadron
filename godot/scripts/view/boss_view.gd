class_name BossView
extends Node2D
## Un boss: scafo o grandi aerei, parti che si rompono, fumo e fiamme che crescono con i danni.

## Aspetto di base di ogni tipo; il quadro può sceglierne un altro (StageData.boss_look).
const LOOKS := {&"carrier": &"carrier", &"dread": &"battleship", &"reapers": &"reaper_ace", &"nightwing": &"nightwing",
	&"hive": &"mother_rot", &"carrion": &"carrion_king"}
## I boss che sono un aereo solo, e che cosa copre una parte rotta (vuoto: solo fuoco).
const WHOLE := {&"nightwing": &"nightwing_engine_dead", &"hive": &"mother_rot_sac_dead", &"carrion": &""}
const SINK_TIME := 5.6
## Rinculo di una torretta che spara: quanto arretra e in quanto torna.
const RECOIL := 1.8
const RECOIL_TIME := 0.22

var boss: Boss
var _look: StringName
var _hull: Sprite2D
var _entry: SpriteLibrary.Entry
var _shadow_layer: Node2D
var _turrets: Array[Sprite2D] = []
var _planes: Array[AircraftView] = []
var _fires: Array[VfxEmitter] = []
var _wake: ShipWake
## Per ogni torretta: quanto mancava al colpo dopo e quanto rinculo resta (da 1 a 0).
var _reload := PackedFloat32Array()
var _kick := PackedFloat32Array()
var _lean := 0.0


## La vista giusta per questo boss.
static func make(b: Boss) -> BossView:
	return RigBossView.new() if RigBossView.fits(b.type, b.look) else BossView.new()


static func look_of(type: StringName, look: StringName) -> StringName:
	return look if look != &"" else LOOKS[type]


## Immagini che servono a un boss, per averle pronte prima che arrivi.
static func sprites(type: StringName, look: StringName) -> Array[StringName]:
	if RigBossView.fits(type, look):
		return RigBossView.images(type, look)
	var id := look_of(type, look)
	if type == &"reapers":
		return [id]
	if WHOLE.has(type):
		var parts: Array[StringName] = [id]
		if WHOLE[type] != &"":
			parts.append(WHOLE[type])
		return parts
	var turret := turret_of(id)
	return [id, StringName(id + "_damaged"), turret, dead_turret_of(turret)]


## La torretta di una nave, dal suo manifest.
static func turret_of(ship: StringName) -> StringName:
	var id := StringName(SpriteLibrary.info_of(ship).get("turret", "boss_turret"))
	return id if SpriteLibrary.has(id) else &"boss_turret"


static func dead_turret_of(turret: StringName) -> StringName:
	var id := StringName(turret + "_dead")
	return id if SpriteLibrary.has(id) else &"boss_turret_dead"


func setup(b: Boss, shadow_layer: Node2D) -> BossView:
	boss = b
	_look = look_of(b.type, b.look)
	_shadow_layer = shadow_layer
	match b.type:
		&"reapers":
			for p in b.parts:
				_add_plane(_look, 1.3)
		&"nightwing", &"hive", &"carrion":
			_add_plane(_look, 1.8)
		_:
			_entry = SpriteLibrary.get_entry(_look)
			_hull = ActorView.make_sprite(_entry, self)
			_hull.material = ActorView.surface_material()
			var turret := SpriteLibrary.get_entry(turret_of(_look))
			for p in b.parts:
				var t := ActorView.make_sprite(turret, self)
				t.material = ActorView.surface_material()
				t.position = Vector2(p.ox, p.oy)
				t.scale *= p.r / 13.0
				_turrets.append(t)
			_reload.resize(_turrets.size())
			_kick.resize(_turrets.size())
			_wake = ShipWake.new().setup(_look, 62.0)
			add_child(_wake)
	return self


func _add_plane(id: StringName, altitude: float) -> void:
	var v := AircraftView.new().setup(id, _shadow_layer, altitude)
	add_child(v)
	_planes.append(v)


func update(delta: float) -> void:
	if _hull != null:
		position = Vector2(boss.x, boss.y)
		for i in _turrets.size():
			var p := boss.parts[i]
			if p.alive:
				_turrets[i].rotation = p.aim + PI / 2.0
				_recoil(i, p, delta)
	elif boss.type == &"nightwing":
		_planes[0].place(Vector2(boss.x, boss.y), PI, -cos(boss.t * 0.3) * 9.0, delta)
	elif WHOLE.has(boss.type):      # si inclina da dove si sposta
		var side := (boss.x - _planes[0].position.x) / maxf(delta, 0.001)
		_lean = lerpf(_lean, clampf(-side * 0.35, -24.0, 24.0), 1.0 - exp(-delta * 5.0))
		_planes[0].place(Vector2(boss.x, boss.y), PI, _lean, delta)
	else:
		for i in _planes.size():
			var p := boss.parts[i]
			if p.alive:     # un asso caduto non ha più la sua sagoma
				_planes[i].place(Vector2(p.x, p.y), PI + p.tilt, -p.tilt * 130.0, delta)
	_show_hits()
	var worn := 1.0 - clampf(boss.hp / boss.max_hp, 0.0, 1.0)
	if _hull != null:
		_hull.set_instance_shader_parameter(&"damage", clampf(worn * 0.7, 0.0, 0.7))
	elif WHOLE.has(boss.type):
		_planes[0].sprite.set_instance_shader_parameter(&"damage", clampf(worn * 0.7, 0.0, 0.7))
	else:
		for i in _planes.size():
			var p := boss.parts[i]
			if p.alive:
				_planes[i].show_damage(p.hp / p.max_hp, 34.0)


## La ricarica della parte che risale di colpo vuol dire che ha appena sparato.
func _recoil(i: int, p: Boss.Part, delta: float) -> void:
	var left := 0.0
	for key in p.cooldowns:
		left = maxf(left, p.cooldowns[key])
	if _reload[i] > 0.0 and left > _reload[i] + 0.2:
		_kick[i] = 1.0
	_reload[i] = left
	_kick[i] = maxf(0.0, _kick[i] - delta / RECOIL_TIME)
	_turrets[i].position = Vector2(p.ox, p.oy) - Vector2.from_angle(p.aim) * _kick[i] * _kick[i] * RECOIL


func _show_hits() -> void:
	var on := boss.flash > 0.0
	var whole := _planes[0].sprite if WHOLE.has(boss.type) else _hull
	if whole != null:
		# Su un boss tutto d'un pezzo il lampo pieno abbaglierebbe e ne cancellerebbe la livrea: basta un accenno.
		whole.set_instance_shader_parameter(&"hit_flash", 0.16 if on else 0.0)
	for i in boss.parts.size():
		if boss.parts[i].flash > 0.0 and boss.parts[i].alive:
			if i < _turrets.size():
				Vfx.hit_flash(_turrets[i])
			elif boss.type == &"reapers":
				_planes[i].flash()


## Scafo o ali squarciati: si cambia immagine; sulle navi si accendono gli incendi.
func enrage() -> void:
	if WHOLE.has(boss.type):
		_planes[0].tear()
	if _hull == null:
		return
	var hurt := SpriteLibrary.get_entry(StringName(_look + "_damaged"))
	_hull.texture = hurt.texture
	for p in hurt.points("fires"):
		_burn(self, Vector2(p.x, p.y), 1.5)


## Su cosa scoppia il boss: lo scafo, il bombardiere o il primo asso ancora in volo.
func body() -> Node2D:
	if _hull != null:
		return _hull
	for v in _planes:
		if v.visible:
			return v
	return self


## L'aereo di un asso, null se il boss è un pezzo solo.
func wingman(p: Boss.Part) -> AircraftView:
	return _planes[boss.parts.find(p)] if boss.type == &"reapers" else null


func break_part(p: Boss.Part) -> void:
	var i := boss.parts.find(p)
	if i < _turrets.size():
		_turrets[i].texture = SpriteLibrary.get_entry(dead_turret_of(turret_of(_look))).texture
		_turrets[i].position = Vector2(p.ox, p.oy)
		_burn(self, Vector2(p.ox, p.oy), 0.9)
	elif WHOLE.has(boss.type):
		_break_engine(p)
	elif i < _planes.size():
		_planes[i].remove()
		_planes[i].visible = false


## Gondola bruciata sul motore colpito e la sua elica ferma, oppure una sacca scoppiata. L'aereo è girato di 180 gradi: la x si inverte.
## La posizione esatta la dà il manifest, perché il punto da colpire e il disegno non coincidono sempre.
func _break_engine(p: Boss.Part) -> void:
	var plane := _planes[0]
	var at := Vector2(-p.ox, -p.oy)
	for e in plane.entry.points("engines"):
		if absf(e.x + p.ox) < 6.0:
			at = Vector2(e.x, e.y)
	if WHOLE[boss.type] != &"":
		ActorView.make_sprite(SpriteLibrary.get_entry(WHOLE[boss.type]), plane, false).position = at
	var props := plane.entry.points("props")
	for i in props.size():
		if absf(props[i].x - at.x) < 6.0:
			plane.stop_propeller(i)
	_burn(plane, at, 1.6)


func _burn(on: Node2D, at: Vector2, size: float) -> void:
	for id: StringName in [&"fire", &"smoke_heavy"]:
		var e := Vfx.attach(id, on, at, size)
		if e != null:
			_fires.append(e)


## Il boss è distrutto: una nave diventa un relitto che si spezza e affonda nello strato `wrecks`,
## torrette comprese. Il bombardiere va in pezzi nello strato `falling`; gli assi sono già caduti uno per uno.
func sink(wrecks: WrecksLayer, falling: FallingLayer) -> void:
	if WHOLE.has(boss.type):
		falling.add(_planes[0], Vector2(0.0, 45.0), false)
	if _hull == null:
		remove()
		return
	var hurt := SpriteLibrary.get_entry(StringName(_look + "_damaged"))
	var ship := SinkingShip.new().setup(hurt, ShipWake.HULL[_look], SINK_TIME)
	ship.position = position
	var dead := SpriteLibrary.get_entry(dead_turret_of(turret_of(_look)))
	for i in _turrets.size():
		var p := boss.parts[i]
		ship.add_part(dead, Vector2(p.ox, p.oy), _turrets[i].rotation, _turrets[i].scale.x)
	ship.add_wake(_wake)
	wrecks.add_sinking(ship)
	remove()


func remove() -> void:
	for e in _fires:
		e.stop()
	for v in _planes:
		if is_instance_valid(v) and v.visible:
			v.remove()
	queue_free()
