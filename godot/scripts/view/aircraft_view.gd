class_name AircraftView
extends ActorView
## Un aereo visto dall'alto: fotogrammi di rollio, eliche che girano, ombra lontana sul terreno.

const SHADOW_OFFSET := Vector2(15.0, 24.0)
const PROP_FPS := 24.0
## I nemici più piccoli arrivano a sciami: i loro pezzi non fanno ombra.
const RIG_SHADE_FROM := 40.0
## Fino a questa misura un aereo si disegna con i suoi simili (join), e a che piano dello strato: sotto c'è posto per i pezzi più bassi.
const SWARM_UP_TO := 64.0
const SWARM_Z := 8
## Fiammata di uno scarico, che si vede solo di notte: larghezza e lunghezza per un caccia di 32 unità.
const FLAME := Vector2(4.2, 10.0)
const FLAME_COLOR := Color(1.0, 0.52, 0.20)
## Chi vola senza elica ha un getto sempre acceso: nel manifest `jet`, con il colore in `flame`.
const JET := Vector2(8.0, 22.0)

static var _glow: GradientTexture2D
static var _glow_material: CanvasItemMaterial

var entry: SpriteLibrary.Entry
## I materiali della vernice per foglio ("", "roll", "debris"): vuoto per chi vola con i colori di fabbrica.
var paint: Dictionary = {}
var _props: Array[Sprite2D] = []
var _prop_points: Array[Vector3] = []
var _flames: Array[Sprite2D] = []
var _jet := false
var _altitude := 1.0
## Quanto è uscito dal mare, da 0 a 1: chi risale è piccolo, scuro e senza ombra.
var _rise := 1.0
var _torn := false
var _grouped := false
var _clock := randf()


func setup(id: StringName, shadow_layer: Node2D, altitude := 1.0) -> AircraftView:
	entry = SpriteLibrary.get_entry(id)
	damage_fx = [&"engine_smoke", &"engine_fire"]
	_altitude = altitude
	add_shadow(entry, shadow_layer)
	shadow.scale *= 0.9
	sprite = make_sprite(entry, self)
	_prop_points = entry.points("props")
	_jet = entry.info.get("jet", false)
	var disc := SpriteLibrary.get_entry(StringName(entry.info.get("prop_sprite", "prop_us")))
	for i in _prop_points.size():
		var p := make_sprite(disc, self, false)
		p.scale = Vector2.ONE * disc.scale * float(entry.info.props[i].d) / float(disc.info.d)
		_props.append(p)
	rig = Rig.build(entry, self, sprite, fx_material())
	if rig != null and entry.size.x >= RIG_SHADE_FROM:
		rig.shade(shadow)
	return self


## Entra nella formazione di `layer`. Gli aerei piccoli arrivano a sciami: i corpi uguali si disegnano tutti insieme, poi le eliche e i
## pezzi. Volano sopra ai grandi, che restano interi: le loro eliche altrimenti spunterebbero da sotto a chi li copre.
func join(layer: Node2D) -> void:
	ActorView.line_up(self, layer, entry.texture)
	if entry.size.x > SWARM_UP_TO:
		return
	z_index = SWARM_Z
	for p in _props:
		p.z_index = 1
	if rig != null:
		rig.rank(sprite)
	_grouped = true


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
	_update_flames(tilt)
	if rig != null:
		rig.update(delta, tilt, angle)
	shadow.position = at + SHADOW_OFFSET * _altitude
	shadow.rotation = angle
	shadow.frame = f


## Chi risale dal mare cresce fino alla sua misura mentre prende il colore pieno.
func surface(rise: float) -> void:
	if rise == _rise:
		return
	_rise = rise
	scale = Vector2.ONE * lerpf(0.5, 1.0, rise)
	modulate = Color(0.45, 0.62, 0.5, 0.35).lerp(Color.WHITE, rise)
	shadow.visible = rise >= 1.0


## Di notte gli scarichi dei motori si vedono: una lingua di fuoco corta che trema. I getti si vedono sempre.
func _update_flames(tilt: float) -> void:
	var dark := 1.0 if _jet else ActorView.night()
	if dark <= 0.01 and _flames.is_empty():
		return
	var points := entry.points("exhausts")
	if _flames.is_empty():
		for q in points:
			_flames.append(_make_flame())
			_flames[-1].z_index = 3 if _grouped else 0
	for i in _flames.size():
		var q := points[i]
		var f := _flames[i]
		var k := 0.75 + 0.25 * sin(_clock * 47.0 + i * 2.1) * sin(_clock * 31.0 + i)
		f.position = Vector2(q.x * cos(tilt) + q.z * sin(tilt), q.y)
		f.scale = (JET if _jet else FLAME) * clampf(entry.size.x / 40.0, 0.8, 2.6) * Vector2(1.0, 0.7 + 0.5 * k) / _glow.get_width()
		f.modulate.a = dark * k


static func _make_glow() -> void:
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0, 0.25, 1.0])
	ramp.colors = PackedColorArray([Color(1.0, 0.95, 0.85), Color(1.0, 0.8, 0.6, 0.7), Color(1.0, 0.6, 0.4, 0.0)])
	_glow = GradientTexture2D.new()
	_glow.gradient = ramp
	_glow.fill = GradientTexture2D.FILL_RADIAL
	_glow.fill_from = Vector2(0.5, 0.5)
	_glow.fill_to = Vector2(1.0, 0.5)
	_glow.width = 32
	_glow.height = 32
	_glow_material = CanvasItemMaterial.new()
	_glow_material.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD


func _make_flame() -> Sprite2D:
	if _glow == null:
		_make_glow()
	var f := Sprite2D.new()
	f.texture = _glow
	f.material = _glow_material
	f.offset = Vector2(0.0, _glow.get_height() * 0.38)
	f.modulate = Color(entry.info.get("flame", FLAME_COLOR))
	add_child(f)
	return f


## I mezzi grandi hanno un foglio apposta per quando sono malconci: squarci, motori bruciati, insegne annerite.
func show_damage(health: float, reach: float) -> void:
	super(health, reach)
	if health < 0.45:
		tear()


## Passa al foglio squarciato, se c'è.
func tear() -> void:
	if _torn:
		return
	_torn = true
	var hurt := SpriteLibrary.sheet(entry, "damaged")
	if hurt != null:
		sprite.texture = hurt


## Punto dell'aereo (canne, scarichi, punte delle ali) nello spazio del campo.
func point(p: Vector3) -> Vector2:
	var tilt := deg_to_rad(entry.roll[sprite.frame])
	return position + Vector2(p.x * cos(tilt) + p.z * sin(tilt), p.y).rotated(rotation)


## Spegne l'elica di un motore distrutto e la fiamma del suo scarico.
func stop_propeller(i: int) -> void:
	if i >= _props.size():
		return
	_props[i].visible = false
	for f in _flames:
		if absf(f.position.x - _props[i].position.x) < 8.0:
			f.visible = false
