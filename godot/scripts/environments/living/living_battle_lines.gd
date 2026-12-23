class_name LivingBattleLines
extends Node2D
## Le righe e i piccoli tondi dei colpi lontani (traccianti, frecce, palle di cannone), raccolti e disegnati in un colpo solo:
## righe e rettangoli con la loro immagine si raggruppano, i cerchi di `draw_circle` invece sarebbero una chiamata l'uno.

static var _round: ImageTexture

var _from := PackedVector2Array()
var _to := PackedVector2Array()
var _colors := PackedColorArray()
var _widths := PackedFloat32Array()
var _dots := PackedVector2Array()
var _radii := PackedFloat32Array()
var _dot_colors := PackedColorArray()


func begin() -> void:
	_from.clear()
	_to.clear()
	_colors.clear()
	_widths.clear()
	_dots.clear()
	_radii.clear()
	_dot_colors.clear()


func add(a: Vector2, b: Vector2, color: Color, width: float) -> void:
	_from.append(a)
	_to.append(b)
	_colors.append(color)
	_widths.append(width)


func dot(at: Vector2, radius: float, color: Color) -> void:
	_dots.append(at)
	_radii.append(radius)
	_dot_colors.append(color)


func commit() -> void:
	var has := not (_from.is_empty() and _dots.is_empty())
	if has or visible:
		queue_redraw()
	visible = has


func _draw() -> void:
	for i in _from.size():
		draw_line(_from[i], _to[i], _colors[i], _widths[i])
	if _round == null and not _dots.is_empty():
		_round = _make_round()
	for i in _dots.size():
		var r := _radii[i]
		draw_texture_rect(_round, Rect2(_dots[i] - Vector2(r, r), Vector2(r, r) * 2.0), false, _dot_colors[i])


## Un tondo bianco dal bordo morbido, fatto una volta sola.
static func _make_round() -> ImageTexture:
	const SIZE := 16
	var img := Image.create_empty(SIZE, SIZE, false, Image.FORMAT_RGBA8)
	for y in SIZE:
		for x in SIZE:
			var d := Vector2(x + 0.5, y + 0.5).distance_to(Vector2(SIZE, SIZE) / 2.0)
			img.set_pixel(x, y, Color(1.0, 1.0, 1.0, clampf(SIZE / 2.0 - d, 0.0, 1.0)))
	return ImageTexture.create_from_image(img)
