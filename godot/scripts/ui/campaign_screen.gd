class_name CampaignScreen
extends UiScreen
## Scelta del quadro: una pagina per capitolo, con la sua mappa, la scheda della tappa e il decollo.
## Si parte solo dai quadri già raggiunti; il bonus si apre finendo il capitolo.

## Altezza della fascia con titolo e capitoli: la mappa comincia sotto.
const HEAD := 226.0
const ROMAN: Array[String] = ["I", "II", "III", "IV"]

var stage := 1
var _map: ChapterView
var _head: HBoxContainer
var _name: Label
var _tabs: Array[UiButton] = []
var _tagline: Label
var _card: PanelContainer
var _bar: VBoxContainer
var _go: UiButton
var _eyebrow: Label
var _title: Label
var _date: Label
var _brief: Label
var _target: Label
var _best: Label
var _mission: Label


func build() -> void:
	_map = ChapterView.new()
	add_child(_map)
	_map.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_map.stage_tapped.connect(_select)
	_build_head()
	_build_card()
	_bar = column(18)
	add_child(_bar)
	# Un volo lungo lasciato a metà si riprende da qui.
	var held := _held_stage()
	if held > 0:
		_bar.add_child(UiButton.create("CONTINUE · STAGE %d%s" % [held, " BOSS" if Profile.checkpoint.has("boss") else ""], func() -> void: ui.continue_requested.emit()))
	var steps := row(18)
	_bar.add_child(steps)
	steps.add_child(UiButton.symbol(&"ui_arrow_left", _step.bind(-1), 140))
	_go = UiButton.create("LAUNCH", _launch, true, &"", 140)
	_go.sound = &"ui_avvia"
	steps.add_child(_go)
	steps.add_child(UiButton.symbol(&"ui_arrow_right", _step.bind(1), 140))
	stage = int(args.get("stage", Profile.stage_reached))
	if stage not in _all():
		stage = Profile.stage_reached
	_show(true)


## Il quadro da cui riprende il volo lungo, o 0. Un salvataggio rovinato può non dirlo: allora non c'è niente da riprendere.
func _held_stage() -> int:
	var at := int(Profile.checkpoint.get("stage", 0))
	return at if at >= 1 and at <= Campaign.STAGE_COUNT else 0


func _build_head() -> void:
	_head = header("")
	add_child(_head)
	_name = _head.get_child(1)
	_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_head.add_theme_constant_override(&"separation", 20)
	var tabs := row(8)
	_head.add_child(tabs)
	for i in Campaign.CHAPTER_COUNT:
		var b := UiButton.create(ROMAN[i], _open_chapter.bind(i + 1))
		b.custom_minimum_size.x = 120
		b.tooltip_text = Campaign.chapter(i + 1).title
		b.sound = &""
		b.add_theme_constant_override(&"icon_max_width", 34)
		tabs.add_child(b)
		_tabs.append(b)
	_tagline = label("", &"")
	_tagline.add_theme_color_override(&"font_shadow_color", Color(UiStyle.NAVY, 0.8))
	_tagline.add_theme_constant_override(&"shadow_outline_size", 10)
	add_child(_tagline)


func _build_card() -> void:
	_card = panel(&"PaperPanel")
	add_child(_card)
	var c := column(4)
	_card.add_child(c)
	var top := row(10)
	_eyebrow = label("", &"InkSmallLabel")
	_eyebrow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(_eyebrow)
	_date = label("", &"InkSmallLabel")
	top.add_child(_date)
	c.add_child(top)
	_title = label("", &"InkLabel")
	c.add_child(_title)
	_brief = label("", &"TypedLabel")
	_brief.custom_minimum_size.y = 172
	_brief.add_theme_constant_override(&"line_spacing", 4)
	c.add_child(_brief)
	_mission = label("", &"InkSmallLabel")
	_mission.add_theme_color_override(&"font_color", UiStyle.GREASE)
	c.add_child(_mission)
	var facts := row(10)
	_target = label("", &"InkSmallLabel")
	_target.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_best = label("", &"InkSmallLabel")
	for l: Label in [_target, _best]:
		l.add_theme_color_override(&"font_color", UiStyle.GREASE)
		facts.add_child(l)
	c.add_child(facts)


