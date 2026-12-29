class_name VfxTracers
extends MultiMeshInstance2D
## Disegna tutti i proiettili in una sola chiamata. Il gioco resta padrone di posizioni e collisioni:
## a ogni fotogramma chiama begin(), add() per ogni colpo e commit().

const STRIDE: int = 16
const CAPACITY: int = 1024

var styles: Array[VfxTracerStyle] = []
var unit: float = 1.0

var _buffer: PackedFloat32Array
var _count: int = 0
## Posti pieni nella copia di prima: quelli in più vanno svuotati.
var _filled: int = 0


func setup(p_styles: Array[VfxTracerStyle]) -> void:
	styles.assign(p_styles.map(func(s: VfxTracerStyle) -> VfxTracerStyle: return s.duplicate()))      # copie: `paint` le cambia
	material = ShaderMaterial.new()
	(material as ShaderMaterial).shader = preload("res://shaders/vfx/tracer.gdshader")
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_2D
	multimesh.use_colors = true
	multimesh.use_custom_data = true
	multimesh.mesh = VfxStage.quad()
	multimesh.instance_count = CAPACITY
	multimesh.visible_instance_count = CAPACITY      # sempre lo stesso numero: vedi VfxField
	_buffer.resize(CAPACITY * STRIDE)
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	RenderingServer.canvas_item_set_custom_rect(get_canvas_item(), true, Rect2(-1e7, -1e7, 2e7, 2e7))


## Indice dello stile da passare ad add(); si cerca una volta sola, non a ogni colpo.
func style(id: StringName) -> int:
	for i: int in styles.size():
		if styles[i].id == id:
			return i
	push_error("Stile di tracciante sconosciuto: %s" % id)
	return 0


## Cambia colore a uno stile: ogni pilota ha i suoi traccianti.
func paint(style_index: int, color: Color) -> void:
	styles[style_index].color = color


func begin() -> void:
	_count = 0


## position nello spazio del nodo; velocity serve solo per la direzione. travelled: strada già fatta dal colpo; appena
## sparato la scia è più corta, così non attraversa l'aereo da cui esce.
func add(at: Vector2, velocity: Vector2, style_index: int, size: float = 1.0, travelled: float = INF) -> void:
	if _count >= CAPACITY:
		return
	var s: VfxTracerStyle = styles[style_index]
	var w: float = s.width * unit * size
	var stretch: float = clampf(travelled / (2.0 * w), minf(1.1, s.stretch), s.stretch)
	var h: float = w * stretch
	var d: Vector2 = velocity.normalized() if velocity != Vector2.ZERO else Vector2.UP
	# Nel quad la testa è verso −Y: l'asse Y locale punta all'indietro.
	var o: int = _count * STRIDE
	var c: Vector2 = at - d * (h - w)       # la testa coincide con la posizione del colpo
	_buffer[o] = -d.y * w
	_buffer[o + 1] = -d.x * h
	_buffer[o + 3] = c.x
	_buffer[o + 4] = d.x * w
	_buffer[o + 5] = -d.y * h
	_buffer[o + 7] = c.y
	_buffer[o + 8] = s.color.r
	_buffer[o + 9] = s.color.g
	_buffer[o + 10] = s.color.b
	_buffer[o + 11] = s.color.a
	_buffer[o + 12] = stretch
	_buffer[o + 13] = float(_count % 17)
	_buffer[o + 14] = s.richness
	_count += 1


func commit(now: float) -> void:
	visible = _count > 0
	if _count == 0:
		return
	for i: int in range(_count * STRIDE, _filled * STRIDE):
		_buffer[i] = 0.0
	_filled = _count
	multimesh.buffer = _buffer
	(material as ShaderMaterial).set_shader_parameter(&"now", now)
