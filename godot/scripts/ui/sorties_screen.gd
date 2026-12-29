class_name SortiesScreen
extends UiScreen
## La campagna: l'illustrazione del capitolo con i suoi quadri in diagonale, una scena per volta, e la scheda di quello scelto,
## con la storia, gli ordini e il decollo. Avanti e indietro: frecce ai lati di LAUNCH, sinistra e destra, L1 e R1, dito, rotella. L2 e R2 cambiano capitolo.
## Argomento facoltativo: sortie, il quadro da mostrare. Senza, il primo ancora da vincere.

## Altezza della fascia con titolo, capitoli e scena: i quadri cominciano sotto.
const HEAD := 236.0
const ROMAN: Array[String] = ["I", "II", "III", "IV"]
const GAIN := Color("3f7d3a")
const STAR := Color("b98a2e")

var sortie := 0
var _map: SortieTrail
var _head: HBoxContainer
var _name: Label
var _tabs: Array[UiButton] = []
## Sotto al titolo: i posti della scena e a che punto del capitolo si è.
var _line: HBoxContainer
var _places: Label
var _dots: Control
var _total: Label
var _card: PanelContainer
var _eyebrow: Label
var _type: Label
var _title: Label
## La scena che apre il luogo, da rivedere: c'è solo sul suo primo quadro.
var _scene: UiButton
var _stars: StarRow
var _best: Label
var _brief: Label
var _asks: VBoxContainer
var _prize: Label
var _menu: VBoxContainer
## La riga sotto a LAUNCH.
var _row: HBoxContainer
var _go: UiButton
var _before: UiButton
var _after: UiButton
var _shop: UiButton


func build() -> void:
	_map = _new_map()
	add_child(_map)
	_map.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_map.flight_tapped.connect(_select)
	_map.stepped.connect(_step)
	_build_head()
	_build_card()
	_menu = column(18)
	add_child(_menu)
	_go = UiButton.create("LAUNCH", func() -> void: ui.sortie_requested.emit(sortie), true, &"", 150)
	_go.sound = &"ui_avvia"
	_go.gui_input.connect(_on_go_input)
	var fly := row(18)
	_before = UiButton.symbol(&"ui_arrow_left", _step.bind(-1), 150)
	_before.tooltip_text = "Mission before"
	_after = UiButton.symbol(&"ui_arrow_right", _step.bind(1), 150)
	_after.tooltip_text = "Next mission"
	for b: UiButton in [_before, _after]:
		b.sound = &""
	for b: UiButton in [_before, _go, _after]:
		fly.add_child(b)
	_menu.add_child(fly)
	_row = row(18)
	_shop = UiButton.create("HANGAR", func() -> void: ui.open(&"hangar", {"stage": Sorties.place_of(sortie), "sortie": sortie}))
	_row.add_child(_shop)
	_row.add_child(ModeButton.new(ui))
	_menu.add_child(_row)
	var asked := int(args.get("sortie", 0))
	sortie = asked if Sorties.has(asked) else _next()
	_show(true)


# Che cosa cambia da una mappa all'altra: la usa così com'è anche chi vola in due (`DuoScreen`).

func _new_map() -> SortieTrail:
	return SortieTrail.new()


## Il primo quadro ancora da vincere.
func _next() -> int:
	return Profile.next_sortie()


func _flights() -> Array:
	return Sorties.ORDER


func _chapters() -> int:
	return Campaign.CHAPTER_COUNT


func _chapter_of(id: int) -> int:
	return Sorties.chapter_of(id)


func _chapter_title(n: int) -> String:
	return Campaign.chapter(n).title


func _star_total() -> int:
	return Profile.sortie_total()


## Si legge sotto al titolo: i posti della scena.
func _under_title() -> String:
	var around: Array[String] = []
	for id: int in _map.pages[_map.page_of(sortie)]:
		var place_name := Campaign.stage(Sorties.place_of(id)).place()
		if place_name not in around:
			around.append(place_name)
	return " · ".join(around)


func _story() -> String:
	return Sorties.goal(sortie).brief


## C'è una scena da guardare per questo quadro?
func _has_scene() -> bool:
	return SceneBook.before(sortie) != &""


