class_name ChartView
extends Control
## La carta nautica con gli undici teatri: si trascina, si toccano le bandierine e la vista scorre lungo la rotta.
## Tiene in memoria un foglio solo alla volta (sono grandi).

signal stage_tapped(number: int)

const DATA := "res://assets/ui/map/theatres.json"
const SHEET := "res://assets/ui/map/%s.webp"
const PIN := 34.0
const FLIGHT_TIME := 1.5
const TABLE := Color("1b2a36")

var selected := 0
var reached := 1
## Parte dello schermo non coperta dalla scheda: la bandierina scelta si ferma al suo centro.
var clear_area := Rect2()
var base_zoom := 0.92

var _data: Array = []
var _sheet := ""
var _tex: Texture2D
var _cam := Vector2.ZERO
var _from := Vector2.ZERO
var _zoom := 0.92
## Avanzamento del volo dalla tappa precedente, da 0 a 1.
var _fly := 1.0
var _t := 0.0
var _drag := false
var _moved := 0.0
var _plane: SpriteLibrary.Entry


func _ready() -> void:
	_data = JSON.parse_string(FileAccess.get_file_as_string(DATA))
	clip_contents = true
	_find_plane()
	ExtraPack.mounted.connect(_find_plane.unbind(1))


## Sul web la carta si può aprire prima che siano arrivati gli aerei.
func _find_plane() -> void:
	if _plane == null and not ExtraPack.missing_for(1):
		_plane = SpriteLibrary.get_entry(Campaign.pilot(Profile.pilot).sprite)
		queue_redraw()


func _of(n: int) -> Dictionary:
	return _data[clampi(n, 1, _data.size()) - 1]


func _pos(n: int) -> Vector2:
	var d := _of(n)
	return Vector2(d.x, d.y)


func go_to(n: int, at_once := false) -> void:
	selected = n
	var d := _of(n)
	var same: bool = d.sheet == _sheet
	if not same:
		_sheet = d.sheet
		_tex = load(SHEET % _sheet)
	_fly = 1.0 if at_once or Settings.reduced_motion or d.route.is_empty() else 0.0
	if at_once or not same:
		_cam = _head()
		_zoom = base_zoom * float(d.zoom) * (1.0 if at_once else 0.8)
	_from = _cam
	queue_redraw()


## Punto raggiunto dall'aereo lungo la rotta.
func _head() -> Vector2:
	var route: Array = _of(selected).route
	if route.is_empty() or _fly >= 1.0:
		return _pos(selected)
	var f := _ease(_fly) * (route.size() - 1)
	var i := int(f)
	var a := Vector2(route[i][0], route[i][1])
	var j := mini(i + 1, route.size() - 1)
	return a.lerp(Vector2(route[j][0], route[j][1]), f - i)


func _ease(k: float) -> float:
	return k * k * (3.0 - 2.0 * k)


func _process(delta: float) -> void:
	if _tex == null or not is_visible_in_tree():
		return
	_t += delta
	var follow := not _drag and _moved == 0.0
	if _fly < 1.0:
		_fly = minf(1.0, _fly + delta / FLIGHT_TIME)
	if follow:
		_cam = _cam.lerp(_head(), 1.0 - exp(-6.0 * delta))
	_zoom = lerpf(_zoom, base_zoom * float(_of(selected).zoom), 1.0 - exp(-4.0 * delta))
	_clamp_camera()
	queue_redraw()


## Il bordo del foglio non entra mai nella parte libera dello schermo; sotto la scheda può finire, e lì si vede il tavolo.
func _clamp_camera() -> void:
	var ts := _sheet_size()
	var free := clear_area if clear_area.has_area() else Rect2(Vector2.ZERO, size)
	_zoom = maxf(_zoom, maxf(size.x / ts.x, size.y / ts.y))
	var c := _centre()
	var low := (c - free.position) / _zoom
	var high := ts - (free.end - c) / _zoom
	_cam = _cam.clamp(low, high.max(low))


## Dove si trova sullo schermo la bandierina di un quadro.
## Le posizioni sono in punti della carta originale, larga 4096: l'immagine può essere più piccola, per pesare meno.
func _sheet_size() -> Vector2:
	return _tex.get_size() * (4096.0 / _tex.get_width())


func pin_at(n: int) -> Vector2:
	return _to_screen(_pos(n))


func _centre() -> Vector2:
	return clear_area.get_center() if clear_area.has_area() else size / 2.0


