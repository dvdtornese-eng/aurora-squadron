class_name Stamps
extends RefCounted
## Dischi e anelli come immagini da timbrare. `draw_arc` e `draw_circle` costano alla scheda grafica un disegno e un blocco di
## memoria per ognuno, rifatti a ogni fotogramma; timbri uguali messi in fila sono un disegno solo, quanti che siano.
## Per una forma che cambia di rado vedi invece Shapes.

const SIDE := 128
## Raggio della forma nell'immagine: il resto è il margine per il bordo sfumato.
const EDGE := 0.94
const SOFT := 0.02

static var _disc: Texture2D
static var _rings: Dictionary[int, Texture2D] = {}


static func disc(on: CanvasItem, at: Vector2, r: float, color: Color) -> void:
	if _disc == null:
		_disc = _radial([EDGE - SOFT, EDGE + SOFT], [1.0, 0.0])
	_put(on, _disc, at, r, color)


static func ring(on: CanvasItem, at: Vector2, r: float, color: Color, width: float) -> void:
	_put(on, _ring(r, width), at, r, color)


## Solo il quarto in alto a sinistra, dove batte la luce.
static func glint(on: CanvasItem, at: Vector2, r: float, color: Color, width: float) -> void:
	var half := r / EDGE
	on.draw_texture_rect_region(_ring(r, width), Rect2(at - Vector2(half, half), Vector2(half, half)), Rect2(0, 0, SIDE / 2.0, SIDE / 2.0), color)


static func _put(on: CanvasItem, image: Texture2D, at: Vector2, r: float, color: Color) -> void:
	var half := Vector2(r, r) / EDGE
	on.draw_texture_rect(image, Rect2(at - half, half * 2.0), false, color)


## Un'immagine per ogni rapporto fra larghezza e raggio, arrotondato: ne bastano poche.
static func _ring(r: float, width: float) -> Texture2D:
	var key := clampi(roundi(width / r * 50.0), 1, 50)
	if not _rings.has(key):
		var half := EDGE * key / 100.0
		_rings[key] = _radial([EDGE - half - SOFT, EDGE - half, EDGE + minf(half, 1.0 - EDGE - SOFT), 1.0], [0.0, 1.0, 1.0, 0.0])
	return _rings[key]


static func _radial(stops: PackedFloat32Array, alphas: PackedFloat32Array) -> Texture2D:
	var ramp := Gradient.new()
	ramp.offsets = stops
	ramp.colors = PackedColorArray(Array(alphas).map(func(a: float) -> Color: return Color(1.0, 1.0, 1.0, a)))
	var image := GradientTexture2D.new()
	image.gradient = ramp
	image.fill = GradientTexture2D.FILL_RADIAL
	image.fill_from = Vector2(0.5, 0.5)
	image.fill_to = Vector2(1.0, 0.5)
	image.width = SIDE
	image.height = SIDE
	return image
