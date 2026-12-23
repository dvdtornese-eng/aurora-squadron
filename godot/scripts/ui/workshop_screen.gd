class_name WorkshopScreen
extends UiScreen
## L'officina di un aereo (docs/OFFICINA.md): livrea, disegno, finitura, fuoco e assetto, con l'aereo che gira e cambia subito.
## Quello che il grado non apre ancora si può guardare addosso all'aereo, ma non resta. Argomenti: «pilot».

const TABS: Array = [[&"paint", "PAINT"], [&"trim", "TRIM"], [&"pattern", "DECAL"], [&"finish", "FINISH"], [&"fire", "FIRE"], [&"setup", "SETUP"]]
## Le barre dell'assetto: etichetta e campo della scheda; il bersaglio piccolo migliora quando il raggio scende.
const STATS: Array = [["SPEED", "speed"], ["FIRE RATE", "fire_rate"], ["FIREPOWER", "damage"], ["SMALL TARGET", "hit_radius"], ["MAGNET", "magnet"]]

var _pilot: PilotData
var _tab: StringName = &"paint"
## La scelta che si sta solo guardando, perché il grado non la apre: { casella: nome }.
var _trying := {}
var _head: HBoxContainer
var _rank: Label
var _progress: GradeBar
var _plane: AircraftSpin
var _name: Label
var _note: Label
var _tabs: HBoxContainer
var _tab_buttons: Dictionary[StringName, UiButton] = {}
var _scroll: ScrollContainer
var _back: Backdrop
## Il fondo scuro della lista: sul portellone illuminato le scritte non si leggevano.
var _well: PanelContainer
var _list: VBoxContainer
var _chips: Dictionary[String, Chip] = {}
var _knobs: Dictionary[StringName, TuneRow] = {}
var _bars: Array[CompareBar] = []


## Una scelta: campione di colore o nome, spuntata se montata, col lucchetto e il grado se ancora chiusa.
class Chip extends Button:
	var words: String
	var swatch := Color(0, 0, 0, 0)
	var need := 1
	var locked := false
	var chosen := false

	func _init() -> void:
		flat = true
		custom_minimum_size = Vector2(0, 132)
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		focus_mode = Control.FOCUS_ALL
		add_theme_stylebox_override(&"focus", UiStyle.box("focus", 40, 13))
		# Dentro una lista che scorre il dito deve poter trascinare anche partendo da qui.
		mouse_filter = Control.MOUSE_FILTER_PASS

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		draw_rect(r, UiStyle.YELLOW if chosen else Color(UiStyle.NAVY, 0.9))
		var inside := r.grow(-6.0)
		draw_rect(inside, Color("24384c"))
		if swatch.a > 0.0:
			var tone := Color(swatch, 1.0)
			draw_rect(inside, tone)
			draw_rect(Rect2(inside.position, Vector2(inside.size.x, inside.size.y * 0.3)), Color(1, 1, 1, 0.14))
		if locked:
			draw_rect(inside, Color(UiStyle.NAVY, 0.55))
			draw_texture_rect(UiStyle.icon(&"ui_lock"), Rect2(Vector2(inside.end.x - 50.0, inside.position.y + 8.0), Vector2(40, 40)), false, UiStyle.BRASS)
		var room := inside.size.x - 20.0
		var line := size.y * (0.52 if locked else 0.6)
		if swatch.a > 0.0 and not locked:
			# Un'etichetta scura: sulle vernici chiare il nome non si leggeva.
			draw_rect(Rect2(inside.position.x, line - 38.0, inside.size.x, 54.0), Color(UiStyle.NAVY, 0.72))
		UiStyle.text(self, UiStyle.BOLD, Vector2(size.x / 2.0, line), words, UiStyle.fit(UiStyle.BOLD, words, room, 36), UiStyle.CREAM, HORIZONTAL_ALIGNMENT_CENTER, 5)
		if locked:
			UiStyle.text(self, UiStyle.SEMI, Vector2(size.x / 2.0, size.y - 22.0), "GRADE %d" % need, 28, UiStyle.BRASS, HORIZONTAL_ALIGNMENT_CENTER, 5)


## Quanto vale l'aereo rispetto a quello di serie: la tacca chiara è la serie.
class CompareBar extends Control:
	var ratio := 1.0

	func _init() -> void:
		custom_minimum_size = Vector2(200, 34)
		size_flags_horizontal = Control.SIZE_EXPAND_FILL

	func _draw() -> void:
		var scale_to := 1.6
		draw_rect(Rect2(Vector2.ZERO, size), Color(UiStyle.NAVY, 0.75))
		var tint := UiStyle.GREEN if ratio > 1.005 else (UiStyle.ORANGE if ratio < 0.995 else UiStyle.BRASS)
		draw_rect(Rect2(3, 3, (size.x - 6.0) * clampf(ratio / scale_to, 0.0, 1.0), size.y - 6.0), tint)
		draw_rect(Rect2(3.0 + (size.x - 6.0) / scale_to - 2.0, 0, 4, size.y), UiStyle.CREAM)


