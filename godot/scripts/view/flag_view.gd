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
	# ombra di asta e telo, stese a terra
	draw_line(Vector2.ZERO, Vector2(POLE, POLE) * CAST, SHADOW, 2.2, true)
	var shade := PackedVector2Array()
	for w in waves:
		shade.append(Vector2(w.x, 0.0) - CAST * w.y)
	for i in range(SLICES, -1, -1):
		shade.append(Vector2(waves[i].x, 0.0) - CAST * (waves[i].y + CLOTH.y))
	draw_colored_polygon(shade, SHADOW)
	# basamento e asta: scura da un lato, con il riflesso dall'altro
	draw_circle(Vector2(0.0, 0.5), 3.4, Color("3b3f45"), true, -1.0, true)
	draw_circle(Vector2(-0.6, -0.4), 2.4, Color("7a8088"), true, -1.0, true)
	draw_line(Vector2.ZERO, Vector2(0.0, -POLE), Color("4a4f57"), 2.6, true)
	draw_line(Vector2(-0.5, 0.0), Vector2(-0.5, -POLE), Color("d9dee4"), 0.9, true)
	# telo, una striscia alla volta
	for i in SLICES:
		var a := waves[i]
		var b := waves[i + 1]
		var quad := PackedVector2Array([Vector2(a.x, a.y), Vector2(b.x, b.y), Vector2(b.x, b.y + CLOTH.y),
				Vector2(a.x, a.y + CLOTH.y)])
		var u0 := float(i) / SLICES
		var u1 := float(i + 1) / SLICES
		var near := Color(a.z, a.z, a.z)
		var far := Color(b.z, b.z, b.z)
		draw_polygon(quad, PackedColorArray([near, far, far.darkened(0.16), near.darkened(0.16)]),
				PackedVector2Array([Vector2(u0, 0), Vector2(u1, 0), Vector2(u1, 1), Vector2(u0, 1)]), _art)
	for edge: float in [0.0, CLOTH.y]:
		var line := PackedVector2Array()
		for w in waves:
			line.append(Vector2(w.x, w.y + edge))
		draw_polyline(line, Color(0.02, 0.04, 0.07, 0.75), 0.8, true)
	draw_line(Vector2(CLOTH.x, waves[SLICES].y), Vector2(CLOTH.x, waves[SLICES].y + CLOTH.y), Color(0.02, 0.04, 0.07, 0.75), 0.8, true)
	# pomo dorato
	draw_circle(Vector2(0.0, -POLE), 2.2, Color("b8892b"), true, -1.0, true)
	draw_circle(Vector2(-0.6, -POLE - 0.6), 1.0, Color("ffe9a0"), true, -1.0, true)
