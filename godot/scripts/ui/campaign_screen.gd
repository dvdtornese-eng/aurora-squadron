class_name CampaignScreen
extends UiScreen
## Scelta del quadro sulla carta: la scheda del teatro e il decollo. Si parte solo dai quadri già raggiunti.

## Altezza della fascia con il titolo: la carta comincia sotto.
const HEAD := 170.0

var stage := 1
var _chart: ChartView
var _head: HBoxContainer
var _card: PanelContainer
var _bar: HBoxContainer
var _go: UiButton
var _eyebrow: Label
var _title: Label
var _date: Label
var _brief: Label
var _target: Label
var _best: Label
var _mission: Label


func build() -> void:
	_chart = ChartView.new()
	_chart.set_anchors_preset(Control.PRESET_FULL_RECT)
	_chart.reached = Profile.stage_reached
	add_child(_chart)
	_chart.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_chart.stage_tapped.connect(_select)
	var veil := Control.new()
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	veil.draw.connect(func() -> void: _draw_veil(veil))
	add_child(veil)
	_head = header("CAMPAIGN")
	add_child(_head)
	_build_card()
	_bar = row(18)
	add_child(_bar)
	_bar.add_child(UiButton.symbol(&"ui_arrow_left", _step.bind(-1), 140))
	_go = UiButton.create("LAUNCH", _launch, true, &"", 140)
	_go.sound = &"ui_avvia"
	_bar.add_child(_go)
	_bar.add_child(UiButton.symbol(&"ui_arrow_right", _step.bind(1), 140))
	stage = clampi(int(args.get("stage", Profile.stage_reached)), 1, Campaign.STAGE_COUNT)
	_show(true)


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


## Dietro al titolo la carta non si deve leggere: il cartiglio in alto si confonderebbe con lui.
func _draw_veil(on: Control) -> void:
	var solid := area.position.y + HEAD
	on.draw_rect(Rect2(0, 0, size.x, solid), UiStyle.NAVY)
	UiStyle.shade(on, Rect2(0, solid, size.x, 150), UiStyle.NAVY, Color(UiStyle.NAVY, 0.0))


func arrange() -> void:
	var w := 880.0 * big if wide else minf(980.0, area.size.x - 60.0)
	write(_brief, Campaign.stage(stage).brief, w / big - 100.0)
	var h := tall(_card)
	var bar_h := tall(_bar)
	var top := area.position.y + HEAD
	place(_head, Rect2(area.position + Vector2(36, 32), Vector2(area.size.x - 72, 124)))
	if wide:
		var x := area.end.x - w - 80.0
		var y := area.position.y + (area.size.y - h - bar_h - 30.0) / 2.0
		place_big(_card, Rect2(x, y, w, h))
		place_big(_bar, Rect2(x, y + h + 30.0, w, bar_h))
		_chart.clear_area = Rect2(0, top, x, size.y - top)
		_chart.base_zoom = 1.25
	else:
		var x := size.x / 2.0 - w / 2.0
		place_big(_bar, Rect2(x, area.end.y - bar_h - 40.0, w, bar_h))
		place_big(_card, Rect2(x, _bar.position.y - h - 26.0, w, h))
		_chart.clear_area = Rect2(0, top, size.x, _card.position.y - top)
		_chart.base_zoom = 0.92


func first_focus() -> Control:
	return _go


func hints() -> Array:
	return [["SELECT", [JOY_BUTTON_A], ["ENTER"]], ["THEATRE", [JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_RIGHT_SHOULDER], ["PG UP", "PG DN"]], ["BACK", [JOY_BUTTON_B], ["ESC"]]]


func _step(by: int) -> void:
	_select(wrapi(stage + by, 1, Campaign.STAGE_COUNT + 1))


func _select(n: int) -> void:
	if n == stage:
		return
	stage = n
	Audio.suona(&"ui_carta")
	_show(false)


func _show(at_once: bool) -> void:
	var s := Campaign.stage(stage)
	var open := stage <= Profile.stage_reached
	_eyebrow.text = "THEATRE %02d" % stage
	_title.text = s.title.get_slice(" · ", 0)
	_title.add_theme_font_size_override(&"font_size", UiStyle.fit(UiStyle.TITLE, _title.text, 840.0 if not wide else 760.0, 72))
	_date.text = s.title.get_slice(" · ", 1)
	var best: int = Profile.stage_best.get(stage, 0)
	_target.text = "TARGET  %s" % s.boss_name
	_best.text = "BEST  %s" % K.fmt_int(best) if best > 0 else ""
	_mission.visible = s.mission != null
	if s.mission != null:
		var saved: int = Profile.mission_best.get(stage, 0)
		_mission.text = "MISSION  %s" % s.mission.title + ("  ·  BEST %d SAVED" % saved if saved > 0 else "")
	_go.disabled = not open
	_go.text = "LAUNCH" if open else "LOCKED"
	_relayout()
	_chart.go_to(stage, at_once)


func _launch() -> void:
	ui.open(&"hangar", {"stage": stage})


func _unhandled_input(event: InputEvent) -> void:
	if ui.top() != self:
		return
	if event.is_action_pressed(&"ui_page_up"):
		_step(-1)
	elif event.is_action_pressed(&"ui_page_down"):
		_step(1)
