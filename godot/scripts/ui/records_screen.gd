class_name RecordsScreen
extends UiScreen
## Registro di volo: grado, primati e migliori partite, battuti a macchina su carta.
## Sul sito c'è anche la classifica condivisa, con i trofei vinti.

## Il grado sale con le missioni della campagna vinte: [quante ne servono, nome], dal più alto.
const RANKS := [[50, "SQUADRON LEGEND"], [35, "ACE COMMANDER"], [20, "FLIGHT ACE"], [5, "VETERAN"], [0, "ROOKIE"]]

var _head: HBoxContainer
var _rank: PanelContainer
var _log: PanelContainer
var _lines: VBoxContainer
var _tabs: HBoxContainer
var _shared := false


func build() -> void:
	var back := Backdrop.create(&"victory")
	back.shade_top = 0.7
	back.shade_bottom = 0.75
	add_child(back)
	_head = header("RECORDS")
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
			["CAMPAIGN STARS", "%d / %d" % [Profile.sortie_total(), Sorties.COUNT * 3]], ["FLIGHTS", str(Profile.runs_played)], ["COINS", K.fmt_int(Profile.total_coins)]]:
		var v := column(-4)
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var small := label(s[0], &"SmallLabel", HORIZONTAL_ALIGNMENT_CENTER)
		small.add_theme_font_size_override(&"font_size", 28)
		v.add_child(small)
		v.add_child(label(s[1], &"ValueLabel", HORIZONTAL_ALIGNMENT_CENTER))
		g.add_child(v)
	if Profile.survival.runs > 0:
		c.add_child(HSeparator.new())
		var w := Profile.survival
		c.add_child(label("ROTTEN SKIES: WAVE %d · %s POINTS · %s ZOMBIES DOWN" % [w.wave, K.fmt_int(w.score), K.fmt_int(w.kills)], &"SmallLabel", HORIZONTAL_ALIGNMENT_CENTER))
	_tabs = row(18)
	add_child(_tabs)
	for t: Array in [["MY MISSIONS", false], ["SQUADRON BOARD", true]]:
		var b := UiButton.create(t[0], _switch.bind(t[1]), false, &"", 120)
		_tabs.add_child(b)
	_log = panel(&"PaperPanel")
	add_child(_log)
	_lines = column(12)
	_log.add_child(_lines)
	_fill()
	ui.board.updated.connect(_on_board)
	ui.board.refresh()
	enter([_rank, _tabs, _log])


static func rank_name() -> String:
	var won := Profile.missions_cleared()
	return RANKS.filter(func(r: Array) -> bool: return won >= r[0])[0][1]


func _switch(shared: bool) -> void:
	_shared = shared
	_fill()
	_relayout()


func _on_board() -> void:
	_fill()
	_relayout()


func _fill() -> void:
	_tabs.visible = ui.board.online
	_shared = _shared and ui.board.online
	mark_tab(_tabs.get_child(0) as UiButton, not _shared, 42)
	mark_tab(_tabs.get_child(1) as UiButton, _shared, 42)
	for c in _lines.get_children():
		_lines.remove_child(c)
		c.queue_free()
	if _shared:
		_fill_board()
		return
	_lines.add_child(label("TOP MISSIONS", &"InkLabel"))
	if Profile.top_runs.is_empty():
		_lines.add_child(label("No missions on record.\nYour first flight goes here.", &"TypedLabel"))
	for i in Profile.top_runs.size():
		var r: Dictionary = Profile.top_runs[i]
		var mode := Difficulty.of(StringName(str(r.get("mode", ""))))
		_line(i + 1, int(r.score), Campaign.pilot(StringName(str(r.get("pilot", "")))).plane_name + ("" if mode.id == &"normal" else " · " + mode.title),
				"M%d" % Sorties.number(int(r.sortie)) if r.has("sortie") else _stage_tag(int(r.get("stage", 1))), false)