func arrange() -> void:
	var w := 880.0 * big if wide else minf(980.0, area.size.x - 60.0)
	write(_brief, Campaign.stage(stage).brief, w / big - 100.0)
	var h := tall(_card)
	var bar_h := tall(_bar)
	var top := area.position.y + HEAD
	place(_head, Rect2(area.position + Vector2(36, 32), Vector2(area.size.x - 72, 124)))
	place(_tagline, Rect2(area.position + Vector2(44, 166), Vector2(area.size.x - 88, 50)))
	if wide:
		var x := area.end.x - w - 80.0
		var y := top + (area.end.y - top - h - bar_h - 30.0) / 2.0
		place_big(_card, Rect2(x, y, w, h))
		place_big(_bar, Rect2(x, y + h + 30.0, w, bar_h))
		_map.clear_area = Rect2(area.position.x, top, x - area.position.x, area.end.y - top - 60.0)
	else:
		var x := size.x / 2.0 - w / 2.0
		place_big(_bar, Rect2(x, area.end.y - bar_h - 40.0, w, bar_h))
		place_big(_card, Rect2(x, _bar.position.y - h - 26.0, w, h))
		_map.clear_area = Rect2(0, top, size.x, _card.position.y - top)


func first_focus() -> Control:
	return _go


func hints() -> Array:
	return [["SELECT", [JOY_BUTTON_A], ["ENTER"]], ["STAGE", [JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_RIGHT_SHOULDER], ["PG UP", "PG DN"]], ["BACK", [JOY_BUTTON_B], ["ESC"]]]


## I quadri che si vedono sulla mappa, nell'ordine in cui si volano.
func _all() -> Array[int]:
	return Campaign.ORDER.filter(func(n: int) -> bool: return n not in Campaign.drafts)


func _step(by: int) -> void:
	var all := _all()
	_select(all[wrapi(all.find(stage) + by, 0, all.size())])


## Un capitolo si apre sull'ultima tappa raggiunta, o sulla prima se è ancora chiuso.
func _open_chapter(n: int) -> void:
	var to := Campaign.chapter(n).stages[0]
	for s in Campaign.chapter(n).stages:
		if Profile.is_open(s):
			to = s
	if Campaign.chapter_of(stage) != n:
		_select(to)


func _select(n: int) -> void:
	if n == stage:
		return
	stage = n
	Audio.suona(&"ui_carta")
	_show(false)


func _show(at_once: bool) -> void:
	var s := Campaign.stage(stage)
	var chapter := Campaign.chapter(Campaign.chapter_of(stage))
	var open := Profile.is_open(stage)
	_name.text = chapter.title
	_name.add_theme_font_size_override(&"font_size", UiStyle.fit(UiStyle.TITLE, _name.text, 336.0, 68))
	_tagline.text = chapter.tagline
	for i in _tabs.size():
		var there := Profile.is_open(Campaign.chapter(i + 1).stages[0])
		_tabs[i].theme_type_variation = &"PrimaryButton" if i + 1 == chapter.number else &""
		_tabs[i].add_theme_font_size_override(&"font_size", 44)
		_tabs[i].text = ROMAN[i] if there else ""
		_tabs[i].icon = null if there else UiStyle.icon(&"ui_lock")
		_tabs[i].icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_eyebrow.text = s.heading()
	_title.text = s.place()
	_title.add_theme_font_size_override(&"font_size", UiStyle.fit(UiStyle.TITLE, _title.text, 840.0 if not wide else 760.0, 72))
	_date.text = s.title.get_slice(" · ", 1)
	var best: int = Profile.stage_best.get(stage, 0)
	_target.text = "TARGET  %s" % (s.boss_name if s.has_boss() else "COINS")
	_best.text = "BEST  %s" % K.fmt_int(best) if best > 0 else ""
	_mission.visible = s.mission != null
	if s.mission != null:
		var saved: int = Profile.mission_best.get(stage, 0)
		_mission.text = "MISSION  %s" % s.mission.title + ("  ·  BEST %d SAVED" % saved if saved > 0 else "")
	_go.disabled = not open
	_go.text = "LAUNCH" if open else "LOCKED"
	_relayout()
	_map.go_to(stage, at_once)


func _launch() -> void:
	ui.open(&"hangar", {"stage": stage})


func _unhandled_input(event: InputEvent) -> void:
	if ui.top() != self:
		return
	if event.is_action_pressed(&"ui_page_up"):
		_step(-1)
	elif event.is_action_pressed(&"ui_page_down"):
		_step(1)
