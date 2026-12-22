class_name BossView
extends Node2D
## Un boss: scafo o grandi aerei, parti che si rompono, fumo e fiamme che crescono con i danni.

## Aspetto di base di ogni tipo; il quadro può sceglierne un altro (StageData.boss_look).
const LOOKS := {&"carrier": &"carrier", &"dread": &"battleship", &"reapers": &"reaper_ace", &"nightwing": &"nightwing"}

var boss: Boss
var _look: StringName
var _hull: Sprite2D
var _entry: SpriteLibrary.Entry
var _shadow_layer: Node2D
var _turrets: Array[Sprite2D] = []
var _planes: Array[AircraftView] = []
var _fires: Array[VfxEmitter] = []
var _was_flashing := false


static func look_of(type: StringName, look: StringName) -> StringName:
	return look if look != &"" else LOOKS[type]


## Immagini che servono a un boss, per averle pronte prima che arrivi.
static func sprites(type: StringName, look: StringName) -> Array[StringName]:
	var id := look_of(type, look)
	match type:
		&"reapers":
			return [id]
		&"nightwing":
			return [id, &"nightwing_engine_dead"]
	return [id, StringName(id + "_damaged"), &"boss_turret", &"boss_turret_dead"]


func setup(b: Boss, shadow_layer: Node2D) -> BossView:
	boss = b
	_look = look_of(b.type, b.look)
	_shadow_layer = shadow_layer
	match b.type:
		&"reapers":
			for p in b.parts:
				_add_plane(_look, 1.3)
		&"nightwing":
			_add_plane(_look, 1.8)
		_:
			_entry = SpriteLibrary.get_entry(_look)
			_hull = ActorView.make_sprite(_entry, self)
			var turret := SpriteLibrary.get_entry(&"boss_turret")
			for p in b.parts:
				var t := ActorView.make_sprite(turret, self)
				t.position = Vector2(p.ox, p.oy)
				t.scale *= p.r / 13.0
				_turrets.append(t)
			add_child(ShipWake.new().setup(_look, 62.0))
	return self


func _add_plane(id: StringName, altitude: float) -> void:
	var v := AircraftView.new().setup(id, _shadow_layer, altitude)
	add_child(v)
	_planes.append(v)


func update(delta: float) -> void:
	if _hull != null:
		position = Vector2(boss.x, boss.y)
		for i in _turrets.size():
			if boss.parts[i].alive:
				_turrets[i].rotation = boss.parts[i].aim + PI / 2.0
	elif boss.type == &"nightwing":
		_planes[0].place(Vector2(boss.x, boss.y), PI, -cos(boss.t * 0.3) * 9.0, delta)
	else:
		for i in _planes.size():
			var p := boss.parts[i]
			if p.alive:     # un asso caduto non ha più la sua sagoma
				_planes[i].place(Vector2(p.x, p.y), PI + p.tilt, -p.tilt * 130.0, delta)
	_show_hits()
	var worn := 1.0 - clampf(boss.hp / boss.max_hp, 0.0, 1.0)
	if _hull != null:
		_hull.set_instance_shader_parameter(&"damage", clampf(worn * 0.7, 0.0, 0.7))
	elif boss.type == &"nightwing":
		_planes[0].sprite.set_instance_shader_parameter(&"damage", clampf(worn * 0.7, 0.0, 0.7))
	else:
		for i in _planes.size():
			var p := boss.parts[i]
			if p.alive:
				_planes[i].show_damage(p.hp / p.max_hp, 34.0)


func _show_hits() -> void:
	var on := boss.flash > 0.0
	if _hull != null:
		# Su uno scafo intero il lampo pieno abbaglierebbe: basta un accenno.
		_hull.set_instance_shader_parameter(&"hit_flash", 0.16 if on else 0.0)
	elif on and not _was_flashing and boss.type == &"nightwing":
		_planes[0].flash()
	_was_flashing = on
	for i in boss.parts.size():
		if boss.parts[i].flash > 0.0 and boss.parts[i].alive:
			if i < _turrets.size():
				Vfx.hit_flash(_turrets[i])
			elif boss.type == &"reapers":
				_planes[i].flash()


## Scafo squarciato: si cambia immagine e si accendono gli incendi.
func enrage() -> void:
	if _hull == null:
		return
	var hurt := SpriteLibrary.get_entry(StringName(_look + "_damaged"))
	_hull.texture = hurt.texture
	for p in hurt.points("fires"):
		_burn(self, Vector2(p.x, p.y), 1.5)


## L'aereo di un asso, null se il boss è un pezzo solo.
func wingman(p: Boss.Part) -> AircraftView:
	return _planes[boss.parts.find(p)] if boss.type == &"reapers" else null


func break_part(p: Boss.Part) -> void:
	var i := boss.parts.find(p)
	if i < _turrets.size():
		_turrets[i].texture = SpriteLibrary.get_entry(&"boss_turret_dead").texture
		_burn(self, Vector2(p.ox, p.oy), 0.9)
	elif boss.type == &"nightwing":
		_break_engine(p)
	elif i < _planes.size():
		_planes[i].remove()
		_planes[i].visible = false


## Gondola bruciata sul motore colpito e la sua elica ferma. L'aereo è girato di 180 gradi: x e y si invertono.
func _break_engine(p: Boss.Part) -> void:
	var plane := _planes[0]
	var at := Vector2(-p.ox, -p.oy)
	var dead := ActorView.make_sprite(SpriteLibrary.get_entry(&"nightwing_engine_dead"), plane, false)
	dead.position = at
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


func remove() -> void:
	for e in _fires:
		e.stop()
	for v in _planes:
		if is_instance_valid(v) and v.visible:
			v.remove()
	queue_free()
