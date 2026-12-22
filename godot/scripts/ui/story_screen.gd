class_name StoryScreen
extends UiScreen
## La storia tra un capitolo e l'altro: una pagina per la fine e una per l'inizio, sopra al loro quadro dipinto. La racconta un
## personaggio, come quando parla in volo (`HudRadio`).
## Intanto il prossimo quadro si prepara. Argomento: pages, da `Campaign.story`.

const LETTERS_PER_SECOND := 42.0
const GLARE_TIME := 1.6
const FACE := 236.0
const GAP := 34

var _index := -1
var _art: Backdrop
var _shown_art: StringName
var _text: VBoxContainer
var _eyebrow: Label
var _title: Label
var _face: TalkingFace
var _name: Label
var _body: Label
var _go: UiButton
var _glare: ColorRect
var _words := ""
var _shown := 0.0


func build() -> void:
	_text = column(10)
	add_child(_text)
	_eyebrow = label("", &"EyebrowLabel")
	_text.add_child(_eyebrow)
	_title = label("", &"TitleLabel")
	_text.add_child(_title)
	var talk := row(GAP)
	_text.add_child(talk)
	_face = TalkingFace.new()
	_face.custom_minimum_size = Vector2(FACE, FACE)
	_face.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	talk.add_child(_face)
	var words := column(4)
	talk.add_child(words)
	_name = label("", &"EyebrowLabel")
	words.add_child(_name)
	_body = label("", &"")
	_body.add_theme_font_size_override(&"font_size", 42)
	_body.add_theme_constant_override(&"line_spacing", 6)
	# Lo spazio è subito quello di tutto il testo: le lettere compaiono senza spostare niente.
	_body.visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING
	words.add_child(_body)
	for l: Label in [_eyebrow, _title, _name, _body]:
		l.add_theme_color_override(&"font_shadow_color", Color(UiStyle.NAVY, 0.75))
		l.add_theme_constant_override(&"shadow_offset_y", 3)
		l.add_theme_constant_override(&"shadow_outline_size", 12)
	_go = UiButton.create("CONTINUE", _next, true, &"", 150)
	add_child(_go)
	_glare = ColorRect.new()
	_glare.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_glare.set_anchors_preset(Control.PRESET_FULL_RECT)
	_glare.hide()
	add_child(_glare)
	_turn(0)


## Il primo tocco finisce di scrivere la pagina, il secondo la gira.
func _next() -> void:
	if _body.visible_characters >= 0 and _body.visible_characters < _body.text.length():
		_shown = INF
	elif _index + 1 < args.pages.size():
		_turn(_index + 1)
	else:
		ui.end_story()


func _turn(i: int) -> void:
	_index = i
	var page: Dictionary = args.pages[i]
	var chapter := Campaign.chapter(page.chapter)
	var ending: bool = page.ending
	_eyebrow.text = "%s %d" % ["END OF CHAPTER" if ending else "CHAPTER", chapter.number]
	_title.text = chapter.turn_title if ending else chapter.title
	_title.add_theme_color_override(&"font_color", UiStyle.CREAM if ending else chapter.tint.lightened(0.45))
	_words = chapter.turn_text if ending else chapter.opening
	var who := chapter.turn_by if ending else chapter.opening_by
	_face.show_face(who)
	_name.text = Speaker.display_name(who)
	_name.add_theme_color_override(&"font_color", Speaker.tint(who))
	_show_art(chapter.turn_art if ending else StringName("chapter_%d" % chapter.number))
	_shown = INF if Settings.reduced_motion else 0.0
	_body.visible_characters = 0
	if ending and chapter.blast and not Settings.reduced_flashes:
		_glare.show()
		_glare.modulate.a = 1.0
		var t := _glare.create_tween()
		t.tween_property(_glare, ^"modulate:a", 0.0, GLARE_TIME).set_ease(Tween.EASE_IN)
		t.tween_callback(_glare.hide)
	_relayout()


func _show_art(id: StringName) -> void:
	if id == _shown_art:
		return
	_shown_art = id
	var old := _art
	_art = Backdrop.create(id)
	_art.shade_bottom = 0.96
	_art.focus = Vector2(0.5, 0.0)
	add_child(_art)
	move_child(_art, _text.get_index())
	if old == null:
		return
	if Settings.reduced_motion:
		old.queue_free()
		return
	_art.modulate.a = 0.0
	var t := _art.create_tween()
	t.tween_property(_art, ^"modulate:a", 1.0, 0.8)
	t.tween_callback(old.queue_free)


func arrange() -> void:
	big = minf(big, 1.15)
	var w := minf(1000.0 * big, area.size.x - 100.0)
	_title.add_theme_font_size_override(&"font_size", UiStyle.fit(UiStyle.TITLE, _title.text, w / big, 124))
	write(_body, _words, w / big - FACE - GAP)
	var x := area.position.x + (area.size.x * 0.06 if wide else 50.0)
	var bottom := area.end.y - (70.0 if wide else 60.0)
	place_big(_go, Rect2(x, bottom - 150.0 * big, w if not wide else 620.0 * big, 150.0 * big))
	var h := tall(_text)
	place_big(_text, Rect2(x, _go.position.y - h - 48.0, w, h))


func first_focus() -> Control:
	return _go


func hints() -> Array:
	return [["CONTINUE", [JOY_BUTTON_A], ["ENTER"]]]


func _process(delta: float) -> void:
	_shown += delta * LETTERS_PER_SECOND
	var typing := _shown < _body.text.length()
	_body.visible_characters = int(_shown) if typing else -1
	_face.talking = typing
