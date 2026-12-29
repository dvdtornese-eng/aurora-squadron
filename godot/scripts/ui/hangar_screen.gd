class_name HangarScreen
extends UiScreen
## L'hangar della portaerei: tutto quello che riguarda un aereo in una schermata sola. Si sceglie dalla fila di volti, con le frecce, con L1 e R1 o
## trascinando l'immagine; le linguette mostrano la scheda del pilota, i potenziamenti e il potere della stella di quell'aereo.
## Con «stage» negli argomenti il pulsante decolla; senza, sceglie il pilota e torna al menu. Facoltativi: «pilot», da chi si comincia, e «tab».

const STATS := ["SPEED", "FIRE RATE", "FIREPOWER", "ARMOR"]
const PORTRAIT := "res://assets/ui/art/portraits/%s.webp"
## Volti per riga con lo schermo in piedi, e spazio tra l'uno e l'altro.
const PER_ROW := 5
## Su un iPad in piedi c'è posto ai lati e manca in altezza: pagine più larghe e volti in due righe.
const ROOMY := 1300.0
const ROOMY_ROW := 8
const GAP := 14.0
const TABS: Dictionary[StringName, String] = {&"pilot": "PILOT", &"upgrades": "UPGRADES", &"star": "STAR POWER"}
const PICTURE := "res://assets/ui/art/powers/%s.webp"
## Larghezza e altezza delle immagini dei poteri (tests/foto_poteri.gd).
const SHAPE := Vector2(720, 560)
const SWIPE := 70.0
## Con meno posto di così per l'aereo e il suo nome la fila di volti si toglie: il nome finirebbe sopra all'aereo.
const SHORT := 380.0

var _back: Backdrop
var _plane: AircraftSpin
var _head: HBoxContainer
var _tab: StringName = &"pilot"
var _tabs: Dictionary[StringName, UiButton] = {}
var _tab_row: HBoxContainer
var _purse: TextureRect
var _wallet: Label
var _before: UiButton
var _after: UiButton
var _upgrades: UpgradesPanel
var _star: PowerPanel
## Il potere in azione, al posto dell'aereo appeso.
var _show_case: PanelContainer
var _picture: TextureRect
var _drag_from := INF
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
	_build_wallet()
	_build_picture()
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
	_before = UiButton.symbol(&"ui_arrow_left", _step.bind(-1))
	_before.tooltip_text = "Plane before"
	_after = UiButton.symbol(&"ui_arrow_right", _step.bind(1))
	_after.tooltip_text = "Next plane"
	for b: UiButton in [_before, _after]:
		b.sound = &""      # lo fa la pagina che gira
		add_child(b)
	_tab_row = row(10)
	add_child(_tab_row)
	for which in TABS:
		var b := UiButton.create(TABS[which], _open_tab.bind(which), false, &"", 120)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.sound = &"ui_carta"
		_tab_row.add_child(b)
		_tabs[which] = b
	_build_pilot()
	_build_stats()
	_upgrades = UpgradesPanel.new(self)
	_star = PowerPanel.new(self)
	for c: Control in [_upgrades, _star]:
		add_child(c)
		c.connect(&"bought", _on_bought)
	_roster = Control.new()
	_roster.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_roster)
	for i in Campaign.PILOT_IDS.size():
		var c := PilotCell.create(Campaign.pilot(Campaign.PILOT_IDS[i]), func() -> void: _choose(i); _go.grab_focus())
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
	_index = Campaign.PILOT_IDS.find(args.get("pilot", Profile.pilot))
	_tab = args.get("tab", &"pilot")
	ExtraPack.mounted.connect(func(_pack: StringName) -> void: _show_portrait())
	_show()


func _build_wallet() -> void:
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_head.add_child(gap)
	var well := panel(&"WellPanel")
	well.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_head.add_child(well)
	var r := row(14)
	well.add_child(r)
	_purse = picture(null, 52.0)
	r.add_child(_purse)
	_wallet = label("", &"ValueLabel")
	_wallet.add_theme_color_override(&"font_color", UiStyle.YELLOW)
	r.add_child(_wallet)


func _build_picture() -> void:
	_show_case = panel(&"WellPanel")
	_show_case.add_theme_stylebox_override(&"panel", UiStyle.box("well", 24, 6, Vector2(8, 8)))
	add_child(_show_case)
	_picture = TextureRect.new()
	_picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_picture.clip_contents = true
	_picture.mouse_filter = Control.MOUSE_FILTER_STOP
	_picture.gui_input.connect(_on_picture_input)
	_show_case.add_child(_picture)


