extends Node2D
## Su schermi larghi scurisce lo scenario ai lati del campo: si vede dove si può volare.

const REACH := 900.0
const SOFT := 46.0
const DARK := Color(0.01, 0.03, 0.05, 0.62)


func _draw() -> void:
	var clear := Color(DARK, 0.0)
	for side: float in [-1.0, 1.0]:
		var edge := 0.0 if side < 0.0 else K.W
		var a := edge + side * SOFT
		var b := edge + side * REACH
		_quad(edge, a, clear, DARK)
		_quad(a, b, DARK, DARK)
		draw_line(Vector2(edge, -400.0), Vector2(edge, 1200.0), Color(0.75, 0.9, 1.0, 0.10), 0.7)


func _quad(x0: float, x1: float, c0: Color, c1: Color) -> void:
	draw_polygon(PackedVector2Array([Vector2(x0, -400), Vector2(x1, -400), Vector2(x1, 1200), Vector2(x0, 1200)]), PackedColorArray([c0, c1, c1, c0]))
