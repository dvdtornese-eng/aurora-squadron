class_name AircraftView
extends ActorView
## Un aereo visto dall'alto: fotogrammi di rollio, eliche che girano, ombra lontana sul terreno.

const SHADOW_OFFSET := Vector2(15.0, 24.0)
const PROP_FPS := 24.0

var entry: SpriteLibrary.Entry
var _props: Array[Sprite2D] = []
var _prop_points: Array[Vector3] = []
var _altitude := 1.0
var _torn := false
var _clock := randf()


func setup(id: StringName, shadow_layer: Node2D, altitude := 1.0) -> AircraftView:
	entry = SpriteLibrary.get_entry(id)
	damage_fx = [&"engine_smoke", &"engine_fire"]
	_altitude = altitude
	add_shadow(entry, shadow_layer)
	shadow.scale *= 0.9
	sprite = make_sprite(entry, self)
	_prop_points = entry.points("props")
	var disc := SpriteLibrary.get_entry(StringName(entry.info.get("prop_sprite", "prop_jp")))
	for i in _prop_points.size():
		var p := make_sprite(disc, self, false)
		p.scale = Vector2.ONE * disc.scale * float(entry.info.props[i].d) / float(disc.info.d)
		_props.append(p)
	return self


## `angle` è la rotazione del nodo (0 = muso in alto); `roll` i gradi di inclinazione, positivi a destra.
func place(at: Vector2, angle: float, roll: float, delta: float) -> void:
	position = at
	rotation = angle
	_clock += delta
	var f := entry.level
	for i in entry.roll.size():
		if absf(entry.roll[i] - roll) < absf(entry.roll[f] - roll):
			f = i
	sprite.frame = f
	var tilt := deg_to_rad(entry.roll[f])
	for i in _props.size():
		var q := _prop_points[i]
		_props[i].position = Vector2(q.x * cos(tilt) + q.z * sin(tilt), q.y)
		_props[i].frame = int(_clock * PROP_FPS + i * 2) % _props[i].hframes
	shadow.position = at + SHADOW_OFFSET * _altitude
	shadow.rotation = angle
	shadow.frame = f


## I mezzi grandi hanno un foglio apposta per quando sono malconci: squarci, motori bruciati, insegne annerite.
func show_damage(health: float, reach: float) -> void:
	super(health, reach)
	if health < 0.45 and not _torn:
		_torn = true
		var hurt := SpriteLibrary.sheet(entry, "damaged")
		if hurt != null:
			sprite.texture = hurt


## Punto dell'aereo (canne, scarichi, punte delle ali) nello spazio del campo.
func point(p: Vector3) -> Vector2:
	var tilt := deg_to_rad(entry.roll[sprite.frame])
	return position + Vector2(p.x * cos(tilt) + p.z * sin(tilt), p.y).rotated(rotation)


## Spegne l'elica di un motore distrutto.
func stop_propeller(i: int) -> void:
	if i < _props.size():
		_props[i].visible = false
