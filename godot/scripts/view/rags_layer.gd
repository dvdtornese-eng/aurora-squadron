class_name RagsLayer
extends Node2D
## Quello che sventola sugli zombie (bende e corde sfilacciate) e il ribollio dell'acqua infestata prima che ne escano.
## Sta sotto gli aerei: le strisce partono dalle ali e restano dietro. Le pose dello sventolio si calcolano una volta per tipo:
## in volo si sposta e si ruota quella giusta, così anche con lo schermo pieno non si rifà nessun conto.

const BANDAGE := Color(0.90, 0.85, 0.66)
const BANDAGE_SHADE := Color(0.62, 0.56, 0.40)
const ROPE := Color(0.66, 0.50, 0.30)
const EDGE := Color(0.07, 0.09, 0.06, 0.55)
const MURK := Color(0.02, 0.07, 0.04, 0.5)
const FOAM := Color(0.66, 0.95, 0.40)
## Segmenti di una striscia.
const STEPS := 6
## Pose di un giro di sventolio e velocità del giro (radianti al secondo).
const FRAMES := 24
const SPEED := 8.0

## Per tipo, in unità logiche e con il muso in alto: [x, y dell'attacco, lunghezza, larghezza, è una corda].
const RAGS: Dictionary[StringName, Array] = {
	&"husk": [[-13.0, 2.0, 15.0, 2.8, false], [10.0, 3.0, 11.0, 2.4, false], [0.0, 13.0, 15.0, 1.1, true]],
	&"wraith": [[-14.0, 2.0, 18.0, 2.6, false], [12.0, 3.0, 15.0, 2.4, false], [0.0, 13.0, 18.0, 1.0, true]],
	&"shrieker": [[-12.0, 4.0, 14.0, 2.6, false], [12.0, 4.0, 14.0, 2.6, false], [0.0, 16.0, 16.0, 1.1, true]],
	&"bloater": [[-27.0, 4.0, 22.0, 3.8, false], [25.0, 4.0, 18.0, 3.4, false], [-11.0, 22.0, 20.0, 1.4, true], [11.0, 22.0, 24.0, 1.4, true]],
	&"spitter": [[-19.0, 3.0, 17.0, 3.0, false], [18.0, 3.0, 14.0, 2.8, false], [-11.0, 20.0, 18.0, 1.1, true]],
}

var sim: Sim

var _points := PackedVector2Array()
var _colors := PackedColorArray()
var _indices := PackedInt32Array()
## Per tipo, le pose già pronte: [indici, punti, colori].
var _poses: Dictionary[StringName, Array] = {}


func update() -> void:
	queue_redraw()


func _draw() -> void:
	if sim == null or sim.survival == null:
		return
	_clear()
	for e in sim.air:
		if e.kind == Enemy.Kind.ZOMBIE and e.under and not e.dead and not e.gone:
			_murk(e)
	_flush()
	for e in sim.air:
		if e.kind == Enemy.Kind.ZOMBIE and not e.under and not e.dead and not e.gone:
			var pose := _pose(e.id, int(fposmod(sim.time * SPEED + e.phase * 3.0, TAU) / TAU * FRAMES) % FRAMES)
			if pose.is_empty():
				continue
			var angle := (PI / 2.0 if is_nan(e.heading) else e.heading) + PI / 2.0
			draw_set_transform(Vector2(e.x, e.y), angle)
			RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), pose[0], pose[1], pose[2])
	draw_set_transform(Vector2.ZERO)


func _clear() -> void:
	_points.clear()
	_colors.clear()
	_indices.clear()


func _flush() -> void:
	if not _indices.is_empty():
		RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), _indices, _points, _colors)


## Le strisce di un tipo in una delle pose del giro, col muso in alto e l'aereo nell'origine.
func _pose(id: StringName, frame: int) -> Array:
	if not RAGS.has(id):
		return []
	if not _poses.has(id):
		var all: Array = []
		for f in FRAMES:
			_clear()
			_flutter(RAGS[id], f * TAU / FRAMES)
			all.append([_indices.duplicate(), _points.duplicate(), _colors.duplicate()])
		_poses[id] = all
	return _poses[id][frame]


