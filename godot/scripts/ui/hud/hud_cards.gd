class_name HudCards
extends Control
## Le carte in volo: l'ordine di missione battuto a macchina e le schede di riconoscimento dei nemici nuovi.

const BRIEF_SPEED := 46.0
const CARD_TIME := 3.4
const CARD := Vector2(330, 236)
## Immagini che compongono la sagoma, quando non portano lo stesso nome del nemico.
const SHAPES := {
	&"tank": [&"tank_hull", &"tank_turret"], &"tank_heavy": [&"tank_heavy_hull", &"tank_heavy_turret"],
	&"flak": [&"aa_base", &"aa_top"], &"train": [&"loco"], &"torpedo": [&"rocket"],
}

var sim: Sim
var centre := 540.0
var brief_y := 700.0
var card_at := Vector2(30, 260)
var _paper: StyleBoxTexture
var _brief_in := 0.0
var _brief_t := 0.0
var _brief := ""
var _queue: Array[StringName] = []
var _card: StringName
var _card_t := 0.0


func _ready() -> void:
	_paper = UiStyle.box("paper", 60, 16)


func bind(s: Sim) -> void:
	sim = s
	_queue.clear()
	_card = &""
	_brief_in = 0.0
	s.new_threat.connect(func(id: StringName) -> void: _queue.append(id))


func _process(delta: float) -> void:
	if sim == null or not is_visible_in_tree():
		return
	var on := sim.brief_t > 0.35 and sim.phase == Sim.Phase.RUN and sim.fade < 0.5
	if on and _brief != sim.orders:
		_brief = sim.orders
		_brief_t = 0.0
		Audio.suona(&"ui_carta")
	if not on and _brief_in <= 0.0:
		_brief = ""
	_brief_t += delta
	_brief_in = move_toward(_brief_in, 1.0 if on else 0.0, delta * 3.4)
	# Durante l'allarme, il boss e i punti di fine quadro lo schermo serve ad altro.
	if sim.phase != Sim.Phase.RUN:
		_queue.clear()
		_card_t = maxf(_card_t, CARD_TIME - 0.25)
	# Una scritta alla volta: prima il nome del quadro e l'ordine di missione, poi le schede.
	if _card == &"" and not _queue.is_empty() and _brief_in <= 0.0 and sim.brief_t <= 0.0 and sim.banner_t <= 0.0:
		_card = _queue.pop_front()
		_card_t = 0.0
		Audio.suona(&"ui_radio_apri")
	elif _card != &"":
		_card_t += delta
		if _card_t > CARD_TIME:
			_card = &""
			Audio.suona(&"ui_radio_chiudi")
	queue_redraw()


func _draw() -> void:
	if sim == null:
		return
	if _brief_in > 0.0 and _brief != "":
		_draw_brief()
	if _card != &"":
		_draw_card()


func _draw_brief() -> void:
	var k := 1.0 - pow(1.0 - _brief_in, 3.0)
	var w := 900.0
	var h := 268.0
	draw_set_transform(Vector2(centre, brief_y + h / 2.0 + 60.0 * (1.0 - k)), deg_to_rad(-0.8 - 2.0 * (1.0 - k)))
	var r := Rect2(-w / 2.0, -h / 2.0, w, h)
	_paper.modulate_color.a = k
	draw_style_box(_paper, r)
	var x := r.position.x + 44.0
	draw_string(UiStyle.spaced(UiStyle.BOLD, 4), Vector2(x, r.position.y + 54.0), "MISSION ORDERS", HORIZONTAL_ALIGNMENT_LEFT, -1, 28, Color(UiStyle.GREASE, k))
	draw_line(Vector2(x, r.position.y + 68.0), Vector2(r.end.x - 44.0, r.position.y + 68.0), Color(UiStyle.INK, 0.45 * k), 2.0)
	# A capo sul testo intero e poi si scopre lettera per lettera: le parole non saltano di riga mentre si scrive.
	var lines := UiStyle.wrap(UiStyle.TYPED, _brief, w - 88.0, 34).split("\n")
	var left := 9999 if Settings.reduced_motion else int(_brief_t * BRIEF_SPEED)
	for i in lines.size():
		if left <= 0:
			break
		draw_string(UiStyle.TYPED, Vector2(x, r.position.y + 114.0 + i * 44.0), lines[i].left(left), HORIZONTAL_ALIGNMENT_LEFT, -1, 34, Color(UiStyle.INK, k))
		left -= lines[i].length()
	draw_set_transform(Vector2.ZERO)


## Sagoma nera su carta, come le schede con cui si imparava a riconoscere gli aerei.
func _draw_card() -> void:
	var k := clampf(minf(_card_t * 4.0, (CARD_TIME - _card_t) * 4.0), 0.0, 1.0)
	k = 1.0 - pow(1.0 - k, 3.0)
	var card := card_at + Vector2(-420.0 * (1.0 - k), 0) + CARD / 2.0
	var tilt := deg_to_rad(-2.2)
	draw_set_transform(card, tilt)
	var r := Rect2(-CARD / 2.0, CARD)
	_paper.modulate_color.a = 1.0
	draw_style_box(_paper, r)
	draw_string(UiStyle.spaced(UiStyle.BOLD, 3), Vector2(r.position.x + 22.0, r.position.y + 40.0), "NEW THREAT", HORIZONTAL_ALIGNMENT_LEFT, -1, 24, UiStyle.GREASE)
	for id: StringName in SHAPES.get(_card, [_card]):
		_draw_shape(SpriteLibrary.get_entry(id), Transform2D(tilt, card))
	draw_set_transform(card, tilt)
	var name := Roster.display_name(_card)
	draw_string(UiStyle.BOLD, Vector2(r.position.x + 22.0, r.end.y - 46.0), name, HORIZONTAL_ALIGNMENT_LEFT, -1, UiStyle.fit(UiStyle.BOLD, name, CARD.x - 44.0, 36), UiStyle.INK)
	draw_string(UiStyle.TYPED, Vector2(r.position.x + 22.0, r.end.y - 18.0), Roster.kind(_card), HORIZONTAL_ALIGNMENT_LEFT, -1, UiStyle.fit(UiStyle.TYPED, Roster.kind(_card), CARD.x - 44.0, 24), UiStyle.INK_SOFT)
	draw_set_transform(Vector2.ZERO)


## Il corpo e i suoi pezzi, ingranditi insieme fino a riempire il riquadro.
func _draw_shape(e: SpriteLibrary.Entry, card: Transform2D) -> void:
	var pieces := Rig.still(e)
	var all := Rect2()
	for p in pieces:
		var piece: SpriteLibrary.Entry = p.entry
		all = all.merge((p.at as Transform2D) * Rect2(-piece.size / 2.0 - piece.point("pivot"), piece.size))
	var zoom := minf(176.0 / all.size.x, 104.0 / all.size.y)
	for p in pieces:
		var piece: SpriteLibrary.Entry = p.entry
		var fw := piece.texture.get_width() / float(piece.frames)
		draw_set_transform_matrix(card * Transform2D(0.0, Vector2.ONE * zoom, 0.0, Vector2(0, -16) - all.get_center() * zoom) * (p.at as Transform2D))
		draw_texture_rect_region(piece.texture, Rect2(-piece.size / 2.0 - piece.point("pivot"), piece.size),
				Rect2(piece.level * fw, 0, fw, piece.texture.get_height()), Color(0.10, 0.13, 0.17))
