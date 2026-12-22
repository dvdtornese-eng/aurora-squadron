class_name SceneryClouds
extends Node2D
## Nuvole singole a quote diverse, ciascuna con la sua ombra a terra. Le posizioni dipendono solo dalla distanza:
## stesso livello, stesso cielo. Nessun nodo nasce o muore durante il volo.

const POOL := 9
const SPACING := 330.0           ## una nuvola possibile ogni tante unità di percorso
const SHEET := preload("res://assets/environments/sky/clouds.webp")
const CELL := 512.0
## Contorno di ogni nuvola nel suo riquadro (x, y, x, y…): si disegna solo quello, perché metà del riquadro è vuota e la scheda grafica
## la lavorerebbe lo stesso. Numeri di tools/environments/sagome_nuvole.py, da rilanciare se cambia il foglio.
const SHAPES: Array[Array] = [
	[480, 379, 256, 416, 32, 416, 0, 384, 0, 224, 32, 128, 256, 64, 384, 64, 480, 112],
	[0, 384, 0, 211, 224, 32, 352, 32, 480, 128, 480, 320, 448, 384, 384, 416, 64, 416],
	[416, 96, 416, 416, 384, 448, 288, 448, 160, 384, 96, 320, 96, 160, 224, 32, 320, 32],
	[100, 512, 64, 224, 64, 64, 288, 64, 413, 105, 448, 320, 448, 416, 416, 480, 352, 512],
	[448, 352, 352, 384, 96, 384, 32, 320, 0, 256, 0, 100, 288, 64, 384, 64, 448, 96],
	[480, 384, 128, 384, 32, 288, 32, 96, 96, 32, 224, 32, 448, 96, 512, 160, 512, 352],
	[192, 448, 128, 384, 128, 96, 160, 64, 320, 64, 480, 160, 480, 384, 384, 448],
	[448, 192, 448, 352, 256, 416, 160, 416, 64, 288, 64, 192, 96, 128, 192, 96, 352, 96],
]

static var _shapes: Array[ArrayMesh] = []

@export var high := false        ## sopra gli aerei: grandi, sfocate, trasparenti

var shadow_layer: Node2D
var density := 0.5
var alpha := 0.8
var sky := 0                     ## seme del teatro: ogni livello ha il suo cielo
var thin_from := INF             ## da questa distanza le nuvole si fanno velate: sotto c'è il boss navale
var _items: Array[MeshInstance2D] = []
var _shades: Array[MeshInstance2D] = []


func build(material_cloud: ShaderMaterial, material_shadow: ShaderMaterial, shadows: Node2D) -> void:
	shadow_layer = shadows
	for i in POOL:
		_items.append(_cloud(self, material_cloud))
		if shadows != null:
			_shades.append(_cloud(shadows, material_shadow))


static func shapes() -> Array[ArrayMesh]:
	if _shapes.is_empty():
		for k in SHAPES.size():
			var corner := Vector2(k % 4, k / 4) * CELL
			var points := PackedVector2Array()
			var uv := PackedVector2Array()
			for i in range(0, SHAPES[k].size(), 2):
				var p := Vector2(SHAPES[k][i], SHAPES[k][i + 1])
				points.append(p - Vector2.ONE * CELL * 0.5)
				uv.append((corner + p) / Vector2(CELL * 4.0, CELL * 2.0))
			var a := []
			a.resize(Mesh.ARRAY_MAX)
			a[Mesh.ARRAY_VERTEX] = points
			a[Mesh.ARRAY_TEX_UV] = uv
			a[Mesh.ARRAY_INDEX] = Geometry2D.triangulate_polygon(points)
			var mesh := ArrayMesh.new()
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
			_shapes.append(mesh)
	return _shapes


func _cloud(parent: Node, mat: ShaderMaterial) -> MeshInstance2D:
	var s := MeshInstance2D.new()
	s.texture = SHEET
	s.material = mat
	s.visible = false
	parent.add_child(s)
	return s


func update(cam: Vector2, view: Vector2, persp: float) -> void:
	var base: float = 330.0 if high else 120.0
	var reach: float = view.y * 0.5 + 330.0
	var spacing: float = SPACING * (1.35 if high else 1.0)
	var first: int = floori((cam.y - reach) / spacing)
	for i in POOL:
		var cell: int = first + posmod(i - first, POOL)
		var r := random2(cell * 7 + sky + (3 if high else 0))
		var s: MeshInstance2D = _items[i]
		var on: bool = r.x < density
		s.visible = on
		if _shades.size() > i:
			_shades[i].visible = on
		if not on:
			continue
		var r2 := random2(cell * 13 + sky * 3 + 5)
		var h: float = base + 130.0 * r2.x
		var span: float = view.x * 0.62 + 60.0
		# le nuvole alte stanno ai lati: il centro del campo resta leggibile
		var x: float = (signf(r2.y - 0.5) * lerpf(0.55, 1.0, r.y) if high else (r.y * 2.0 - 1.0)) * span * (0.72 if high else 0.8)
		var w := Vector2(x, (cell + 0.5 * r2.y) * spacing)
		var p: Vector2 = (w - cam) * (1.0 + h * persp)
		var size: float = (0.95 + 0.75 * r2.x) * (1.25 if high else 0.46)
		s.mesh = shapes()[int(r2.y * 7.99)]
		s.position = Vector2(view.x * 0.5 + p.x, view.y * 0.5 - p.y)
		s.scale = Vector2.ONE * size
		var a: float = alpha * lerpf(1.0, 0.3, smoothstep(0.0, 250.0, w.y - thin_from))
		s.modulate.a = a
		if _shades.size() > i:
			var g: Vector2 = w - cam + Vector2(0.48, -0.58) / 0.66 * h
			_shades[i].mesh = s.mesh
			_shades[i].position = Vector2(view.x * 0.5 + g.x, view.y * 0.5 - g.y)
			_shades[i].scale = s.scale * 0.92
			_shades[i].modulate.a = 0.42 * a


static func random2(n: int) -> Vector2:
	var a: float = sin(n * 12.9898) * 43758.5453
	var b: float = sin(n * 78.233 + 1.7) * 24634.6345
	return Vector2(a - floorf(a), b - floorf(b))