## Una regolazione dell'assetto: meno, cinque tacche, più.
class TuneRow extends VBoxContainer:
	var less: UiButton
	var more: UiButton
	var notches: Control
	var title: Label
	var value := 0


## La strada verso il grado dopo.
class GradeBar extends Control:
	var share := 0.0
	var words := ""

	func _init() -> void:
		custom_minimum_size = Vector2(200, 56)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		draw_rect(Rect2(0, 0, size.x, 14), Color(UiStyle.NAVY, 0.8))
		draw_rect(Rect2(2, 2, (size.x - 4.0) * clampf(share, 0.0, 1.0), 10), UiStyle.YELLOW)
		UiStyle.text(self, UiStyle.SEMI, Vector2(size.x / 2.0, 52), words, UiStyle.fit(UiStyle.SEMI, words, size.x, 32), UiStyle.CREAM, HORIZONTAL_ALIGNMENT_CENTER, 14)


func build() -> void:
	_pilot = Campaign.pilot(args.get("pilot", Profile.pilot))
	_back = Backdrop.create(&"hangar")
	_back.shade_top = 0.7
	_back.shade_bottom = 0.85
	add_child(_back)
	_plane = AircraftSpin.new()
	_plane.mouse_default_cursor_shape = Control.CURSOR_DRAG
	add_child(_plane)
	_head = header("WORKSHOP")
	add_child(_head)
	_build_rank()
	_progress = GradeBar.new()
	add_child(_progress)
	_name = label(_pilot.plane_name, &"HeadLabel", HORIZONTAL_ALIGNMENT_CENTER)
	# Dietro può esserci il cielo chiaro del portellone.
	_name.add_theme_color_override(&"font_outline_color", Color(UiStyle.NAVY, 0.85))
	_name.add_theme_constant_override(&"outline_size", 20)
	add_child(_name)
	_note = label("", &"SmallLabel", HORIZONTAL_ALIGNMENT_CENTER)
	_note.add_theme_color_override(&"font_color", UiStyle.YELLOW)
	add_child(_note)
	_tabs = row(8)
	add_child(_tabs)
	for t: Array in TABS:
		var b := UiButton.create(t[1], _open_tab.bind(t[0]), false, &"", 120)
		b.add_theme_font_size_override(&"font_size", 34)
		b.clip_text = true
		b.sound = &"ui_carta"
		_tabs.add_child(b)
		_tab_buttons[t[0]] = b
	_well = panel(&"WellPanel")
	add_child(_well)
	_scroll = scroller()
	add_child(_scroll)
	_list = column(14)
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.mouse_filter = Control.MOUSE_FILTER_PASS
	_scroll.add_child(_list)
	_plane.show_aircraft(_pilot.sprite, true, _setup())
	var p := Profile.grade()
	_progress.share = 1.0 if p >= Garage.GRADES.size() else inverse_lerp(Garage.GRADES[p - 1], Garage.GRADES[p], Profile.career)
	_progress.words = "TOP GRADE · %s points" % K.fmt_int(Profile.career) if p >= Garage.GRADES.size() else "%s / %s points to %s" % [
			K.fmt_int(Profile.career), K.fmt_int(Garage.GRADES[p]), Garage.GRADE_NAMES[p]]
	_fill()


func _build_rank() -> void:
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_head.add_child(gap)
	var well := panel(&"WellPanel")
	well.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_head.add_child(well)
	_rank = label(Garage.GRADE_NAMES[Profile.grade() - 1], &"ValueLabel")
	_rank.add_theme_color_override(&"font_color", UiStyle.YELLOW)
	_rank.add_theme_font_size_override(&"font_size", 36)
	well.add_child(_rank)


## L'allestimento montato, con sopra quello che si sta solo guardando.
func _setup() -> Dictionary:
	return Profile.setup_of(_pilot.id).merged(_trying, true)


func _open_tab(id: StringName) -> void:
	if id == _tab:
		return
	_tab = id
	if not _trying.is_empty():
		_trying.clear()
		_plane.repaint(_setup())
	_note.text = ""
	_fill()
	_relayout()


