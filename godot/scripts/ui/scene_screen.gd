class_name SceneScreen
extends UiScreen
## Una scena breve prima di un luogo nuovo della campagna: il proprio aereo in viaggio (`Crossing`) e i personaggi che parlano, uno alla
## volta, in basso. Va avanti da sola; un tocco passa alla battuta dopo, SKIP o «indietro» la chiudono in qualsiasi momento.
## Argomento: scene, un nome di `SceneBook`.

const LETTERS_PER_SECOND := 46.0
## Quanto resta una battuta dopo l'ultima lettera: un minimo e un po' per ogni lettera.
const READ_TIME := 1.4
const READ_PER_LETTER := 0.032
const CARD_TIME := 2.6
## Dopo uno stacco si guarda dove si è, prima che qualcuno parli.
const LOOK_TIME := 1.1
const LEAVE_TIME := 0.3
const FACE := 212.0
const GAP := 30
const LINES := 3
const SIZE := 45

var _beats: Array[SceneBook.Beat] = []
var _at := -1
## Quanto manca al prossimo passo, finite le lettere.
var _wait := 0.0
var _shown := 0.0
var _typing := false
var _leaving := false
var _sky := Crossing.new()
var _shade := TextureRect.new()
var _next := Button.new()
var _talk: HBoxContainer
var _face := TalkingFace.new()
var _name: Label
var _body: Label
var _words := ""
var _card: Label
var _where: VBoxContainer
var _place: Label
var _skip: UiButton


func build() -> void:
	var scene: StringName = args.scene
	_beats = SceneBook.beats(scene, Profile.pilot)
	_sky.hero = Campaign.pilot(Profile.pilot).sprite
	_sky.guests = SceneBook.guests(scene, Profile.pilot)
	add_child(_sky)
	var fade := GradientTexture2D.new()
	fade.gradient = Gradient.new()
	fade.gradient.set_color(0, Color(UiStyle.NAVY, 0.0))
	fade.gradient.set_color(1, Color(UiStyle.NAVY, 0.94))
	fade.gradient.add_point(0.42, Color(UiStyle.NAVY, 0.80))
	fade.fill_to = Vector2(0, 1)
	_shade.texture = fade
	_shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_shade)
	# Tutto lo schermo sotto a SKIP è il tasto «avanti», anche per tastiera e controller.
	for look: StringName in [&"normal", &"hover", &"pressed", &"focus", &"disabled"]:
		_next.add_theme_stylebox_override(look, StyleBoxEmpty.new())
	_next.pressed.connect(_hurry)
	add_child(_next)
	_build_talk()
	_card = label("", &"TitleLabel", HORIZONTAL_ALIGNMENT_CENTER)
	_card.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_card.hide()
	add_child(_card)
	_where = column(0)
	_where.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place = label("", &"TitleLabel")
	_where.add_child(_place)
	_where.add_child(label("", &"EyebrowLabel"))
	_where.modulate.a = 0.0
	add_child(_where)
	for l: Label in [_name, _body, _place, _where.get_child(1)]:
		l.add_theme_color_override(&"font_shadow_color", Color(UiStyle.NAVY, 0.75))
		l.add_theme_constant_override(&"shadow_offset_y", 3)
		l.add_theme_constant_override(&"shadow_outline_size", 12)
	_skip = UiButton.create("SKIP", skip, false, &"ui_arrow_right", 124)
	_skip.sound = &"ui_indietro"
	_skip.icon_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	add_child(_skip)
	if args.scene == SceneBook.END:
		Audio.musica(&"finale", &"sfuma", &"menu")
	_step()


func _build_talk() -> void:
	_talk = row(GAP)
	_talk.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_talk)
	_face.custom_minimum_size = Vector2(FACE, FACE)
	_face.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	_talk.add_child(_face)
	var words := column(2)
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_talk.add_child(words)
	_name = label("", &"EyebrowLabel")
	words.add_child(_name)
	_body = label("", &"")
	_body.add_theme_font_size_override(&"font_size", SIZE)
	_body.add_theme_constant_override(&"line_spacing", 4)
	_body.visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING
	words.add_child(_body)
	_talk.modulate.a = 0.0


# ================= il copione =================

## Un tocco finisce di scrivere la battuta, un altro passa alla prossima.
func _hurry() -> void:
	if _typing:
		_shown = INF
	elif not _leaving:
		_step()


func skip() -> void:
	if not _leaving:
		_leave()


