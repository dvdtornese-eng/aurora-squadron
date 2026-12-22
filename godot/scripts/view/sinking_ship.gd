class_name SinkingShip
extends Node2D
## Una nave colpita a morte: lo scafo si spezza in due lungo una frattura irregolare, i tronconi sbandano,
## si allontanano e vanno sotto; restano per un poco la nafta e i rottami. La fa scorrere WrecksLayer.

const HULL_SHADER := preload("res://shaders/view/sinking.gdshader")
const WATER_SHADER := preload("res://shaders/view/sinking_water.gdshader")
## Quanto restano nafta e rottami dopo che lo scafo è sparito.
const AFTERMATH := 4.5


class Half extends RefCounted:
	var node: Node2D
	var side: float           # -1 prua, +1 poppa
	var center: float         # y del suo mezzo, nel sistema della nave
	var drift: Vector2
	var turn: float
	var delay: float
	var end_from: float
	var end_to: float
	var mats: Array[ShaderMaterial] = []
	var emitters: Array[VfxEmitter] = []


class Bit extends RefCounted:
	var at: Vector2
	var velocity: Vector2
	var angle: float
	var spin: float
	var size: Vector2
	var color: Color
	var born: float


## Punto del terreno; NAN finché WrecksLayer non l'ha fissato.
var wy := NAN
var t := 0.0
var duration := 3.5

var _hull: Vector2
var _cut: float
var _cut_amp: float
var _list: float
var _seed: float
var _halves: Array[Half] = []
var _water: ShaderMaterial
var _wake: ShipWake
var _debris: Node2D
var _bits: Array[Bit] = []
var _blasts: PackedFloat32Array = PackedFloat32Array()


## `hull` è la misura dello scafo disegnato (ShipWake.HULL), `entry` l'immagine già danneggiata.
func setup(entry: SpriteLibrary.Entry, hull: Vector2, seconds: float) -> SinkingShip:
	_hull = hull
	duration = seconds
	_seed = randf()
	_cut = hull.y * randf_range(-0.09, 0.13)
	_cut_amp = clampf(hull.x * 0.07, 1.0, 3.2)
	_list = 1.0 if randf() < 0.5 else -1.0

	var water := ColorRect.new()
	water.size = Vector2(hull.x * 3.4 + hull.y * 0.35, hull.y * 1.7 + 30.0)
	water.position = -water.size / 2.0
	water.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_water = ShaderMaterial.new()
	_water.shader = WATER_SHADER
	for pair: Array in [[&"noise_tex", ShipWake.noise()], [&"box", water.size], [&"hull", hull], [&"cut", _cut], [&"seed", _seed]]:
		_water.set_shader_parameter(pair[0], pair[1])
	water.material = _water
	add_child(water)
	_debris = Node2D.new()
	_debris.draw.connect(_draw_debris)
	add_child(_debris)

	# Di solito i tronconi si aprono sulla frattura; a volte uno si alza e va giù dalla sua estremità.
	var odd := -1.0 if randf() < 0.5 else 1.0
	for side: float in [-1.0, 1.0]:
		var h := Half.new()
		var end := side * hull.y * 0.54
		h.side = side
		h.center = (end + _cut) / 2.0
		h.node = Node2D.new()
		h.node.position = Vector2(0.0, h.center)
		add_child(h.node)
		h.drift = Vector2(_list * side * randf_range(0.05, 0.20) * hull.x, side * (5.0 + hull.y * 0.07))
		h.turn = _list * side * randf_range(0.13, 0.26) * clampf(90.0 / hull.y, 0.9, 1.6)
		h.delay = 0.0 if side == odd else randf_range(0.10, 0.2)
		var tip_first := side == odd and randf() < 0.45
		h.end_from = end if tip_first else _cut - side * _cut_amp * 2.0
		h.end_to = _cut if tip_first else end
		_halves.append(h)
		_add_piece(h, entry, Vector2.ZERO, 0.0, entry.scale, side)

	_blasts = PackedFloat32Array([0.55, duration * 0.34, duration * 0.62])
	_scatter()
	return self


## Una torretta o un'altra sovrastruttura: va col troncone su cui sta. Posizione nel sistema della nave.
func add_part(entry: SpriteLibrary.Entry, at: Vector2, angle: float, part_scale: float) -> void:
	var h := _halves[0] if at.y < _cut else _halves[1]
	_add_piece(h, entry, at, angle, part_scale, 0.0)


## La scia di prima, che si spegne mentre la nave si ferma.
func add_wake(wake: ShipWake) -> void:
	if wake.get_parent() != null:
		wake.get_parent().remove_child(wake)
	wake.show_behind_parent = false
	_wake = wake
	add_child(wake)
	move_child(wake, 0)


func _add_piece(h: Half, entry: SpriteLibrary.Entry, at: Vector2, angle: float, piece_scale: float, side: float) -> void:
	var s := ActorView.make_sprite(entry, h.node, false)
	s.position = at - Vector2(0.0, h.center)
	s.rotation = angle
	s.scale = Vector2.ONE * piece_scale
	var x := Vector2.from_angle(angle) * piece_scale
	var mat := ShaderMaterial.new()
	mat.shader = HULL_SHADER
	for pair: Array in [[&"noise_tex", ShipWake.noise()], [&"basis", Vector4(x.x, x.y, -x.y, x.x)], [&"origin", at], [&"cut", _cut],
			[&"cut_amp", _cut_amp], [&"side", side], [&"end_from", h.end_from], [&"end_to", h.end_to],
			[&"half_w", _hull.x * 0.5], [&"list_side", _list], [&"seed", _seed]]:
		mat.set_shader_parameter(pair[0], pair[1])
	s.material = mat
	h.mats.append(mat)