## Trascinando l'immagine si passa all'aereo accanto (il dito arriva qui come se fosse il mouse).
func _on_picture_input(event: InputEvent) -> void:
	var press := event as InputEventMouseButton
	if press == null or press.button_index != MOUSE_BUTTON_LEFT:
		return
	if press.pressed:
		_drag_from = press.position.x
	elif is_finite(_drag_from):
		var by := press.position.x - _drag_from
		_drag_from = INF
		if absf(by) > SWIPE:
			_step(-1 if by > 0.0 else 1)


func _open_tab(which: StringName) -> void:
	_tab = which
	_show()
	if not Settings.reduced_motion:
		for c: Control in [_upgrades, _star, _pilot_card, _stats_card, _show_case]:
			if c.visible:
				c.modulate.a = 0.0
				c.create_tween().tween_property(c, ^"modulate:a", 1.0, 0.2)


## Un acquisto cambia prezzi, borsellino e, con un grado nuovo, anche i potenziamenti che si possono montare. Chi stava su un pulsante che si è spento
## passa a un altro che si può comprare o, se non c'è, alla linguetta.
func _on_bought() -> void:
	_show()
	var on := get_viewport().gui_get_focus_owner() as UiButton
	if on != null and on.disabled:
		var next: Control = _upgrades.first() if _tab == &"upgrades" else _star.first()
		(next if next != null else _tabs[_tab]).grab_focus()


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
	place(_head, Rect2(area.position + Vector2(36, 32), Vector2(area.size.x - 72, 124)))
	var grid: GridContainer = _stats_card.get_node("Grid")
	grid.columns = 2 if wide else 4
	if wide:
		_arrange_wide()
	else:
		_arrange_tall()


func _arrange_wide() -> void:
	var go_h := tall(_go)
	var bar := minf(980.0 * big, area.size.x - 1000.0)
	place_big(_tab_row, Rect2(size.x / 2.0 - bar / 2.0, area.position.y + 32.0 + (124.0 - 120.0 * big) / 2.0, bar, 120.0 * big))
	var top := area.position.y + 176.0
	_roster.visible = _tab == &"pilot"
	if _tab == &"pilot":
		var side := minf(900.0 * big, area.size.x * 0.31)
		var mid := area.size.x - side * 2.0 - 240.0
		_buttons(size.x / 2.0, area.end.y - go_h - 40.0, go_h)
		var cell := minf(236.0, (area.size.x - 160.0 + GAP) / _cells.size() - GAP)
		_line_up(_cells.size(), Vector2(cell, clampf(cell * 0.75, 132.0, 168.0)), _go.position.y - 34.0)
		var floor_y := _roster.position.y - 30.0
		var hook := _back.at(Vector2(0.503, 0.585))
		_plane.zoom = 1.9
		place(_plane, Rect2(size.x / 2.0 - mid / 2.0, minf(hook.y - 190.0, floor_y - 740.0), mid, 700.0))
		place(_names, Rect2(size.x / 2.0 - mid / 2.0, top - 8.0, mid, 150.0))
		_beside_plane(Rect2(size.x / 2.0 - mid / 2.0, top, mid, floor_y - top))
		_write_pilot(side / big)
		var ph := tall(_pilot_card)
		place_big(_pilot_card, Rect2(area.position.x + 80.0, top + (floor_y - top - ph) * 0.5, side, ph))
		var sh := tall(_stats_card)
		place_big(_stats_card, Rect2(area.end.x - side - 80.0, top + (floor_y - top - sh) * 0.5, side, sh))
		return
	# Potenziamenti e potere: l'aereo e i pulsanti a sinistra, il pannello a destra su tutta l'altezza.
	var room := area.end.y - top - 30.0
	var w := minf(1050.0 * big, area.size.x * 0.5 - 60.0)
	var left := Rect2(area.position.x + 40.0, top, area.size.x - w - 120.0, room)
	_buttons(left.get_center().x, area.end.y - go_h - 40.0, go_h)
	_stage_plane(Rect2(left.position, Vector2(left.size.x, _go.position.y - top - 24.0)))
	var shown: Control = _upgrades if _tab == &"upgrades" else _star
	_star.write(w / big)
	var h := tall(shown)
	place_big(shown, Rect2(area.end.x - w - 40.0, top + maxf(0.0, (room - h) * 0.4), w, h))