func _to_screen(p: Vector2) -> Vector2:
	return (p - _cam) * _zoom + _centre()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_drag = true
			_moved = 0.0
		else:
			_drag = false
			if _moved < 14.0:
				_moved = 0.0
				_tap(event.position)
	elif event is InputEventMouseMotion and _drag:
		_moved += event.relative.length()
		if _moved > 14.0:
			_cam -= event.relative / _zoom
			_clamp_camera()


func _tap(at: Vector2) -> void:
	var best := 0
	var near := 90.0
	for i in range(1, _data.size() + 1):
		if _of(i).sheet == _sheet:
			var d := _to_screen(_pos(i)).distance_to(at)
			if d < near:
				near = d
				best = i
	if best > 0:
		stage_tapped.emit(best)


func _draw() -> void:
	if _tex == null:
		return
	draw_rect(Rect2(Vector2.ZERO, size), TABLE)
	var sheet := Rect2(_to_screen(Vector2.ZERO), _sheet_size() * _zoom)
	for i in 4:
		draw_rect(sheet.grow(6.0 + 9.0 * i), Color(0, 0, 0, 0.13))
	draw_texture_rect(_tex, sheet, false)
	for i in range(2, reached + 1):
		if i != selected and _of(i).sheet == _sheet:
			_route(i, 1.0, Color(UiStyle.INK, 0.28), 4.0)
	_route(selected, _fly, Color(UiStyle.GREASE, 0.9), 7.0)
	for i in range(1, _data.size() + 1):
		if _of(i).sheet == _sheet and i != selected:
			_pin(i)
	_pin(selected)
	if not _of(selected).route.is_empty() and _fly < 1.0:
		_aircraft()


func _route(n: int, part: float, color: Color, width: float) -> void:
	var r: Array = _of(n).route
	var last := int(_ease(part) * (r.size() - 1))
	for i in range(0, last, 2):
		draw_line(_to_screen(Vector2(r[i][0], r[i][1])), _to_screen(Vector2(r[i + 1][0], r[i + 1][1])), color, width, true)


func _pin(n: int) -> void:
	var p := _to_screen(_pos(n))
	var open := n <= reached
	var on := n == selected
	if on:
		var beat := 0.0 if Settings.reduced_motion else fposmod(_t * 0.8, 1.0)
		draw_arc(p, PIN + 12.0 + 26.0 * beat, 0, TAU, 48, Color(UiStyle.GREASE, 0.7 * (1.0 - beat)), 6.0, true)
		# Il cerchio tracciato a mano con la matita grassa.
		for k in 2:
			draw_arc(p + Vector2(3 * k, -2 * k), PIN + 14.0 + 3.0 * k, 0.3 * k, TAU - 0.35 + 0.3 * k, 40, Color(UiStyle.GREASE, 0.85), 5.0, true)
	draw_circle(p + Vector2(3, 5), PIN, Color(UiStyle.NAVY, 0.35), true, -1.0, true)
	draw_circle(p, PIN, UiStyle.CREAM if open else Color("c9bd9b"), true, -1.0, true)
	draw_circle(p, PIN - 4.0, UiStyle.GREASE if on and open else (Color("33506a") if open else Color("8d8670")), true, -1.0, true)
	if open:
		var words := str(n)
		var w := UiStyle.BOLD.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, 42).x
		draw_string(UiStyle.BOLD, p + Vector2(-w / 2.0, 15.0), words, HORIZONTAL_ALIGNMENT_LEFT, -1, 42, UiStyle.CREAM)
	else:
		draw_texture_rect(UiStyle.icon(&"ui_lock"), Rect2(p - Vector2(19, 19), Vector2(38, 38)), false, UiStyle.CREAM)


func _aircraft() -> void:
	if _plane == null:
		return
	var now := _head()
	var back := _fly
	_fly = minf(1.0, _fly + 0.02)
	var dir := _head() - now
	_fly = back
	if dir.length() < 0.01:
		dir = _pos(selected) - now
	var fw := _plane.texture.get_width() / float(_plane.frames)
	var src := Rect2(_plane.level * fw, 0, fw, _plane.texture.get_height())
	var p := _to_screen(now)
	var s := src.size * 0.62
	draw_set_transform(p + Vector2(10, 16), dir.angle() + PI / 2.0)
	draw_texture_rect_region(_plane.texture, Rect2(-s / 2.0, s), src, Color(0, 0, 0, 0.3))
	draw_set_transform(p, dir.angle() + PI / 2.0)
	draw_texture_rect_region(_plane.texture, Rect2(-s / 2.0, s), src)
	draw_set_transform(Vector2.ZERO)
