class_name HudSortie
extends Control
## Sotto la rotta, durante un volo della campagna lunga: quanti bersagli mancano (due conti, se gli obiettivi sono due), le stelle già prese e la barra dei punti verso la terza.
## Contro il boss lascia il posto alla sua barra della vita.

const WIDTH := 560.0

var sim: Sim
var centre := 540.0
var top := 20.0
var _bar := 0.0
var _left := 0
var _pop := 0.0


func _process(delta: float) -> void:
	visible = sim != null and sim.sortie != null and sim.phase == Sim.Phase.RUN
	if not visible:
		return
	var s := sim.sortie
	var left := s.left()
	if left != _left:
		_pop = 1.0 if left < _left else 0.0
		_left = left
	_pop = maxf(0.0, _pop - delta * 4.0)
	_bar = move_toward(_bar, clampf(s.worth(sim) / s.goal.stars[-1], 0.0, 1.0), delta * 0.8)
	queue_redraw()


func _draw() -> void:
	if sim == null or sim.sortie == null:
		return
	var s := sim.sortie
	var y := top + 166.0
	var a := centre - WIDTH / 2.0
	UiStyle.band(self, Rect2(a - 50.0, y, WIDTH + 100.0, 84.0), Color(UiStyle.NAVY, 0.78))
	var f := UiStyle.spaced(UiStyle.BOLD, 2)
	var tasks := s.goal.tasks
	for i in tasks.size():
		var line := y + (45.0 if tasks.size() == 1 else 28.0 + i * 30.0)
		var big := 46 if tasks.size() == 1 else 31
		var words := tasks[i].noun(tasks[i].amount)
		UiStyle.text(self, f, Vector2(a, line), words, UiStyle.fit(f, words, 230.0, 36 if tasks.size() == 1 else 27), UiStyle.CREAM, HORIZONTAL_ALIGNMENT_LEFT, 8)
		draw_set_transform(Vector2(centre + 40.0, line + 2.0), 0.0, Vector2.ONE * (1.0 + 0.3 * _pop))
		UiStyle.text(self, UiStyle.spaced(UiStyle.DIGITS, 2), Vector2.ZERO, _count(tasks[i]), big,
				Color("8dffb0") if tasks[i].left() == 0 else UiStyle.YELLOW.lerp(Color.WHITE, _pop), HORIZONTAL_ALIGNMENT_CENTER, 10)
		draw_set_transform(Vector2.ZERO)
	# La prima stella è l'obiettivo, le altre due sono le soglie dei punti.
	var x := a + WIDTH
	StarRow.paint(self, Vector2(x - 75.0, y + 32.0), (1 if s.left() == 0 else 0) + s.marks(sim), 46.0)
	draw_rect(Rect2(a, y + 62.0, WIDTH, 12.0), Color(UiStyle.NAVY, 0.85))
	draw_rect(Rect2(a + 2.0, y + 64.0, (WIDTH - 4.0) * _bar, 8.0), UiStyle.YELLOW)
	var second: float = a + WIDTH * s.goal.stars[0] / float(s.goal.stars[-1])
	draw_rect(Rect2(second - 2.0, y + 60.0, 4.0, 16.0), UiStyle.CREAM)


## «7/12»; di chi si deve salvare si dice quanti ne restano e quanti ne servono, di chi deve solo arrivare quanta strada manca.
func _count(t: Sorties.Task) -> String:
	match t.kind:
		Sorties.Goal.ESCORT, Sorties.Goal.DEFEND:
			var m := sim.mission
			return "NEED %d" % t.amount if m.state == Mission.State.WAITING else "%d · NEED %d" % [m.saved(), t.amount]
		Sorties.Goal.END:
			return "%d%%" % roundi(clampf(sim.progress(), 0.0, 1.0) * 100.0)
	return "%d/%d" % [t.done, t.amount]
