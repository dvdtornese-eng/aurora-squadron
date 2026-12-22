class_name HudPops
extends Control
## Scritte che salgono dal punto in cui è successo qualcosa. Seguono la camera del mondo.

## Ingrandimento normale del mondo: a questa misura i caratteri sono nitidi.
const ZOOM := 3.0

var sim: Sim


func _process(_delta: float) -> void:
	if sim != null and is_visible_in_tree():
		queue_redraw()


func _draw() -> void:
	if sim == null:
		return
	var world := get_viewport().get_canvas_transform()
	var zoom := world.get_scale().x
	for q in sim.pops:
		var k := q.t / q.life
		var grow := 1.0 + 0.5 * maxf(0.0, 1.0 - q.t * 9.0)
		var c := q.color
		c.a = clampf((1.0 - k) * 3.0, 0.0, 1.0)
		# Il corpo resta fermo e cresce il disegno: ogni corpo nuovo farebbe rifare il carattere, con uno scatto.
		draw_set_transform(world * Vector2(q.x, q.y), 0.0, Vector2.ONE * grow * zoom / ZOOM)
		UiStyle.text(self, UiStyle.BOLD, Vector2.ZERO, q.text, roundi((q.size + 2) * ZOOM), c, HORIZONTAL_ALIGNMENT_CENTER, 11)
	draw_set_transform(Vector2.ZERO)