## Un focolaio per troncone, piccolo perché lo scafo che si spezza si deve vedere; si spegne quando l'acqua lo
## raggiunge. Da chiamare quando il nodo è in scena.
func ignite() -> void:
	var size := clampf(_hull.x / 55.0, 0.4, 0.9)
	for h in _halves:
		var at := Vector2(0.0, (h.end_to - _cut) * 0.45 + _cut - h.center)
		var e := Vfx.attach(&"fire" if h.side > 0.0 else &"smoke_light", h.node, at, size)
		if e != null:
			h.emitters.append(e)


## Vero finché c'è ancora qualcosa da vedere.
func advance(delta: float) -> bool:
	t += delta
	var k := clampf(t / duration, 0.0, 1.0)
	for h in _halves:
		var own := clampf((k - h.delay) / (1.0 - h.delay), 0.0, 1.0)
		var ease_out := 1.0 - (1.0 - own) * (1.0 - own)
		h.node.position = Vector2(0.0, h.center) + h.drift * ease_out
		h.node.rotation = h.turn * own * (0.4 + 0.6 * own)
		# Inclinato e sbandato, visto dall'alto si accorcia un poco.
		h.node.scale = Vector2(1.0 - 0.08 * own, 1.0 - 0.07 * own * own)
		var water := -0.12 + 1.55 * pow(own, 1.7)
		for m in h.mats:
			m.set_shader_parameter(&"water", water)
			m.set_shader_parameter(&"fade", 1.0 - smoothstep(0.80, 1.0, own))
			m.set_shader_parameter(&"char_amount", smoothstep(0.0, 0.3, own) * 0.4)
		h.node.visible = k < 1.0
		if water > 0.55 and not h.emitters.is_empty():
			_put_out(h)
	_water.set_shader_parameter(&"age", t)
	_water.set_shader_parameter(&"sink", t / duration)
	_water.set_shader_parameter(&"fade", 1.0 - smoothstep(duration + AFTERMATH * 0.35, duration + AFTERMATH, t))
	if _wake != null:
		var left := 1.0 - smoothstep(0.0, duration * 0.55, t)
		_wake.set_wash(left * left)
		_wake.set_strength(1.0 - smoothstep(duration * 0.3, duration * 0.8, t))
		if t > duration * 0.8:
			_wake.queue_free()
			_wake = null
	for i in range(_blasts.size() - 1, -1, -1):
		if t >= _blasts[i]:
			_blasts.remove_at(i)
			_secondary()
	_debris.queue_redraw()
	return t < duration + AFTERMATH


## Scoppi e colonne d'acqua lungo la frattura mentre va giù.
func _secondary() -> void:
	if not is_inside_tree():
		return
	var big := clampf(_hull.x / 40.0, 0.45, 1.3)
	var at := Vector2(randf_range(-0.35, 0.35) * _hull.x, _cut + randf_range(-0.22, 0.22) * _hull.y)
	Vfx.play(&"splash_large", to_global(at), big * 0.38)
	Vfx.play(&"explosion_small", to_global(at * 0.6), big * 0.7)


func _put_out(h: Half) -> void:
	for e in h.emitters:
		if is_instance_valid(e):
			e.stop()
	h.emitters.clear()


func put_out_all() -> void:
	for h in _halves:
		_put_out(h)


func _scatter() -> void:
	var colors: Array[Color] = [Color(0.09, 0.08, 0.07), Color(0.20, 0.17, 0.14), Color(0.47, 0.37, 0.23), Color(0.30, 0.32, 0.33)]
	var unit := clampf(_hull.x / 30.0, 0.55, 1.5)
	for i in clampi(int(_hull.y / 7.0), 10, 30):
		var b := Bit.new()
		b.at = Vector2(randf_range(-0.4, 0.4) * _hull.x, _cut + randf_range(-0.2, 0.2) * _hull.y)
		b.velocity = Vector2(signf(b.at.x + 0.001) * randf_range(2.0, 9.0), randf_range(-6.0, 6.0)) * unit
		b.angle = randf() * TAU
		b.spin = randf_range(-1.2, 1.2)
		b.size = Vector2(randf_range(1.6, 5.5), randf_range(0.8, 1.8)) * unit
		b.color = colors[randi() % colors.size()]
		b.born = randf_range(0.2, duration * 0.7)
		_bits.append(b)


## Tavole, fusti e lamiere che galleggiano: rallentano, dondolano, poi spariscono.
func _draw_debris() -> void:
	var out := 1.0 - smoothstep(duration + AFTERMATH * 0.4, duration + AFTERMATH, t)
	for b in _bits:
		var age := t - b.born
		if age <= 0.0:
			continue
		var at := b.at + b.velocity * (1.0 - exp(-age * 0.7)) / 0.7
		var alpha := minf(age * 3.0, 1.0) * out
		_debris.draw_set_transform(at, b.angle + b.spin * (1.0 - exp(-age * 0.5)) + sin(age * 2.0 + b.angle) * 0.12)
		_debris.draw_rect(Rect2(-b.size * 0.5 - Vector2(0.7, 0.7), b.size + Vector2(1.4, 1.4)), Color(0.82, 0.92, 0.94, 0.20 * alpha))
		_debris.draw_rect(Rect2(-b.size * 0.5, b.size), Color(b.color, alpha))
