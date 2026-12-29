class_name HudCards
extends Control
## Le schede di riconoscimento dei nemici nuovi, una alla volta.

const CARD_TIME := 2.8
## Bassa e larga: i nemici entrano dall'alto, e una scheda alta ne copriva mezzo stormo.
const CARD := Vector2(470, 138)
## Parte a sinistra, per la sagoma.
const SHAPE := 150.0
## Immagini che compongono la sagoma, quando non portano lo stesso nome del nemico.
const SHAPES := {
	&"tank": [&"tank_hull", &"tank_turret"],
	&"flak": [&"aa_base", &"aa_top"], &"train": [&"loco"], &"torpedo": [&"rocket"],
}

var sim: Sim
## Le voci dei personaggi: finché qualcuno parla le schede aspettano.
var radio: HudRadio
var card_at := Vector2(30, 260)
var _paper: StyleBoxTexture
var _queue: Array[StringName] = []
var _card: StringName
var _card_t := 0.0


func _ready() -> void:
	_paper = UiStyle.box("paper", 60, 16)


func bind(s: Sim) -> void:
	sim = s
	_queue.clear()
	_card = &""
	s.new_threat.connect(func(id: StringName) -> void: _queue.append(id))


func showing() -> bool:
	return _card != &""


func _process(delta: float) -> void:
	if sim == null or not is_visible_in_tree():
		return
	# Durante l'allarme, il boss e i punti di fine quadro lo schermo serve ad altro.
	if sim.phase != Sim.Phase.RUN:
		_queue.clear()
		_card_t = maxf(_card_t, CARD_TIME - 0.25)
	# Una cosa alla volta: prima il nome del quadro e chi parla, poi le schede.
	if _card == &"" and not _queue.is_empty() and not radio.busy() and sim.banner_t <= 0.0:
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
	if _card != &"":
		_draw_card()


## Sagoma nera su carta, come le schede con cui si imparava a riconoscere gli aerei.
func _draw_card() -> void:
	var k := clampf(minf(_card_t * 4.0, (CARD_TIME - _card_t) * 4.0), 0.0, 1.0)
	k = 1.0 - pow(1.0 - k, 3.0)
	var card := card_at + Vector2(-(CARD.x + 60.0) * (1.0 - k), 0) + CARD / 2.0
	var tilt := deg_to_rad(-1.4)
	draw_set_transform(card, tilt)
	var r := Rect2(-CARD / 2.0, CARD)
	_paper.modulate_color.a = 1.0
	draw_style_box(_paper, r)
	var x := r.position.x + SHAPE + 14.0
	var room := CARD.x - SHAPE - 34.0
	draw_string(UiStyle.spaced(UiStyle.BOLD, 3), Vector2(x, r.position.y + 38.0), "NEW THREAT", HORIZONTAL_ALIGNMENT_LEFT, -1, 26, UiStyle.GREASE)
	for id: StringName in SHAPES.get(_card, [_card]):
		_draw_shape(SpriteLibrary.get_entry(id), Transform2D(tilt, card))
	draw_set_transform(card, tilt)
	var name := Roster.display_name(_card)
	draw_string(UiStyle.BOLD, Vector2(x, r.end.y - 54.0), name, HORIZONTAL_ALIGNMENT_LEFT, -1, UiStyle.fit(UiStyle.BOLD, name, room, 42), UiStyle.INK)
	draw_string(UiStyle.SEMI, Vector2(x, r.end.y - 20.0), Roster.kind(_card), HORIZONTAL_ALIGNMENT_LEFT, -1, UiStyle.fit(UiStyle.SEMI, Roster.kind(_card), room, 30), UiStyle.INK_SOFT)
	draw_set_transform(Vector2.ZERO)


## Il corpo e i suoi pezzi, ingranditi insieme fino a riempire il riquadro.
func _draw_shape(e: SpriteLibrary.Entry, card: Transform2D) -> void:
	var pieces := Rig.still(e)
	var all := Rect2()
	for p in pieces:
		var piece: SpriteLibrary.Entry = p.entry
		all = all.merge((p.at as Transform2D) * Rect2(-piece.size / 2.0 - piece.point("pivot"), piece.size))
	var zoom := minf(124.0 / all.size.x, 104.0 / all.size.y)
	for p in pieces:
		var piece: SpriteLibrary.Entry = p.entry
		var fw := piece.texture.get_width() / float(piece.frames)
		draw_set_transform_matrix(card * Transform2D(0.0, Vector2.ONE * zoom, 0.0, Vector2(SHAPE / 2.0 + 8.0 - CARD.x / 2.0, 0) - all.get_center() * zoom) * (p.at as Transform2D))
		draw_texture_rect_region(piece.texture, Rect2(-piece.size / 2.0 - piece.point("pivot"), piece.size),
				Rect2(piece.level * fw, 0, fw, piece.texture.get_height()), Color(0.10, 0.13, 0.17))