func _fill() -> void:
	for c in _list.get_children():
		_list.remove_child(c)
		c.queue_free()
	_chips.clear()
	_knobs.clear()
	_bars.clear()
	match _tab:
		&"fire":
			_list.add_child(label("TRACERS", &"EyebrowLabel"))
			_grid(&"tracer")
			_list.add_child(label("WING TRAILS", &"EyebrowLabel"))
			_grid(&"trail")
		&"setup":
			for t: Array in Garage.TUNING:
				_list.add_child(_tune_row(t))
			var stats := GridContainer.new()
			stats.columns = 2
			stats.add_theme_constant_override(&"h_separation", 24)
			stats.add_theme_constant_override(&"v_separation", 12)
			for s: Array in STATS:
				stats.add_child(label(s[0], &"SmallLabel"))
				var bar := CompareBar.new()
				_bars.append(bar)
				stats.add_child(bar)
			_list.add_child(stats)
		_:
			_grid(_tab)
	_show()


func _grid(slot: StringName) -> void:
	var g := GridContainer.new()
	g.columns = 3
	g.add_theme_constant_override(&"h_separation", 14)
	g.add_theme_constant_override(&"v_separation", 14)
	g.mouse_filter = Control.MOUSE_FILTER_PASS
	_list.add_child(g)
	for entry: Array in Garage.SLOTS[slot]:
		var c := Chip.new()
		c.words = entry[1]
		c.need = entry[2]
		c.locked = not Profile.allows(c.need)
		if entry.size() > 3:
			c.swatch = entry[3]
		c.pressed.connect(_pick.bind(slot, StringName(entry[0])))
		g.add_child(c)
		_chips["%s/%s" % [slot, entry[0]]] = c


func _tune_row(t: Array) -> TuneRow:
	var id: StringName = t[0]
	var out := TuneRow.new()
	out.add_theme_constant_override(&"separation", 6)
	var locked: bool = not Profile.allows(int(t[1]))
	out.title = label("%s:  − %s  /  + %s%s" % [String(id).to_upper(), t[2], t[3], "  (GRADE %d)" % t[1] if locked else ""], &"SmallLabel",
			HORIZONTAL_ALIGNMENT_CENTER)
	out.add_child(out.title)
	var r := row(16)
	out.add_child(r)
	out.less = UiButton.create("−", _turn.bind(id, -1), false, &"", 120)
	out.more = UiButton.create("+", _turn.bind(id, 1), false, &"", 120)
	for b: UiButton in [out.less, out.more]:
		b.custom_minimum_size.x = 140
		b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		b.disabled = locked
		b.sound = &"ui_carta"
	out.notches = Control.new()
	out.notches.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	out.notches.mouse_filter = Control.MOUSE_FILTER_IGNORE
	out.notches.draw.connect(func() -> void:
		var n := Garage.REACH * 2 + 1
		var w := (out.notches.size.x - (n - 1) * 8.0) / n
		for i in n:
			var k := i - Garage.REACH
			var lit := k == out.value or (k != 0 and signi(k) == signi(out.value) and absi(k) <= absi(out.value))
			var box := Rect2(i * (w + 8.0), out.notches.size.y / 2.0 - (24.0 if k == 0 else 18.0), w, 48.0 if k == 0 else 36.0)
			out.notches.draw_rect(box, UiStyle.YELLOW if lit else Color(UiStyle.NAVY, 0.75)))
	r.add_child(out.less)
	r.add_child(out.notches)
	r.add_child(out.more)
	_knobs[id] = out
	return out


func _pick(slot: StringName, value: StringName) -> void:
	var entry := Garage.item(slot, value)
	if Profile.fit(_pilot.id, slot, value):
		_trying.erase(String(slot))
		_note.text = ""
		Audio.suona(&"ui_conferma")
	else:
		_trying = {String(slot): String(value)}
		_note.text = "PREVIEW · unlocks at %s (grade %d)" % [Garage.GRADE_NAMES[int(entry[2]) - 1], entry[2]]
	_plane.repaint(_setup())
	_show()


func _turn(id: StringName, by: int) -> void:
	if Profile.tune(_pilot.id, id, Garage.step(Profile.setup_of(_pilot.id), id) + by):
		_show()


