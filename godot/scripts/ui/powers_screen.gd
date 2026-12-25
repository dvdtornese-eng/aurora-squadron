class_name PowersScreen
extends UiScreen
## Il negozio dei poteri: ogni aereo ha la sua mossa sulla stella, qui si vede che cosa fa e se ne comprano i gradi con i punti fatti volando.
## Si passa da un aereo all'altro con le frecce, L1 e R1 o trascinando l'immagine. Argomento facoltativo «pilot»: da chi si comincia.

const PICTURE := "res://assets/ui/art/powers/%s.webp"
## Larghezza e altezza delle immagini (tests/foto_poteri.gd).
const SHAPE := Vector2(720, 560)
const NUMERALS: Array[String] = ["I", "II", "III"]
const SWIPE := 70.0
const NOTE := "Every point you score in flight can be spent here. Your rank and your records stay."

var _head: HBoxContainer
var _wallet: Label
var _show_case: PanelContainer
var _picture: TextureRect
var _names: VBoxContainer
var _who: Label
var _power: Label
var _before: UiButton
var _after: UiButton
var _list: VBoxContainer
var _rows: Array[RankRow] = []
var _note: Label
var _index := 0
var _drag_from := INF


## Un grado: numero romano, che cosa aggiunge, prezzo.
class RankRow extends PanelContainer:
	var numeral: Label
	var words: Label
	var buy: UiButton


func build() -> void:
	var back := Backdrop.create(&"hangar")
	back.shade_top = 0.8
	back.shade_bottom = 0.85
	add_child(back)
	_head = header("POWERS")
	add_child(_head)
	_build_wallet()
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
	_names = column(-6)
	_names.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_names.draw.connect(func() -> void: UiStyle.shade(_names, Rect2(Vector2(0.0, -60.0), _names.size + Vector2(0.0, 60.0)), Color(UiStyle.NAVY, 0.0), Color(UiStyle.NAVY, 0.92)))
	add_child(_names)
	_who = label("", &"EyebrowLabel", HORIZONTAL_ALIGNMENT_CENTER)
	_who.add_theme_color_override(&"font_color", UiStyle.CREAM)
	_power = label("", &"TitleLabel", HORIZONTAL_ALIGNMENT_CENTER)
	_power.add_theme_font_size_override(&"font_size", 88)
	_power.add_theme_color_override(&"font_shadow_color", Color(UiStyle.NAVY, 0.8))
	_power.add_theme_constant_override(&"shadow_outline_size", 12)
	_names.add_child(_who)
	_names.add_child(_power)
	_before = UiButton.symbol(&"ui_arrow_left", _step.bind(-1))
	_before.tooltip_text = "Plane before"
	_after = UiButton.symbol(&"ui_arrow_right", _step.bind(1))
	_after.tooltip_text = "Next plane"
	for b: UiButton in [_before, _after]:
		b.sound = &""      # lo fa la pagina che gira
		add_child(b)
	_list = column(14)
	add_child(_list)
	for i in Powers.MAX:
		_rows.append(_build_row(i))
		_list.add_child(_rows[i])
	_note = label("", &"SmallLabel", HORIZONTAL_ALIGNMENT_CENTER)
	_list.add_child(_note)
	_index = Campaign.PILOT_IDS.find(args.get("pilot", Profile.pilot))
	_show()
	enter([_show_case, _list])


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
	var star := TextureRect.new()
	star.texture = UiStyle.icon(&"ui_star")
	star.modulate = UiStyle.YELLOW
	star.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	star.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	star.custom_minimum_size = Vector2(52, 52)
	star.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	star.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.add_child(star)
	_wallet = label("", &"ValueLabel")
	_wallet.add_theme_color_override(&"font_color", UiStyle.YELLOW)
	r.add_child(_wallet)


func _build_row(i: int) -> RankRow:
	var p := RankRow.new()
	p.theme_type_variation = &"LowPlate"
	var r := row(24)
	p.add_child(r)
	p.numeral = label(NUMERALS[i], &"TitleLabel", HORIZONTAL_ALIGNMENT_CENTER)
	p.numeral.custom_minimum_size.x = 84
	p.numeral.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	r.add_child(p.numeral)
	p.words = label("", &"SmallLabel")
	p.words.add_theme_font_override(&"font", UiStyle.SEMI)
	p.words.add_theme_font_size_override(&"font_size", 36)
	p.words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p.words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	p.words.custom_minimum_size.y = 92      # due righe: cambiando aereo la lista non salta
	p.words.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	r.add_child(p.words)
	p.buy = UiButton.create("", _buy.bind(i + 1))
	p.buy.custom_minimum_size.x = 280
	p.buy.size_flags_horizontal = Control.SIZE_SHRINK_END
	p.buy.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	r.add_child(p.buy)
	return p


func pilot() -> PilotData:
	return Campaign.pilot(Campaign.PILOT_IDS[_index])


