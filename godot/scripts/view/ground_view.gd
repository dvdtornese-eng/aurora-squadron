class_name GroundView
extends ActorView
## Mezzi a terra, treni e navi: scafo, torrette che seguono il bersaglio, scia in mare, relitto quando esplodono.

const BASE := {&"tank": &"tank_hull", &"tank_heavy": &"tank_heavy_hull", &"flak": &"aa_base"}
const TURRET := {&"tank": &"tank_turret", &"tank_heavy": &"tank_heavy_turret", &"flak": &"aa_top"}
const WRECK := {&"tank": &"tank_dead", &"tank_heavy": &"tank_heavy_dead", &"truck": &"truck_dead", &"flak": &"aa_dead",
		&"loco": &"loco_dead", &"wagon": &"wagon_dead", &"flak_car": &"flak_car_dead",
		&"gunboat": &"gunboat_dead", &"torpedo_boat": &"torpedo_boat_dead", &"destroyer": &"destroyer_dead"}

var enemy: Enemy
var _turrets: Array[Sprite2D] = []
var _under: Sprite2D
var _wake: ShipWake


func setup(e: Enemy) -> GroundView:
	enemy = e
	var hull := SpriteLibrary.get_entry(BASE.get(e.id, e.id))
	sprite = make_sprite(hull, self)
	if TURRET.has(e.id):
		_add_turret(TURRET[e.id], hull.point("pivot"))
	elif e.id == &"gunboat" or e.id == &"destroyer":
		for p in hull.points("turrets"):
			_add_turret(&"small_turret", Vector2(p.x, p.y))
	elif e.id == &"submarine":
		_under = make_sprite(SpriteLibrary.get_entry(&"submarine_under"), self, false)
	if e.is_ship():
		_wake = ShipWake.new().setup(e.id, 34.0)
		add_child(_wake)
	return self


func _add_turret(id: StringName, at: Vector2) -> void:
	var t := make_sprite(SpriteLibrary.get_entry(id), self)
	t.position = at
	_turrets.append(t)


func update() -> void:
	position = Vector2(enemy.x, enemy.y)
	rotation = enemy.dir + PI / 2.0
	for t in _turrets:
		t.rotation = enemy.aim + PI / 2.0 - rotation
	if _under != null:
		sprite.modulate.a = enemy.rise
		_under.modulate.a = 1.0 - enemy.rise * 0.8
		if _wake != null:
			_wake.set_strength(enemy.rise)


func flash() -> void:
	super()
	for t in _turrets:
		Vfx.hit_flash(t)

