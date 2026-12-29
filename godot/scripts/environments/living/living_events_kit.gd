extends RefCounted
## La cassetta degli attrezzi degli eventi: chi fa quale evento, le immagini, gli strati di particelle già pronti e il giro
## di preparazione a schermo nero (ogni shader mai disegnato sarebbe uno scatto in volo).

const EVENTS := "res://assets/environments/events/"
const PORTAL := "res://shaders/environments/living_events_portal.gdshader"
const FUNNEL := "res://shaders/environments/living_events_funnel.gdshader"

static var _layers: Dictionary[StringName, VfxLayer] = {}
static var _glow: GradientTexture2D
static var _add: CanvasItemMaterial


static func make(kind: StringName) -> Node2D:
	match kind:
		&"whale": return LivingEvents.Sea.Whale.new()
		&"submarine": return LivingEvents.Sea.Submarine.new()
		&"wreck": return LivingEvents.Sea.Wreck.new()
		&"kraken": return LivingEvents.Sea.Kraken.new()
		&"birds": return LivingEvents.Air.Birds.new()
		&"storm": return LivingEvents.Air.Storm.new()
		&"twister": return LivingEvents.Air.Twister.new()
		&"searchlights": return LivingEvents.Air.Searchlights.new()
		&"fireworks": return LivingEvents.Air.Fireworks.new()
		&"eruption": return LivingEvents.Land.Eruption.new()
		&"avalanche": return LivingEvents.Land.Avalanche.new()
		&"geysers": return LivingEvents.Land.Geysers.new()
		&"collapse": return LivingEvents.Land.Collapse.new()
		&"meteors": return LivingEvents.Strange.Meteors.new()
		&"arcs": return LivingEvents.Strange.Arcs.new()
		&"portal": return LivingEvents.Strange.Portal.new()
		&"station": return LivingEvents.Strange.Station.new()
		&"lander": return LivingEvents.Strange.Lander.new()
	push_error("Evento sconosciuto: %s" % kind)
	return null


## Le immagini che ogni evento apre.
static func files(kind: StringName, place: StringName = &"") -> PackedStringArray:
	var rocks := "res://assets/enemies/rocks/"
	match kind:
		&"meteors": return [EVENTS + "crater.webp", rocks + ("rock_moon.webp" if place == &"moon" else "rock_space.webp")]
		&"station", &"portal": return [rocks + "rock_space.webp"]
		&"eruption", &"geysers": return [rocks + "rock_lava.webp"]
		&"avalanche": return [rocks + "rock_ice.webp"]
		&"whale": return [EVENTS + "whale.webp"]
		&"birds": return [EVENTS + "bird.webp"]
		&"submarine": return ["res://assets/enemies/sea/submarine.png", "res://assets/enemies/sea/submarine_under.png"]
		&"wreck": return ["res://assets/enemies/sea/destroyer_dead.png"]
		&"kraken": return ["res://assets/enemies/raiders/galleon.webp", "res://assets/enemies/raiders/tentacle_skin.webp",
				"res://assets/enemies/raiders/sucker.webp"]
	return []


## Carica le immagini e disegna una volta, invisibili o quasi, gli shader che serviranno. Si chiama a schermo nero. Il nodo che
## torna va tenuto per tutto il volo: finché c'è, immagini e shader restano in memoria.
static func prepare(env: LivingEvents, kinds: Array[StringName]) -> Node2D:
	var samples := Node2D.new()
	# sotto 0.007 Godot non disegna affatto, e allora non si preparerebbe niente
	samples.modulate.a = 0.01
	samples.position = Vector2(K.W * 0.5, env.sim.field_h * 0.5)
	for kind in kinds:
		for file in files(kind, env.place):
			var texture := load(file) as Texture2D
			var keep := Sprite2D.new()
			keep.texture = texture
			keep.scale = Vector2.ONE * 0.02
			samples.add_child(keep)
		if kind == &"portal" or kind == &"twister":
			var mat := ShaderMaterial.new()
			mat.shader = load(PORTAL if kind == &"portal" else FUNNEL)
			if kind == &"portal":
				var disc := Sprite2D.new()
				disc.texture = glow()
				disc.material = mat
				disc.scale = Vector2.ONE * 0.05
				samples.add_child(disc)
			else:
				var many := MultiMeshInstance2D.new()
				many.material = mat
				many.multimesh = slices(1)
				many.multimesh.set_instance_transform_2d(0, Transform2D(0.0, Vector2(2.0, 2.0), 0.0, Vector2.ZERO))
				many.multimesh.set_instance_custom_data(0, Color(0, 0, 1, 1))
				samples.add_child(many)
	var light := Sprite2D.new()      # la fusione a somma di bagliori, fulmini e riflettori
	light.texture = glow()
	light.material = additive()
	light.scale = Vector2.ONE * 0.05
	samples.add_child(light)
	env.add_child(samples)
	return samples


