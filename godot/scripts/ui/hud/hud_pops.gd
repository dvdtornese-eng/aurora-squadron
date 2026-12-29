class_name HudPops
extends Control
## Scritte che salgono dal punto in cui è successo qualcosa. Seguono la camera del mondo.

## Ingrandimento normale del mondo: a questa misura i caratteri sono nitidi.
const ZOOM := 3.0

var sim: Sim
## Fin dove arrivano gli strumenti in alto: le scritte si fermano sotto. Con un boss ci sono anche la sua barra e i suggerimenti.
var top := 0.0
var gauges: HudGauges
var radio: HudRadio
## Quante ne stanno in pila sotto gli strumenti: oltre, le più vecchie si saltano.
const PILE := 3


func _process(_delta: float) -> void:
	if sim != null and is_visible_in_tree():
		queue_redraw()


func _draw() -> void:
	if sim == null:
		return
	var world := get_viewport().get_canvas_transform()
	var zoom := world.get_scale().x
	world = get_global_transform_with_canvas().affine_inverse() * world      # l'HUD può essere ingrandito
	var highest := top + gauges.middle_end() + 46.0
	var wide := get_viewport_rect().size.x / get_global_transform_with_canvas().get_scale().x
	var combo := gauges.combo_box()
	var talk := radio.box()
	var stack: Array[Rect2] = []
	var late := sim.pops.reduce(func(n: int, q: Sim.Pop) -> int: return n + int((world * Vector2(q.x, q.y)).y < highest), 0) as int
	for q in sim.pops:
		var k := q.t / q.life
		var grow := 1.0 + 0.5 * maxf(0.0, 1.0 - q.t * 9.0)
		var c := q.color
		c.a = clampf((1.0 - k) * 3.0, 0.0, 1.0)
		# Il corpo resta fermo e cresce il disegno: ogni corpo nuovo farebbe rifare il carattere, con uno scatto.
		var body := roundi((q.size + 2) * ZOOM)
		var at := world * Vector2(q.x, q.y)
		var half := UiStyle.BOLD.get_string_size(q.text, HORIZONTAL_ALIGNMENT_LEFT, -1, body).x * grow * zoom / ZOOM / 2.0 + 12.0
		at.x = clampf(at.x, half, maxf(half, wide - half))
		if at.y < highest:
			late -= 1
			if late >= PILE:
				continue
			at.y = highest
			# Quelle ferme al bordo si mettono una sotto l'altra.
			var line := body * zoom / ZOOM
			var place := Rect2(at.x - half, at.y - line, half * 2.0, line)
			for r in stack:
				if r.intersects(place):
					place.position.y = r.end.y + 4.0
			stack.append(place)
			at.y = place.end.y
		if combo.has_area() and combo.intersects(Rect2(at.x - half, at.y - body, half * 2.0, body)):
			at.x = combo.position.x - half
		if talk.has_area() and talk.intersects(Rect2(at.x - half, at.y - body, half * 2.0, body)):
			continue      # sotto la radio si leggerebbe a metà
		draw_set_transform(at, 0.0, Vector2.ONE * grow * zoom / ZOOM)
		UiStyle.text(self, UiStyle.BOLD, Vector2.ZERO, q.text, body, c, HORIZONTAL_ALIGNMENT_CENTER, 11)
	draw_set_transform(Vector2.ZERO)