func _show() -> void:
	var setup := _setup()
	for key in _chips:
		var slot := StringName(key.get_slice("/", 0))
		var c := _chips[key]
		c.chosen = String(Garage.choice(setup, slot)) == key.get_slice("/", 1)
		c.queue_redraw()
	for t: Array in TABS:
		_tab_buttons[t[0]].theme_type_variation = &"PrimaryButton" if t[0] == _tab else &"Button"
		# Il carattere del pulsante giallo è più largo: un corpo più piccolo, o «PAINT» non ci sta.
		_tab_buttons[t[0]].add_theme_font_size_override(&"font_size", 28 if t[0] == _tab else 34)
	for id in _knobs:
		_knobs[id].value = Garage.step(setup, id)
		_knobs[id].notches.queue_redraw()
	if _bars.is_empty():
		return
	var stock := Upgrades.fitted(_pilot, Profile.upgrades)
	var mine := Upgrades.fitted(_pilot, Profile.upgrades, Profile.setup_of(_pilot.id))
	for i in STATS.size():
		var now: float = mine.get(STATS[i][1])
		var was: float = stock.get(STATS[i][1])
		_bars[i].ratio = was / maxf(now, 0.01) if STATS[i][1] == "hit_radius" else now / maxf(was, 0.01)
		_bars[i].queue_redraw()


func arrange() -> void:
	place(_head, Rect2(area.position + Vector2(36, 32), Vector2(area.size.x - 72, 124)))
	var top := area.position.y + 172.0
	var columns := 3
	if wide:
		var side := minf(1100.0 * big, area.size.x * 0.42)
		var left := area.size.x - side - 120.0
		place(_progress, Rect2(area.position.x + 60.0, top, left, 56.0))
		place(_name, Rect2(area.position.x + 60.0, top + 70.0, left, 70.0))
		_plane.zoom = clampf(left / 560.0, 1.2, 2.2)
		place(_plane, Rect2(area.position.x + 60.0, top + 140.0, left, area.end.y - top - 220.0))
		place(_note, Rect2(area.position.x + 60.0, area.end.y - 70.0, left, 48.0))
		# La catena del capannone scende sull'aereo anche se qui non sta in mezzo allo schermo.
		_back.pin = Vector2(0.503, 0.585)
		_back.pin_to = _plane.position + _plane.size / 2.0 - Vector2(0.0, 84.0 * _plane.zoom)
		var x := area.end.x - side - 40.0
		place_big(_tabs, Rect2(x, top, side, 120.0 * big))
		place_big(_well, Rect2(x - 20.0, top + 132.0 * big, side + 40.0, area.end.y - top - 134.0 * big))
		place_big(_scroll, Rect2(x, top + 140.0 * big, side, area.end.y - top - 150.0 * big))
		columns = 4
	else:
		_back.pin = Vector2.ZERO
		var w := minf(1040.0, area.size.x - 40.0)
		var x := size.x / 2.0 - w / 2.0
		var rest := area.end.y - top
		var stage := clampf(rest * 0.4, 430.0, 820.0)
		place(_progress, Rect2(x, top, w, 56.0))
		place(_name, Rect2(x, top + 66.0, w, 66.0))
		_plane.zoom = clampf((stage - 130.0) / 330.0, 1.0, minf(1.7, size.x / 660.0))
		place(_plane, Rect2(0, top + 120.0, size.x, stage - 130.0))
		place(_note, Rect2(x, top + stage - 8.0, w, 48.0))
		place(_tabs, Rect2(x, top + stage + 44.0, w, 120.0))
		place(_well, Rect2(x - 14.0, top + stage + 172.0, w + 28.0, area.end.y - top - stage - 176.0))
		place(_scroll, Rect2(x, top + stage + 184.0, w, area.end.y - top - stage - 196.0))
	for g in _list.get_children():
		if g is GridContainer and g.get_child(0) is Chip:
			(g as GridContainer).columns = columns


func first_focus() -> Control:
	return _tab_buttons[_tab]


func hints() -> Array:
	return [["SELECT", [JOY_BUTTON_A], ["ENTER"]], ["TAB", [JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_RIGHT_SHOULDER], ["PG UP", "PG DN"]],
			["TURN", [Glyph.STICK_RIGHT], []], ["BACK", [JOY_BUTTON_B], ["ESC"]]]


func _unhandled_input(event: InputEvent) -> void:
	if ui.top() == self and (event.is_action_pressed(&"ui_page_up") or event.is_action_pressed(&"ui_page_down")):
		var at := TABS.map(func(t: Array) -> StringName: return t[0]).find(_tab)
		var next: StringName = TABS[wrapi(at + (-1 if event.is_action_pressed(&"ui_page_up") else 1), 0, TABS.size())][0]
		_open_tab(next)
		_tab_buttons[next].grab_focus()


func _process(_delta: float) -> void:
	var spin := Input.get_joy_axis(Bindings.pad, JOY_AXIS_RIGHT_X)
	if absf(spin) > 0.25:
		_plane.yaw += spin * 4.0
