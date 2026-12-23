class_name LivingBattleBeams
extends Node2D
## Fasci di luce additivi e tenui: i riflettori delle notti di guerra e i raggi delle navi aliene. Ognuno è un triangolo sfumato.

var _points := PackedVector2Array()      ## tre punti per fascio
var _colors: Array[Color] = []


func _init() -> void:
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	material = add
	visible = false


func begin() -> void:
	_points.clear()
	_colors.clear()


## Da `from`, lungo `dir`, largo `width` in fondo.
func add(from: Vector2, to: Vector2, width: float, color: Color) -> void:
	var side := (to - from).orthogonal().normalized() * width * 0.5
	_points.append(from)
	_points.append(to + side)
	_points.append(to - side)
	_colors.append(color)


func commit() -> void:
	var has := not _colors.is_empty()
	if has or visible:
		queue_redraw()
	visible = has


func _draw() -> void:
	for i in _colors.size():
		var c := _colors[i]
		var from := _points[i * 3]
		var a := _points[i * 3 + 1]
		var b := _points[i * 3 + 2]
		var mid := (a + b) * 0.5
		var clear := Color(c, 0.0)
		# due metà: più chiaro al centro, sfumato ai bordi e in fondo
		draw_primitive(PackedVector2Array([from, a, mid]), PackedColorArray([c, clear, Color(c, c.a * 0.45)]), PackedVector2Array())
		draw_primitive(PackedVector2Array([from, mid, b]), PackedColorArray([c, Color(c, c.a * 0.45), clear]), PackedVector2Array())