func _arrange_tall() -> void:
	var go_h := tall(_go)
	var roomy := area.size.x > ROOMY
	var columns := ROOMY_ROW if roomy else PER_ROW
	var w := minf(1240.0 if roomy else 1000.0, area.size.x - 50.0)
	var x := size.x / 2.0 - w / 2.0
	place_big(_workshop, Rect2(x, area.end.y - go_h - 30.0, w * 0.36, go_h))
	place_big(_go, Rect2(x + w * 0.36 * big + 16.0, area.end.y - go_h - 30.0, w - w * 0.36 * big - 16.0, go_h))
	_line_up(columns, Vector2((w + GAP) / columns - GAP, 124.0), _go.position.y - 26.0)
	_write_pilot(w)
	_star.write(w)
	# Le tre pagine occupano lo stesso posto: cambiando linguetta non si sposta niente.
	var sh := _stats_card.get_combined_minimum_size().y
	var ph := _pilot_card.get_combined_minimum_size().y
	var h := maxf(maxf(ph + 12.0 + sh, tall(_upgrades)), tall(_star))
	# Se è largo l'aereo sale fra il titolo e il borsellino; la foto del potere, che ha un bordo, resta sotto.
	var top := _head.position.y + (44.0 if roomy and _tab != &"star" else 124.0)
	# Su uno schermo corto la fila di volti lascia il posto all'aereo: si cambia con le frecce.
	var bottom := _roster.position.y - 22.0
	_roster.visible = bottom - h - 134.0 - top > SHORT
	if not _roster.visible:
		bottom = _go.position.y - 26.0
	var y := bottom - h
	place_big(_pilot_card, Rect2(x, y, w, h - sh - 12.0))
	place_big(_stats_card, Rect2(x, bottom - sh, w, sh))
	place_big(_upgrades, Rect2(x, y, w, h))
	place_big(_star, Rect2(x, y, w, h))
	place_big(_tab_row, Rect2(x, y - 130.0, w, 120.0))
	_stage_plane(Rect2(x, top + 14.0, w, y - 130.0 - 14.0 - top - 14.0))


## L'aereo appeso, o il suo potere in azione, col nome in basso e le frecce ai due lati.
func _stage_plane(r: Rect2) -> void:
	var title := _names.get_combined_minimum_size().y
	if _tab == &"star":
		var shot := Vector2(minf(r.size.x, r.size.y * 3.4), r.size.y).min(Vector2(INF, r.size.x * SHAPE.y / SHAPE.x))
		r = Rect2(r.get_center() - shot / 2.0, shot)
		place(_show_case, r)
		place(_names, Rect2(r.position.x + 14.0, r.end.y - title - 16.0, r.size.x - 28.0, title))
	else:
		place(_names, Rect2(r.position.x, r.end.y - title, r.size.x, title))
		var room := r.size.y - title + 20.0
		_plane.zoom = clampf(room / 330.0, 0.8, minf(1.6, r.size.x / 660.0))
		# Appeso al gancio dipinto nello sfondo, quando c'è posto.
		var middle := r.position.y + room / 2.0
		if not wide:
			middle = minf(_back.at(Vector2(0.504, 0.385)).y + 100.0, middle)
		place(_plane, Rect2(r.get_center().x - minf(r.size.x, 1080.0) / 2.0, middle - 360.0, minf(r.size.x, 1080.0), 720.0))
	_beside_plane(r)


func _beside_plane(r: Rect2) -> void:
	var side := _before.custom_minimum_size.x
	var y := r.position.y + (r.size.y - side) * 0.42
	place(_before, Rect2(r.position.x + 22.0, y, side, side))
	place(_after, Rect2(r.end.x - side - 22.0, y, side, side))


func _buttons(middle: float, y: float, h: float) -> void:
	place_big(_go, Rect2(middle - 140.0 * big, y, 480.0 * big, h))
	place_big(_workshop, Rect2(middle - 480.0 * big, y, 320.0 * big, h))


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
	if _roster.visible:
		_go.focus_neighbor_top = _go.get_path_to(_cells[_index])


