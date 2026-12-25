class_name HangarScreen
extends UiScreen
## L'hangar della portaerei: si sceglie il pilota dalla fila di volti, si gira il suo aereo, si legge la scheda e si decolla.
## Con «stage» negli argomenti il pulsante decolla; senza, sceglie il pilota e torna al menu.

const STATS := ["SPEED", "FIRE RATE", "FIREPOWER", "ARMOR"]
const PORTRAIT := "res://assets/ui/art/portraits/%s.webp"
## Volti per riga con lo schermo in piedi, e spazio tra l'uno e l'altro.
const PER_ROW := 5
const GAP := 14.0

var _back: Backdrop
var _plane: AircraftSpin
var _head: HBoxContainer
var _shop: UiButton
## I poteri della stella, quelli dell'aereo che si guarda per primi.
var _star: UiButton
var _names: VBoxContainer
var _plane_name: Label
var _role: Label
var _pilot_card: PanelContainer
var _portrait: TextureRect
var _pilot_name: Label
var _tag: Label
var _flag: TextureRect
var _bio: Label
var _stats_card: PanelContainer
var _bars: Array[StatBar] = []
var _weapon: Label
var _perk: Label
var _power: Label
var _go: UiButton
var _workshop: UiButton
var _go_words := ""
var _locked: Label
var _roster: Control
var _cells: Array[PilotCell] = []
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
	_star = UiButton.symbol(&"ui_star", func() -> void: ui.open(&"powers", {"pilot": pilot().id}))
	_star.size_flags_horizontal = Control.SIZE_EXPAND | Control.SIZE_SHRINK_END
	_star.tooltip_text = "Star powers"
	_head.add_child(_star)
	_shop.size_flags_horizontal = Control.SIZE_SHRINK_END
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
	_roster = Control.new()
	_roster.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_roster)
	for i in Campaign.PILOT_IDS.size():
		var c := PilotCell.create(Campaign.pilot(Campaign.PILOT_IDS[i]), func() -> void: _choose(i); _go.grab_focus())
		c.need = 0 if Profile.can_fly(Campaign.PILOT_IDS[i]) else Garage.fleet_need(Campaign.PILOT_IDS[i])
		c.focus_entered.connect(_choose.bind(i))
		_roster.add_child(c)
		_cells.append(c)
	_go = UiButton.create("LAUNCH" if args.has("stage") else "SELECT", _done, true, &"", 140)
	_go.sound = &"ui_avvia" if args.has("stage") else &"ui_conferma"
	_go_words = _go.text
	add_child(_go)
	_workshop = UiButton.create("WORKSHOP", func() -> void: ui.open(&"workshop", {"pilot": pilot().id}), false, &"", 140)
	add_child(_workshop)
	# Tornando dall'officina l'aereo ha la vernice nuova.
	visibility_changed.connect(func() -> void:
		if is_visible_in_tree():
			_plane.repaint(Profile.setup_of(pilot().id)))
	_index = Campaign.PILOT_IDS.find(Profile.pilot)
	ExtraPack.mounted.connect(func(_pack: StringName) -> void: _show_portrait())
	_show()


