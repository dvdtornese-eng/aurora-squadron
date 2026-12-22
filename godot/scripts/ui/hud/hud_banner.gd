class_name HudBanner
extends Control
## Titoli al centro: nome del posto, allarme del boss, quadro superato con il conto dei punti.

var sim: Sim
var centre := 540.0
var y := 520.0
var _shown := 0.0
var _title := ""
var _t := 0.0
var _tally := 0.0
var _stars := 0.0


func _process(delta: float) -> void:
	if sim == null or not is_visible_in_tree():
		return
	var on := sim.banner_t > 0.0 or sim.phase == Sim.Phase.CLEAR and (sim.phase_t < 4.4 or sim.sortie != null)
	if on and sim.banner != _title and sim.banner_t > 0.0:
		_title = sim.banner
		_shown = 0.0
		_t = 0.0
	_t += delta
	_shown = move_toward(_shown, 1.0 if on and (sim.banner_t > 0.3 or sim.phase == Sim.Phase.CLEAR) else 0.0, delta * 3.6)
	_tally = minf(1.0, _tally + delta / 1.2) if sim.phase == Sim.Phase.CLEAR and sim.phase_t > 0.7 else 0.0
	if _shown > 0.0 or visible:
		queue_redraw()


func _draw() -> void:
	if sim == null or _shown <= 0.0:
		return
	if sim.phase == Sim.Phase.WARN:
		_draw_alarm()
	elif sim.phase == Sim.Phase.CLEAR and sim.sortie != null:
		_draw_sortie()
	elif sim.phase == Sim.Phase.CLEAR:
		_draw_clear()
	else:
		_draw_title()


func _ease() -> float:
	return 1.0 - pow(1.0 - _shown, 3.0)


## Una striscia bassa e veloce: il nome del posto passa senza coprire il volo.
func _draw_title() -> void:
	var k := _ease()
	UiStyle.band(self, Rect2(centre - 420.0, y - 104.0, 840.0, 130.0), Color(UiStyle.NAVY, 0.5 * k))
	var sub := UiStyle.spaced(UiStyle.BOLD, 4)
	UiStyle.text(self, sub, Vector2(centre + 26.0 * (1.0 - k), y - 62.0), sim.banner_sub, UiStyle.fit(sub, sim.banner_sub, 820.0, 28), Color(UiStyle.BRASS, k), HORIZONTAL_ALIGNMENT_CENTER, 8)
	UiStyle.text(self, UiStyle.TITLE, Vector2(centre - 26.0 * (1.0 - k), y), _title, UiStyle.fit(UiStyle.TITLE, _title, 820.0, 70), Color(UiStyle.CREAM, k), HORIZONTAL_ALIGNMENT_CENTER, 12)


func _draw_alarm() -> void:
	var k := _ease()
	var box := Rect2(centre - 540.0, y - 150.0, 1080.0, 270.0)
	draw_rect(box, Color(UiStyle.NAVY, 0.72 * k))
	for edge: float in [box.position.y - 34.0, box.end.y]:
		_stripes(Rect2(box.position.x, edge, box.size.x, 34.0), k)
	var beat := 1.0 if Settings.reduced_flashes else 0.55 + 0.45 * absf(sin(_t * 5.0))
	UiStyle.text(self, UiStyle.spaced(UiStyle.TITLE, 10), Vector2(centre, y + 4.0), "WARNING", 150, Color(UiStyle.RED.lerp(UiStyle.YELLOW, 1.0 - beat), k), HORIZONTAL_ALIGNMENT_CENTER, 14)
	var target := sim.boss_title()
	var f := UiStyle.spaced(UiStyle.BOLD, 4)
	UiStyle.text(self, f, Vector2(centre, y + 76.0), target, UiStyle.fit(f, target, 980.0, 46), Color(UiStyle.CREAM, k), HORIZONTAL_ALIGNMENT_CENTER, 10)


## Strisce gialle e nere che scorrono, come attorno agli ascensori di bordo.
func _stripes(r: Rect2, k: float) -> void:
	draw_rect(r, Color(UiStyle.NAVY, k))
	var step := 68.0
	var shift := 0.0 if Settings.reduced_motion else fposmod(_t * 90.0, step)
	var x := r.position.x - step + shift
	while x < r.end.x:
		var q := PackedVector2Array()
		for p: Vector2 in [Vector2(x + 34.0, r.position.y), Vector2(x + 68.0, r.position.y), Vector2(x + 34.0, r.end.y), Vector2(x, r.end.y)]:
			q.append(Vector2(clampf(p.x, r.position.x, r.end.x), p.y))
		if q[1].x - q[3].x > 2.0:
			draw_primitive(PackedVector2Array([q[0], q[1], q[2]]), PackedColorArray([Color(UiStyle.YELLOW, k)]), PackedVector2Array())
			draw_primitive(PackedVector2Array([q[0], q[2], q[3]]), PackedColorArray([Color(UiStyle.YELLOW, k)]), PackedVector2Array())
		x += step


