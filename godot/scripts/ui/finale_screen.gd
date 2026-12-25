class_name FinaleScreen
extends UiScreen
## Campagna vinta: l'aereo del pilota torna a casa e arriva il telegramma del comando, con la fine della storia. Poi si passa al rapporto.

const WIRE := "%s\n\n%s in the air, and you never turned back. The squadron is yours. Well done."
const LETTERS_PER_SECOND := 46.0

var _plane: FlightView
var _head: VBoxContainer
var _title: Label
var _paper: PanelContainer
var _portrait: TextureRect
var _text: Label
var _go: UiButton
var _shown := 0.0


func build() -> void:
	var pilot := Campaign.pilot(StringName(args.pilot))
	var back := Backdrop.create(&"victory", 3)
	back.shade_top = 0.3
	back.shade_bottom = 0.7
	add_child(back)
	_plane = FlightView.create(pilot.sprite)
	add_child(_plane)
	_title = label(Campaign.chapter(Campaign.CHAPTER_COUNT).turn_title, &"TitleLabel", HORIZONTAL_ALIGNMENT_CENTER)
	_title.add_theme_color_override(&"font_color", UiStyle.YELLOW)
	_title.add_theme_color_override(&"font_shadow_color", Color(UiStyle.NAVY, 0.7))
	_title.add_theme_constant_override(&"shadow_offset_y", 6)
	_title.add_theme_constant_override(&"shadow_outline_size", 14)
	_head = column(0)
	_head.draw.connect(func() -> void: UiStyle.band(_head, Rect2(Vector2(-60.0, 0.0), _head.size + Vector2(120.0, 0.0)), Color(UiStyle.NAVY, 0.8)))
	add_child(_head)
	_head.add_child(_title)
	_paper = panel(&"PaperPanel")
	add_child(_paper)
	var c := column(14)
	_paper.add_child(c)
	var top := row(28)
	c.add_child(top)
	_portrait = TextureRect.new()
	_portrait.texture = load("res://assets/ui/art/portraits/%s.webp" % pilot.id)
	_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_portrait.custom_minimum_size = Vector2(176, 220)
	top.add_child(_portrait)
	var who := column(4)
	who.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(who)
	who.add_child(label("TELEGRAM · SQUADRON COMMAND", &"InkSmallLabel"))
	var to := label("TO %s" % pilot.pilot_name, &"InkLabel")
	to.add_theme_font_size_override(&"font_size", UiStyle.fit(UiStyle.TITLE, to.text, 600.0, 54))
	who.add_child(to)
	who.add_child(label(pilot.plane_name, &"TypedLabel"))
	_text = label("", &"TypedLabel")
	_text.visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING      # il foglio ha già la misura del testo intero
	c.add_child(_text)
	_go = UiButton.create("CONTINUE", func() -> void: ui.show_report(args), true, &"", 150)
	add_child(_go)
	enter([_head, _paper, _go])
	Audio.suona(&"ui_carta")


func hints() -> Array:
	return []


func sudden() -> bool:
	return true


func arrange() -> void:
	big = minf(big, 1.15)
	var w := minf(940.0 * big, area.size.x - 90.0)
	write(_text, WIRE % [Campaign.chapter(Campaign.CHAPTER_COUNT).turn_text, K.fmt_km(args.distance)], w / big - 100.0)
	var x := area.end.x - w - area.size.x * 0.06 if wide else size.x / 2.0 - w / 2.0
	var paper_h := tall(_paper)
	var y := area.position.y + (area.size.y - paper_h - 330.0 * big) / 2.0 if wide else area.end.y - paper_h - 380.0
	_title.add_theme_font_size_override(&"font_size", UiStyle.fit(UiStyle.TITLE, _title.text, w / big, 100))
	place_big(_head, Rect2(x, y, w, 120.0 * big))
	place_big(_paper, Rect2(x, y + 140.0 * big, w, paper_h))
	place_big(_go, Rect2(x, y + 170.0 * big + paper_h, w, 150.0 * big))
	if wide:
		place(_plane, Rect2(area.position.x + area.size.x * 0.03, area.position.y + area.size.y * 0.08, area.size.x * 0.46, area.size.y * 0.5))
	else:
		place(_plane, Rect2(0, area.position.y + 20.0, size.x, maxf(300.0, y - area.position.y - 30.0)))


func first_focus() -> Control:
	return _go


func _process(delta: float) -> void:
	if _text.visible_characters >= _text.text.length():
		return
	_shown += delta * LETTERS_PER_SECOND
	_text.visible_characters = _text.text.length() if Settings.reduced_motion else int(_shown)
