class_name VfxAmbient
extends CanvasLayer
## Effetti ambientali a schermo: pioggia, neve, cenere, braci, spore, spruzzi, polvere.
## Qui servono migliaia di particelle continue con turbolenza: è il lavoro giusto per GPUParticles2D.
## In qualità bassa lo stesso effetto passa a CPUParticles2D, con meno particelle.

## Misure pensate per uno schermo alto 1280. size = larghezza e lunghezza in pixel; streak = goccia allungata.
const KINDS: Dictionary[StringName, Dictionary] = {
	&"rain": {amount = 520, life = 0.60, size = Vector2(2.2, 46.0), dir = Vector2(-0.20, 1.0), speed = Vector2(1500, 2000), color = Color(0.80, 0.90, 1.0, 0.42), streak = true},
	&"storm": {amount = 850, life = 0.50, size = Vector2(2.6, 74.0), dir = Vector2(-0.50, 1.0), speed = Vector2(2100, 2800), color = Color(0.82, 0.91, 1.0, 0.46), streak = true},
	&"ash": {amount = 150, life = 6.0, size = Vector2(5.0, 12.0), dir = Vector2(0.35, 1.0), speed = Vector2(60, 170), color = Color(0.13, 0.12, 0.12, 0.85), turbulence = 1.6},
	&"embers": {amount = 120, life = 3.4, size = Vector2(4.0, 10.0), dir = Vector2(0.4, 1.0), speed = Vector2(90, 260), color = Color(1.0, 0.42, 0.09, 1.0), turbulence = 3.2, add = true},
	&"spray": {amount = 150, life = 1.1, size = Vector2(10.0, 46.0), dir = Vector2(-0.8, 1.0), speed = Vector2(420, 800), color = Color(0.90, 0.97, 1.0, 0.26), turbulence = 2.0},
	&"dust": {amount = 110, life = 4.5, size = Vector2(24.0, 120.0), dir = Vector2(1.0, 0.45), speed = Vector2(90, 260), color = Color(0.80, 0.69, 0.50, 0.20), turbulence = 2.2},
	&"spores": {amount = 110, life = 6.5, size = Vector2(4.0, 11.0), dir = Vector2(0.55, 1.0), speed = Vector2(35, 120), color = Color(0.62, 0.92, 0.66, 0.50), turbulence = 2.8, add = true},
	&"snow": {amount = 190, life = 5.0, size = Vector2(4.0, 10.0), dir = Vector2(0.30, 1.0), speed = Vector2(110, 250), color = Color(0.97, 0.99, 1.0, 0.80), turbulence = 1.8},
}

var current: StringName = &""

var _node: Node2D
var _quality: int = 2
var _dot: GradientTexture2D


func set_kind(kind: StringName, quality: int) -> void:
	if kind == current and quality == _quality and (_node != null or kind == &""):
		return
	current = kind
	_quality = quality
	if _node:
		_node.queue_free()
		_node = null
	if kind == &"":
		return
	if not KINDS.has(kind):
		push_error("Effetto ambientale sconosciuto: %s" % kind)
		current = &""
		return
	_node = _build(KINDS[kind], quality)
	add_child(_node)


## Tempeste e polvere usano gli stessi shader di pioggia e cenere: il capofila di ogni tipo, per prepararlo una volta sola.
static func shaders_of(kind: StringName) -> StringName:
	if KINDS[kind].get("streak", false):
		return &"rain"
	return &"embers" if KINDS[kind].get("add", false) else &"ash"


func sample(kind: StringName, quality: int) -> Node2D:
	var node := _build(KINDS[kind], quality)
	node.set(&"amount", 1)
	node.set(&"preprocess", 0.0)
	node.position = Vector2.ZERO
	return node


func _build(k: Dictionary, quality: int) -> Node2D:
	var view: Vector2 = get_viewport().get_visible_rect().size
	var ratio: float = view.y / 1280.0
	var streak: bool = k.get("streak", false)
	var dir: Vector2 = (k.dir as Vector2).normalized()
	var travel: Vector2 = dir * (k.speed as Vector2).y * ratio * k.life
	var g := GPUParticles2D.new()
	g.amount = maxi(8, int(k.amount * [0.3, 0.55, 1.0, 1.4][quality]))
	g.lifetime = k.life
	g.preprocess = k.life
	g.visibility_rect = Rect2(-view * 2.0, view * 4.0)
	# Si nasce anche fuori campo, controvento: ai bordi non resta mai un vuoto.
	g.position = view * 0.5 - travel * 0.5
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	m.emission_box_extents = Vector3((view.x + absf(travel.x)) * 0.5, (view.y + absf(travel.y)) * 0.5, 1.0)
	m.direction = Vector3(dir.x, dir.y, 0.0)
	m.spread = 2.0 if streak else 25.0
	m.initial_velocity_min = k.speed.x * ratio
	m.initial_velocity_max = k.speed.y * ratio
	m.gravity = Vector3.ZERO
	m.particle_flag_disable_z = true
	m.particle_flag_align_y = streak
	m.color = k.color
	# Dissolvenza come gradiente e non come alpha_curve, che CPUParticles2D non ha.
	var fade := GradientTexture1D.new()
	fade.gradient = Gradient.new()
	fade.gradient.offsets = PackedFloat32Array([0.0, 0.15, 0.75, 1.0])
	fade.gradient.colors = PackedColorArray([Color(1, 1, 1, 0), Color.WHITE, Color.WHITE, Color(1, 1, 1, 0)])
	m.color_ramp = fade
	if streak:
		g.texture = _streak_texture(k.size * ratio)
		m.scale_min = 0.6
		m.scale_max = 1.0
	else:
		g.texture = _dot_texture()
		m.scale_min = k.size.x * ratio / _dot.width
		m.scale_max = k.size.y * ratio / _dot.width
	if k.has("turbulence") and quality > 0:
		m.turbulence_enabled = true
		m.turbulence_noise_strength = k.turbulence
		m.turbulence_noise_scale = 3.0
		m.turbulence_influence_min = 0.04
		m.turbulence_influence_max = 0.12
	g.process_material = m
	var mat := CanvasItemMaterial.new()
	mat.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	if k.get("add", false):
		mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	g.material = mat
	if quality > 0:
		return g
	var c := CPUParticles2D.new()
	c.convert_from_particles(g)
	c.material = mat
	c.position = g.position
	g.free()
	return c


func _dot_texture() -> GradientTexture2D:
	if _dot == null:
		_dot = GradientTexture2D.new()
		_dot.width = 64
		_dot.height = 64
		_dot.fill = GradientTexture2D.FILL_RADIAL
		_dot.fill_from = Vector2(0.5, 0.5)
		_dot.fill_to = Vector2(1.0, 0.5)
		_dot.gradient = Gradient.new()
		_dot.gradient.offsets = PackedFloat32Array([0.0, 0.3, 1.0])
		_dot.gradient.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0.6), Color(1, 1, 1, 0)])
	return _dot


static func _streak_texture(size: Vector2) -> GradientTexture2D:
	var t := GradientTexture2D.new()
	t.width = maxi(1, roundi(size.x))
	t.height = maxi(4, roundi(size.y))
	t.fill_from = Vector2(0, 0)
	t.fill_to = Vector2(0, 1)
	t.gradient = Gradient.new()
	t.gradient.offsets = PackedFloat32Array([0.0, 0.8, 1.0])
	t.gradient.colors = PackedColorArray([Color(1, 1, 1, 0), Color.WHITE, Color(1, 1, 1, 0.2)])
	return t