## Il passo dopo del copione. Quello che si vede dopo uno stacco entra insieme a lui.
func _step() -> void:
	_at += 1
	if _at >= _beats.size():
		_leave()
		return
	var b := _beats[_at]
	_wait = LOOK_TIME
	match b.kind:
		&"over":
			_card.hide()
			_sky.cut_to(b.place, b.id)
			_say_where(b.place)
			_hush()
			if _at + 1 < _beats.size() and _beats[_at + 1].kind == &"see":
				_step()
		&"see":
			_sky.see_next(b.id)
			if b.id == &"flash":
				Audio.suona(&"esplosione_boss")
		&"card":
			_sky.go_dark()
			_hush()
			_card.text = b.words
			_card.show()
			_where.modulate.a = 0.0
			_wait = CARD_TIME
			_relayout()
		&"say":
			_say(b)


func _say(b: SceneBook.Beat) -> void:
	_face.show_face(b.id)
	_name.text = Speaker.display_name(b.id)
	_name.add_theme_color_override(&"font_color", Speaker.tint(b.id))
	_words = b.words
	_shown = INF if Settings.reduced_motion else 0.0
	_typing = true
	_body.visible_characters = 0
	_wait = READ_TIME + b.words.length() * READ_PER_LETTER
	if Settings.reduced_motion:
		_wait += b.words.length() / LETTERS_PER_SECOND
	Audio.suona(Speaker.sound(b.id))
	_sky.look_at_plane(b.id)
	_talk.modulate.a = 1.0
	_relayout()


func _hush() -> void:
	_typing = false
	_face.talking = false
	_talk.modulate.a = 0.0


## Il nome del luogo dove si arriva, in alto, per qualche secondo.
func _say_where(place: int) -> void:
	_where.modulate.a = 0.0
	if args.scene == SceneBook.END or place != SceneBook.place_of(args.scene):
		return
	_place.text = Campaign.stage(place).place()
	(_where.get_child(1) as Label).text = "MISSION %d" % Sorties.number(Sorties.of_place(place)[0])
	_relayout()
	var t := _where.create_tween()
	t.tween_property(_where, ^"modulate:a", 1.0, 0.5).set_delay(0.6)
	t.tween_property(_where, ^"modulate:a", 0.0, 0.8).set_delay(4.5)


func _leave() -> void:
	_leaving = true
	_hush()
	_card.hide()
	_skip.hide()
	_shade.hide()
	_where.hide()
	_sky.go_dark()
	get_tree().create_timer(LEAVE_TIME).timeout.connect(func() -> void: if ui.top() == self: ui.end_scene())


func _process(delta: float) -> void:
	if _leaving:
		return
	if _typing:
		_shown += delta * LETTERS_PER_SECOND
		_typing = _shown < _body.text.length()
		_body.visible_characters = int(_shown) if _typing else -1
		_face.talking = _typing
		return
	_wait -= delta
	if _wait <= 0.0:
		_step()


# ================= misure =================

func arrange() -> void:
	big = 1.5 if wide else 1.0      # sul monitor si legge da più lontano
	var w := minf(1180.0 * big, area.size.x - (160.0 if wide else 80.0))
	var h := maxf(FACE, 60.0 + LINES * (SIZE * 1.42)) * big
	write(_body, _words, w / big - FACE - GAP)
	var low := area.end.y - (30.0 if wide else 70.0) - h
	place_big(_talk, Rect2(size.x / 2.0 - w / 2.0, low, w, h))
	var top := low - 150.0
	place(_shade, Rect2(0, top, size.x, size.y - top))
	_sky.covered = clampf((size.y - low) / size.y, 0.16, 0.45)
	_sky._arrange()
	_card.add_theme_font_size_override(&"font_size", UiStyle.fit(UiStyle.TITLE, _card.text, minf(size.x - 120.0, 1500.0), 104))
	place(_card, Rect2(Vector2.ZERO, size))
	place_big(_skip, Rect2(area.end.x - 230.0 * big - 36.0, area.position.y + 32.0, 230.0 * big, 124.0 * big))
	var under := _skip.position.y + 124.0 * big + 24.0
	place(_next, Rect2(0, under, size.x, size.y - under))
	_place.add_theme_font_size_override(&"font_size", UiStyle.fit(UiStyle.TITLE, _place.text, area.size.x - 400.0, 88))
	place_big(_where, Rect2(area.position + Vector2(44, 30), Vector2(area.size.x - 360.0, 150.0)))


func first_focus() -> Control:
	return _next


func hints() -> Array:
	return [[_next, JOY_BUTTON_A, "ENTER", Vector2(0.93, 0.97)], [_skip, JOY_BUTTON_B, "ESC"]]
