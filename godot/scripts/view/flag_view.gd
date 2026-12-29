class_name FlagView
extends Node2D
## La bandiera del pilota piantata accanto a un edificio da difendere: asta tonda, telo che sventola con luce e ombra,
## ombra a terra. Con l'edificio perduto scende a mezz'asta e si ferma.

const CLOTH := Vector2(27.0, 18.0)
const POLE := 36.0
## Strisce verticali in cui è tagliato il telo: ognuna ha la sua piega e la sua luce.
const SLICES := 9
const SHADOW := Color(0.01, 0.03, 0.06, 0.34)
## Dove cade l'ombra, rispetto al punto a terra sotto ogni punto della bandiera.
const CAST := Vector2(0.45, 0.3)

var _art: Texture2D
var _t := 0.0
var _down := false


func setup(nation: StringName, phase := 0.0) -> FlagView:
	_art = load(PilotCell.FLAG % nation)
	_t = phase
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	return self


func lower() -> void:
	_down = true
	queue_redraw()


func _process(delta: float) -> void:
	if not _down:
		_t += delta
		queue_redraw()


## Il bordo alto del telo alla striscia `i`, e quanto è in luce. L'asta è in x = 0, il terreno in y = 0.
func _wave(i: int) -> Vector3:
	var k := float(i) / SLICES
	var a := k * 6.5 - _t * 6.0
	var sag := k * k * (9.0 if _down else 2.0)
	var top := -POLE + (POLE * 0.38 if _down else 1.5) + sin(a) * 2.2 * k + sag
	return Vector3(k * CLOTH.x, top, 1.0 + cos(a) * 0.28 * minf(1.0, k * 3.0))


func _draw() -> void:
	var waves: Array[Vector3] = []
	for i in SLICES + 1:
		waves.append(_wave(i))
	# tre disegni in tutto: ciò che sta sotto al telo, il telo, ciò che gli sta sopra (Shapes)
	var shapes := Shapes.new()
	# ombra di asta e telo, stese a terra
	shapes.strip([Vector2.ZERO, Vector2(POLE, POLE) * CAST], SHADOW, 2.2)
	for i in SLICES:
		var a := waves[i]
		var b := waves[i + 1]
		shapes.polygon([Vector2(a.x, 0.0) - CAST * a.y, Vector2(b.x, 0.0) - CAST * b.y,
				Vector2(b.x, 0.0) - CAST * (b.y + CLOTH.y), Vector2(a.x, 0.0) - CAST * (a.y + CLOTH.y)], SHADOW)
	# basamento e asta: scura da un lato, con il riflesso dall'altro
	shapes.disc(Vector2(0.0, 0.5), 3.4, Color("3b3f45"), 12)
	shapes.disc(Vector2(-0.6, -0.4), 2.4, Color("7a8088"), 10)
	shapes.strip([Vector2.ZERO, Vector2(0.0, -POLE)], Color("4a4f57"), 2.6)
	shapes.strip([Vector2(-0.5, 0.0), Vector2(-0.5, -POLE)], Color("d9dee4"), 0.9)
	shapes.flush(self)
	_draw_cloth(waves)
	var border := Color(0.02, 0.04, 0.07, 0.75)
	for edge: float in [0.0, CLOTH.y]:
		var line := PackedVector2Array()
		for w in waves:
			line.append(Vector2(w.x, w.y + edge))
		shapes.strip(line, border, 0.8)
	shapes.strip([Vector2(CLOTH.x, waves[SLICES].y), Vector2(CLOTH.x, waves[SLICES].y + CLOTH.y)], border, 0.8)
	# pomo dorato
	shapes.disc(Vector2(0.0, -POLE), 2.2, Color("b8892b"), 10)
	shapes.disc(Vector2(-0.6, -POLE - 0.6), 1.0, Color("ffe9a0"), 8)
	shapes.flush(self)


## Tutte le strisce del telo insieme, ognuna con la sua luce.
func _draw_cloth(waves: Array[Vector3]) -> void:
	var points := PackedVector2Array()
	var colors := PackedColorArray()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()
	for i in waves.size():
		var w := waves[i]
		var u := float(i) / SLICES
		var lit := Color(w.z, w.z, w.z)
		points.append_array([Vector2(w.x, w.y), Vector2(w.x, w.y + CLOTH.y)])
		colors.append_array([lit, lit.darkened(0.16)])
		uvs.append_array([Vector2(u, 0.0), Vector2(u, 1.0)])
		if i < SLICES:
			var n := i * 2
			indices.append_array([n, n + 2, n + 3, n, n + 3, n + 1])
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), indices, points, colors, uvs,
			PackedInt32Array(), PackedFloat32Array(), _art.get_rid())
