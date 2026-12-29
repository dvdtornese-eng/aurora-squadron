class_name VfxField
extends MultiMeshInstance2D
## Serbatoio fisso di particelle di un solo tipo, disegnato in una sola chiamata.
##
## È il pooling del sistema: le istanze si creano una volta e si riusano ad anello. Durante il gioco non nasce
## e non muore nessun nodo; se il serbatoio è pieno, la particella nuova prende il posto della più vecchia.
## Si disegna sempre il serbatoio intero (i posti vuoti hanno misura zero): Godot passa il numero di pezzi alla scheda grafica come
## passo degli attributi, e su iPhone e Mac ogni numero mai visto fa preparare di nuovo lo shader, cioè uno scatto.

const SAMPLE_STEP: int = 16

## Particelle ancora vive sovrascritte: se cresce, la capacità è troppo piccola.
var recycled: int = 0

var _capacity: int
var _cursor: int = 0
var _high: int = 0
var _expiry: PackedFloat64Array
var _last_expiry: float = -1.0
var _mm: RID
var _empty: PackedFloat32Array


func setup(quad: Mesh, shader_material: ShaderMaterial, capacity: int) -> void:
	_capacity = capacity
	_expiry.resize(capacity)
	_expiry.fill(-1.0)
	material = shader_material
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_2D
	multimesh.use_colors = true
	multimesh.use_custom_data = true
	multimesh.mesh = quad
	multimesh.instance_count = capacity
	_empty.resize(capacity * VfxTracers.STRIDE)
	multimesh.buffer = _empty
	multimesh.visible_instance_count = capacity
	_mm = multimesh.get_rid()
	# La Transform2D trasporta dati, non un ingombro: il ritaglio automatico va escluso.
	RenderingServer.canvas_item_set_custom_rect(get_canvas_item(), true, Rect2(-1e7, -1e7, 2e7, 2e7))
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	visible = false


func spawn(now: float, birth: float, life: float, origin: Vector2, velocity: Vector2, custom: Color, color: Color) -> void:
	var i: int = _cursor
	if _expiry[i] > now:
		recycled += 1
	_cursor = (i + 1) % _capacity
	var end: float = birth + life
	_expiry[i] = end
	_last_expiry = maxf(_last_expiry, end)
	RenderingServer.multimesh_instance_set_transform_2d(_mm, i, Transform2D(velocity, Vector2(birth, life), origin))
	RenderingServer.multimesh_instance_set_color(_mm, i, color)
	RenderingServer.multimesh_instance_set_custom_data(_mm, i, custom)
	_high = maxi(_high, i + 1)
	visible = true


## Spegne il campo quando l'ultima particella è finita: da fermo il sistema non disegna nulla.
func tick(now: float) -> void:
	if visible and now >= _last_expiry:
		clear()


func clear() -> void:
	if _high > 0:      # l'orologio degli effetti può ripartire da zero: le particelle vecchie tornerebbero vive
		multimesh.buffer = _empty
	_cursor = 0
	_high = 0
	_last_expiry = -1.0
	_expiry.fill(-1.0)
	visible = false


func alive(now: float) -> int:
	var n: int = 0
	for i: int in _high:
		if _expiry[i] > now:
			n += 1
	return n


## Quota di serbatoio occupata da particelle vive, 0..1. Stima a campione: basta per decidere quanto diradare.
func pressure(now: float) -> float:
	var busy: int = 0
	for i: int in range(0, _high, SAMPLE_STEP):
		if _expiry[i] > now:
			busy += 1
	return minf(1.0, float(busy * SAMPLE_STEP) / float(_capacity))
