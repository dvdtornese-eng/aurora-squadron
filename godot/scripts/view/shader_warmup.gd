class_name ShaderWarmup
extends Node2D
## Un campione minuscolo di ogni shader di attori e scenario che si userà in volo, da disegnare una volta quando il mondo non si vede.
## Gli effetti fanno lo stesso per conto loro con Vfx.warm.
## La scheda grafica compila uno shader la prima volta che lo disegna, e lo compila di nuovo la prima volta che una luce lo tocca:
## senza questo il gioco si ferma per un attimo alla prima esplosione, alla prima nave, alla prima nuvola.
## A ogni passo se ne vedono pochi: prima tutti illuminati, poi tutti senza luci.

const SPRITES: Array[Shader] = [ActorView.FX, ActorView.SHADOW, ShipWake.SHADER, SinkingShip.HULL_SHADER, SinkingShip.WATER_SHADER, PlayerView.SHIELD,
		preload("res://shaders/ui/vignette.gdshader")]
const TRAIL := preload("res://shaders/vfx/trail.gdshader")
const TRACER := preload("res://shaders/vfx/tracer.gdshader")
## Uno per ogni tipo di particelle continue: gocce, turbolenza, turbolenza luminosa.
const WEATHER: Array[StringName] = [&"rain", &"ash", &"embers"]
const SIDE := 4.0
const GROUP := 2
## Passi in tutto: 22 campioni, a gruppi, due volte.
const STEPS := 22

## Godot butta lo shader di un materiale di serie quando nessuno lo usa più, e poi lo ricompila: questi restano.
static var _kept: Array[Material] = []

var done := 0


func setup(scenery: WorldScenery) -> ShaderWarmup:
	for shader in SPRITES:
		_sprite(_material(shader))
	for id in ["cloud", "cloud_shadow"]:
		_sprite(_material(scenery.shader(id)))
	_kept.clear()
	var beam := CanvasItemMaterial.new()      # fari, fiamme degli scarichi
	beam.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_sprite(beam)
	_kept.append(beam)
	for id in ["props", "props_shadow", "glow", "smoke_column", "strip"]:
		_mesh(scenery.shader(id))
	_mesh(TRAIL)
	_multimesh(TRACER)
	_frame()
	_shapes()
	for kind in WEATHER:
		var drops := Vfx.ambient_sample(kind)
		_kept.append(drops.material)
		if drops is GPUParticles2D:
			_kept.append((drops as GPUParticles2D).process_material)
		add_child(drops)
	assert(ceili(get_child_count() / float(GROUP)) * 2 == STEPS)
	return self


## Mostra i prossimi campioni. Falso quando sono passati tutti.
func step() -> bool:
	if done >= STEPS:
		return false
	var half := STEPS / 2
	for i in get_child_count():
		(get_child(i) as CanvasItem).visible = i / GROUP == done % half
	Vfx.light_all(global_position, done < half)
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
	m.mesh = _quad()
	m.material = _material(shader)
	add_child(m)


## Fatto a mano: il motore ridotto del web non ha le forme già pronte.
func _quad() -> ArrayMesh:
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = PackedVector2Array([Vector2.ZERO, Vector2(SIDE, 0.0), Vector2(SIDE, SIDE), Vector2(0.0, SIDE)])
	arrays[Mesh.ARRAY_TEX_UV] = PackedVector2Array([Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.DOWN])
	arrays[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2, 0, 2, 3])
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


func _multimesh(shader: Shader) -> void:
	var m := MultiMeshInstance2D.new()
	m.multimesh = MultiMesh.new()
	m.multimesh.use_colors = true
	m.multimesh.use_custom_data = true
	m.multimesh.mesh = _quad()
	m.multimesh.instance_count = 1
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