## Fine di una sortita: i punti salgono e le stelle si accendono mentre scoppia quello che è rimasto.
func _draw_sortie() -> void:
	var s := sim.sortie
	var k := _ease()
	var won := s.state == Sortie.State.WON
	UiStyle.band(self, Rect2(centre - 540.0, y - 190.0, 1080.0, 330.0 if won else 200.0), Color(UiStyle.NAVY, 0.62 * k))
	UiStyle.text(self, UiStyle.spaced(UiStyle.BOLD, 5), Vector2(centre, y - 124.0), s.goal.title, 34, Color(UiStyle.BRASS, k), HORIZONTAL_ALIGNMENT_CENTER, 8)
	if not won:
		UiStyle.text(self, UiStyle.spaced(UiStyle.TITLE, 4), Vector2(centre, y - 44.0), "OUT OF FUEL", 88, Color(UiStyle.CREAM, k), HORIZONTAL_ALIGNMENT_CENTER, 14)
		UiStyle.text(self, UiStyle.spaced(UiStyle.BOLD, 4), Vector2(centre, y - 8.0), s.goal.missing(s.left()), 40, Color(UiStyle.YELLOW, k), HORIZONTAL_ALIGNMENT_CENTER, 10)
		return
	_stars = move_toward(_stars, s.stars(sim), get_process_delta_time() * 3.0)
	StarRow.paint(self, Vector2(centre, y - 22.0), _stars, 150.0, k)
	UiStyle.text(self, UiStyle.spaced(UiStyle.DIGITS, 2), Vector2(centre, y + 116.0), K.fmt_int(s.worth(sim)), 64, Color(UiStyle.CREAM, k), HORIZONTAL_ALIGNMENT_CENTER, 10)


func _draw_clear() -> void:
	var k := _ease()
	var grow := 1.0 - pow(1.0 - _tally, 3.0)
	var rows := [["STAGE SCORE", K.fmt_int(sim.stage_points() * grow)], ["BEST COMBO", str(roundi(sim.best_combo * grow))], ["COINS", str(roundi(sim.coin_count * grow))]]
	var m := sim.mission
	if m != null and m.state == Mission.State.OVER:
		rows.append(["%s SAVED" % m.data.noun(), "%d OF %d" % [m.saved(), m.allies.size()]])
	var rows_end := y + 106.0 + rows.size() * 52.0
	UiStyle.band(self, Rect2(centre - 540.0, y - 170.0, 1080.0, rows_end + 38.0 - y + 170.0), Color(UiStyle.NAVY, 0.68 * k))
	UiStyle.text(self, UiStyle.spaced(UiStyle.BOLD, 5), Vector2(centre, y - 104.0), sim.stage.heading(), 32, Color(UiStyle.BRASS, k), HORIZONTAL_ALIGNMENT_CENTER, 8)
	UiStyle.text(self, UiStyle.spaced(UiStyle.TITLE, 4), Vector2(centre, y), "STAGE CLEAR", 116, Color(UiStyle.YELLOW, k), HORIZONTAL_ALIGNMENT_CENTER, 14)
	var f := UiStyle.spaced(UiStyle.DIGITS, 2)
	for i in rows.size():
		var a := k * clampf(_tally * 4.0 - i * 0.5, 0.0, 1.0)
		var at := y + 72.0 + i * 52.0
		UiStyle.text(self, f, Vector2(centre - 260.0, at), rows[i][0], 38, Color(UiStyle.DIM, a), HORIZONTAL_ALIGNMENT_LEFT, 8)
		UiStyle.text(self, f, Vector2(centre + 260.0, at), rows[i][1], 44, Color(UiStyle.CREAM, a), HORIZONTAL_ALIGNMENT_RIGHT, 8)
	var after := Campaign.next_of(sim.stage.number)
	if after > 0 and sim.phase_t > 2.0:
		var next := Campaign.stage(after).place()
		UiStyle.text(self, UiStyle.spaced(UiStyle.BOLD, 4), Vector2(centre, rows_end), "NEXT  %s" % next, 38, Color(UiStyle.YELLOW, k * clampf((sim.phase_t - 2.0) * 3.0, 0.0, 1.0)), HORIZONTAL_ALIGNMENT_CENTER, 8)
