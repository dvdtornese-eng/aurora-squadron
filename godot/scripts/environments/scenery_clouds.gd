class_name SceneryClouds
extends Node2D
## Nuvole singole a quote diverse, ciascuna con la sua ombra a terra. Le posizioni dipendono solo dalla distanza:
## stesso livello, stesso cielo. Nessun nodo nasce o muore durante il volo.

const POOL := 9
const SPACING := 330.0           ## una nuvola possibile ogni tante unità di percorso
const SHEET := preload("res://assets/environments/sky/clouds.webp")

@export var high := false        ## sopra gli aerei: grandi, sfocate, trasparenti

var shadow_layer: Node2D
var density := 0.5
var alpha := 0.8
var sky := 0                     ## seme del teatro: ogni livello ha il suo cielo
var thin_from := INF             ## da questa distanza le nuvole si fanno velate: sotto c'è il boss navale
var _items: Array[Sprite2D] = []
var _shades: Array[Sprite2D] = []


func build(material_cloud: ShaderMaterial, material_shadow: ShaderMaterial, shadows: Node2D) -> void:
	shadow_layer = shadows
	for i in POOL:
		_items.append(_sprite(self, material_cloud))
		if shadows != null:
			_shades.append(_sprite(shadows, material_shadow))


func _sprite(parent: Node, mat: ShaderMaterial) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = SHEET
	s.region_enabled = true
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
		var s: Sprite2D = _items[i]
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
		var pick: int = int(r2.y * 7.99)
		s.region_rect = Rect2((pick % 4) * 512, (pick / 4) * 512, 512, 512)
		s.position = Vector2(view.x * 0.5 + p.x, view.y * 0.5 - p.y)
		s.scale = Vector2.ONE * size
		var a: float = alpha * lerpf(1.0, 0.3, smoothstep(0.0, 250.0, w.y - thin_from))
		s.modulate.a = a
		if _shades.size() > i:
			var g: Vector2 = w - cam + Vector2(0.48, -0.58) / 0.66 * h
			_shades[i].region_rect = s.region_rect
			_shades[i].position = Vector2(view.x * 0.5 + g.x, view.y * 0.5 - g.y)
			_shades[i].scale = s.scale * 0.92
			_shades[i].modulate.a = 0.42 * a


static func random2(n: int) -> Vector2:
	var a: float = sin(n * 12.9898) * 43758.5453
	var b: float = sin(n * 78.233 + 1.7) * 24634.6345
	return Vector2(a - floorf(a), b - floorf(b))
