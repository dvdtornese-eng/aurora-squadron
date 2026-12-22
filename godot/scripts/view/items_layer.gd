class_name ItemsLayer
extends Node2D
## Bonus, monete, razzi e bombe che cadono sugli alleati: oggetti piccoli e numerosi, disegnati insieme in un solo nodo.

const ICONS := {&"pow": &"power", &"shield": &"shield", &"med": &"med", &"bomb": &"bomb", &"msl": &"missile"}

var sim: Sim
var _glow: GradientTexture2D
## Un segnaposto per ogni razzo in volo: ci si aggancia la scia.
var _trails: Dictionary[Missile, Node2D] = {}


static func sprites() -> Array[StringName]:
	var ids: Array[StringName] = [&"coin", &"rocket"]
	ids.append_array(ICONS.values())
	return ids


func _ready() -> void:
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 0.55))
	g.set_color(1, Color(1, 1, 1, 0))
	_glow = GradientTexture2D.new()
	_glow.gradient = g
	_glow.fill = GradientTexture2D.FILL_RADIAL
	_glow.fill_from = Vector2(0.5, 0.5)
	_glow.fill_to = Vector2(1.0, 0.5)
	_glow.width = 64
	_glow.height = 64


func update() -> void:
	_sync_trails()
	queue_redraw()


func clear() -> void:
	for m in _trails:
		_trails[m].queue_free()
	_trails.clear()
	queue_redraw()


func _sync_trails() -> void:
	for m in sim.missiles:
		if not _trails.has(m):
			var n := Node2D.new()
			add_child(n)
			n.position = Vector2(m.x, m.y)
			Vfx.attach(&"rocket_trail", n, Vector2(0.0, 6.0 if m.mini else 9.0), 0.8 if m.mini else 1.2)
			_trails[m] = n
		_trails[m].position = Vector2(m.x, m.y)
		_trails[m].rotation = atan2(m.vy, m.vx) + PI / 2.0
	for m: Missile in _trails.keys():
		if m.done or not sim.missiles.has(m):
			_trails[m].queue_free()
			_trails.erase(m)


func _draw() -> void:
	if sim == null:
		return
	_draw_coins()
	for it in sim.pickups:
		_draw_pickup(it)
	var rocket := SpriteLibrary.get_entry(&"rocket")
	for m in sim.missiles:
		var k := 0.75 if m.mini else 1.15
		draw_set_transform(Vector2(m.x, m.y), atan2(m.vy, m.vx) + PI / 2.0, Vector2.ONE * k)
		draw_texture_rect(rocket.texture, Rect2(-rocket.size / 2.0, rocket.size), false)
	if sim.mission != null:
		for b in sim.mission.falling:
			_draw_falling(b, rocket)
	draw_set_transform(Vector2.ZERO)


## La bomba rimpicciolisce scendendo e il cerchio si stringe dove cadrà.
func _draw_falling(b: Mission.Falling, look: SpriteLibrary.Entry) -> void:
	var k := b.t / Mission.FALL_TIME
	draw_set_transform(Vector2.ZERO)
	draw_arc(Vector2(b.prey.x, b.prey.y) + b.offset, lerpf(20.0, 6.0, k), 0.0, TAU, 28, Color(BarsLayer.THREAT, 0.9), 1.4, true)
	draw_set_transform(b.at(), PI, Vector2.ONE * lerpf(1.7, 0.7, k))
	draw_texture_rect(look.texture, Rect2(-look.size / 2.0, look.size), false)


func _draw_coins() -> void:
	var coin := SpriteLibrary.get_entry(&"coin")
	var px := coin.texture.get_height()
	for c in sim.coins:
		if c.t > 5.0 and int(c.t * 10.0) % 2 == 1:
			continue
		var f := int((c.t + c.phase) * 14.0) % coin.frames
		draw_texture_rect_region(coin.texture, Rect2(c.x - 5.0, c.y - 5.0, 10.0, 10.0), Rect2(f * px, 0, px, px))


func _draw_pickup(it: Pickup) -> void:
	if not it.supply and it.t > 11.0 and int(it.t * 8.0) % 2 == 1:
		return
	var at := Vector2(it.x, it.y + sin(it.t * 3.0 + it.phase) * 3.0)
	var color: Color = K.ITEM_COLORS[it.kind]
	var pulse := 1.0 + sin(it.t * 7.0) * 0.07
	draw_texture_rect(_glow, Rect2(at - Vector2.ONE * 30.0 * pulse, Vector2.ONE * 60.0 * pulse), false, color)
	draw_arc(at, 15.5 * pulse, it.t * 2.0, it.t * 2.0 + PI * 1.3, 28, Color(color, 0.85), 1.1, true)
	var icon := SpriteLibrary.get_entry(ICONS[it.kind])
	draw_texture_rect(icon.texture, Rect2(at - Vector2.ONE * 13.0 * pulse, Vector2.ONE * 26.0 * pulse), false)
