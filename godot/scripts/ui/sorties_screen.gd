class_name SortiesScreen
extends UiScreen
## Scelta della sortita: la mappa del capitolo 1, le cinque del posto scelto e la scheda con l'obiettivo.
## Argomento facoltativo: sortie, quella da mostrare. Senza, la prima ancora da vincere.

## Altezza della fascia con il titolo: la mappa comincia sotto.
const HEAD := 180.0
const TIER_COLORS: Array[Color] = [Color("3f7d3a"), Color("a8670f"), UiStyle.GREASE]

var sortie := 1
var _map: SortieMap
var _head: HBoxContainer
var _total: Label
var _picks: HBoxContainer
var _card: PanelContainer
var _eyebrow: Label
var _tier: Label
var _title: Label
var _stars: StarRow
var _best: Label
var _next: Label
var _menu: VBoxContainer
var _go: UiButton
var _shop: UiButton


func build() -> void:
	_map = SortieMap.new()
	add_child(_map)
	_map.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_map.stage_tapped.connect(_open_place)
	_build_head()
	_picks = row(14)
	add_child(_picks)
	_build_card()
	_menu = column(18)
	add_child(_menu)
	_go = UiButton.create("LAUNCH", func() -> void: ui.sortie_requested.emit(sortie), true, &"", 150)
	_go.sound = &"ui_avvia"
	_menu.add_child(_go)
	var r := row(18)
	_shop = UiButton.create("HANGAR", func() -> void: ui.open(&"hangar", {"stage": Sorties.place_of(sortie), "sortie": sortie}))
	r.add_child(_shop)
	r.add_child(ModeButton.new(ui))
	_menu.add_child(r)
	sortie = clampi(int(args.get("sortie", Profile.next_sortie())), 1, Sorties.COUNT)
	_show(true)


func _build_head() -> void:
	_head = header("SORTIES")
	add_child(_head)
	_head.get_child(1).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var star := TextureRect.new()
	star.texture = UiStyle.icon(&"ui_star")
	star.modulate = UiStyle.YELLOW
	star.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	star.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	star.custom_minimum_size = Vector2(64, 64)
	_head.add_child(star)
	_total = label("%d / %d" % [Profile.sortie_total(), Sorties.COUNT * StarRow.MAX], &"TitleLabel")
	_total.add_theme_font_size_override(&"font_size", 54)
	_head.add_child(_total)


func _build_card() -> void:
	_card = panel(&"PaperPanel")
	add_child(_card)
	var c := column(6)
	_card.add_child(c)
	var top := row(10)
	_eyebrow = label("", &"InkSmallLabel")
	_eyebrow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(_eyebrow)
	_tier = label("", &"InkSmallLabel")
	top.add_child(_tier)
	c.add_child(top)
	_title = label("", &"InkLabel")
	c.add_child(_title)
	var facts := row(18)
	_stars = StarRow.create(0, 56.0)
	facts.add_child(_stars)
	_next = label("", &"InkSmallLabel")
	_next.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	facts.add_child(_next)
	_best = label("", &"InkSmallLabel")
	facts.add_child(_best)
	c.add_child(facts)


func arrange() -> void:
	call_to_shop(_shop)
	big = minf(big, 1.15)
	var w := 880.0 * big if wide else minf(980.0, area.size.x - 60.0)
	var gap := 24.0 * big
	var parts: Array[Control] = [_picks, _card, _menu]
	var h := parts.reduce(func(sum: float, p: Control) -> float: return sum + tall(p), gap * 2.0) as float
	place(_head, Rect2(area.position + Vector2(36, 32), Vector2(area.size.x - 72, 124)))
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
	return [["SELECT", [JOY_BUTTON_A], ["ENTER"]], ["SORTIE", [JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_RIGHT_SHOULDER], ["PG UP", "PG DN"]], ["BACK", [JOY_BUTTON_B], ["ESC"]]]


## Toccando un posto si apre la sua prima sortita ancora da vincere.
func _open_place(place: int) -> void:
	if place == Sorties.place_of(sortie):
		return
	var to: int = Sorties.of_place(place)[0]
	for id: int in Sorties.of_place(place):
		if Profile.sortie_open(id):
			to = id
	_select(to)


func _select(id: int) -> void:
	if id == sortie:
		return
	sortie = id
	Audio.suona(&"ui_carta")
	_show(false)


func _show(at_once: bool) -> void:
	var place := Sorties.place_of(sortie)
	if _picks.get_child_count() == 0 or (_picks.get_child(0) as SortieButton).id != Sorties.of_place(place)[0]:
		for old in _picks.get_children():
			_picks.remove_child(old)
			old.queue_free()
		for id: int in Sorties.of_place(place):
			_picks.add_child(SortieButton.of(id, _select.bind(id)))
	for b: SortieButton in _picks.get_children():
		b.show_state(b.id == sortie)
	var goal := Sorties.goal(sortie)
	var stars: int = Profile.sortie_stars.get(sortie, 0)
	var best: int = Profile.sortie_best.get(sortie, 0)
	_eyebrow.text = "SORTIE %d · %s" % [sortie, Campaign.stage(place).place()]
	_tier.text = Sorties.TIER_NAMES[goal.tier]
	_tier.add_theme_color_override(&"font_color", TIER_COLORS[goal.tier])
	_title.text = goal.title
	_title.add_theme_font_size_override(&"font_size", UiStyle.fit(UiStyle.TITLE, goal.title, 840.0 if not wide else 760.0, 72))
	_stars.lit = stars
	_next.text = goal.next_star(stars)
	_best.text = "BEST  %s" % K.fmt_int(best) if best > 0 else ""
	var open := Profile.sortie_open(sortie)
	_go.disabled = not open
	_go.text = "LAUNCH" if open else "LOCKED"
	_relayout()
	_map.go_to(place, at_once)


func _unhandled_input(event: InputEvent) -> void:
	if ui.top() != self:
		return
	if event.is_action_pressed(&"ui_page_up"):
		_select(wrapi(sortie - 1, 1, Sorties.COUNT + 1))
	elif event.is_action_pressed(&"ui_page_down"):
		_select(wrapi(sortie + 1, 1, Sorties.COUNT + 1))
