class_name PowerPanel
extends VBoxContainer
## Il potere della stella di un aereo, dentro l'hangar: i sette gradi, che cosa fa quello che si ha, che cosa aggiunge il prossimo. Si comprano uno alla volta con
## l'esperienza che quell'aereo ha fatto volando.

signal bought

const NUMERALS: Array[String] = ["I", "II", "III", "IV", "V", "VI", "VII"]
const NOTHING := "The star does nothing on this plane yet"
const NOTE := "Flight XP belongs to this plane: every flight adds some."

var pips := Pips.new()
var now: Label
var next: Label
var buy: UiButton
var note: Label
var _next_head: Label
var _page: UiScreen
var _who: StringName


## Le sette tacche: piene quelle comprate, col bordo acceso la prossima se l'esperienza basta. La prossima si riempie man mano che si vola.
class Pips extends Control:
	const TALL := 74.0
	const GAP := 10.0
	var have := 0
	## Quanta esperienza c'è per il prossimo grado, da 0 a 1.
	var share := 0.0
	## Quanto è ancora grande la tacca appena comprata, da 1 a 0.
	var glow := 0.0: set = _set_glow

	func _init() -> void:
		custom_minimum_size.y = TALL
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _set_glow(v: float) -> void:
		glow = v
		queue_redraw()

	func _draw() -> void:
		var wide := (size.x - GAP * (Powers.MAX - 1)) / Powers.MAX
		for i in Powers.MAX:
			var own := i < have
			var r := Rect2(i * (wide + GAP), 0.0, wide, TALL).grow(8.0 * glow if i == have - 1 else 0.0)
			draw_rect(r, Color(UiStyle.YELLOW, 1.0) if own else Color(UiStyle.NAVY, 0.82))
			if not own:
				if i == have:
					draw_rect(Rect2(r.position, Vector2(r.size.x * share, r.size.y)), Color(UiStyle.YELLOW, 0.32))
				var ready := i == have and share >= 1.0
				draw_rect(r.grow(-2.0), UiStyle.YELLOW if ready else Color(UiStyle.DIM, 0.45), false, 5.0 if ready else 3.0)
			var ink := UiStyle.INK if own else UiStyle.CREAM if i == have else UiStyle.DIM
			UiStyle.text(self, UiStyle.TITLE, Vector2(r.get_center().x, 52.0), NUMERALS[i], 42, ink, HORIZONTAL_ALIGNMENT_CENTER, 0)


func _init(page: UiScreen) -> void:
	_page = page
	add_theme_constant_override(&"separation", 14)
	add_child(pips)
	add_child(_build_card())


## Che cosa si ha e, sotto, che cosa aggiunge il prossimo grado, col prezzo accanto.
func _build_card() -> PanelContainer:
	var p := _page.panel(&"LowPlate")
	var c := _page.column(4)
	p.add_child(c)
	now = _page.label("", &"SmallLabel")
	now.custom_minimum_size.y = 84      # due righe: cambiando aereo la scheda non salta
	now.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	c.add_child(now)
	c.add_child(HSeparator.new())
	var r := _page.row(24)
	c.add_child(r)
	var words := _page.column(0)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r.add_child(words)
	_next_head = _page.label("", &"EyebrowLabel")
	words.add_child(_next_head)
	next = _page.label("", &"SmallLabel")
	next.add_theme_font_override(&"font", UiStyle.SEMI)
	next.add_theme_font_size_override(&"font_size", 38)
	next.add_theme_color_override(&"font_color", UiStyle.CREAM)
	next.custom_minimum_size.y = 138      # tre righe
	next.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	words.add_child(next)
	buy = UiButton.create("", _purchase)
	buy.custom_minimum_size.x = 300
	buy.size_flags_horizontal = Control.SIZE_SHRINK_END
	buy.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	r.add_child(buy)
	c.add_child(HSeparator.new())
	note = _page.label("", &"SmallLabel")
	c.add_child(note)
	return p


func show_plane(who: StringName) -> void:
	_who = who
	var have: int = Profile.power_rank(who)
	var full := have == Powers.MAX
	pips.have = have
	pips.share = 0.0 if full else clampf(Profile.xp_free(who) / float(Powers.price(have)), 0.0, 1.0)
	pips.queue_redraw()
	_next_head.text = "COMPLETE" if full else "LEVEL %s" % NUMERALS[have]
	buy.text = "MAX" if full else "%s XP" % K.fmt_int(Powers.price(have))
	buy.icon = null if full else UiStyle.icon(&"ui_star")
	buy.disabled = not Profile.can_buy_power(who)


## I testi della scheda, a capo nella larghezza che c'è.
func write(width: float) -> void:
	var have: int = Profile.power_rank(_who)
	var kind := Campaign.pilot(_who).special
	_page.write(now, "Now: " + Powers.card(kind, have) if have > 0 else NOTHING, width - 80.0)
	_page.write(next, Powers.card(kind, have + 1) if have < Powers.MAX else "Every level of this power is yours", width - 80.0 - 300.0 - 24.0 - 20.0)
	var words := NOTE
	if Profile.can_fly(_who) and have < Powers.MAX and buy.disabled:
		words = "%s more flight XP for the next level. Only this plane's flights count." % K.fmt_int(Powers.price(have) - Profile.xp_free(_who))
	_page.write(note, words, width - 80.0)


func _purchase() -> void:
	if not Profile.buy_power(_who):
		return
	Audio.suona(&"raccolta_potenziamento")
	bought.emit()
	if not Settings.reduced_motion:
		pips.glow = 1.0
		pips.create_tween().tween_property(pips, ^"glow", 0.0, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func first() -> Control:
	return null if buy.disabled else buy
