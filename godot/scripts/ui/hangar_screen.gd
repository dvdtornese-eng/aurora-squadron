class_name HangarScreen
extends UiScreen
## L'hangar della portaerei: si gira l'aereo, si legge la scheda del pilota e si decolla.
## Con «stage» negli argomenti il pulsante decolla; senza, sceglie il pilota e torna al menu.

const STATS := ["SPEED", "FIRE RATE", "FIREPOWER", "ARMOR"]

var _back: Backdrop
var _plane: AircraftSpin
var _head: HBoxContainer
var _shop: UiButton
var _names: VBoxContainer
var _plane_name: Label
var _role: Label
var _pilot_card: PanelContainer
var _portrait: TextureRect
var _pilot_name: Label
var _tag: Label
var _bio: Label
var _stats_card: PanelContainer
var _bars: Array[StatBar] = []
var _perk: Label
var _bar: HBoxContainer
var _go: UiButton
var _dots: Control
var _index := 0


## Barra di un valore a tacche che si accendono: cinque per i voti dei piloti.
class StatBar extends Control:
	var steps: int
	var value := 0
	var shown := 0.0
	var tint := UiStyle.YELLOW

	func _init(count := 5) -> void:
		steps = count
		custom_minimum_size = Vector2(180, 26)
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		size_flags_vertical = Control.SIZE_SHRINK_CENTER

	func _process(delta: float) -> void:
		if not is_equal_approx(shown, float(value)):
			shown = move_toward(shown, value, delta * 9.0) if not Settings.reduced_motion else float(value)
			queue_redraw()

	func _draw() -> void:
		var w := (size.x - (steps - 1) * 8.0) / steps
		for i in steps:
			var r := Rect2(i * (w + 8.0), 0, w, size.y)
			draw_rect(r, Color(UiStyle.NAVY, 0.75))
			var k := clampf(shown - i, 0.0, 1.0)
			if k > 0.0:
				draw_rect(Rect2(r.position + Vector2(3, 3), Vector2((w - 6.0) * k, size.y - 6.0)), tint)
				draw_rect(Rect2(r.position + Vector2(3, 3), Vector2((w - 6.0) * k, 6.0)), Color(1, 1, 1, 0.28))


func build() -> void:
	_back = Backdrop.create(&"hangar")
	_back.shade_top = 0.55
	_back.shade_bottom = 0.55
	_back.zoom = 1.02
	add_child(_back)
	_plane = AircraftSpin.new()
	_plane.mouse_default_cursor_shape = Control.CURSOR_DRAG
	add_child(_plane)
	_head = header("HANGAR")
	add_child(_head)
	_shop = UiButton.create("UPGRADES", func() -> void: ui.open(&"upgrades", {"pilot": pilot().id}))
	_shop.size_flags_horizontal = Control.SIZE_EXPAND | Control.SIZE_SHRINK_END
	_head.add_child(_shop)
	_names = column(-8)
	_names.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_names.draw.connect(func() -> void: UiStyle.band(_names, Rect2(Vector2(_names.size.x / 2.0 - 520.0, -20.0), Vector2(1040.0, 190.0)), Color(UiStyle.NAVY, 0.85)))
	add_child(_names)
	_plane_name = label("", &"TitleLabel", HORIZONTAL_ALIGNMENT_CENTER)
	_plane_name.add_theme_font_size_override(&"font_size", 88)
	_plane_name.add_theme_color_override(&"font_shadow_color", Color(UiStyle.NAVY, 0.7))
	_plane_name.add_theme_constant_override(&"shadow_offset_y", 5)
	_plane_name.add_theme_constant_override(&"shadow_outline_size", 12)
	_role = label("", &"EyebrowLabel", HORIZONTAL_ALIGNMENT_CENTER)
	_names.add_child(_plane_name)
	_names.add_child(_role)
	_build_pilot()
	_build_stats()
	_dots = Control.new()
	_dots.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dots.draw.connect(_draw_dots)
	add_child(_dots)
	_bar = row(18)
	add_child(_bar)
	_bar.add_child(UiButton.symbol(&"ui_arrow_left", _step.bind(-1), 140))
	_go = UiButton.create("LAUNCH" if args.has("stage") else "SELECT", _done, true, &"", 140)
	_go.sound = &"ui_avvia" if args.has("stage") else &"ui_conferma"
	_bar.add_child(_go)
	_bar.add_child(UiButton.symbol(&"ui_arrow_right", _step.bind(1), 140))
	_index = Campaign.PILOT_IDS.find(Profile.pilot)
	_show()