func _fill_board() -> void:
	var b := ui.board
	_lines.add_child(label("SQUADRON BOARD", &"InkLabel"))
	if b.rows.is_empty():
		_lines.add_child(label("No pilots on the board yet.\nThe first record is yours.", &"TypedLabel"))
	for i in b.rows.size():
		var r: Dictionary = b.rows[i]
		var who := str(r.get("nome", ""))
		_line(i + 1, int(r.get("best", 0)), "PILOT" if who == "" else who.left(16), _stage_tag(int(r.get("lvl", 1))), i + 1 == b.place)
	var honors := label("", &"TypedLabel")
	honors.add_theme_font_size_override(&"font_size", 28)
	honors.add_theme_color_override(&"font_color", UiStyle.GREASE)
	_lines.add_child(honors)
	var words := "Finish a flight to get on the board." if b.place == 0 else ""
	if b.me == 0:
		words = "Sign in to %s to get on the board." % SiteAccount.title()
	elif not b.trophies.is_empty():
		words = "%s trophies: %s." % [SiteAccount.title(), ", ".join(b.trophies)]
	write(honors, words, _paper_width() / big - 100.0)


## I voli lunghi di una volta e la classifica del sito contano i luoghi: si scrive la prima missione di quel luogo.
static func _stage_tag(stage: int) -> String:
	return "M%d" % Sorties.number(Sorties.of_place(stage)[0])


func _line(n: int, score: int, who: String, tag: String, mine: bool) -> void:
	var h := row(16)
	for part: Array in [["%d." % n, 62, HORIZONTAL_ALIGNMENT_RIGHT], [K.fmt_int(score), 200, HORIZONTAL_ALIGNMENT_RIGHT],
			[who, 0, HORIZONTAL_ALIGNMENT_LEFT], [tag, 70, HORIZONTAL_ALIGNMENT_RIGHT]]:
		var l := label(part[0], &"TypedLabel", part[2])
		l.add_theme_font_size_override(&"font_size", 32)
		if mine:
			l.add_theme_color_override(&"font_color", UiStyle.GREASE)
		if part[1] == 0:
			l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			l.clip_text = true
		l.custom_minimum_size.x = part[1]
		h.add_child(l)
	_lines.add_child(h)


func arrange() -> void:
	place(_head, Rect2(area.position + Vector2(36, 32), Vector2(area.size.x - 72, 124)))
	var top := area.position.y + 190.0
	var w := _paper_width()
	var rh := tall(_rank)
	var th := tall(_tabs) + 24.0 if _tabs.visible else 0.0
	if wide:
		place_big(_rank, Rect2(size.x / 2.0 - w - 30.0, top + 80.0, w, rh))
		place_big(_tabs, Rect2(size.x / 2.0 + 30.0, top + 80.0, w, tall(_tabs)))
		place_big(_log, Rect2(size.x / 2.0 + 30.0, top + 80.0 + th, w, maxf(rh - th, tall(_log))))
	else:
		place_big(_rank, Rect2(size.x / 2.0 - w / 2.0, top, w, rh))
		place_big(_tabs, Rect2(size.x / 2.0 - w / 2.0, top + rh + 34.0, w, tall(_tabs)))
		place_big(_log, Rect2(size.x / 2.0 - w / 2.0, top + rh + 34.0 + th, w, maxf(360.0, tall(_log))))


func _paper_width() -> float:
	return minf(1150.0 * big, area.size.x * 0.44) if wide else minf(1000.0, area.size.x - 60.0)


func hints() -> Array:
	return super() + shoulder_hints(_tabs.get_child(0), _tabs.get_child(1))


func _unhandled_input(event: InputEvent) -> void:
	if ui.top() == self and _tabs.visible and (event.is_action_pressed(&"ui_page_up") or event.is_action_pressed(&"ui_page_down")):
		_switch(event.is_action_pressed(&"ui_page_down"))


func first_focus() -> Control:
	return _head.get_child(0) as Control