func _build_pilot() -> void:
	_pilot_card = panel()
	add_child(_pilot_card)
	var all := column(14)
	_pilot_card.add_child(all)
	var r := row(26)
	all.add_child(r)
	var frame := panel(&"WellPanel")
	frame.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	_portrait = TextureRect.new()
	_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_portrait.custom_minimum_size = Vector2(184, 230)
	_portrait.clip_contents = true
	frame.add_theme_stylebox_override(&"panel", UiStyle.box("well", 24, 6, Vector2(8, 8)))
	frame.add_child(_portrait)
	r.add_child(frame)
	var c := column(4)
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r.add_child(c)
	var origin := row(14)
	c.add_child(origin)
	_flag = TextureRect.new()
	_flag.custom_minimum_size = Vector2(54, 36)
	_flag.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_flag.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	origin.add_child(_flag)
	_tag = label("", &"EyebrowLabel")
	_tag.add_theme_font_size_override(&"font_size", 24)
	_tag.add_theme_font_override(&"font", UiStyle.spaced(UiStyle.BOLD, 2))
	origin.add_child(_tag)
	_pilot_name = label("", &"HeadLabel")
	c.add_child(_pilot_name)
	_bio = label("", &"SmallLabel")
	_bio.custom_minimum_size.y = 118
	c.add_child(_bio)
	_weapon = label("", &"SmallLabel")
	_perk = label("", &"SmallLabel")
	_perk.add_theme_color_override(&"font_color", UiStyle.YELLOW)
	_power = label("", &"SmallLabel")
	for l: Label in [_weapon, _perk, _power]:
		l.add_theme_font_override(&"font", UiStyle.SEMI)
		all.add_child(l)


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
	call_to_shop(_shop, false)
	UiStyle.lit(_star, Profile.can_empower())
	place(_head, Rect2(area.position + Vector2(36, 32), Vector2(area.size.x - 72, 124)))
	var go_h := tall(_go)
	var grid: GridContainer = _stats_card.get_node("Grid")
	grid.columns = 2 if wide else 4
	if wide:
		var side := minf(900.0 * big, area.size.x * 0.31)
		var mid := area.size.x - side * 2.0 - 240.0
		place_big(_go, Rect2(size.x / 2.0 - 140.0 * big, area.end.y - go_h - 40.0, 480.0 * big, go_h))
		place_big(_workshop, Rect2(size.x / 2.0 - 480.0 * big, area.end.y - go_h - 40.0, 320.0 * big, go_h))
		var cell := minf(236.0, (area.size.x - 160.0 + GAP) / _cells.size() - GAP)
		_line_up(_cells.size(), Vector2(cell, clampf(cell * 0.75, 132.0, 168.0)), _go.position.y - 34.0)
		var floor_y := _roster.position.y - 30.0
		var hook := _back.at(Vector2(0.503, 0.585))
		_plane.zoom = 1.9
		place(_plane, Rect2(size.x / 2.0 - mid / 2.0, minf(hook.y - 190.0, floor_y - 740.0), mid, 700.0))
		place(_names, Rect2(size.x / 2.0 - mid / 2.0, area.position.y + 60.0, mid, 150.0))
		_write_pilot(side / big)
		var top := area.position.y + 170.0
		var ph := tall(_pilot_card)
		place_big(_pilot_card, Rect2(area.position.x + 80.0, top + (floor_y - top - ph) * 0.5, side, ph))
		var sh := tall(_stats_card)
		place_big(_stats_card, Rect2(area.end.x - side - 80.0, top + (floor_y - top - sh) * 0.5, side, sh))
	else:
		var w := minf(1000.0, area.size.x - 50.0)
		var x := size.x / 2.0 - w / 2.0
		place_big(_workshop, Rect2(x, area.end.y - go_h - 30.0, w * 0.36, go_h))
		place_big(_go, Rect2(x + w * 0.36 * big + 16.0, area.end.y - go_h - 30.0, w - w * 0.36 * big - 16.0, go_h))
		_line_up(PER_ROW, Vector2((w + GAP) / PER_ROW - GAP, 124.0), _go.position.y - 26.0)
		var sh := _stats_card.get_combined_minimum_size().y
		place_big(_stats_card, Rect2(x, _roster.position.y - sh - 22.0, w, sh))
		_write_pilot(w)
		var ph := _pilot_card.get_combined_minimum_size().y
		place_big(_pilot_card, Rect2(x, _stats_card.position.y - ph - 12.0, w, ph))
		place(_names, Rect2(x, _pilot_card.position.y - 176.0, w, 140.0))
		# L'aereo sta tra il titolo e il suo nome, appeso al gancio dipinto nello sfondo quando c'è posto.
		var room := Rect2(0, _head.position.y + 124.0, size.x, _names.position.y - _head.position.y - 124.0)
		_plane.zoom = clampf(room.size.y / 330.0, 1.15, minf(1.6, size.x / 660.0))
		var hook := minf(_back.at(Vector2(0.504, 0.385)).y + 100.0, room.get_center().y)
		place(_plane, Rect2(0, hook - 360.0, size.x, 720.0))


## Dispone i volti in righe centrate, l'ultima sopra `bottom`.
func _line_up(columns: int, cell: Vector2, bottom: float) -> void:
	var rows := ceili(_cells.size() / float(columns))
	var box := Vector2(columns * (cell.x + GAP) - GAP, rows * (cell.y + GAP) - GAP)
	place(_roster, Rect2(Vector2(size.x / 2.0 - box.x / 2.0, bottom - box.y), box))
	for i in _cells.size():
		var line := i / columns
		var here := mini(columns, _cells.size() - line * columns)
		var indent := (columns - here) * (cell.x + GAP) / 2.0
		place(_cells[i], Rect2(Vector2(indent + (i % columns) * (cell.x + GAP), line * (cell.y + GAP)), cell))


