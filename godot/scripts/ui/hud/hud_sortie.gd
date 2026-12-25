class_name HudSortie
extends Control
## Sotto la rotta, durante un quadro della campagna: a che punto sono gli ordini e quali stelle si prenderebbero arrivando in fondo adesso.
## Mentre c'è qualcuno da salvare si contano loro. Contro il boss lascia il posto alla sua barra della vita.

const WIDTH := 560.0
const DONE := Color("8dffb0")

var sim: Sim
var centre := 540.0
var top := 20.0
var _marks: Array[bool] = []
var _sum := 0
var _pop := 0.0


func _process(delta: float) -> void:
	visible = sim != null and sim.sortie != null and sim.phase == Sim.Phase.RUN and sim.tutorial == null
	if not visible:
		return
	_marks = sim.sortie.marks(sim)
	var sum := sim.sortie.goal.orders.reduce(func(n: int, t: Sorties.Task) -> int: return n + t.done, 0) as int
	if sum != _sum:
		_pop = 1.0 if sum > _sum else 0.0
		_sum = sum
	_pop = maxf(0.0, _pop - delta * 4.0)
	queue_redraw()


func _draw() -> void:
	if sim == null or sim.sortie == null or _marks.is_empty():
		return
	var goal := sim.sortie.goal
	var y := top + 166.0
	var a := centre - WIDTH / 2.0
	var tasks := goal.orders
	if sim.mission != null and sim.mission.state != Mission.State.OVER and goal.main.kind != Sorties.Goal.END:
		tasks = [goal.main]
	UiStyle.band(self, Rect2(a - 50.0, y, WIDTH + 100.0, 76.0), Color(UiStyle.NAVY, 0.78))
	var f := UiStyle.spaced(UiStyle.BOLD, 2)
	for i in tasks.size():
		var one := tasks.size() == 1
		var line := y + (50.0 if one else 32.0 + i * 31.0)
		var words := tasks[i].noun(tasks[i].amount)
		UiStyle.text(self, f, Vector2(a, line), words, UiStyle.fit(f, words, 250.0, 36 if one else 27), UiStyle.CREAM, HORIZONTAL_ALIGNMENT_LEFT, 8)
		draw_set_transform(Vector2(centre + 48.0, line + 2.0), 0.0, Vector2.ONE * (1.0 + 0.3 * _pop))
		UiStyle.text(self, UiStyle.spaced(UiStyle.DIGITS, 2), Vector2.ZERO, _count(tasks[i]), 42 if one else 31,
				DONE if tasks[i].left() == 0 else UiStyle.YELLOW.lerp(Color.WHITE, _pop), HORIZONTAL_ALIGNMENT_CENTER, 10)
		draw_set_transform(Vector2.ZERO)
	StarRow.paint_marks(self, Vector2(a + WIDTH - 72.0, y + 38.0), _marks, 48.0)
	# Il cartello dell'inizio dura due secondi: questo resta finché il cannone è inceppato.
	if sim.twist.kind == Twist.JAM:
		UiStyle.band(self, Rect2(a, y + 84.0, WIDTH, 50.0), Color(UiStyle.NAVY, 0.78))
		UiStyle.text(self, f, Vector2(centre, y + 121.0), "GUNS JAMMED · SLOW FIRE", 32, UiStyle.YELLOW, HORIZONTAL_ALIGNMENT_CENTER, 8)


## «7/12»; di chi si deve salvare si dice quanti ne restano e quanti ne servono.
func _count(t: Sorties.Task) -> String:
	match t.kind:
		Sorties.Goal.ESCORT, Sorties.Goal.DEFEND:
			var m := sim.mission
			return "NEED %d" % t.amount if m.state == Mission.State.WAITING else "%d · NEED %d" % [m.saved(), t.amount]
		Sorties.Goal.ACE:
			return "DOWN" if t.left() == 0 else "WANTED"
	return "%d/%d" % [t.done, t.amount]