static func slices(count: int) -> MultiMesh:
	# un quadrato fatto a mano: il motore web è senza le forme pronte (`QuadMesh`)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = PackedVector2Array([Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)])
	arrays[Mesh.ARRAY_TEX_UV] = PackedVector2Array([Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0)])
	arrays[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2, 0, 2, 3])
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, Mesh.ARRAY_FLAG_USE_2D_VERTICES)
	var out := MultiMesh.new()
	out.transform_format = MultiMesh.TRANSFORM_2D
	out.use_custom_data = true
	out.mesh = mesh
	out.instance_count = count
	return out


## Un alone tondo e morbido, bianco: si tinge con il colore di chi lo disegna.
static func glow() -> GradientTexture2D:
	if _glow == null:
		_glow = GradientTexture2D.new()
		_glow.width = 64
		_glow.height = 64
		_glow.fill = GradientTexture2D.FILL_RADIAL
		_glow.fill_from = Vector2(0.5, 0.5)
		_glow.fill_to = Vector2(1.0, 0.5)
		var ramp := Gradient.new()
		ramp.offsets = PackedFloat32Array([0.0, 0.25, 0.6, 1.0])
		ramp.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.55), Color(1, 1, 1, 0.14), Color(1, 1, 1, 0)])
		_glow.gradient = ramp
	return _glow


static func additive() -> CanvasItemMaterial:
	if _add == null:
		_add = CanvasItemMaterial.new()
		_add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	return _add


## Un nodo che somma la sua luce allo sfondo e si disegna con `draw`.
static func light_node(parent: Node, draw: Callable) -> Node2D:
	var n := Node2D.new()
	n.material = additive()
	n.draw.connect(draw)
	parent.add_child(n)
	return n


static var _disc: GradientTexture2D


## Un tondo pieno con il bordo morbido (le pozze).
static func disc() -> GradientTexture2D:
	if _disc == null:
		_disc = GradientTexture2D.new()
		_disc.width = 64
		_disc.height = 64
		_disc.fill = GradientTexture2D.FILL_RADIAL
		_disc.fill_from = Vector2(0.5, 0.5)
		_disc.fill_to = Vector2(1.0, 0.5)
		var ramp := Gradient.new()
		ramp.offsets = PackedFloat32Array([0.0, 0.82, 1.0])
		ramp.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
		_disc.gradient = ramp
	return _disc


static var _petal: ImageTexture


## Un petalo di ciliegio, con la piega al centro e un fianco più in luce: si disegna una volta sola.
static func petal() -> ImageTexture:
	if _petal == null:
		const N := 24
		var image := Image.create_empty(N, N, true, Image.FORMAT_RGBA8)
		for y in N:
			for x in N:
				var p := Vector2(x + 0.5, y + 0.5) / N * 2.0 - Vector2.ONE
				# largo in punta, stretto al gambo, con la tacca in cima
				var wide := 0.78 * sqrt(maxf(0.0, 1.0 - p.y * p.y)) * (0.72 + 0.28 * (1.0 - p.y) * 0.5)
				var notch := maxf(0.0, 0.26 - absf(p.x)) * 1.2 if p.y < -0.55 else 0.0
				var a := clampf((wide - absf(p.x)) * 7.0, 0.0, 1.0) * clampf((0.96 - absf(p.y) - notch) * 8.0, 0.0, 1.0)
				var lit := 1.0 - 0.16 * smoothstep(-0.1, 0.1, p.x) - 0.14 * smoothstep(0.1, 0.9, p.y)
				image.set_pixel(x, y, Color(lit, lit * (0.97 - 0.05 * p.y), lit, a))
		image.generate_mipmaps()
		_petal = ImageTexture.create_from_image(image)
	return _petal


static func draw_glow(on: CanvasItem, at: Vector2, radius: Vector2, color: Color) -> void:
	on.draw_texture_rect(glow(), Rect2(at - radius, radius * 2.0), false, color)