## Dal pulsante in basso la freccia su torna al volto scelto, non a quello che gli sta sopra.
func _link_focus() -> void:
	super()
	_go.focus_neighbor_top = _go.get_path_to(_cells[_index])


func first_focus() -> Control:
	return _go


func hints() -> Array:
	return super() + shoulder_hints(_roster, _roster) + [[_plane, Glyph.STICK_RIGHT, null, Vector2(0.44, 0.93) if wide else Vector2(0.82, 0.62), "TURN"]]


func _unhandled_input(event: InputEvent) -> void:
	if ui.top() == self and (event.is_action_pressed(&"ui_page_up") or event.is_action_pressed(&"ui_page_down")):
		_step(-1 if event.is_action_pressed(&"ui_page_up") else 1)


func pilot() -> PilotData:
	return Campaign.pilot(Campaign.PILOT_IDS[_index])


func _step(by: int) -> void:
	_choose(wrapi(_index + by, 0, Campaign.PILOT_IDS.size()))
	if get_viewport().gui_get_focus_owner() is PilotCell:
		_cells[_index].grab_focus()


func _choose(index: int) -> void:
	if index == _index:
		return
	_index = index
	Audio.suona(&"ui_carta")
	_show()
	if not Settings.reduced_motion:
		for c: Control in [_pilot_card, _names]:
			c.modulate.a = 0.0
			c.create_tween().tween_property(c, ^"modulate:a", 1.0, 0.28)


func _show() -> void:
	var p := pilot()
	_plane.show_aircraft(p.sprite, true, Profile.setup_of(p.id))
	# Un aereo ancora chiuso si guarda, ma non si prende.
	var open := Profile.can_fly(p.id)
	_go.disabled = not open
	_go.text = _go_words if open else "WIN %d FLIGHTS" % Garage.fleet_need(p.id)
	_workshop.disabled = not open
	_plane_name.text = p.plane_name
	_role.text = p.role.to_upper()
	_show_portrait()
	_flag.texture = load(PilotCell.FLAG % p.nation)
	_pilot_name.text = p.pilot_name
	_tag.text = p.tag.to_upper()
	for i in 4:
		_bars[i].value = p.stats[i]
		_bars[i].tint = p.accent
	for i in _cells.size():
		_cells[i].chosen = i == _index
	if _built:
		_relayout()


## Finché il ritratto non è arrivato (sul web) si vede quello piccolo della fila.
func _show_portrait() -> void:
	var file := PORTRAIT % pilot().id
	_portrait.texture = load(file if ResourceLoader.exists(file) else PilotCell.FACE % pilot().id)


## I testi del pilota, a capo nella larghezza che resta accanto al ritratto.
func _write_pilot(card_width: float) -> void:
	var inside := card_width - 96.0
	var room := inside - 26.0 - 200.0
	_pilot_name.add_theme_font_size_override(&"font_size", UiStyle.fit(UiStyle.TITLE, pilot().pilot_name, room, 54))
	write(_bio, pilot().bio, room)
	write(_weapon, pilot().weapon, inside)
	write(_perk, pilot().perk, inside)
	write(_power, "Star power: %s" % pilot().special_name.capitalize(), inside)
	_power.add_theme_color_override(&"font_color", pilot().accent)


func _done() -> void:
	if not Profile.can_fly(pilot().id):
		return
	Profile.select_pilot(pilot().id)
	if args.get("boss", false):
		ui.boss_retry_requested.emit()
	elif args.get("retry", false):
		ui.retry_requested.emit()
	elif args.has("sortie"):
		ui.sortie_requested.emit(int(args.sortie))
	elif args.has("stage"):
		ui.play_requested.emit(int(args.stage), pilot().id)
	else:
		ui.show_menu()


func _process(_delta: float) -> void:
	# Con il controller la levetta destra gira l'aereo.
	var spin := Input.get_joy_axis(Bindings.pad, JOY_AXIS_RIGHT_X)
	if absf(spin) > 0.25:
		_plane.yaw += spin * 4.0
