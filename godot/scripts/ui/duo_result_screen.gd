class_name DuoResultScreen
extends SortieResultScreen
## Il risultato di una partita per due: le stelle sono di tutti e due, i numeri e le medaglie di ognuno.

const INKS: Array[Color] = [Color("1f6f99"), Color("b0621a")]


func _over() -> String:
	return "DUET %d · %s · %s" % [Sorties.number(args.sortie), Campaign.stage(args.stage).place(), Difficulty.of(StringName(args.mode)).title]


func _headline() -> String:
	if not args.won:
		return "SO CLOSE" if args.close else "TRY AGAIN, TOGETHER"
	return "PERFECT DUET" if args.stars == StarRow.MAX else "DUET COMPLETE"


func _won_line() -> String:
	return "MATCH WON"


func _hits_line(goal: Sorties.Plan) -> String:
	var falls: int = args.duet.falls
	return "%s, %d AT MOST" % ["NOBODY FELL" if falls == 0 else "ONE FALL" if falls == 1 else "%d FALLS" % falls, goal.hits]


## P1 a sinistra, P2 a destra: chi ha fatto di più è scritto in grande.
func _add_news(c: VBoxContainer) -> void:
	var duet: Dictionary = args.duet
	var rule := ColorRect.new()
	rule.color = Color(UiStyle.INK, 0.5)
	rule.custom_minimum_size.y = 3
	c.add_child(rule)
	_versus(c, "P1", "", "P2" if duet.friend else "P2 · COMPUTER", 0, 0, true)
	for r: Array in [["PLANES DOWN", duet.kills], ["COINS", duet.coins], ["RESCUES", duet.saves]]:
		_versus(c, str(r[1][0]), r[0], str(r[1][1]), r[1][0], r[1][1], false)
	var cups := GridContainer.new()      # a coppie, per restare bassi anche con quattro medaglie
	cups.columns = 2
	c.add_child(cups)
	for m: Dictionary in duet.medals:
		var h := row(12)
		h.alignment = BoxContainer.ALIGNMENT_CENTER
		h.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var cup := TextureRect.new()
		cup.texture = UiStyle.icon(&"ui_trophy")
		cup.modulate = STAR_ON
		cup.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		cup.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		cup.custom_minimum_size = Vector2(40, 40)
		h.add_child(cup)
		var words := label("%s · %s" % [m.title, "BOTH" if m.who == Duo.BOTH else Duo.NAMES[m.who]], &"InkSmallLabel")
		words.add_theme_color_override(&"font_color", Color("a8670f") if m.who == Duo.BOTH else INKS[m.who])
		h.add_child(words)
		cups.add_child(h)


func _versus(to: VBoxContainer, one: String, what: String, two: String, a: int, b: int, title: bool) -> void:
	var h := row(8)
	for side: Array in [[one, a >= b, 0], [what, false, -1], [two, b >= a, 1]]:
		var l := label(side[0], &"InkLabel" if side[2] >= 0 else &"InkSmallLabel", HORIZONTAL_ALIGNMENT_CENTER)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		l.custom_minimum_size.x = 250.0
		if side[2] >= 0:
			l.add_theme_font_size_override(&"font_size", UiStyle.fit(UiStyle.TITLE, l.text, 250.0, 40 if title or not side[1] or a == b else 48))
			l.add_theme_color_override(&"font_color", INKS[side[2]])
		h.add_child(l)
	to.add_child(h)


func _map_name() -> String:
	return "MATCHES"


func _next_name() -> String:
	return "NEXT DUET"


func _is_last() -> bool:
	return args.sortie == DuoBook.ids().back()


func _next() -> int:
	return DuoBook.beside(args.sortie, 1)


func _best_points() -> int:
	return Profile.duo_best.get(args.sortie, 0)
