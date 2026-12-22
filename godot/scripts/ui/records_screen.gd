class_name RecordsScreen
extends UiScreen
## Registro di volo: grado, primati e migliori partite, battuti a macchina su carta.

const RANKS := [[11, "SQUADRON LEGEND"], [8, "ACE COMMANDER"], [5, "FLIGHT ACE"]]

var _head: HBoxContainer
var _rank: PanelContainer
var _log: PanelContainer


func build() -> void:
	var back := Backdrop.create(&"victory")
	back.shade_top = 0.7
	back.shade_bottom = 0.75
	add_child(back)
	_head = header("FLIGHT LOG")
	add_child(_head)
	_rank = panel()
	add_child(_rank)
	var c := column(8)
	_rank.add_child(c)
	c.add_child(label("CURRENT RANK", &"EyebrowLabel", HORIZONTAL_ALIGNMENT_CENTER))
	var rank := label(rank_name(), &"TitleLabel", HORIZONTAL_ALIGNMENT_CENTER)
	rank.add_theme_color_override(&"font_color", UiStyle.YELLOW)
	c.add_child(rank)
	c.add_child(HSeparator.new())
	var g := GridContainer.new()
	g.columns = 3
	g.add_theme_constant_override(&"v_separation", 22)
	c.add_child(g)
	for s: Array in [["BEST SCORE", K.fmt_int(Profile.best_score)], ["LONGEST FLIGHT", K.fmt_km(Profile.best_distance)], ["BEST COMBO", str(Profile.best_combo)],
			["STAGE REACHED", "%d / %d" % [Profile.stage_reached, Campaign.STAGE_COUNT]], ["SORTIES", str(Profile.runs_played)], ["COINS", K.fmt_int(Profile.total_coins)]]:
		var v := column(-4)
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var small := label(s[0], &"SmallLabel", HORIZONTAL_ALIGNMENT_CENTER)
		small.add_theme_font_size_override(&"font_size", 28)
		v.add_child(small)
		v.add_child(label(s[1], &"ValueLabel", HORIZONTAL_ALIGNMENT_CENTER))
		g.add_child(v)
	_build_log()
	enter([_rank, _log])


static func rank_name() -> String:
	for r: Array in RANKS:
		if Profile.stage_reached >= r[0]:
			return r[1]
	return "VETERAN" if Profile.runs_played >= 5 else "ROOKIE"


func _build_log() -> void:
	_log = panel(&"PaperPanel")
	add_child(_log)
	var c := column(12)
	_log.add_child(c)
	c.add_child(label("TOP SORTIES", &"InkLabel"))
	if Profile.top_runs.is_empty():
		c.add_child(label("No sorties on record.\nYour first flight goes here.", &"TypedLabel"))
	for i in Profile.top_runs.size():
		var r: Dictionary = Profile.top_runs[i]
		var h := row(16)
		for part: Array in [["%d." % (i + 1), 50, HORIZONTAL_ALIGNMENT_RIGHT], [K.fmt_int(r.score), 190, HORIZONTAL_ALIGNMENT_RIGHT],
				[Campaign.pilot(StringName(str(r.get("pilot", "")))).plane_name, 0, HORIZONTAL_ALIGNMENT_LEFT], ["S%d" % int(r.get("stage", 1)), 70, HORIZONTAL_ALIGNMENT_RIGHT]]:
			var l := label(part[0], &"TypedLabel", part[2])
			l.add_theme_font_size_override(&"font_size", 32)
			if part[1] == 0:
				l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			l.custom_minimum_size.x = part[1]
			h.add_child(l)
		c.add_child(h)


func arrange() -> void:
	place(_head, Rect2(area.position + Vector2(36, 32), Vector2(area.size.x - 72, 124)))
	var top := area.position.y + 190.0
	var w := minf(1000.0, area.size.x - 60.0)
	var rh := tall(_rank)
	if wide:
		w = minf(1150.0 * big, area.size.x * 0.44)
		place_big(_rank, Rect2(size.x / 2.0 - w - 30.0, top + 80.0, w, rh))
		place_big(_log, Rect2(size.x / 2.0 + 30.0, top + 80.0, w, maxf(rh, tall(_log))))
	else:
		place_big(_rank, Rect2(size.x / 2.0 - w / 2.0, top, w, rh))
		place_big(_log, Rect2(size.x / 2.0 - w / 2.0, top + rh + 40.0, w, maxf(360.0, tall(_log))))


func first_focus() -> Control:
	return _head.get_child(0) as Control
