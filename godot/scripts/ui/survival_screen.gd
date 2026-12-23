class_name SurvivalScreen
extends UiScreen
## Ingresso della modalità a ondate: che cosa aspetta il giocatore, i suoi primati e il decollo. Il mare del menu qui è malato.

const POSTER := "res://assets/zombies/poster.webp"
const SICK := Color(0.42, 0.66, 0.4)
## Icona e regola. Seguono `scripts/survival`: se cambia lì, va cambiato anche qui.
const RULES: Array = [
	[&"ui_retry", "Let one slip past and it comes back, faster."],
	[&"power", "Between waves grab one crate of three. It lasts the whole run."],
	[&"ui_trophy", "Every fifth wave is a dead tide. Outlast it and supplies drop."],
]

var _head: HBoxContainer
var _poster := TextureRect.new()
var _card: PanelContainer
var _brief: Label
var _rules: PanelContainer
var _words: Dictionary[Label, String] = {}
var _menu: VBoxContainer
var _go: UiButton
var _shop: UiButton
var _t := 0.0


func build() -> void:
	var back := Backdrop.create(&"menu_sky", 3)
	back.shade_top = 0.75
	back.shade_bottom = 0.92
	back.modulate = SICK
	add_child(back)
	_poster.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_poster.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_poster.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_poster)
	var stage := Campaign.stage(Survival.STAGE)
	_head = header(stage.title)
	add_child(_head)
	_build_card(stage)
	_build_rules()
	_build_menu()
	_show_poster()
	ExtraPack.hurry(ExtraPack.ZOMBIES)
	ExtraPack.mounted.connect(_show_poster.unbind(1))
	enter([_card, _rules, _menu])


## Sul web arriva con il pacco degli zombie: fino ad allora resta il cielo.
func _show_poster() -> void:
	if _poster.texture == null and ExtraPack.has(ExtraPack.ZOMBIES):
		_poster.texture = load(POSTER)


func _build_card(stage: StageData) -> void:
	_card = panel(&"PaperPanel")
	add_child(_card)
	var c := column(8)
	_card.add_child(c)
	c.add_child(label("SURVIVAL · THE PACIFIC, AFTER THE FLASH", &"InkSmallLabel"))
	_brief = label("", &"TypedLabel")
	_words[_brief] = stage.brief
	c.add_child(_brief)
	var line := ColorRect.new()
	line.color = Color(UiStyle.INK, 0.5)
	line.custom_minimum_size.y = 3
	c.add_child(line)
	var best := row(8)
	c.add_child(best)
	for s: Array in [["BEST WAVE", str(Profile.survival.wave)], ["BEST SCORE", K.fmt_int(Profile.survival.score)], ["ZOMBIES DOWN", K.fmt_int(Profile.survival.kills)]]:
		var v := column(-6)
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		v.add_child(label(s[0], &"InkSmallLabel", HORIZONTAL_ALIGNMENT_CENTER))
		v.add_child(label(s[1], &"InkLabel", HORIZONTAL_ALIGNMENT_CENTER))
		best.add_child(v)


func _build_rules() -> void:
	_rules = panel()
	add_child(_rules)
	var c := column(14)
	_rules.add_child(c)
	for r: Array in RULES:
		var h := row(22)
		c.add_child(h)
		var icon := TextureRect.new()
		icon.texture = UiStyle.face(r[0])
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.custom_minimum_size = Vector2(58, 58)
		h.add_child(icon)
		var words := label("", &"")
		words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		_words[words] = r[1]
		h.add_child(words)


func _build_menu() -> void:
	_menu = column(18)
	add_child(_menu)
	_go = UiButton.create("LAUNCH", func() -> void: ui.play_requested.emit(Survival.STAGE, Profile.pilot), true, &"", 156)
	_go.sound = &"ui_avvia"
	_menu.add_child(_go)
	var r := row(18)
	_shop = UiButton.create("HANGAR", ui.open.bind(&"hangar", {"stage": Survival.STAGE}))
	r.add_child(_shop)
	r.add_child(ModeButton.new(ui))
	_menu.add_child(r)


func arrange() -> void:
	call_to_shop(_shop)
	big = minf(big, 1.15)
	place(_head, Rect2(area.position + Vector2(36, 32), Vector2(area.size.x - 72, 124)))
	var w := 880.0 * big if wide else minf(940.0, area.size.x - 90.0)
	for l in _words:
		write(l, _words[l], w / big - (100.0 if l == _brief else 190.0))
	var gap := 26.0 * big
	var h := tall(_card) + tall(_rules) + tall(_menu) + gap * 2.0
	var x := area.end.x - w - area.size.x * 0.055 if wide else size.x / 2.0 - w / 2.0
	var y := area.position.y + maxf(170.0, (area.size.y - h) / 2.0) if wide else area.end.y - h - 56.0
	var top := y
	for p: Control in [_card, _rules, _menu]:
		place_big(p, Rect2(x, y, w, tall(p)))
		y += tall(p) + gap
	if wide:
		place(_poster, Rect2(area.position.x + 60.0, area.position.y + 170.0, x - area.position.x - 120.0, area.size.y - 230.0))
	else:
		place(_poster, Rect2(30.0, area.position.y + 170.0, size.x - 60.0, maxf(200.0, top - area.position.y - 190.0)))
	_poster.pivot_offset = _poster.size / 2.0


## La formazione dondola appena, come in volo.
func _process(delta: float) -> void:
	if not Settings.reduced_motion:
		_t += delta
		_poster.offset_transform_enabled = true
		_poster.offset_transform_position = Vector2(sin(_t * 0.7) * 10.0, sin(_t * 1.1) * 14.0)


func hints() -> Array:
	return [["LAUNCH", [JOY_BUTTON_A], ["ENTER"]], ["BACK", [JOY_BUTTON_B], ["ESC"]]]


func first_focus() -> Control:
	return _go
