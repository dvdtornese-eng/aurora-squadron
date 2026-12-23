class_name ChapterView
extends Control
## La mappa di un capitolo: il suo quadro dipinto, la rotta tra le tappe e, in fondo, la stella del bonus.
## Tiene in memoria un quadro solo, due mentre si passa da un capitolo all'altro.

signal stage_tapped(number: int)

const PIN := 46.0
const TOUCH := 110.0
const FLIGHT_TIME := 1.1
const TURN_TIME := 0.45
const STEPS := 28
## Dove stanno le tappe nella parte libera dello schermo (da 0 a 1), secondo quante sono: si sale verso l'orizzonte.
const SPOTS: Dictionary[int, Array] = {
	2: [Vector2(0.24, 0.76), Vector2(0.70, 0.50)],
	3: [Vector2(0.20, 0.80), Vector2(0.68, 0.64), Vector2(0.28, 0.41)],
}
const BONUS_SPOT := Vector2(0.72, 0.20)
## Da dove si arriva nel capitolo: fuori dallo schermo, in basso.
const START := Vector2(-0.15, 1.1)

var selected := 0
## Parte dello schermo non coperta da titoli e scheda.
var clear_area := Rect2()

var _chapter: ChapterData
var _art: Backdrop
var _route := Control.new()
## Avanzamento del volo dalla tappa precedente, da 0 a 1.
var _fly := 1.0
var _t := 0.0
var _plane: SpriteLibrary.Entry


func _ready() -> void:
	clip_contents = true
	_route.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_route)
	_route.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_route.draw.connect(_draw_route)
	_find_plane()
	ExtraPack.mounted.connect(_find_plane.unbind(1))


## Sul web la mappa si può aprire prima che siano arrivati gli aerei.
func _find_plane() -> void:
	if _plane == null and not ExtraPack.missing_for(1):
		_plane = SpriteLibrary.get_entry(Campaign.pilot(Profile.pilot).sprite)


func go_to(stage: int, at_once := false) -> void:
	selected = stage
	_fly = 1.0 if at_once or Settings.reduced_motion else 0.0
	var n := Campaign.chapter_of(stage)
	if _chapter == null or _chapter.number != n:
		_chapter = Campaign.chapter(n)
		_turn_page(at_once)
	_route.queue_redraw()


func _turn_page(at_once: bool) -> void:
	var old := _art
	_art = Backdrop.create(StringName("chapter_%d" % _chapter.number))
	_art.shade_top = 0.5
	_art.focus = Vector2(0.5, 0.0)
	# Un capitolo non ancora raggiunto si intravede appena.
	var light := Color.WHITE if _open(_chapter.stages[0]) else Color(0.42, 0.45, 0.52)
	_art.modulate = light
	add_child(_art)
	move_child(_art, _route.get_index())
	if old == null:
		return
	if at_once or Settings.reduced_motion:
		old.queue_free()
		return
	_art.modulate.a = 0.0
	var t := _art.create_tween()
	t.tween_property(_art, ^"modulate:a", 1.0, TURN_TIME)
	t.tween_callback(old.queue_free)


## Tutte le tappe del capitolo che si possono vedere: il bonus c'è solo se il suo scenario è pronto.
func _stops() -> Array[int]:
	var out: Array[int] = []
	out.assign(_chapter.stages)
	if _chapter.bonus > 0 and _chapter.bonus not in Campaign.drafts:
		out.append(_chapter.bonus)
	return out


## Ci si può già volare.
func _open(stage: int) -> bool:
	return Profile.is_open(stage)


## Dove si trova sullo schermo la bandierina di un quadro del capitolo aperto.
func pin_at(stage: int) -> Vector2:
	if stage == _chapter.bonus:
		return _to_screen(BONUS_SPOT)
	return _to_screen(SPOTS[_chapter.stages.size()][maxi(0, _chapter.stages.find(stage))])


func _to_screen(p: Vector2) -> Vector2:
	var free := clear_area if clear_area.has_area() else Rect2(Vector2.ZERO, size)
	return free.position + p * free.size


## Un punto della rotta che arriva a una tappa: una curva dolce, da 0 (la tappa prima) a 1.
func _along(stage: int, k: float) -> Vector2:
	var stops := _stops()
	var i := stops.find(stage)
	var a := pin_at(stops[i - 1]) if i > 0 else _to_screen(START)
	var b := pin_at(stage)
	var side := (b - a).orthogonal() * (0.16 if i % 2 == 0 else -0.16)
	return a.bezier_interpolate(a.lerp(b, 0.33) + side, a.lerp(b, 0.67) + side, b, k)


