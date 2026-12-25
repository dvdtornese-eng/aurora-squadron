class_name SortieResultScreen
extends UiScreen
## Il risultato di un quadro: le stelle che si accendono una alla volta, com'è andata con ognuna, e subito il prossimo volo.
## Argomento: il risultato di `Game.run_ended`.

## Quando si accende la prima stella, e ogni quanto le altre.
const FIRST_STAR := 0.45
const STAR_EVERY := 0.42
const COUNT_TIME := 1.1
## Una stella presa e una mancata, sulla carta.
const STAR_ON := Color("d08a10")
const STAR_OFF := Color("b3a98e")

var _head: VBoxContainer
var _stars: StarRow
var _panel: PanelContainer
var _score: Label
var _menu: VBoxContainer
var _main: UiButton
var _shop: UiButton
## Dove porta «indietro».
var _map: UiButton
var _t := 0.0
var _rung := 0


func build() -> void:
	var goal := Sorties.goal(args.sortie)
	var back := Backdrop.create(&"victory" if args.won else &"defeat")
	back.shade_top = 0.6
	back.shade_bottom = 0.65
	add_child(back)
	_head = column(2)
	_head.draw.connect(func() -> void: UiStyle.band(_head, Rect2(Vector2(-60.0, 0.0), _head.size + Vector2(120.0, 0.0)), Color(UiStyle.NAVY, 0.62)))
	add_child(_head)
	var over := label(_over(), &"EyebrowLabel", HORIZONTAL_ALIGNMENT_CENTER)
	over.add_theme_color_override(&"font_color", UiStyle.CREAM)
	_head.add_child(over)
	# Chi ci è andato vicino deve saperlo: è la voglia di riprovare.
	var title := label(_headline(), &"TitleLabel", HORIZONTAL_ALIGNMENT_CENTER)
	title.add_theme_font_size_override(&"font_size", UiStyle.fit(UiStyle.TITLE, title.text, 860.0, 104))
	title.add_theme_color_override(&"font_shadow_color", Color(UiStyle.NAVY, 0.6))
	title.add_theme_constant_override(&"shadow_outline_size", 12)
	if args.won:
		title.add_theme_color_override(&"font_color", UiStyle.YELLOW)
	_head.add_child(title)
	_stars = StarRow.create(0, 190.0)
	add_child(_stars)
	_build_report(goal)
	_build_menu()
	enter([_head, _panel, _menu])
	Audio.suona(&"ui_carta")


func _over() -> String:
	return "MISSION %d · %s · %s" % [Sorties.number(args.sortie), Campaign.stage(args.stage).place(), Difficulty.of(StringName(args.mode)).title]


func _headline() -> String:
	return "MISSION COMPLETE" if args.won else "SO CLOSE" if args.close else "NOT THIS TIME"


func _won_line() -> String:
	return "MISSION COMPLETE"


func _hits_line(goal: Sorties.Plan) -> String:
	return "%s, %d AT MOST" % ["NO HITS TAKEN" if args.hits == 0 else "1 HIT TAKEN" if args.hits == 1 else "%d HITS TAKEN" % args.hits, goal.hits]


func _map_name() -> String:
	return "MAP"


func _next_name() -> String:
	return "NEXT MISSION"


func _is_last() -> bool:
	return args.sortie == Sorties.last()


func _next() -> int:
	return Sorties.after(args.sortie)


func _best_points() -> int:
	return Profile.sortie_best.get(args.sortie, 0)


func _build_report(goal: Sorties.Plan) -> void:
	_panel = panel(&"PaperPanel")
	add_child(_panel)
	var c := column(8)
	_panel.add_child(c)
	c.add_child(label(goal.type_name(), &"InkSmallLabel"))
	var told := label(goal.name if args.won else args.short, &"InkLabel")
	told.add_theme_color_override(&"font_color", Color("3f7d3a") if args.won else UiStyle.GREASE)
	told.add_theme_font_size_override(&"font_size", UiStyle.fit(UiStyle.TITLE, told.text, 800.0, 72))
	c.add_child(told)
	var orders: Array = args.orders
	var told_of: Array[String] = [_won_line() if args.won else goal.main.words(),
		" · ".join(orders.map(func(o: Dictionary) -> String: return o.text)), _hits_line(goal)]
	for i in told_of.size():
		c.add_child(star_line(told_of[i], STAR_ON if args.won and args.marks[i] else STAR_OFF, &"InkSmallLabel", 820.0))
	var line := ColorRect.new()
	line.color = Color(UiStyle.INK, 0.5)
	line.custom_minimum_size.y = 3
	c.add_child(line)
	_score = _line(c, "Points", "0")
	if args.won:
		_line(c, "Best", K.fmt_int(_best_points()) + (" · NEW" if args.record else ""))
	_line(c, "Coins", "%s (%s to spend)" % [K.fmt_int(args.coins), K.fmt_int(Profile.wallet())])
	_line(c, "Star powers", "%s points to spend" % K.fmt_int(Profile.power_points()))
	if int(args.get("grade_up", 0)) > 0:      # un grado nuovo apre pezzi in officina
		_line(c, "Promoted", Garage.GRADE_NAMES[int(args.grade_up) - 1].capitalize())
	_add_news(c)


