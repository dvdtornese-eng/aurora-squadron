class_name FoeView
extends Node2D
## Disegna il fuoco nemico: i colpi (una sola chiamata, dal foglio di `strumenti/arte/colpi.py`) e i raggi dei nemici comuni,
## con la loro linea di avviso e la sfera che si gonfia sulla bocca. Solo grafica: le zone di contatto le decide `FoeFire`.

const SHADER := preload("res://shaders/view/foe_shot.gdshader")
const SHEET := "res://assets/effects/foe_shots.webp"
const STRIDE := 16
const CAPACITY := 1024
const RAYS := 4
## Grandezza di ogni riga rispetto al raggio del colpo, e fotogrammi al secondo del suo giro.
const SIZE: Array[float] = [1.2, 1.08, 1.2, 1.22, 1.0, 1.0, 1.1, 1.08, 1.2, 1.05, 1.05, 1.0]
const SPEED: Array[float] = [14.0, 9.0, 8.0, 10.0, 8.0, 10.0, 18.0, 20.0, 8.0, 10.0, 12.0, 10.0]
const GLOW: Array[Color] = [Color(1.0, 0.16, 0.3), Color(1.0, 0.12, 0.62), Color(0.55, 0.3, 1.0), Color(1.0, 0.36, 0.06),
		Color(1.0, 0.22, 0.16), Color(0.36, 0.95, 0.08), Color(0.1, 0.72, 1.0), Color(1.0, 0.14, 0.2), Color(0.55, 0.9, 0.3),
		Color(0.72, 0.28, 1.0), Color(1.0, 0.14, 0.66), Color(1.0, 0.1, 0.14)]
const DIRECTIONAL: Array[int] = [FoeFire.Look.DART, FoeFire.Look.CRYSTAL, FoeFire.Look.COMET, FoeFire.Look.STINGER]
## Per ogni tinta di raggio: colore, e la sfera che si carica.
const RAY_COLOR: Array[Color] = [Color(1.0, 0.17, 0.24), Color(0.12, 0.74, 1.0), Color(0.72, 0.3, 1.0), Color(0.4, 0.95, 0.12)]
const RAY_ORB: Array[int] = [FoeFire.Look.PLASMA, FoeFire.Look.BOLT, FoeFire.Look.VOID, FoeFire.Look.SLIME]

var sim: Sim
var _shots := MultiMeshInstance2D.new()
var _warn := Node2D.new()
var _beams: Array[ColorRect] = []
var _buffer := PackedFloat32Array()
var _count := 0
## Posti pieni nella copia di prima: quelli in più vanno svuotati.
var _filled := 0


func _ready() -> void:
	_warn.draw.connect(_draw_warnings)
	add_child(_warn)
	for i in RAYS:
		_beams.append(Fx.quad(SpecialsView.BEAM, self))
	var mat := ShaderMaterial.new()
	mat.shader = SHADER
	var glow := PackedVector3Array()
	for c in GLOW:
		glow.append(Vector3(c.r, c.g, c.b))
	mat.set_shader_parameter(&"glow", glow)
	_shots.material = mat
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_2D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = VfxStage.quad()
	mm.instance_count = CAPACITY
	mm.visible_instance_count = 0
	_shots.multimesh = mm
	_shots.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	RenderingServer.canvas_item_set_custom_rect(_shots.get_canvas_item(), true, Rect2(-1e7, -1e7, 2e7, 2e7))
	_buffer.resize(CAPACITY * STRIDE)
	add_child(_shots)


func clear() -> void:
	_shots.multimesh.visible_instance_count = 0
	for r in _beams:
		r.visible = false
	_warn.queue_redraw()


func update() -> void:
	if sim == null:
		return
	if (_shots.material as ShaderMaterial).get_shader_parameter(&"atlas") == null:
		if not ResourceLoader.exists(SHEET):      # sul web arriva col pacco del volo
			return
		(_shots.material as ShaderMaterial).set_shader_parameter(&"atlas", load(SHEET))
	(_shots.material as ShaderMaterial).set_shader_parameter(&"now", sim.time)
	_count = 0
	for b in sim.enemy_shots:
		var state := 0
		if b.phases and (b.through or not FoeFire.solid(b)):
			var left := FoeFire.PHASE_CYCLE - fmod(b.age, FoeFire.PHASE_CYCLE)
			state = 2 if left < FoeFire.PHASE_WARN and not b.through else 1
		elif b.split > 0.0 and b.split - b.age < FoeFire.SPLIT_WARN:
			state = 3
		var grow := 1.0 + (0.3 * (1.0 - (b.split - b.age) / FoeFire.SPLIT_WARN) if state == 3 else 0.0)
		_add(Vector2(b.x, b.y), Vector2(b.drift(), b.vy), b.look, b.r * grow, b.age, state, b.r)
	_warn.queue_redraw()
	var used := 0
	for m in sim.foe.rays:
		if m.warn > 0.0:
			var k := 1.0 - m.warn / FoeFire.RAY_WARN
			_add(m.origin(), Vector2.DOWN, RAY_ORB[m.tint], 2.0 + 5.5 * k, sim.time, 0, 0.0)
		elif used < RAYS:
			_beam(_beams[used], m)
			used += 1
	for i in range(used, RAYS):
		_beams[i].visible = false
	_shots.multimesh.visible_instance_count = CAPACITY if _count > 0 else 0      # sempre lo stesso numero: vedi VfxField
	if _count > 0:
		for i in range(_count * STRIDE, _filled * STRIDE):
			_buffer[i] = 0.0
		_filled = _count
		_shots.multimesh.buffer = _buffer