func _process(delta: float) -> void:
	if _chapter == null or not is_visible_in_tree():
		return
	if not Settings.reduced_motion:
		_t += delta
	_fly = minf(1.0, _fly + delta / FLIGHT_TIME)
	_route.queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if event is not InputEventMouseButton or event.button_index != MOUSE_BUTTON_LEFT or not event.pressed or _chapter == null:
		return
	var best := 0
	var near := TOUCH
	for stage in _stops():
		var d: float = pin_at(stage).distance_to(event.position)
		if d < near:
			near = d
			best = stage
	if best > 0:
		stage_tapped.emit(best)


func _draw_route() -> void:
	if _chapter == null:
		return
	for stage in _stops():
		var open := _open(stage)
		_dash(stage, 1.0, Color(UiStyle.NAVY, 0.55), 13.0)
		_dash(stage, 1.0, Color(UiStyle.CREAM, 0.95 if open else 0.35), 6.0)
	if _open(selected):
		_dash(selected, _ease(_fly), UiStyle.YELLOW, 8.0)
	for stage in _stops():
		if stage != selected:
			_pin(stage)
	_pin(selected)
	if _fly < 1.0 and _open(selected):
		_aircraft()


func _ease(k: float) -> float:
	return k * k * (3.0 - 2.0 * k)


func _dash(stage: int, part: float, color: Color, width: float) -> void:
	for i in range(0, int(part * STEPS), 2):
		_route.draw_line(_along(stage, i / float(STEPS)), _along(stage, (i + 1) / float(STEPS)), color, width, true)


func _pin(stage: int) -> void:
	var p := pin_at(stage)
	var open := _open(stage)
	var on := stage == selected
	var r := PIN * (1.18 if on else 1.0)
	if on:
		var beat := fposmod(_t * 0.8, 1.0)
		_route.draw_arc(p, r + 8.0 + 26.0 * beat, 0, TAU, 48, Color(UiStyle.YELLOW, 0.8 * (1.0 - beat)), 6.0, true)
	_route.draw_circle(p + Vector2(3, 6), r + 2.0, Color(UiStyle.NAVY, 0.5), true, -1.0, true)
	_route.draw_circle(p, r, UiStyle.YELLOW if on else (UiStyle.CREAM if open else UiStyle.DIM), true, -1.0, true)
	_route.draw_circle(p, r - 6.0, _chapter.tint.darkened(0.55) if open else Color("3a4752"), true, -1.0, true)
	if not open:
		_icon(&"ui_lock", p, 46.0, UiStyle.DIM)
	elif stage == _chapter.bonus:
		_icon(&"ui_star", p, 62.0, UiStyle.YELLOW)
	else:
		UiStyle.text(_route, UiStyle.BOLD, p + Vector2(0.0, 19.0), str(stage), 54, UiStyle.CREAM, HORIZONTAL_ALIGNMENT_CENTER, 0)
	if open or on:
		var words := Campaign.stage(stage).place()
		var half := UiStyle.BOLD.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, 34).x / 2.0 + 16.0
		var x := clampf(p.x, half, maxf(half, size.x - half))
		UiStyle.text(_route, UiStyle.BOLD, Vector2(x, p.y + r + 42.0), words, 34, UiStyle.CREAM, HORIZONTAL_ALIGNMENT_CENTER, 12)


func _icon(id: StringName, at: Vector2, side: float, color: Color) -> void:
	_route.draw_texture_rect(UiStyle.icon(id), Rect2(at - Vector2(side, side) / 2.0, Vector2(side, side)), false, color)


func _aircraft() -> void:
	if _plane == null:
		return
	var k := _ease(_fly)
	var now := _along(selected, k)
	var dir := _along(selected, minf(1.0, k + 0.02)) - _along(selected, maxf(0.0, k - 0.02))
	var fw := _plane.texture.get_width() / float(_plane.frames)
	var src := Rect2(_plane.level * fw, 0, fw, _plane.texture.get_height())
	var s := src.size * 0.7
	_route.draw_set_transform(now + Vector2(12, 20), dir.angle() + PI / 2.0)
	_route.draw_texture_rect_region(_plane.texture, Rect2(-s / 2.0, s), src, Color(0, 0, 0, 0.3))
	_route.draw_set_transform(now, dir.angle() + PI / 2.0)
	_route.draw_texture_rect_region(_plane.texture, Rect2(-s / 2.0, s), src)
	_route.draw_set_transform(Vector2.ZERO)