func _build_pilot() -> void:
	_pilot_card = panel()
	add_child(_pilot_card)
	var r := row(30)
	_pilot_card.add_child(r)
	var frame := panel(&"WellPanel")
	frame.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	_portrait = TextureRect.new()
	_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_portrait.custom_minimum_size = Vector2(232, 290)
	_portrait.clip_contents = true
	frame.add_theme_stylebox_override(&"panel", UiStyle.box("well", 24, 6, Vector2(8, 8)))
	frame.add_child(_portrait)
	r.add_child(frame)
	var c := column(6)
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r.add_child(c)
	_tag = label("", &"EyebrowLabel")
	_tag.add_theme_font_size_override(&"font_size", 24)
	_tag.add_theme_font_override(&"font", UiStyle.spaced(UiStyle.BOLD, 2))
	c.add_child(_tag)
	_pilot_name = label("", &"HeadLabel")
	c.add_child(_pilot_name)
	_bio = label("", &"SmallLabel")
	_bio.custom_minimum_size.y = 118
	c.add_child(_bio)
	_perk = label("", &"SmallLabel")
	_perk.add_theme_color_override(&"font_color", UiStyle.YELLOW)
	_perk.add_theme_font_override(&"font", UiStyle.SEMI)
	c.add_child(_perk)


func _build_stats() -> void:
	_stats_card = panel(&"LowPlate")
	add_child(_stats_card)
	var g := GridContainer.new()
	g.name = "Grid"
	g.columns = 4
	g.add_theme_constant_override(&"h_separation", 20)
	g.add_theme_constant_override(&"v_separation", 18)
	_stats_card.add_child(g)
	for s: String in STATS:
		var l := label(s, &"SmallLabel")
		l.add_theme_font_override(&"font", UiStyle.spaced(UiStyle.BOLD, 2))
		l.add_theme_font_size_override(&"font_size", 28)
		g.add_child(l)
		var b := StatBar.new()
		_bars.append(b)
		g.add_child(b)


func arrange() -> void:
	call_to_shop(_shop)
	place(_head, Rect2(area.position + Vector2(36, 32), Vector2(area.size.x - 72, 124)))
	var bar_h := tall(_bar)
	var grid: GridContainer = _stats_card.get_node("Grid")
	grid.columns = 2 if wide else 4
	if wide:
		var side := minf(900.0 * big, area.size.x * 0.31)
		var mid := area.size.x - side * 2.0 - 240.0
		var hook := _back.at(Vector2(0.503, 0.585))
		place_big(_bar, Rect2(size.x / 2.0 - 480.0 * big, area.end.y - bar_h - 60.0, 960.0 * big, bar_h))
		_plane.zoom = 2.0
		place(_plane, Rect2(size.x / 2.0 - mid / 2.0, hook.y - 190.0, mid, 700.0))
		place(_names, Rect2(size.x / 2.0 - mid / 2.0, area.position.y + 60.0, mid, 150.0))
		_write_pilot(side / big)
		var ph := tall(_pilot_card)
		place_big(_pilot_card, Rect2(area.position.x + 80.0, area.position.y + (area.size.y - ph) * 0.5, side, ph))
		var sh := tall(_stats_card)
		place_big(_stats_card, Rect2(area.end.x - side - 80.0, area.position.y + (area.size.y - sh) * 0.5, side, sh))
	else:
		var w := minf(1000.0, area.size.x - 50.0)
		var x := size.x / 2.0 - w / 2.0
		place_big(_bar, Rect2(x, area.end.y - bar_h - 36.0, w, bar_h))
		var sh := _stats_card.get_combined_minimum_size().y
		place_big(_stats_card, Rect2(x, _bar.position.y - sh - 30.0, w, sh))
		_write_pilot(w)
		var ph := _pilot_card.get_combined_minimum_size().y
		place_big(_pilot_card, Rect2(x, _stats_card.position.y - ph - 14.0, w, ph))
		place(_names, Rect2(x, _pilot_card.position.y - 168.0, w, 140.0))
		# L'aereo pende dal gancio dipinto nello sfondo.
		_plane.zoom = minf(1.6, size.x / 660.0)
		var hook := minf(_back.at(Vector2(0.504, 0.385)).y, _names.position.y - 400.0)
		place(_plane, Rect2(0, hook - 260.0, size.x, 720.0))
	place(_dots, Rect2(size.x / 2.0 - 150.0, _bar.position.y + bar_h + 6.0, 300.0, 20.0))


