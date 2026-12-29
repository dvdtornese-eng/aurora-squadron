class_name HudBoss
extends Control
## I cartellini di un boss: il nome quando ruggisce, «ARMOR BROKEN» e «ENRAGED», il nome del suo attacco speciale e, alla fine,
## «DESTROYED». Stanno in alto o a metà campo, mai dove vola l'aereo, e durano poco.

enum Card { NONE, NAME, PHASE, SPECIAL, DESTROYED }

const TIMES: Array[float] = [0.0, 2.1, 1.5, 1.5, 2.6]

var sim: Sim
var centre := 540.0
var top := 0.0
var middle := 760.0

var _card := Card.NONE
var _title := ""
var _sub := ""
var _color := UiStyle.YELLOW
var _from := 0.0
## Di quanto il cartellino scende per non coprire chi parla alla radio.
var _drop := 0.0
var _boss: Boss
var _phase := Boss.Phase.FIGHT


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func bind(s: Sim) -> void:
	sim = s
	_card = Card.NONE
	_boss = null
	queue_redraw()
	s.boss_phase.connect(func(_b: Boss, stage: int) -> void:
		_show(Card.PHASE, "ARMOR BROKEN" if stage == 1 else "ENRAGED", "", UiStyle.YELLOW if stage == 1 else UiStyle.RED))
	s.boss_special.connect(func(_b: Boss, title: String) -> void: _show(Card.SPECIAL, title, "INCOMING", UiStyle.ORANGE))
	s.boss_dying.connect(func(_b: Boss) -> void: _show(Card.NONE, "", "", UiStyle.CREAM))
	s.boss_destroyed.connect(func(b: Boss) -> void: _show(Card.DESTROYED, "DESTROYED", b.name.to_upper(), UiStyle.YELLOW))


## Chiamata dall'HUD: con un ritratto in alto a sinistra il cartellino si mette sotto.
func make_room(talking: bool) -> void:
	if talking:
		_drop = 170.0


## Vero mentre un cartellino occupa il posto dei suggerimenti.
func busy() -> bool:
	return _card == Card.PHASE or _card == Card.SPECIAL


func _show(card: Card, title: String, sub: String, color: Color) -> void:
	_card = card
	_title = title
	_sub = sub
	_color = color
	_from = sim.time
	_drop = 0.0
	queue_redraw()


func _process(_delta: float) -> void:
	if sim == null or not is_visible_in_tree():
		return
	var b := sim.boss
	if b != _boss:
		_boss = b
		_phase = b.phase if b != null else Boss.Phase.FIGHT
	if b != null:
		if _phase == Boss.Phase.ENTER and b.phase == Boss.Phase.FIGHT:
			_show(Card.NAME, b.name.to_upper(), "TARGET", UiStyle.CREAM)
		_phase = b.phase
	if _card != Card.NONE:
		if sim.time - _from > TIMES[_card] or sim.phase == Sim.Phase.TUTORIAL:
			_card = Card.NONE
		queue_redraw()


func _draw() -> void:
	if sim == null or _card == Card.NONE:
		return
	var t := sim.time - _from
	var k := clampf(t * 7.0, 0.0, 1.0)
	var out := clampf((TIMES[_card] - t) * 4.0, 0.0, 1.0)
	var alpha := k * out
	# entra con un colpo: grande e poi a posto
	var slam := 1.0 if Settings.reduced_motion else 1.0 + 0.55 * pow(1.0 - k, 2.0)
	match _card:
		Card.NAME:
			_plate(Vector2(centre, middle), 900.0, 190.0, 100, 34, slam, alpha, t)
		Card.PHASE:
			_plate(Vector2(centre, top + 350.0 + _drop), 800.0, 120.0, 84, 0, slam, alpha, t)
		Card.SPECIAL:
			_plate(Vector2(centre, top + 340.0 + _drop), 640.0, 118.0, 60, 28, slam, alpha, t)
		Card.DESTROYED:
			_plate(Vector2(centre, top + 380.0), 900.0, 184.0, 108, 36, slam, alpha, t)


## Una targa: velo scuro, due filetti di metallo che si aprono dal centro, la scritta in rilievo.
func _plate(at: Vector2, width: float, height: float, size: int, small: int, slam: float, alpha: float, t: float) -> void:
	UiStyle.band(self, Rect2(at.x - width / 2.0 - 60.0, at.y - height / 2.0, width + 120.0, height), Color(UiStyle.NAVY, 0.6 * alpha))
	var open := 1.0 - pow(1.0 - clampf(t * 3.0, 0.0, 1.0), 3.0)
	for edge: float in [-1.0, 1.0]:
		var y := at.y + edge * height * 0.47
		var half := width * 0.5 * open
		draw_line(Vector2(at.x - half, y + 4.0), Vector2(at.x + half, y + 4.0), Color(0.0, 0.0, 0.0, 0.5 * alpha), 6.0)
		draw_line(Vector2(at.x - half, y), Vector2(at.x + half, y), Color(_color.darkened(0.25), alpha), 5.0)
		draw_line(Vector2(at.x - half, y - 1.5), Vector2(at.x + half, y - 1.5), Color(1.0, 0.97, 0.85, 0.75 * alpha), 1.5)
		for side: float in [-1.0, 1.0]:      # le punte
			var tip := Vector2(at.x + side * half, y)
			draw_colored_polygon(PackedVector2Array([tip + Vector2(0, -9), tip + Vector2(side * 16.0, 0), tip + Vector2(0, 9)]), Color(_color, alpha))
	var font := UiStyle.spaced(UiStyle.TITLE, 4)
	var body := UiStyle.fit(font, _title, width - 60.0, size)
	var base := body * 0.34 + (small * 0.45 if small > 0 else 0.0)
	draw_set_transform(at, 0.0, Vector2.ONE * slam)
	if small > 0:
		var sub := UiStyle.spaced(UiStyle.BOLD, 8)
		UiStyle.text(self, sub, Vector2(0.0, base - body * 0.86), _sub, UiStyle.fit(sub, _sub, width - 40.0, small), Color(UiStyle.BRASS, alpha), HORIZONTAL_ALIGNMENT_CENTER, 9)
	UiStyle.text(self, font, Vector2(0.0, base + 6.0), _title, body, Color(_color.darkened(0.55), alpha), HORIZONTAL_ALIGNMENT_CENTER, 18)
	UiStyle.text(self, font, Vector2(0.0, base), _title, body, Color(_color, alpha), HORIZONTAL_ALIGNMENT_CENTER, 0)
	draw_set_transform(Vector2.ZERO)
