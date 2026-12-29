class_name HudObjective
extends Control
## L'obiettivo in corso, sotto la rotta: una sagoma per ogni alleato, i suoi punti di vita e quanto manca.

const STEP := 92.0
const ICON := Vector2(62, 24)
## Quanto resta in vista dopo l'esito.
const LINGER := 3.0

var sim: Sim
var centre := 540.0
var top := 20.0
var _in := 0.0
var _over := 0.0


func _process(delta: float) -> void:
	var m := sim.mission if sim != null else null
	var on := m != null and sim.phase == Sim.Phase.RUN and m.state != Mission.State.WAITING
	_over = _over + delta if on and m.state == Mission.State.OVER else 0.0
	_in = move_toward(_in, 1.0 if on and _over < LINGER else 0.0, delta * 3.0) if m != null else 0.0
	visible = _in > 0.0
	if visible:
		queue_redraw()


func _draw() -> void:
	if _in <= 0.0:
		return
	var m := sim.mission
	var w := m.allies.size() * STEP
	var y := top + 166.0
	UiStyle.band(self, Rect2(centre - w / 2.0 - 60.0, y, w + 120.0, 70.0), Color(UiStyle.NAVY, 0.72 * _in))
	for i in m.allies.size():
		_draw_ally(m.allies[i], Vector2(centre - w / 2.0 + (i + 0.5) * STEP, y + 20.0))
	# La riga si accorcia fino alla fine dell'attacco.
	var left := 1.0 - m.progress(sim)
	draw_rect(Rect2(centre - w / 2.0, y + 58.0, w, 6.0), Color(UiStyle.NAVY, 0.6 * _in))
	draw_rect(Rect2(centre - w / 2.0, y + 58.0, w * left, 6.0), Color(UiStyle.BRASS, _in))


func _draw_ally(a: Ally, at: Vector2) -> void:
	var color := BarsLayer.FRIEND
	if a.dead:
		color = Color(UiStyle.CREAM, 0.28)
	elif a.hit_t < 0.5 and fposmod(a.hit_t * 8.0, 1.0) < 0.5:
		color = UiStyle.RED
	color.a *= _in
	draw_colored_polygon(_shape(a.id, at), color)
	if a.dead:
		for side: float in [-1.0, 1.0]:
			draw_line(at + Vector2(-14.0, -14.0 * side), at + Vector2(14.0, 14.0 * side), Color(UiStyle.RED, _in), 5.0, true)
		return
	var pip := ICON.x / a.max_hp
	for i in int(a.max_hp):
		var r := Rect2(at.x - ICON.x / 2.0 + i * pip + 2.0, at.y + 20.0, pip - 4.0, 8.0)
		draw_rect(r, color if i < a.hp else Color(UiStyle.CREAM, 0.22 * _in))


func _shape(id: StringName, at: Vector2) -> PackedVector2Array:
	var p: PackedVector2Array
	match id:
		&"transport":
			p = [Vector2(-31, 0), Vector2(-16, 0), Vector2(-16, -10), Vector2(-4, -10), Vector2(-4, -16), Vector2(4, -16), Vector2(4, -10), Vector2(10, -10), Vector2(10, 0), Vector2(32, -4), Vector2(24, 12), Vector2(-26, 12)]
		&"fuel":
			p = [Vector2(-20, -8), Vector2(-12, -13), Vector2(12, -13), Vector2(20, -8), Vector2(20, 12), Vector2(-20, 12)]
		&"barracks":
			p = [Vector2(-22, 12), Vector2(-22, -1), Vector2(-28, -1), Vector2(0, -16), Vector2(28, -1), Vector2(22, -1), Vector2(22, 12)]
		_:
			p = [Vector2(-28, 12), Vector2(-28, -2), Vector2(-18, -11), Vector2(0, -15), Vector2(18, -11), Vector2(28, -2), Vector2(28, 12)]
	for i in p.size():
		p[i] += at
	return p