func _flutter(list: Array, turn: float) -> void:
	for n in list.size():
		var r: Array = list[n]
		var rope: bool = r[4]
		var line := PackedVector2Array()
		var width := PackedFloat32Array()
		for i in STEPS + 1:
			var k := i / float(STEPS)
			var wave := sin(turn - k * 4.6 + n * 2.3) * k * (3.2 if rope else 3.0)
			line.append(Vector2(r[0] + wave, r[1] + r[2] * k))
			width.append(r[3] * (1.0 if rope else (1.35 if i % 2 == 0 else 0.8) - 0.3 * k))
		var color := ROPE if rope else BANDAGE
		for i in STEPS + 1:      # il bordo scuro stacca le strisce chiare dal mare
			width[i] += 1.1
		_strip(line, width, EDGE, EDGE)
		for i in STEPS + 1:
			width[i] -= 1.1
		_strip(line, width, color, color)
		if not rope:      # le pieghe della tela
			for i in [1, 3, 5]:
				_strip(PackedVector2Array([line[i], line[i].lerp(line[i + 1], 0.45)]), PackedFloat32Array([width[i], width[i]]), BANDAGE_SHADE, BANDAGE_SHADE)
		if rope:      # il capo della corda si sfilaccia
			var tip := line[STEPS]
			var along := (tip - line[STEPS - 1]).normalized()
			for side: float in [-0.5, 0.5]:
				_strip(PackedVector2Array([tip, tip + along.rotated(side) * 2.2]), PackedFloat32Array([0.8, 0.2]), color, color)


## Macchia scura, cerchi che si allargano e bolle: qui sta per uscire qualcosa.
func _murk(e: Enemy) -> void:
	var at := Vector2(e.x, e.y)
	var k := clampf(e.rise, 0.0, 1.0)
	var size := e.r * 2.0
	_disc(at, size * (0.6 + 0.4 * k), MURK)
	for i in 2:
		var g := fposmod(k * 1.7 + i * 0.5, 1.0)
		_ring(at, size * (0.5 + g), 1.8, Color(FOAM, 0.85 * (1.0 - g)))
	for i in 7:
		var a := e.phase + i * 2.4
		var g := fposmod(sim.time * 1.7 + i * 0.31, 1.0)
		var p := at + Vector2.from_angle(a) * size * (0.25 + 0.6 * fposmod(i * 0.37, 1.0))
		_disc(p, 1.0 + 2.4 * g, Color(FOAM, 0.9 * (1.0 - g * 0.7)))


func _strip(line: PackedVector2Array, width: PackedFloat32Array, from: Color, to: Color) -> void:
	var first := _points.size()
	for i in line.size():
		var along := (line[mini(i + 1, line.size() - 1)] - line[maxi(i - 1, 0)]).normalized()
		var side := along.orthogonal() * width[i] * 0.5
		var color := from.lerp(to, i / float(line.size() - 1))
		_points.append(line[i] + side)
		_points.append(line[i] - side)
		_colors.append(color)
		_colors.append(color)
		if i > 0:
			var v := first + i * 2
			_indices.append_array(PackedInt32Array([v - 2, v - 1, v, v - 1, v + 1, v]))


func _disc(at: Vector2, radius: float, color: Color) -> void:
	var centre := _points.size()
	_points.append(at)
	_colors.append(color)
	for i in 10:
		_points.append(at + Vector2.from_angle(i / 10.0 * TAU) * radius)
		_colors.append(color)
	for i in 10:
		_indices.append_array(PackedInt32Array([centre, centre + 1 + i, centre + 1 + (i + 1) % 10]))


func _ring(at: Vector2, radius: float, thick: float, color: Color) -> void:
	var line := PackedVector2Array()
	var width := PackedFloat32Array()
	for i in 17:
		line.append(at + Vector2.from_angle(i / 16.0 * TAU) * radius * Vector2(1.0, 0.8))
		width.append(thick)
	_strip(line, width, color, color)