func _build_head() -> void:
	_head = header("")
	add_child(_head)
	_name = _head.get_child(1)
	_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_head.add_theme_constant_override(&"separation", 20)
	var tabs := row(8)
	_head.add_child(tabs)
	for i in _chapters():
		var b := UiButton.create(ROMAN[i], _open_chapter.bind(i + 1))
		b.custom_minimum_size.x = 120
		b.tooltip_text = _chapter_title(i + 1)
		b.sound = &""
		b.add_theme_font_size_override(&"font_size", 44)
		tabs.add_child(b)
		_tabs.append(b)
	_line = row(14)
	add_child(_line)
	_places = label("", &"")
	_places.add_theme_color_override(&"font_shadow_color", Color(UiStyle.NAVY, 0.8))
	_places.add_theme_constant_override(&"shadow_outline_size", 10)
	_line.add_child(_places)
	_dots = Control.new()
	_dots.custom_minimum_size = Vector2(110.0, 40.0)
	_dots.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_dots.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dots.draw.connect(_draw_dots)
	_line.add_child(_dots)
	var star := TextureRect.new()
	star.texture = UiStyle.icon(&"ui_star")
	star.modulate = UiStyle.YELLOW
	star.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	star.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	star.custom_minimum_size = Vector2(46, 46)
	_line.add_child(star)
	_total = label("%d / %d" % [_star_total(), _flights().size() * StarRow.MAX], &"")
	_total.add_theme_color_override(&"font_shadow_color", Color(UiStyle.NAVY, 0.8))
	_total.add_theme_constant_override(&"shadow_outline_size", 10)
	_line.add_child(_total)


func _build_card() -> void:
	_card = panel(&"PaperPanel")
	add_child(_card)
	var c := column(6)
	_card.add_child(c)
	var top := row(10)
	_eyebrow = label("", &"InkSmallLabel")
	_eyebrow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(_eyebrow)
	_type = label("", &"InkSmallLabel")
	_type.add_theme_color_override(&"font_color", UiStyle.GREASE)
	top.add_child(_type)
	c.add_child(top)
	var named := row(14)
	_title = label("", &"InkLabel")
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	named.add_child(_title)
	_scene = UiButton.symbol(&"ui_play", _watch_scene, 124)
	_scene.tooltip_text = "Watch the scene"
	named.add_child(_scene)
	c.add_child(named)
	_brief = label("", &"TypedLabel")
	c.add_child(_brief)
	_asks = column(2)
	c.add_child(_asks)
	_prize = label("", &"InkSmallLabel")
	_prize.add_theme_color_override(&"font_color", GAIN)
	c.add_child(_prize)
	var facts := row(18)
	_stars = StarRow.create(0, 56.0)
	facts.add_child(_stars)
	_best = label("", &"InkSmallLabel")
	_best.size_flags_horizontal = Control.SIZE_SHRINK_END | Control.SIZE_EXPAND
	facts.add_child(_best)
	c.add_child(facts)


func arrange() -> void:
	call_to_shop(_shop)
	big = minf(big, 1.15)
	var w := 880.0 * big if wide else minf(980.0, area.size.x - 60.0)
	var gap := 24.0 * big
	_write_orders(w / big - 100.0)
	var parts: Array[Control] = [_card, _menu]
	var h := parts.reduce(func(sum: float, p: Control) -> float: return sum + tall(p), gap) as float
	place(_head, Rect2(area.position + Vector2(36, 32), Vector2(area.size.x - 72, 124)))
	place(_line, Rect2(area.position + Vector2(44, 168), Vector2(area.size.x - 88, 54)))
	var top := area.position.y + HEAD
	var x := area.end.x - w - 80.0 if wide else size.x / 2.0 - w / 2.0
	var y := top + (area.end.y - top - h) / 2.0 if wide else area.end.y - h - 44.0
	_map.clear_area = Rect2(area.position.x, top, x - area.position.x, area.end.y - top - 60.0) if wide else Rect2(0.0, top, size.x, y - top)
	for p in parts:
		place_big(p, Rect2(x, y, w, tall(p)))
		y += tall(p) + gap


func first_focus() -> Control:
	return _go


func hints() -> Array:
	return super() + shoulder_hints(_before, _after) + [[_tabs[0], -1 - JOY_AXIS_TRIGGER_LEFT, "HOME"], [_tabs[-1], -1 - JOY_AXIS_TRIGGER_RIGHT, "END", ButtonSigns.RIGHT]]


func _select(id: int) -> void:
	if id == sortie:
		return
	sortie = id
	Audio.suona(&"ui_carta")
	_show(false)


func _watch_scene() -> void:
	var scene := SceneBook.before(sortie)
	if await ui.play_scene(scene):
		Profile.see_scene(scene)


## Avanti o indietro di un quadro. Dopo l'ultimo di una scena viene il primo della prossima, e dopo l'ultimo di tutti si ricomincia.
func _step(by: int) -> void:
	_select(Sorties.beside(sortie, by))


