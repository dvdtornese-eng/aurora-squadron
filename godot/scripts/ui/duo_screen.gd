class_name DuoScreen
extends UiScreen
## Le dieci partite per due (docs/DUO.md): il luogo a tutto schermo, il gioco mostrato da due aerei, la scheda con che cosa fare insieme.
## Avanti e indietro: i numeri in alto, le frecce ai lati di LAUNCH, sinistra e destra, L1 e R1, una strisciata.
## Argomento facoltativo: sortie, la partita da mostrare. Senza, la prima ancora da vincere.

const PLACE := "res://assets/ui/saga/place_%02d.webp"
const HEAD := 330.0
const STAR := Color("b98a2e")
const TURN_TIME := 0.5
const SWIPE := 90.0
## Quanto spesso si guarda se l'amico si è collegato.
const LOOK_EVERY := 0.5

var sortie := 0
var _sky := Control.new()
var _place: Texture2D
var _left: Texture2D
var _turn := 1.0
var _t := 0.0
var _head: HBoxContainer
var _total: Label
var _pins: Control
var _demo := DuoDemo.new()
var _card: PanelContainer
var _eyebrow: Label
var _kind: Label
var _title: Label
var _how: Array[Label] = []
var _asks: VBoxContainer
var _stars: StarRow
var _best: Label
var _mate: Label
var _menu: VBoxContainer
var _go: UiButton
var _before: UiButton
var _after: UiButton
var _shop: UiButton
var _invite: UiButton
var _drag := 0.0
var _swiped := false
var _look_t := 0.0


func build() -> void:
	add_child(_sky)
	_sky.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_sky.clip_contents = true
	_sky.draw.connect(_draw_sky)
	_sky.gui_input.connect(_on_drag)
	add_child(_demo)
	_head = header("TWO PLAYERS")
	(_head.get_child(1) as Label).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var star := TextureRect.new()
	star.texture = UiStyle.icon(&"ui_star")
	star.modulate = UiStyle.YELLOW
	star.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	star.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	star.custom_minimum_size = Vector2(46, 46)
	_head.add_child(star)
	_total = label("%d / %d" % [Profile.duo_total(), DuoBook.MATCHES.size() * StarRow.MAX], &"")
	_total.add_theme_color_override(&"font_shadow_color", Color(UiStyle.NAVY, 0.8))
	_total.add_theme_constant_override(&"shadow_outline_size", 10)
	_head.add_child(_total)
	add_child(_head)
	_pins = Control.new()
	_pins.draw.connect(_draw_pins)
	_pins.gui_input.connect(_on_pin)
	add_child(_pins)
	_build_card()
	_build_menu()
	ExtraPack.hurry(ExtraPack.FLIGHT)
	var asked := int(args.get("sortie", 0))
	sortie = asked if DuoBook.has(asked) else Profile.next_duo()
	_show(true)
	enter([_card, _menu])


func _build_card() -> void:
	_card = panel(&"PaperPanel")
	add_child(_card)
	var c := column(6)
	_card.add_child(c)
	var top := row(10)
	_eyebrow = label("", &"InkSmallLabel")
	_eyebrow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(_eyebrow)
	_kind = label("", &"InkSmallLabel")
	_kind.add_theme_color_override(&"font_color", UiStyle.GREASE)
	top.add_child(_kind)
	c.add_child(top)
	_title = label("", &"InkLabel")
	c.add_child(_title)
	for i in 2:
		var line := label("", &"TypedLabel")
		_how.append(line)
		c.add_child(line)
	_asks = column(2)
	c.add_child(_asks)
	var facts := row(18)
	_stars = StarRow.create(0, 56.0)
	facts.add_child(_stars)
	_best = label("", &"InkSmallLabel")
	_best.size_flags_horizontal = Control.SIZE_SHRINK_END | Control.SIZE_EXPAND
	facts.add_child(_best)
	c.add_child(facts)


func _build_menu() -> void:
	_menu = column(18)
	add_child(_menu)
	_mate = label("", &"SmallLabel", HORIZONTAL_ALIGNMENT_CENTER)
	_mate.add_theme_color_override(&"font_shadow_color", Color(UiStyle.NAVY, 0.9))
	_mate.add_theme_constant_override(&"shadow_outline_size", 12)
	_menu.add_child(_mate)
	_go = UiButton.create("LAUNCH", func() -> void: ui.sortie_requested.emit(sortie), true, &"", 150)
	_go.sound = &"ui_avvia"
	_go.gui_input.connect(_on_go_input)
	_before = UiButton.symbol(&"ui_arrow_left", _step.bind(-1), 150)
	_before.tooltip_text = "Match before"
	_after = UiButton.symbol(&"ui_arrow_right", _step.bind(1), 150)
	_after.tooltip_text = "Next match"
	var fly := row(18)
	for b: UiButton in [_before, _go, _after]:
		if b != _go:
			b.sound = &""
		fly.add_child(b)
	_menu.add_child(fly)
	var r := row(18)
	_shop = UiButton.create("HANGAR", func() -> void: ui.open(&"hangar", {"stage": Sorties.place_of(sortie), "sortie": sortie}))
	r.add_child(_shop)
	_invite = UiButton.create("", ui.open.bind(&"invite"))
	_invite.two_lines("INVITE", "PLAYER 2")
	_invite.small_lines()
	r.add_child(_invite)
	r.add_child(ModeButton.new(ui))
	_menu.add_child(r)
	_look_for_mate()


