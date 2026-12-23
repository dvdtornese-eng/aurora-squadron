class_name StarRow
extends Control
## Le stelle di una sortita: tre stelline in fila, accese da sinistra. Chi disegna da sé (HUD, mappa, pulsanti) usa `paint`.

const MAX := 3
const OFF := Color("566575")

var side := 60.0
## Quante sono accese. Può stare a metà: l'ultima sta arrivando e si vede più grande.
var lit := 0.0:
	set(value):
		lit = value
		queue_redraw()


static func create(stars: int, star_side: float) -> StarRow:
	var r := StarRow.new()
	r.side = star_side
	r.lit = stars
	r.custom_minimum_size = Vector2(star_side * 1.08 * MAX, star_side)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


func _draw() -> void:
	paint(self, size / 2.0, lit, side)


static func paint(ci: CanvasItem, centre: Vector2, stars: float, star_side: float, alpha := 1.0) -> void:
	var star := UiStyle.icon(&"ui_star")
	for i in MAX:
		var at := centre + Vector2((i - (MAX - 1) / 2.0) * star_side * 1.08, 0.0)
		_one(ci, star, at, clampf(stars - i, 0.0, 1.0), star_side, alpha)


## In volo: ogni stella per conto suo, accesa se la si prenderebbe arrivando in fondo adesso.
static func paint_marks(ci: CanvasItem, centre: Vector2, marks: Array[bool], star_side: float) -> void:
	for i in marks.size():
		var at := centre + Vector2((i - (marks.size() - 1) / 2.0) * star_side * 1.08, 0.0)
		_one(ci, UiStyle.icon(&"ui_star"), at, 1.0 if marks[i] else 0.0, star_side, 1.0)


static func _one(ci: CanvasItem, star: Texture2D, at: Vector2, on: float, star_side: float, alpha: float) -> void:
	_star(ci, star, at + Vector2(0.0, star_side * 0.05), star_side * 1.1, Color(UiStyle.NAVY, 0.6 * alpha))
	_star(ci, star, at, star_side * 0.94, Color(OFF, alpha))
	if on > 0.0:
		_star(ci, star, at, star_side * lerpf(1.7, 1.0, on), Color(UiStyle.YELLOW, on * alpha))


static func _star(ci: CanvasItem, star: Texture2D, at: Vector2, star_side: float, color: Color) -> void:
	ci.draw_texture_rect(star, Rect2(at - Vector2.ONE * star_side / 2.0, Vector2.ONE * star_side), false, color)