func first_focus() -> Control:
	return _go


func hints() -> Array:
	return [["LAUNCH" if args.has("stage") else "SELECT", [JOY_BUTTON_A], ["ENTER"]], ["AIRCRAFT", [JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_RIGHT_SHOULDER], ["PG UP", "PG DN"]],
			["TURN", [Glyph.STICK_RIGHT], []], ["BACK", [JOY_BUTTON_B], ["ESC"]]]


func _unhandled_input(event: InputEvent) -> void:
	if ui.top() == self and (event.is_action_pressed(&"ui_page_up") or event.is_action_pressed(&"ui_page_down")):
		_step(-1 if event.is_action_pressed(&"ui_page_up") else 1)


func pilot() -> PilotData:
	return Campaign.pilot(Campaign.PILOT_IDS[_index])


func _step(by: int) -> void:
	_index = wrapi(_index + by, 0, Campaign.PILOT_IDS.size())
	Audio.suona(&"ui_carta")
	_show()
	if not Settings.reduced_motion:
		for c: Control in [_pilot_card, _names]:
			c.modulate.a = 0.0
			c.create_tween().tween_property(c, ^"modulate:a", 1.0, 0.28)


func _show() -> void:
	var p := pilot()
	_plane.show_aircraft(p.sprite)
	_plane_name.text = p.plane_name
	_role.text = p.role.to_upper()
	_portrait.texture = load("res://assets/ui/art/portraits/%s.webp" % p.id)
	_pilot_name.text = p.pilot_name
	_tag.text = p.tag.to_upper()
	for i in 4:
		_bars[i].value = p.stats[i]
	_dots.queue_redraw()
	if _built:
		_relayout()


## I testi del pilota, a capo nella larghezza che resta accanto al ritratto.
func _write_pilot(card_width: float) -> void:
	var room := card_width - 96.0 - 30.0 - 248.0
	_pilot_name.add_theme_font_size_override(&"font_size", UiStyle.fit(UiStyle.TITLE, pilot().pilot_name, room, 54))
	write(_bio, pilot().bio, room)
	write(_perk, pilot().perk, room)


func _draw_dots() -> void:
	for i in Campaign.PILOT_IDS.size():
		var at := Vector2(_dots.size.x / 2.0 + (i - 2.5) * 34.0, 10.0)
		_dots.draw_circle(at, 7.0 if i == _index else 5.0, UiStyle.YELLOW if i == _index else Color(UiStyle.CREAM, 0.45), true, -1.0, true)


func _done() -> void:
	Profile.select_pilot(pilot().id)
	if args.get("boss", false):
		ui.boss_retry_requested.emit()
	elif args.get("retry", false):
		ui.retry_requested.emit()
	elif args.has("stage"):
		ui.play_requested.emit(int(args.stage), pilot().id)
	else:
		ui.show_menu()


func _process(_delta: float) -> void:
	# Con il controller la levetta destra gira l'aereo.
	var spin := Input.get_joy_axis(Bindings.pad, JOY_AXIS_RIGHT_X)
	if absf(spin) > 0.25:
		_plane.yaw += spin * 4.0