## Un capitolo si apre sul primo quadro ancora da vincere, o sul suo primo se li ha tutti.
func _open_chapter(n: int) -> void:
	if _chapter_of(sortie) == n:
		return
	var here := _flights().filter(func(id: int) -> bool: return _chapter_of(id) == n)
	var left := here.filter(func(id: int) -> bool: return Profile.sortie_open(id) and Profile.stars_of(id) == 0)
	_select(left[0] if not left.is_empty() else here[0])


## Con LAUNCH scelto, sinistra e destra cambiano quadro senza dover andare sulle frecce.
func _on_go_input(event: InputEvent) -> void:
	for way: Array in [[&"ui_left", -1], [&"ui_right", 1]]:
		if event.is_action(way[0]):
			if Input.is_action_just_pressed_by_event(way[0], event) if event is InputEventJoypadMotion else event.is_action_pressed(way[0], true):
				_step(way[1])
			_go.accept_event()


## Un puntino per ogni scena del capitolo.
func _draw_dots() -> void:
	var turn := _map.turns[_map.page_of(sortie)]
	for i in turn.z if turn.z > 1 else 0:
		var at := Vector2(20.0 + i * 32.0, _dots.size.y / 2.0)
		_dots.draw_circle(at, 11.0, Color(UiStyle.NAVY, 0.7), true, -1.0, true)
		_dots.draw_circle(at, 8.0, UiStyle.YELLOW if i == turn.y else Color(UiStyle.CREAM, 0.5), true, -1.0, true)


## Una riga per stella: che cosa chiede.
func _write_orders(width: float) -> void:
	var goal := Sorties.goal(sortie)
	write(_brief, _story(), width)
	for old in _asks.get_children():
		_asks.remove_child(old)
		old.queue_free()
	for words: String in [goal.main.words(), goal.orders_text(), goal.hits_text()]:
		_asks.add_child(star_line(words, STAR, &"InkSmallLabel", width))


func _show(at_once: bool) -> void:
	var goal := Sorties.goal(sortie)
	var best := Profile.best_of(sortie)
	var chapter := _chapter_of(sortie)
	_name.text = _chapter_title(chapter)
	_name.add_theme_font_size_override(&"font_size", UiStyle.fit(UiStyle.TITLE, _name.text, 336.0, 68))
	for i in _tabs.size():
		_tabs[i].theme_type_variation = &"PrimaryButton" if i + 1 == chapter else &""
	_places.text = _under_title()
	_places.add_theme_font_size_override(&"font_size", UiStyle.fit(UiStyle.BOLD, _places.text, 620.0, 36))
	_dots.queue_redraw()
	_eyebrow.text = "MISSION %d · %s" % [Sorties.number(sortie), Campaign.stage(Sorties.place_of(sortie)).place()]
	_type.text = goal.type_name()
	_title.text = goal.name
	_scene.visible = _has_scene()
	_title.add_theme_font_size_override(&"font_size", UiStyle.fit(UiStyle.TITLE, goal.name, (840.0 if not wide else 760.0) - (138.0 if _scene.visible else 0.0), 72))
	var who := _map.prize(sortie)
	var prizes: Array[String] = []
	if Ladder.PRIZES.has(sortie):
		prizes.append(Ladder.prize_name(Ladder.PRIZES[sortie]))
	if who != &"":
		prizes.append("THE %s" % Campaign.pilot(who).plane_name)
	_prize.visible = not prizes.is_empty()
	_prize.text = "WIN IT TO GET %s" % "\nAND ".join(prizes)
	_stars.lit = Profile.stars_of(sortie)
	_best.text = "BEST  %s" % K.fmt_int(best) if best > 0 else ""
	var open := Profile.sortie_open(sortie)
	_go.disabled = not open
	_go.text = "LAUNCH" if open else "LOCKED"
	_relayout()
	_map.go_to(sortie, at_once)


func _unhandled_input(event: InputEvent) -> void:
	if ui.top() != self:
		return
	# Tenendo premuto si continua ad andare.
	if event.is_action_pressed(&"ui_page_up", true):
		_step(-1)
	elif event.is_action_pressed(&"ui_page_down", true):
		_step(1)
	# I grilletti mandano molti eventi per una spinta sola.
	elif Input.is_action_just_pressed_by_event(&"ui_home", event):
		_open_chapter(maxi(1, _chapter_of(sortie) - 1))
	elif Input.is_action_just_pressed_by_event(&"ui_end", event):
		_open_chapter(mini(_chapters(), _chapter_of(sortie) + 1))
