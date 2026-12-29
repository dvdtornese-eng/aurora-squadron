class_name DebriefScreen
extends UiScreen
## Fine partita: rapporto battuto a macchina, primato e scelta di cosa fare. Vale per la sconfitta e per la vittoria finale.

const COUNT_TIME := 1.1

var _panel: PanelContainer
var _head: VBoxContainer
var _menu: VBoxContainer
var _main: UiButton
var _shop: UiButton
## Dove porta «indietro».
var _home: UiButton
var _score: Label
var _stamp: Label
var _t := 0.0
var _won := false
## Vero se si torna dalle ondate, che hanno righe e primati loro.
var _waves := false
var _board: Label
var _board_row: HBoxContainer


func build() -> void:
	_won = args.won
	_waves = args.has("wave")
	var back := Backdrop.create(&"victory" if _won else &"defeat")
	back.shade_top = 0.5
	back.shade_bottom = 0.6
	add_child(back)
	var stage := Campaign.stage(int(args.stage))
	_head = column(2)
	_head.draw.connect(func() -> void: UiStyle.band(_head, Rect2(Vector2(-60.0, 0.0), _head.size + Vector2(120.0, 0.0)), Color(UiStyle.NAVY, 0.62)))
	add_child(_head)
	var fate := "ALL %d STAGES FLOWN" % Campaign.STAGE_COUNT if _won else "SHOT DOWN IN %s" % stage.heading()
	if _waves:
		fate = "ROTTEN SKIES · WAVE %d" % args.wave
	var over := label("%s · %s" % [fate, Difficulty.of(StringName(args.mode)).title], &"EyebrowLabel", HORIZONTAL_ALIGNMENT_CENTER)
	over.add_theme_color_override(&"font_color", UiStyle.CREAM)
	_head.add_child(over)
	var title := label("CAMPAIGN WON" if _won else "OVERRUN" if _waves else "MISSION FAILED", &"TitleLabel", HORIZONTAL_ALIGNMENT_CENTER)
	title.add_theme_font_size_override(&"font_size", 112)
	title.add_theme_color_override(&"font_shadow_color", Color(UiStyle.NAVY, 0.6))
	title.add_theme_constant_override(&"shadow_offset_y", 6)
	title.add_theme_constant_override(&"shadow_outline_size", 12)
	if _won:
		title.add_theme_color_override(&"font_color", UiStyle.YELLOW)
	_head.add_child(title)
	_build_report(stage)
	_build_menu(stage)
	enter([_head, _panel, _menu])
	Audio.suona(&"ui_carta")


func _build_report(stage: StageData) -> void:
	_panel = panel(&"PaperPanel")
	add_child(_panel)
	var c := column(10)
	_panel.add_child(c)
	c.add_child(label("AFTER ACTION REPORT", &"InkSmallLabel"))
	var line := ColorRect.new()
	line.color = Color(UiStyle.INK, 0.5)
	line.custom_minimum_size.y = 3
	c.add_child(line)
	_score = label("0", &"InkLabel")
	_score.add_theme_font_size_override(&"font_size", 116)
	c.add_child(_score)
	var pilot := Campaign.pilot(StringName(args.pilot))
	var rows: Array[Array] = [["Stage", stage.place().capitalize()], ["Aircraft", pilot.plane_name], ["Distance", K.fmt_km(args.distance)],
			["Best combo", str(args.combo)], ["Coins", "%s (%s to spend)" % [K.fmt_int(args.coins), K.fmt_int(Profile.wallet())]],
			["Flight XP", xp_words(int(args.get("xp", 0)), pilot.id)], ["Best score", K.fmt_int(Profile.best_score)], ["Squadron board", ""]]
	if _waves:
		rows[0] = ["Zombies down", K.fmt_int(args.kills)]
		rows[2] = ["Best wave", str(Profile.survival.wave)]
		rows[6] = ["Best score", K.fmt_int(Profile.survival.score)]
	if int(args.get("grade_up", 0)) > 0:      # un grado nuovo apre pezzi in officina
		rows.insert(rows.size() - 1, ["Promoted", Garage.GRADE_NAMES[int(args.grade_up) - 1].capitalize()])
	for r in rows:
		var h := row(8)
		h.add_child(label(r[0], &"TypedLabel"))
		var dots := label("." .repeat(60), &"TypedLabel")
		dots.clip_text = true
		dots.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		dots.modulate.a = 0.4
		h.add_child(dots)
		h.add_child(label(r[1], &"TypedLabel"))
		c.add_child(h)
		_board_row = h
	_board = _board_row.get_child(2) as Label
	_board_row.visible = ui.board.online and ui.board.me != 0 and not _waves
	ui.board.updated.connect(_on_board)
	_on_board()
	if args.get("record", false):
		_stamp = label("NEW RECORD", &"InkLabel", HORIZONTAL_ALIGNMENT_CENTER)
		_stamp.add_theme_color_override(&"font_color", UiStyle.GREASE)
		_stamp.add_theme_font_size_override(&"font_size", 54)
		var edge := StyleBoxFlat.new()
		edge.bg_color = Color(UiStyle.GREASE, 0.07)
		edge.border_color = UiStyle.GREASE
		edge.set_border_width_all(6)
		edge.set_corner_radius_all(8)
		edge.set_content_margin_all(10)
		edge.content_margin_left = 24
		edge.content_margin_right = 24
		_stamp.add_theme_stylebox_override(&"normal", edge)
		_stamp.rotation = deg_to_rad(-6.0)
		_stamp.modulate.a = 0.0
		add_child(_stamp)


