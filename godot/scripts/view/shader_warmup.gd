class_name ShaderWarmup
extends Node2D
## Un campione minuscolo di ogni shader di attori e scenario che si userà in volo, da disegnare una volta quando il mondo non si vede.
## Gli effetti fanno lo stesso per conto loro con Vfx.warm.
## La scheda grafica compila uno shader la prima volta che lo disegna, e lo compila di nuovo la prima volta che una luce lo tocca:
## senza questo il gioco si ferma per un attimo alla prima esplosione, alla prima nave, alla prima nuvola.
## A ogni passo se ne vedono pochi: prima tutti illuminati, poi tutti senza luci (se gli effetti le usano).

const SPRITES: Array[Shader] = [ActorView.FX, ActorView.SHADOW, ShipWake.SHADER, SinkingShip.HULL_SHADER, SinkingShip.WATER_SHADER, PlayerView.SHIELD,
		PaintJob.FLIGHT_SHADER, preload("res://shaders/ui/vignette.gdshader"),
		ArsenalView.BEAM, ArsenalView.FLAME, SpecialsView.VEIL, SpecialsView.NOVA, SpecialsView.BEAM,
		WondersView.CYCLONE, WondersView.TIDE, WondersView.RIFT]
const TRAIL := preload("res://shaders/vfx/trail.gdshader")
const TRACER := preload("res://shaders/vfx/tracer.gdshader")
const SIDE := 4.0
const GROUP := 2

## Godot butta lo shader di un materiale di serie quando nessuno lo usa più, e poi lo ricompila: questi restano.
static var _kept: Array[Material] = []

var done := 0
var steps := 0
var _round := 0


## weather: i tipi di tempo da preparare (VfxAmbient.shaders_of). Hanno gli shader più lenti di tutti: solo quelli del quadro che comincia.
func setup(scenery: WorldScenery, weather: Array[StringName], only_weather: bool) -> ShaderWarmup:
	if not only_weather:
		_kept.clear()
		_everything(scenery)
	for kind in weather:
		var drops := Vfx.ambient_sample(kind)
		_kept.append(drops.material)
		if drops is GPUParticles2D:
			_kept.append((drops as GPUParticles2D).process_material)
		add_child(drops)
	_round = ceili(get_child_count() / float(GROUP))
	steps = _round * (2 if Vfx.has_lights() else 1)
	return self


func _everything(scenery: WorldScenery) -> void:
	for shader in SPRITES:
		_sprite(_material(shader))
	var beam := CanvasItemMaterial.new()      # fari, fiamme degli scarichi
	beam.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_sprite(beam)
	_kept.append(beam)
	_forms(null)      # pericoli dei boss: poligoni, strisce e linee, anche in additivo
	_forms(beam)
	for id in ["cloud", "cloud_shadow", "props", "props_shadow", "glow", "smoke_column", "strip"]:
		_mesh(scenery.shader(id))
	_mesh(TRAIL)
	_multimesh(TRACER, VfxTracers.CAPACITY)
	_multimesh(FoeView.SHADER, FoeView.CAPACITY)
	_frame()
	_shapes()


## Lo stesso shader si compila una volta per ogni modo di disegnare: poligono con la sua immagine, pezzo di tre o quattro punti, linea.
func _forms(mat: Material) -> void:
	var n := Node2D.new()
	n.material = mat
	n.draw.connect(func() -> void:
		var corners := PackedVector2Array([Vector2.ZERO, Vector2(SIDE, 0.0), Vector2(SIDE, SIDE)])
		var white := PackedColorArray([Color.WHITE, Color.WHITE, Color.WHITE])
		var uv := PackedVector2Array([Vector2.ZERO, Vector2.RIGHT, Vector2.ONE])
		n.draw_polygon(corners, white, uv, BossArt.glow())
		n.draw_primitive(corners, white, uv, BossArt.glow())
		n.draw_line(Vector2.ZERO, Vector2(SIDE, SIDE), Color.WHITE)
		n.draw_arc(Vector2.ZERO, SIDE, 0.0, TAU, 8, Color.WHITE, 2.0, true)
		n.draw_texture_rect(BossArt.glow(), Rect2(0.0, 0.0, SIDE, SIDE), false))
	add_child(n)


## Mostra i prossimi campioni. Falso quando sono passati tutti.
func step() -> bool:
	if done >= steps:
		return false
	for i in get_child_count():
		(get_child(i) as CanvasItem).visible = i / GROUP == done % _round
	Vfx.light_all(global_position, done < _round)
	done += 1
	return true


## Il materiale di serie: linee, cerchi e forme piene di munizioni, barre della vita, oggetti da raccogliere.
func _shapes() -> void:
	var n := Node2D.new()
	n.draw.connect(func() -> void:
		n.draw_rect(Rect2(0.0, 0.0, SIDE, SIDE), Color.WHITE)
		n.draw_line(Vector2.ZERO, Vector2(SIDE, SIDE), Color.WHITE)
		n.draw_circle(Vector2.ZERO, SIDE, Color.WHITE))
	add_child(n)


func _sprite(mat: Material) -> void:
	var r := ColorRect.new()
	r.size = Vector2(SIDE, SIDE)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.material = mat
	add_child(r)


func _mesh(shader: Shader) -> void:
	var m := MeshInstance2D.new()
	m.mesh = VfxStage.quad()
	m.scale = Vector2.ONE * SIDE / 2.0
	m.material = _material(shader)
	add_child(m)


## Con lo stesso numero di pezzi del volo: vedi VfxField.
func _multimesh(shader: Shader, count: int) -> void:
	var m := MultiMeshInstance2D.new()
	m.multimesh = MultiMesh.new()
	m.multimesh.use_colors = true
	m.multimesh.use_custom_data = true
	m.multimesh.mesh = VfxStage.quad()
	m.multimesh.instance_count = count
	var buffer := PackedFloat32Array()
	buffer.resize(count * VfxTracers.STRIDE)
	m.multimesh.buffer = buffer
	m.multimesh.set_instance_transform_2d(0, Transform2D.IDENTITY)
	m.material = _material(shader)
	add_child(m)


## Le lamiere dell'interfaccia: un'immagine tesa in nove pezzi.
func _frame() -> void:
	var n := NinePatchRect.new()
	n.texture = PlaceholderTexture2D.new()
	n.size = Vector2(SIDE, SIDE)
	n.patch_margin_left = 1
	n.patch_margin_top = 1
	add_child(n)


func _material(shader: Shader) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = shader
	return m