func _show() -> void:
	var p := pilot()
	var have: int = Profile.power_rank(p.id)
	var file := PICTURE % p.id
	_picture.texture = load(file) if ResourceLoader.exists(file) else null
	_wallet.text = K.fmt_int(Profile.power_points())
	_who.text = "%s · %s" % [p.pilot_name.to_upper(), p.plane_name.to_upper()]
	_power.text = p.special_name
	_power.add_theme_color_override(&"font_color", p.accent.lerp(Color.WHITE, 0.35))
	for i in _rows.size():
		var r := _rows[i]
		var own := i < have
		r.words.add_theme_color_override(&"font_color", UiStyle.CREAM if own or i == have else UiStyle.DIM)
		r.numeral.add_theme_color_override(&"font_color", UiStyle.YELLOW if own else UiStyle.DIM)
		r.buy.text = "YOURS" if own else K.fmt_int(Powers.price(i))
		r.buy.icon = null if own else UiStyle.icon(&"ui_star")
		r.buy.disabled = i != have or not Profile.can_buy_power(p.id)


func _step(by: int) -> void:
	_index = wrapi(_index + by, 0, Campaign.PILOT_IDS.size())
	Audio.suona(&"ui_carta")
	_show()
	# Chi stava su un prezzo che si è spento passa alla freccia.
	var on := get_viewport().gui_get_focus_owner() as UiButton
	if on != null and on.disabled:
		(_after if by > 0 else _before).grab_focus()
	_relayout()
	if not Settings.reduced_motion:
		for c: Control in [_picture, _names]:
			c.modulate.a = 0.0
			c.create_tween().tween_property(c, ^"modulate:a", 1.0, 0.24)


func _buy(rank: int) -> void:
	if rank != Profile.power_rank(pilot().id) + 1 or not Profile.buy_power(pilot().id):
		return
	Audio.suona(&"raccolta_potenziamento")
	_show()
	if _rows[rank - 1].buy.has_focus():
		(_rows[rank].buy if rank < Powers.MAX and not _rows[rank].buy.disabled else _after).grab_focus()
	if not Settings.reduced_motion:
		var n := _rows[rank - 1].numeral
		n.pivot_offset = n.size / 2.0
		n.scale = Vector2(1.6, 1.6)
		n.create_tween().tween_property(n, ^"scale", Vector2.ONE, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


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


func _unhandled_input(event: InputEvent) -> void:
	if ui.top() == self and (event.is_action_pressed(&"ui_page_up") or event.is_action_pressed(&"ui_page_down")):
		_step(-1 if event.is_action_pressed(&"ui_page_up") else 1)


func arrange() -> void:
	place(_head, Rect2(area.position + Vector2(36, 32), Vector2(area.size.x - 72, 124)))
	var top := area.position.y + 184.0
	var room := area.end.y - top - 30.0
	var w := minf(1000.0 * big, area.size.x - 50.0)
	if wide:
		w = minf(w, area.size.x * 0.46)
	_write(w / big)
	if wide:
		var shot := Vector2(w, minf(w * SHAPE.y / SHAPE.x, room))
		var x := size.x / 2.0
		_frame(Rect2(x - shot.x - 24.0, top + (room - shot.y) / 2.0, shot.x, shot.y))
		var h := tall(_list)
		place_big(_list, Rect2(x + 24.0, top + (room - h) / 2.0, w, h))
	else:
		var h := tall(_list)
		var shot := Vector2(w, minf(w * SHAPE.y / SHAPE.x, room - h - 30.0))
		var y := top + (room - h - shot.y - 30.0) * 0.35
		_frame(Rect2(size.x / 2.0 - w / 2.0, y, shot.x, shot.y))
		place_big(_list, Rect2(size.x / 2.0 - w / 2.0, y + shot.y + 30.0, w, h))


## Quello che fa ogni grado, a capo nella larghezza che resta accanto al prezzo.
func _write(width: float) -> void:
	for i in _rows.size():
		write(_rows[i].words, Powers.CARDS[pilot().special][i], width - 80.0 - 84.0 - 280.0 - 48.0 - 20.0)
	write(_note, NOTE, width - 60.0)


## L'immagine, col nome del potere in basso e le frecce ai due lati.
func _frame(r: Rect2) -> void:
	place(_show_case, r)
	var h := _names.get_combined_minimum_size().y
	place(_names, Rect2(r.position.x + 14.0, r.end.y - h - 26.0, r.size.x - 28.0, h + 12.0))
	var side := _before.custom_minimum_size.x
	place(_before, Rect2(r.position.x + 22.0, r.position.y + (r.size.y - side) * 0.42, side, side))
	place(_after, Rect2(r.end.x - side - 22.0, r.position.y + (r.size.y - side) * 0.42, side, side))


func hints() -> Array:
	return super() + shoulder_hints(_before, _after)


## Il grado che ci si può permettere; se non c'è, la freccia del prossimo aereo.
func first_focus() -> Control:
	for r in _rows:
		if not r.buy.disabled:
			return r.buy
	return _after