func arrange() -> void:
	call_to_shop(_shop)
	big = minf(big, 1.15)
	var w := 880.0 * big if wide else minf(980.0, area.size.x - 60.0)
	_write(w / big - 100.0)
	var gap := 24.0 * big
	var h := tall(_card) + gap + tall(_menu)
	place(_head, Rect2(area.position + Vector2(36, 32), Vector2(area.size.x - 72, 124)))
	place(_pins, Rect2(area.position + Vector2(30, 176), Vector2(area.size.x - 60 if not wide else minf(1200.0, area.size.x - w - 200.0), 140)))
	var top := area.position.y + HEAD
	var x := area.end.x - w - 80.0 if wide else size.x / 2.0 - w / 2.0
	var y := area.position.y + maxf(176.0, (area.size.y - h) / 2.0) if wide else area.end.y - h - 44.0
	var stage := Rect2(area.position.x, top, x - area.position.x, area.end.y - top - 40.0) if wide else Rect2(0.0, top - 20.0, size.x, y - top + 10.0)
	place(_demo, stage)
	place_big(_card, Rect2(x, y, w, tall(_card)))
	place_big(_menu, Rect2(x, y + tall(_card) + gap, w, tall(_menu)))
	_pins.queue_redraw()


func first_focus() -> Control:
	return _go


func hints() -> Array:
	return super() + shoulder_hints(_before, _after)


# ================= la partita scelta =================

func _step(by: int) -> void:
	_select(DuoBook.beside(sortie, by))


func _select(id: int) -> void:
	if id == sortie:
		return
	sortie = id
	Audio.suona(&"ui_carta")
	_show(false)


func _show(at_once: bool) -> void:
	var goal := DuoBook.goal(sortie)
	var place_id := Sorties.place_of(sortie)
	_left = _place if not at_once else null
	_place = load(PLACE % place_id)
	_turn = 1.0 if at_once or Settings.reduced_motion else 0.0
	_eyebrow.text = "DUET %d · %s" % [DuoBook.number(sortie), Campaign.stage(place_id).place()]
	_kind.text = "FINALE" if goal.main.kind == Sorties.Goal.BOSS and sortie == DuoBook.ids().back() else "FOR TWO"
	_title.text = goal.name
	_title.add_theme_font_size_override(&"font_size", UiStyle.fit(UiStyle.TITLE, goal.name, 840.0 if not wide else 760.0, 72))
	_stars.lit = Profile.duo_stars.get(sortie, 0)
	var best: int = Profile.duo_best.get(sortie, 0)
	_best.text = "BEST  %s" % K.fmt_int(best) if best > 0 else ""
	var open := Profile.sortie_open(sortie)
	_go.disabled = not open
	_go.text = "LAUNCH" if open else "LOCKED"
	_demo.show_match(sortie)
	_relayout()
	_sky.queue_redraw()


func _write(width: float) -> void:
	var goal := DuoBook.goal(sortie)
	for i in 2:
		write(_how[i], DuoBook.row(sortie).how[i], width)
	for old in _asks.get_children():
		_asks.remove_child(old)
		old.queue_free()
	for words: String in [goal.main.words(), goal.orders_text(), goal.hits_text()]:
		_asks.add_child(star_line(words, STAR, &"InkSmallLabel", width))


## Con chi si volerà: un amico già collegato, o il computer.
func _look_for_mate() -> void:
	var here := ui.mate_ready()
	_invite.visible = ui.can_invite()
	_invite.two_lines("ON BOARD" if here else "INVITE", "PLAYER 2")
	_mate.text = "YOUR FRIEND IS ON BOARD: P2 IS READY" if here else "NO FRIEND AROUND? THE COMPUTER FLIES P2"
	_mate.add_theme_color_override(&"font_color", UiStyle.GREEN if here else UiStyle.CREAM)


func _process(delta: float) -> void:
	_t += delta
	_look_t += delta
	if _look_t > LOOK_EVERY:
		_look_t = 0.0
		_look_for_mate()
	if _turn < 1.0:
		_turn = minf(1.0, _turn + delta / TURN_TIME)
	if _turn < 1.0 or not Settings.reduced_motion:
		_sky.queue_redraw()