## Il posto nella classifica del sito, quando risponde. Un trofeo appena vinto prende la riga per sé.
func _on_board() -> void:
	var b := ui.board
	if b.sending:
		_board.text = "SENDING"
	elif not b.online:
		_board.text = "NOT SENT"
	else:
		_board.text = "NO. %d" % b.place if b.place > 0 else "LOGGED"
	if not b.fresh.is_empty():
		(_board_row.get_child(0) as Label).text = "New trophy"
		_board.text = b.fresh[0]


func _build_menu(stage: StageData) -> void:
	_menu = column(18)
	add_child(_menu)
	if _won:
		_main = UiButton.create("MENU", func() -> void: ui.menu_requested.emit(), true, &"ui_home", 156)
		_menu.add_child(_main)
		_home = _main
	elif args.boss:
		_main = UiButton.create("", func() -> void: ui.boss_retry_requested.emit(), true, &"", 166)
		_main.two_lines("RETRY THE BOSS", "FULL ARMOR · NO STAGE BONUS")
		_main.sound = &"ui_avvia"
		_menu.add_child(_main)
		_menu.add_child(UiButton.create("RESTART STAGE", func() -> void: ui.retry_requested.emit()))
	else:
		_main = UiButton.create("", func() -> void: ui.retry_requested.emit(), true, &"", 166)
		_main.two_lines("FLY AGAIN", "FROM THE FIRST WAVE" if _waves else "%s · %s" % ["BONUS" if stage.bonus else "STAGE %d" % stage.number, stage.place()])
		_main.sound = &"ui_avvia"
		_menu.add_child(_main)
	var r := row(18)
	_shop = UiButton.create("HANGAR", ui.open.bind(&"hangar", {"stage": 1 if _won else int(args.stage), "retry": not _won, "boss": args.boss, "tab": shop_tab()}))
	if _won:
		r.add_child(_shop)
		r.add_child(UiButton.create("CREDITS", ui.open.bind(&"credits")))
	else:      # l'uscita, l'hangar, la difficoltà: lo stesso ordine del risultato di un quadro
		_home = UiButton.create("MENU", func() -> void: ui.menu_requested.emit())
		for b: UiButton in [_home, _shop, ModeButton.new(ui)]:
			r.add_child(b)
	_menu.add_child(r)


func arrange() -> void:
	call_to_shop(_shop)
	# In altezza ci deve stare tutto: qui si ingrandisce solo quanto basta.
	var bare := 0.0
	for p: Control in [_head, _panel, _menu]:
		bare += p.get_combined_minimum_size().y
	big = minf(minf(big, 1.15), (area.size.y - 88.0 - 48.0) / bare)
	var w := minf(940.0 * big, area.size.x - 90.0)
	var head_h := tall(_head)
	var paper_h := tall(_panel)
	var menu_h := tall(_menu)
	var gap := 44.0
	var y := area.position.y + maxf(24.0, (area.size.y - head_h - paper_h - menu_h - gap * 2.0) * 0.5)
	var x := size.x / 2.0 - w / 2.0
	place_big(_head, Rect2(x - 40.0, y, w + 80.0, head_h))
	place_big(_panel, Rect2(x, y + head_h + gap, w, paper_h))
	place_big(_menu, Rect2(x, _panel.position.y + paper_h + gap, w, menu_h))
	if _stamp != null:
		# In alto a destra: lì un punteggio di sette cifre non ci arriva.
		_stamp.position = Vector2(x + w - _stamp.get_combined_minimum_size().x - 34.0, _panel.position.y - 4.0)


func hints() -> Array:
	return [[_home, JOY_BUTTON_B, "ESC"]]


func leave() -> bool:
	_home.pressed.emit()
	return true


func sudden() -> bool:
	return true


func first_focus() -> Control:
	return _main


func _process(delta: float) -> void:
	if _t > COUNT_TIME + 0.4:
		return
	_t += delta
	var k := 1.0 if Settings.reduced_motion else clampf(_t / COUNT_TIME, 0.0, 1.0)
	_score.text = K.fmt_int(args.score * (1.0 - pow(1.0 - k, 3.0)))
	if _stamp != null and _t >= COUNT_TIME and _stamp.modulate.a == 0.0:
		_stamp.pivot_offset = _stamp.size / 2.0
		_stamp.modulate.a = 1.0
		_stamp.scale = Vector2(1.7, 1.7)
		_stamp.create_tween().tween_property(_stamp, ^"scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		Audio.suona(&"record")