## Aprendo una pagina di acquisti, il primo che ci si può permettere; altrimenti si parte.
func first_focus() -> Control:
	var buy: Control = _upgrades.first() if _tab == &"upgrades" else _star.first() if _tab == &"star" else null
	return buy if buy != null else _go


func hints() -> Array:
	return super() + shoulder_hints(_before, _after) + ([] if _tab == &"star" else [[_plane, Glyph.STICK_RIGHT, null, Vector2(0.44, 0.93) if wide else Vector2(0.82, 0.62), "TURN"]])


func _unhandled_input(event: InputEvent) -> void:
	if ui.top() == self and (event.is_action_pressed(&"ui_page_up") or event.is_action_pressed(&"ui_page_down")):
		_step(-1 if event.is_action_pressed(&"ui_page_up") else 1)


func pilot() -> PilotData:
	return Campaign.pilot(Campaign.PILOT_IDS[_index])


func _step(by: int) -> void:
	_choose(wrapi(_index + by, 0, Campaign.PILOT_IDS.size()))
	var on := get_viewport().gui_get_focus_owner()
	if on is PilotCell:
		_cells[_index].grab_focus()
	elif on is UiButton and on.disabled:      # chi stava su un prezzo che si è spento passa alla freccia
		(_after if by > 0 else _before).grab_focus()


func _choose(index: int) -> void:
	if index == _index:
		return
	_index = index
	Audio.suona(&"ui_carta")
	_show()
	if not Settings.reduced_motion:
		for c: Control in [_pilot_card, _names, _picture]:
			c.modulate.a = 0.0
			c.create_tween().tween_property(c, ^"modulate:a", 1.0, 0.28)


func _show() -> void:
	var p := pilot()
	_plane.show_aircraft(p.sprite, true, Profile.setup_of(p.id))
	# Un aereo ancora chiuso si guarda, ma non si prende.
	var open := Profile.can_fly(p.id)
	var price: int = 0 if open else Garage.SPECIAL.get(p.id, 0)
	_go.disabled = not open and not Profile.can_hire(p.id)
	_go.text = _go_words if open else "%s COINS" % K.fmt_int(price) if price > 0 else "WIN %d FLIGHTS" % Garage.fleet_need(p.id)
	_workshop.disabled = not open
	var star := _tab == &"star"
	_plane_name.text = p.special_name if star else p.plane_name
	_plane_name.add_theme_color_override(&"font_color", p.accent.lerp(Color.WHITE, 0.35) if star else UiStyle.CREAM)
	_role.text = p.plane_name.to_upper() if star else p.role.to_upper()
	var shot := PICTURE % p.id
	_picture.texture = load(shot) if ResourceLoader.exists(shot) else null
	_upgrades.show_plane(p.id)
	_star.show_plane(p.id)
	_wallet.text = K.fmt_int(Profile.xp_free(p.id)) + " XP" if star else K.fmt_int(Profile.wallet())
	_purse.texture = UiStyle.icon(&"ui_star") if star else UiStyle.face(&"coin")
	_purse.modulate = UiStyle.YELLOW if star else Color.WHITE
	for which in _tabs:
		mark_tab(_tabs[which], which == _tab, 34)
	_tabs[&"upgrades"].icon = UiStyle.face(&"coin") if Profile.can_upgrade(p.id) and _tab != &"upgrades" else null
	_tabs[&"star"].icon = UiStyle.icon(&"ui_star") if Profile.can_buy_power(p.id) and not star else null
	for c: Control in [_pilot_card, _stats_card]:
		c.visible = _tab == &"pilot"
	_upgrades.visible = _tab == &"upgrades"
	_star.visible = star
	_plane.visible = not star
	_show_case.visible = star
	_show_portrait()
	_flag.texture = load(PilotCell.FLAG % p.nation)
	_pilot_name.text = p.pilot_name
	_tag.text = p.tag.to_upper()
	for i in 4:
		_bars[i].value = p.stats[i]
		_bars[i].tint = p.accent
	for i in _cells.size():
		var who := Campaign.PILOT_IDS[i]
		_cells[i].locked = not Profile.can_fly(who)
		_cells[i].buyable = Profile.can_hire(who)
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
		if Profile.hire(pilot().id):      # un aereo speciale: prima si compra, poi il pulsante torna quello di sempre
			Audio.suona(&"raccolta_potenziamento")
			_show()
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
