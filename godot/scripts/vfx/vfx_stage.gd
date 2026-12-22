class_name VfxStage
extends Node2D
## Pila di campi VFX dentro un livello del gioco (suolo o aria), dal basso verso l'alto.

const SHADERS: Dictionary[VfxLayer.Field, Shader] = {
	VfxLayer.Field.DECAL: preload("res://shaders/vfx/decal.gdshader"),
	VfxLayer.Field.RING: preload("res://shaders/vfx/ring.gdshader"),
	VfxLayer.Field.FLIPBOOK: preload("res://shaders/vfx/flipbook.gdshader"),
	VfxLayer.Field.DEBRIS: preload("res://shaders/vfx/debris.gdshader"),
	VfxLayer.Field.SPARK: preload("res://shaders/vfx/spark.gdshader"),
	VfxLayer.Field.FLASH: preload("res://shaders/vfx/flash.gdshader"),
}
## Particelle per campo alla qualità ultra; le altre qualità ne usano una parte.
const CAPACITY: Dictionary[VfxLayer.Field, int] = {
	VfxLayer.Field.DECAL: 64,
	VfxLayer.Field.RING: 64,
	VfxLayer.Field.FLIPBOOK: 512,
	VfxLayer.Field.DEBRIS: 384,
	VfxLayer.Field.SPARK: 1024,
	VfxLayer.Field.FLASH: 128,
}
const BOOK_LIGHT := "res://assets/effects/flipbook_light.webp"
const BOOK_MOTION := "res://assets/effects/flipbook_motion.png"

var fields: Dictionary[VfxLayer.Field, VfxField] = {}
var materials: Array[ShaderMaterial] = []
## Velocità del mondo dentro questo livello, in unità al secondo (0 se è la camera a muoversi).
var motion: Vector2 = Vector2.ZERO
## Pixel del progetto per ogni unità logica 360×640.
var unit: float = 1.0

var _drift: Vector2 = Vector2.ZERO

static var _quad: ArrayMesh
static var _octagon: ArrayMesh
static var _disc: ArrayMesh
static var _ring: ArrayMesh


static func quad() -> ArrayMesh:
	if _quad == null:
		var a: Array = []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = PackedVector2Array([Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)])
		a[Mesh.ARRAY_TEX_UV] = PackedVector2Array([Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)])
		a[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2, 0, 2, 3])
		_quad = ArrayMesh.new()
		_quad.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return _quad


## Forma di ogni campo: più aderente del quadrato al disegno, quindi meno pixel da calcolare.
static func mesh_for(field: VfxLayer.Field) -> ArrayMesh:
	match field:
		VfxLayer.Field.FLIPBOOK, VfxLayer.Field.FLASH:
			if _octagon == null:
				_octagon = _polygon()
			return _octagon
		VfxLayer.Field.RING, VfxLayer.Field.DECAL:
			if _ring == null:
				_ring = _annulus()
			return _ring
	return quad()


## Ottagono circoscritto al cerchio di raggio 1. UV.x = numero del vertice.
static func _polygon() -> ArrayMesh:
	var points := PackedVector2Array()
	var index := PackedVector2Array()
	var triangles := PackedInt32Array()
	for i: int in 8:
		points.append(Vector2.from_angle(TAU * (i - 2.5) / 8.0) / cos(PI / 8.0))
		index.append(Vector2(i, 0))
		if i > 1:
			triangles.append_array([0, i - 1, i])
	return _mesh(points, index, triangles)


## Corona di 16 lati: direzioni unitarie, lo shader decide i due raggi. UV.x = 1 sui vertici interni.
static func _annulus() -> ArrayMesh:
	var points := PackedVector2Array()
	var inner := PackedVector2Array()
	var triangles := PackedInt32Array()
	for i: int in 16:
		var dir: Vector2 = Vector2.from_angle(TAU * i / 16.0)
		points.append_array([dir, dir])
		inner.append_array([Vector2(0, 0), Vector2(1, 0)])
		var a: int = i * 2
		var b: int = (i + 1) % 16 * 2
		triangles.append_array([a, b, b + 1, a, b + 1, a + 1])
	return _mesh(points, inner, triangles)


static func _mesh(points: PackedVector2Array, uv: PackedVector2Array, triangles: PackedInt32Array) -> ArrayMesh:
	var a: Array = []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = points
	a[Mesh.ARRAY_TEX_UV] = uv
	a[Mesh.ARRAY_INDEX] = triangles
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return mesh


func _init() -> void:
	for f: VfxLayer.Field in SHADERS:
		var m := ShaderMaterial.new()
		m.shader = SHADERS[f]
		if f == VfxLayer.Field.FLIPBOOK:
			m.set_shader_parameter(&"book_light", load(BOOK_LIGHT))
			m.set_shader_parameter(&"book_motion", load(BOOK_MOTION))
			m.set_shader_parameter(&"frame_bounds", PackedVector4Array(VfxFlipbookBounds.DATA))
		var field := VfxField.new()
		field.name = VfxLayer.Field.find_key(f)
		field.setup(mesh_for(f), m, CAPACITY[f])
		add_child(field)
		fields[f] = field
		materials.append(m)


func set_param(param: StringName, value: Variant) -> void:
	for m: ShaderMaterial in materials:
		m.set_shader_parameter(param, value)


func spawn(field: VfxLayer.Field, now: float, birth: float, life: float, origin: Vector2, velocity: Vector2, custom: Color, color: Color) -> void:
	fields[field].spawn(now, birth, life, origin - _drift - motion * (birth - now), velocity, custom, color)


func tick(now: float, delta: float) -> void:
	_drift += motion * delta
	for f: VfxField in fields.values():
		f.tick(now)
	if is_idle():
		_drift = Vector2.ZERO
		return
	set_param(&"drift", _drift)
	var xf: Transform2D = get_global_transform()
	set_param(&"now", now)
	set_param(&"layer_basis", Vector4(xf.x.x, xf.x.y, xf.y.x, xf.y.y))
	set_param(&"layer_origin", xf.origin)


func is_idle() -> bool:
	for f: VfxField in fields.values():
		if f.visible:
			return false
	return true


func clear() -> void:
	_drift = Vector2.ZERO
	for f: VfxField in fields.values():
		f.clear()


func alive(now: float) -> int:
	var n: int = 0
	for f: VfxField in fields.values():
		n += f.alive(now)
	return n