## Che cosa si è vinto con questo volo.
func _add_news(c: VBoxContainer) -> void:
	var wings := StringName(args.get("wings", ""))
	var news: Array[String] = []
	if wings != &"":
		news.append("NEW PLANE: %s" % Campaign.pilot(wings).plane_name)
	if args.won and Ladder.PRIZES.has(args.sortie):
		news.append("%s: %s" % ["UPGRADE" if Ladder.PRIZES[args.sortie] in Ladder.UPGRADES else "NEW WEAPON", Ladder.prize_name(Ladder.PRIZES[args.sortie])])
	for words in news:
		var won := label(words, &"InkLabel")
		won.add_theme_color_override(&"font_color", Color("a8670f"))
		won.add_theme_font_size_override(&"font_size", UiStyle.fit(UiStyle.TITLE, won.text, 800.0, 54))
		c.add_child(won)


func _line(to: VBoxContainer, what: String, value: String) -> Label:
	var h := row(8)
	h.add_child(label(what, &"TypedLabel"))
	var dots := label(".".repeat(60), &"TypedLabel")
	dots.clip_text = true
	dots.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dots.modulate.a = 0.4
	h.add_child(dots)
	var l := label(value, &"TypedLabel")
	h.add_child(l)
	to.add_child(h)
	return l


func _build_menu() -> void:
	_menu = column(18)
	add_child(_menu)
	var again := func() -> void: ui.retry_requested.emit()
	var to_map := func() -> void: ui.map_requested.emit(args.sortie)
	var last := _is_last()
	if not args.won:
		_main = UiButton.create("FLY AGAIN", again, true, &"ui_retry", 166)
	elif last:
		_main = UiButton.create(_map_name(), to_map, true, &"", 166)
	else:
		_main = UiButton.create("", func() -> void: ui.sortie_requested.emit(_next()), true, &"", 166)
		_main.two_lines(_next_name(), Sorties.goal(_next()).name)
	_main.sound = &"ui_avvia"
	var fly := row(18)
	fly.add_child(fly_beside(args.sortie, -1, 166))
	fly.add_child(_main)
	if not args.won:      # vinto, avanti ci porta già il pulsante grande
		fly.add_child(fly_beside(args.sortie, 1, 166))
	_menu.add_child(fly)
	var r := row(18)
	if args.won:
		r.add_child(UiButton.create("FLY AGAIN", again))
	_map = _main if args.won and last else UiButton.create(_map_name(), to_map)
	if _map != _main:
		r.add_child(_map)
	_shop = UiButton.create("HANGAR", ui.open.bind(&"hangar", {"stage": args.stage, "sortie": args.sortie}))
	r.add_child(_shop)
	if not args.won:
		r.add_child(ModeButton.new(ui))
	_menu.add_child(r)


func arrange() -> void:
	call_to_shop(_shop)
	var gap := 40.0
	var parts: Array[Control] = [_head, _stars, _panel, _menu]
	# In altezza ci deve stare tutto: qui si ingrandisce solo quanto basta.
	var bare := parts.reduce(func(sum: float, p: Control) -> float: return sum + p.get_combined_minimum_size().y, 0.0) as float
	big = minf(minf(big, 1.15), (area.size.y - gap * 3.0 - 48.0) / bare)
	var w := minf(940.0 * big, area.size.x - 90.0)
	var h := parts.reduce(func(sum: float, p: Control) -> float: return sum + tall(p), gap * 3.0) as float
	var x := size.x / 2.0 - w / 2.0
	var y := area.position.y + maxf(24.0, (area.size.y - h) * 0.5)
	for p in parts:
		place_big(p, Rect2(x, y, w, tall(p)))
		y += tall(p) + gap


func hints() -> Array:
	return [[_map, JOY_BUTTON_B, "ESC"]]


func leave() -> bool:
	_map.pressed.emit()
	return true


func sudden() -> bool:
	return true


func first_focus() -> Control:
	return _main


func _process(delta: float) -> void:
	if _t > FIRST_STAR + STAR_EVERY * StarRow.MAX + COUNT_TIME:
		return
	_t += delta
	var k := 1.0 if Settings.reduced_motion else clampf(_t / COUNT_TIME, 0.0, 1.0)
	_score.text = K.fmt_int(args.stage_points * (1.0 - pow(1.0 - k, 3.0)))
	_stars.lit = args.stars if Settings.reduced_motion else clampf((_t - FIRST_STAR) / STAR_EVERY, 0.0, args.stars)
	if _rung < args.stars and _t > FIRST_STAR + STAR_EVERY * (_rung + 0.8):
		_rung += 1
		Audio.suona(&"record" if _rung == StarRow.MAX else &"ui_conferma")
