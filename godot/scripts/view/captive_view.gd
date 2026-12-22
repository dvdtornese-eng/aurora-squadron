class_name CaptiveView
extends Node2D
## La gabbia di un prigioniero, disegnata a tratti (nessuna immagine da scaricare): una pedana o una zattera, chi chiama aiuto e le
## sbarre. Aperta, le sbarre volano via e il prigioniero salta di gioia. Il cerchio del tempo lo disegna BarsLayer, sopra agli aerei.

const HALF := 15.0
const SHADOW := Color(0.01, 0.03, 0.06, 0.36)
const OUTLINE := Color("1b1612")
const WOOD := Color("9a6b3c")
const STONE := Color("7d776c")
const BAR := Color("d9dde2")
const SKIN := Color("f0c39a")
const SHIRT := Color("ff8a3d")
## Secondi in cui le sbarre volano via.
const OPENING := 0.5

var captive: Captive


func setup(c: Captive) -> CaptiveView:
	captive = c
	update()
	return self


func update() -> void:
	position = Vector2(captive.x, captive.y)
	queue_redraw()


func _draw() -> void:
	var t := captive.t
	var box := Rect2(-HALF, -HALF, HALF * 2.0, HALF * 2.0)
	if captive.afloat:
		draw_arc(Vector2.ZERO, HALF * 1.5 + sin(t * 2.0) * 1.5, 0.0, TAU, 32, Color(0.9, 0.97, 1.0, 0.45), 1.4, true)
	draw_rect(Rect2(box.position + Vector2(4.0, 5.0), box.size), SHADOW)
	draw_rect(box.grow(2.5), OUTLINE)
	draw_rect(box.grow(1.0), WOOD if captive.afloat else STONE)
	if captive.afloat:
		for i in range(1, 5):
			var x := box.position.x + i * HALF * 0.4
			draw_line(Vector2(x, -HALF), Vector2(x, HALF), OUTLINE, 0.8)
	_draw_person(t)
	var open := clampf(captive.freed_t / OPENING, 0.0, 1.0) if captive.freed else 0.0
	if open >= 1.0:
		return
	# Le sbarre: intere finché è chiusa, poi salgono, si allargano e svaniscono.
	draw_set_transform(Vector2(0.0, -open * 22.0), open * 0.5, Vector2.ONE * (1.0 + open * 0.6))
	var steel := Color(BAR, 1.0 - open)
	var edge := Color(OUTLINE, 1.0 - open)
	for i in range(-2, 3):
		var x := i * HALF * 0.45
		draw_line(Vector2(x, -HALF), Vector2(x, HALF), edge, 2.6)
		draw_line(Vector2(x, -HALF), Vector2(x, HALF), steel, 1.3)
	draw_rect(box, edge, false, 4.0)
	draw_rect(box, steel, false, 2.0)
	draw_set_transform(Vector2.ZERO)


## Braccia alzate che chiamano; da libero salta.
func _draw_person(t: float) -> void:
	var hop := absf(sin(t * 9.0)) * 4.0 if captive.freed else 0.0
	var at := Vector2(0.0, 2.0 - hop)
	var wave := sin(t * 7.0) * 3.0
	for side: float in [-1.0, 1.0]:
		var hand := at + Vector2(side * 9.0, -7.0 + wave * side)
		draw_line(at, hand, OUTLINE, 4.0)
		draw_line(at, hand, SKIN, 2.2)
	draw_circle(at + Vector2(0.0, 2.0), 6.0, OUTLINE, true, -1.0, true)
	draw_circle(at + Vector2(0.0, 2.0), 4.8, SHIRT, true, -1.0, true)
	draw_circle(at + Vector2(0.0, -4.0), 4.6, OUTLINE, true, -1.0, true)
	draw_circle(at + Vector2(0.0, -4.0), 3.5, SKIN, true, -1.0, true)