## Un oggetto reso in 3D dell'atlante di scenario di questo posto: {texture, region (pixel), anchor (pixel), size (unità)}.
static func prop(env: LivingEvents, name: String) -> Dictionary:
	var folder := SceneryChunks.folder(env.scenery.theme.atlas)
	var table: Dictionary = (load(folder + "props.json") as JSON).data
	if not table.has(name):
		return {}
	var e: Array = table[name]
	return {texture = load(folder + "props.webp"), region = Rect2(e[1], e[2], e[3], e[4]), anchor = Vector2(e[5], e[6]), size = Vector2(e[3], e[4]) / 4.0}


## Disegna un oggetto dell'atlante: `at` è il suo punto d'appoggio, `scale` in più rispetto alla misura del gioco.
static func draw_prop(on: CanvasItem, p: Dictionary, at: Vector2, scale: float, tint: Color, angle := 0.0) -> void:
	on.draw_set_transform(at, angle, Vector2.ONE * scale * 0.25)
	on.draw_texture_rect_region(p.texture, Rect2(-(p.anchor as Vector2), (p.region as Rect2).size), p.region, tint)
	on.draw_set_transform(Vector2.ZERO)


# ------------------------------------------------------------------ particelle

## Uno strato pronto, fatto una volta sola.
static func layer(id: StringName) -> VfxLayer:
	if _layers.has(id):
		return _layers[id]
	var l: VfxLayer
	var F := VfxLayer.Field
	var B := VfxLayer.Book
	match id:
		# acqua
		&"spray": l = _layer(F.FLIPBOOK, B.WATER, 9, Vector2(0.6, 1.1), Vector2(4, 9), 1.7, Vector2(30, 110), Color(0.36, 0.42, 0.46), 0.85)
		&"column": l = _layer(F.FLIPBOOK, B.WATER, 7, Vector2(0.7, 1.3), Vector2(6, 11), 1.6, Vector2(50, 170), Color(0.38, 0.44, 0.48), 0.9, 0.0, 50.0)
		&"boil": l = _layer(F.FLIPBOOK, B.WATER, 2, Vector2(0.5, 0.9), Vector2(2.5, 5), 1.8, Vector2(4, 18), Color(0.34, 0.4, 0.44), 0.7)
		&"foam": l = _layer(F.RING, VfxLayer.Ring.FOAM, 1, Vector2(1.5, 2.1), Vector2(8, 11), 3.0, Vector2.ZERO, Color(0.55, 0.66, 0.72, 0.36), 1.0, 0.2)
		&"drops": l = _layer(F.SPARK, 0, 22, Vector2(0.3, 0.7), Vector2(0.6, 1.2), 1.0, Vector2(50, 220), Color(0.45, 0.58, 0.66, 0.6), 1.0, 0.03)
		# polvere, fumo e fuoco
		&"dust": l = _layer(F.FLIPBOOK, B.DUST, 3, Vector2(1.2, 2.2), Vector2(9, 16), 2.0, Vector2(8, 40), Color(0.42, 0.37, 0.31), 0.8)
		&"cloud": l = _layer(F.FLIPBOOK, B.DUST, 8, Vector2(2.2, 3.6), Vector2(14, 26), 2.1, Vector2(25, 90), Color(0.40, 0.37, 0.34), 0.92)
		&"snow": l = _layer(F.FLIPBOOK, B.DUST, 3, Vector2(1.2, 2.0), Vector2(7, 14), 1.9, Vector2(8, 34), Color(0.50, 0.60, 0.77), 0.68)
		&"sand": l = _layer(F.FLIPBOOK, B.DUST, 2, Vector2(0.9, 1.8), Vector2(6, 12), 1.9, Vector2(20, 60), Color(0.36, 0.27, 0.19), 0.6)
		&"smoke": l = _layer(F.FLIPBOOK, B.SMOKE, 1, Vector2(1.4, 2.4), Vector2(5, 8), 2.4, Vector2(2, 10), Color(0.14, 0.13, 0.13), 0.75)
		&"ash": l = _layer(F.FLIPBOOK, B.SMOKE, 2, Vector2(2.8, 4.0), Vector2(14, 21), 2.8, Vector2(150, 290), Color(0.24, 0.20, 0.19), 0.94, 0.0, 30.0, 4.0)
		&"ash_fire": l = _layer(F.FLIPBOOK, B.FIREBALL_B, 2, Vector2(1.0, 1.7), Vector2(10, 16), 2.1, Vector2(100, 220), Color(0.16, 0.13, 0.12), 0.95, 1.3, 36.0, 4.0)
		&"trail": l = _layer(F.FLIPBOOK, B.SMOKE, 1, Vector2(0.5, 0.9), Vector2(3.5, 5.5), 2.0, Vector2(2, 8), Color(0.22, 0.17, 0.15), 0.7)
		&"blast": l = _layer(F.FLIPBOOK, B.FIREBALL_MEGA, 3, Vector2(1.2, 1.8), Vector2(18, 26), 1.9, Vector2(20, 80), Color(0.16, 0.13, 0.12), 0.95, 1.2, 70.0, 7.0)
		&"ember_fire": l = _layer(F.FLIPBOOK, B.FIREBALL_A, 1, Vector2(0.7, 1.1), Vector2(5, 9), 1.6, Vector2(2, 14), Color(0.13, 0.11, 0.1), 0.85, 1.0)
		&"ring_dust": l = _layer(F.RING, VfxLayer.Ring.DUST, 1, Vector2(1.0, 1.5), Vector2(10, 14), 3.2, Vector2.ZERO, Color(0.38, 0.33, 0.28, 0.32), 1.0, 0.25)
		&"ring_snow": l = _layer(F.RING, VfxLayer.Ring.DUST, 1, Vector2(1.2, 1.8), Vector2(12, 18), 3.2, Vector2.ZERO, Color(0.50, 0.62, 0.80, 0.3), 1.0, 0.25)
		&"shock": l = _layer(F.RING, VfxLayer.Ring.SHOCK, 1, Vector2(0.6, 0.9), Vector2(8, 10), 7.0, Vector2.ZERO, Color(0.4, 0.42, 0.52, 0.3), 1.0, 0.12)
		&"scorch": l = _layer(F.DECAL, VfxLayer.Mark.SCORCH, 1, Vector2(6, 8), Vector2(9, 13), 1.15, Vector2.ZERO, Color(0.05, 0.045, 0.04, 0.85), 1.0)
		&"regolith": l = _layer(F.FLIPBOOK, B.DUST, 3, Vector2(1.2, 2.2), Vector2(8, 15), 2.0, Vector2(8, 40), Color(0.40, 0.40, 0.42), 0.8)
		&"rocks": l = _layer(F.DEBRIS, 0, 9, Vector2(0.6, 1.2), Vector2(1.4, 3.0), 1.0, Vector2(40, 130), Color(0.22, 0.2, 0.19), 1.0, 2.0)
		# mondi inventati
		&"toxic": l = _layer(F.FLIPBOOK, B.DUST, 3, Vector2(0.9, 1.6), Vector2(5, 9), 2.3, Vector2(16, 50), Color(0.45, 0.57, 0.30), 0.74, 0.0, 30.0)
		&"spore": l = _layer(F.FLIPBOOK, B.DUST, 3, Vector2(1.1, 2.0), Vector2(5, 10), 2.3, Vector2(16, 50), Color(0.40, 0.28, 0.54), 0.74, 0.0, 34.0)
		&"steam": l = _layer(F.FLIPBOOK, B.DUST, 3, Vector2(1.0, 1.8), Vector2(5, 9), 2.4, Vector2(16, 50), Color(0.55, 0.52, 0.51), 0.66, 0.0, 30.0)
		&"wisp": l = _layer(F.FLIPBOOK, B.SMOKE, 1, Vector2(0.8, 1.3), Vector2(4, 8), 1.6, Vector2(2, 12), Color(0.35, 0.22, 0.55), 0.6)
		&"zap": l = _layer(F.SPARK, 0, 9, Vector2(0.2, 0.5), Vector2(0.5, 1.0), 1.0, Vector2(30, 120), Color(0.4, 0.7, 1.0, 0.75), 1.0, 0.035)
		&"storm_cloud": l = _layer(F.FLIPBOOK, B.SMOKE, 2, Vector2(2.4, 3.4), Vector2(18, 28), 1.7, Vector2(3, 14), Color(0.22, 0.25, 0.32), 0.34)
	_layers[id] = l
	return l


static func _layer(field: VfxLayer.Field, kind: int, count: int, life: Vector2, size: Vector2, growth: float, speed: Vector2,
		color: Color, opacity: float, param := 0.0, cone := 360.0, spread := 0.0) -> VfxLayer:
	var l := VfxLayer.new()
	l.field = field
	l.kind = kind
	l.count = count
	l.life = life
	l.size = size
	l.growth = growth
	l.speed = speed
	l.color = color
	l.color_b = color.darkened(0.14)
	l.opacity = opacity
	l.param = param
	l.cone = cone
	l.spread = spread
	l.inherit = 1.0
	return l