# ================= disegno =================

## L'illustrazione del luogo copre lo schermo e scorre piano verso il basso, come vista in volo; sopra e sotto un velo per leggere.
func _draw_sky() -> void:
	if _left != null and _turn < 1.0:
		_paint(_left, 1.0)
	_paint(_place, smoothstep(0.0, 1.0, _turn))
	UiStyle.shade(_sky, Rect2(0.0, 0.0, size.x, HEAD + 120.0), Color(UiStyle.NAVY, 0.88), Color(UiStyle.NAVY, 0.0))
	UiStyle.shade(_sky, Rect2(0.0, size.y * 0.45, size.x, size.y * 0.55), Color(UiStyle.NAVY, 0.0), Color(UiStyle.NAVY, 0.9))


func _paint(art: Texture2D, alpha: float) -> void:
	var image := art.get_size()
	var k := maxf(size.x / image.x, size.y / image.y) * (1.1 + 0.05 * (1.0 - _turn))
	var room := (image * k - size) / 2.0
	var sway := Vector2.ZERO if Settings.reduced_motion else Vector2(sin(_t * 0.11), cos(_t * 0.09)) * room * 0.8
	_sky.draw_texture_rect(art, Rect2(size / 2.0 - image * k / 2.0 + sway, image * k), false, Color(0.82, 0.86, 0.95, alpha))


func _pin_at(i: int) -> Vector2:
	var step := _pins.size.x / DuoBook.MATCHES.size()
	return Vector2(step * (i + 0.5), 50.0)


func _draw_pins() -> void:
	var full := minf(42.0, _pins.size.x / DuoBook.MATCHES.size() * 0.42)
	for i in DuoBook.MATCHES.size():
		var id := DuoBook.FIRST + i
		var at := _pin_at(i)
		var stars: int = Profile.duo_stars.get(id, 0)
		var on := id == sortie
		if i > 0:
			_pins.draw_line(_pin_at(i - 1) + Vector2(full, 0.0), at - Vector2(full, 0.0), Color(UiStyle.CREAM, 0.5), 4.0)
		var r := full * (1.12 if on else 0.92)
		_pins.draw_circle(at + Vector2(0.0, 4.0), r + 5.0, Color(UiStyle.NAVY, 0.6), true, -1.0, true)
		_pins.draw_circle(at, r + (7.0 if on else 4.0), UiStyle.YELLOW if on else UiStyle.CREAM, true, -1.0, true)
		# mezzo P1 e mezzo P2: il bottone di chi gioca in due
		_pins.draw_circle(at, r, Duo.TINTS[0].darkened(0.45), true, -1.0, true)
		var half := PackedVector2Array()
		for k in 17:
			half.append(at + Vector2.from_angle(-PI / 4.0 + PI * k / 16.0) * r)
		_pins.draw_colored_polygon(half, Duo.TINTS[1].darkened(0.35))
		if Profile.sortie_open(id):
			UiStyle.text(_pins, UiStyle.TITLE, at + Vector2(0.0, r * 0.38), str(i + 1), roundi(r * 1.05), UiStyle.YELLOW if on else UiStyle.CREAM, HORIZONTAL_ALIGNMENT_CENTER, 10)
		else:
			_pins.draw_texture_rect(UiStyle.icon(&"ui_lock"), Rect2(at - Vector2.ONE * r * 0.5, Vector2.ONE * r), false, UiStyle.CREAM)
		if stars > 0:
			StarRow.paint(_pins, at + Vector2(0.0, full + 28.0), stars, 24.0)


# ================= comandi =================

func _on_pin(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_select(DuoBook.FIRST + clampi(int(event.position.x / _pins.size.x * DuoBook.MATCHES.size()), 0, DuoBook.MATCHES.size() - 1))


## Una strisciata di lato passa alla partita dopo o a quella prima.
func _on_drag(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_drag = 0.0
		_swiped = false
	elif event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT and not _swiped:
		_drag += event.relative.x
		if absf(_drag) > SWIPE:
			_swiped = true
			_step(-1 if _drag > 0.0 else 1)


## Con LAUNCH scelto, sinistra e destra cambiano partita senza dover andare sulle frecce.
func _on_go_input(event: InputEvent) -> void:
	for way: Array in [[&"ui_left", -1], [&"ui_right", 1]]:
		if event.is_action(way[0]):
			if Input.is_action_just_pressed_by_event(way[0], event) if event is InputEventJoypadMotion else event.is_action_pressed(way[0], true):
				_step(way[1])
			_go.accept_event()


func _unhandled_input(event: InputEvent) -> void:
	if ui.top() != self:
		return
	if event.is_action_pressed(&"ui_page_up", true):
		_step(-1)
	elif event.is_action_pressed(&"ui_page_down", true):
		_step(1)