func _add(at: Vector2, velocity: Vector2, look: int, radius: float, age: float, state: int, seed_value: float) -> void:
	if _count >= CAPACITY:
		return
	# mezzo lato del rettangolo: il disegno più il margine per l'alone
	var half := radius * SIZE[look] * 2.05 * 1.45
	var x := Vector2(half, 0.0)
	var y := Vector2(0.0, half)
	if look in DIRECTIONAL:
		var turn := velocity.angle() + PI / 2.0
		x = x.rotated(turn)
		y = y.rotated(turn)
	var o := _count * STRIDE
	_buffer[o] = x.x
	_buffer[o + 1] = y.x
	_buffer[o + 3] = at.x
	_buffer[o + 4] = x.y
	_buffer[o + 5] = y.y
	_buffer[o + 7] = at.y
	for i in 4:
		_buffer[o + 8 + i] = 1.0
	_buffer[o + 12] = float(look)
	_buffer[o + 13] = float(int(age * SPEED[look] + _count % 3) % 8)
	_buffer[o + 14] = float(state)
	_buffer[o + 15] = seed_value + _count % 7
	_count += 1


func _beam(r: ColorRect, m: FoeFire.Ray) -> void:
	var size := Vector2(FoeFire.RAY_WIDTH * 2.6, 720.0)
	r.size = size
	r.pivot_offset = Vector2(size.x / 2.0, size.y)
	r.position = m.origin() - r.pivot_offset
	r.rotation = m.angle + PI / 2.0
	r.visible = true
	var tint := RAY_COLOR[m.tint]
	Fx.set_param(r, &"size", size)
	Fx.set_param(r, &"time", sim.time)
	Fx.set_param(r, &"edge_color", tint)
	Fx.set_param(r, &"core_color", tint.lerp(Color.WHITE, 0.85))
	Fx.set_param(r, &"power", clampf((FoeFire.RAY_LIVE - m.live) * 12.0, 0.0, 1.0) * clampf(m.live * 8.0, 0.0, 1.0))


## L'avviso: due bordi sottili larghi quanto il raggio e un tratteggio che corre verso chi è mirato.
func _draw_warnings() -> void:
	if sim == null:
		return
	for m in sim.foe.rays:
		if m.warn <= 0.0:
			continue
		var k := 1.0 - m.warn / FoeFire.RAY_WARN
		var tint := RAY_COLOR[m.tint]
		var from := m.origin()
		var along := Vector2.from_angle(m.angle)
		var side := along.orthogonal() * FoeFire.RAY_WIDTH * 0.5
		var blink := 1.0 if m.warn > 0.3 or fmod(m.warn, 0.12) > 0.06 else 0.35
		var alpha := (0.35 + 0.55 * k) * blink
		_warn.draw_line(from, from + along * 720.0, Color(tint, 0.10 + 0.14 * k), FoeFire.RAY_WIDTH)
		for edge: Vector2 in [side, -side]:
			_warn.draw_line(from + edge, from + edge + along * 720.0, Color(0.05, 0.0, 0.05, alpha * 0.7), 2.2)
			_warn.draw_line(from + edge, from + edge + along * 720.0, Color(tint, alpha), 1.0)
		var at := fmod(sim.time * 140.0, 34.0)
		while at < 640.0:
			_warn.draw_line(from + along * at, from + along * (at + 14.0), Color(tint.lerp(Color.WHITE, 0.6), alpha), 1.6)
			at += 34.0
		if m.turn != 0.0:      # spazza: una freccia dice da che parte
			var mid := from + along * 120.0
			var way := along.orthogonal() * -signf(m.turn)
			for d: float in [10.0, 17.0]:
				_warn.draw_polyline(PackedVector2Array([mid + way * d - way * 5.0 + along * 5.0, mid + way * d, mid + way * d - way * 5.0 - along * 5.0]),
						Color(tint.lerp(Color.WHITE, 0.4), alpha), 1.8, true)
