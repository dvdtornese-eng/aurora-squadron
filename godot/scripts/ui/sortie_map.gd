class_name SortieMap
extends Control
## La mappa della campagna: una striscia che sale, due o tre quadri per ogni posto, sopra al loro terreno vero visto
## dall'alto (tools/mappa_luoghi.gd). Si trascina, si gira con la rotella, e un tocco sceglie un quadro.
## I conti si fanno sul posto in mappa (`Sorties.number`): `_spot(3.5)` è a metà strada tra il terzo e il quarto. Fuori si parla di voli.

signal flight_tapped(id: int)

const ART := "res://assets/ui/saga/place_%02d.webp"
## Altezza su larghezza dei quadretti, e quale parte se ne vede: con pochi quadri per posto intera farebbe scorrere troppo.
const ART_TALL := 750.0 / 540.0
const SHOWN := Vector2(0.16, 0.80)
const TALL := ART_TALL * (SHOWN.y - SHOWN.x)
## Quanto un posto sfuma in quello sotto, in parte della sua altezza.
const BLEND := 0.10
const PIN := 54.0
const DASHES := 10
const TOUCH := 96.0
## Oltre questo spostamento il dito sta trascinando, non scegliendo.
const DRAG := 22.0
const FLIGHT_TIME := 1.0
## Quanta velocità resta dopo un secondo, quando si lascia la mappa in corsa.
const SLIDE := 0.05
const CLOSED := Color(0.42, 0.46, 0.55)
const CLOUDS: Array[Vector3] = [Vector3(-0.44, -14.0, 0.62), Vector3(0.42, 16.0, 0.58), Vector3(-0.14, 26.0, 0.70), Vector3(0.16, -20.0, 0.54)]

var selected := 0
## Parte dello schermo non coperta da titoli e scheda.
var clear_area := Rect2():
	set(value):
		clear_area = value
		if selected > 0:
			_scroll = _limit(_scroll_to(selected))

## Quota della mappa al centro della parte libera: 0 è la base del primo posto, e sale.
var _scroll := 0.0
var _goal := NAN
var _speed := 0.0
var _held := false
var _dragged := 0.0
## Quota di ogni quadro in parti di posto, da quello prima del primo a quello dopo l'ultimo.
var _rises := PackedFloat32Array()
## Dove sta l'aereo, in quadri.
var _plane_at := 0.5
var _t := 0.0
var _plane: SpriteLibrary.Entry
var _backs: Dictionary[int, Texture2D] = {}
var _clouds: Array[Texture2D] = []
var _faces: Dictionary[StringName, Texture2D] = {}


func _ready() -> void:
	clip_contents = true
	for s in Sorties.PLACES.size():
		var many := Sorties.of_place(Sorties.PLACES[s]).size()
		for i in many:
			_rises.append(s + (i + 0.80) / (many + 0.30))      # sotto resta il posto per il nome
	_rises.insert(0, _rises[0] - 0.4)
	_rises.append(_rises[-1] + 0.4)
	for c: String in ["a", "b", "c"]:
		_clouds.append(load("res://assets/ui/art/cloud_%s.webp" % c))
	_find_plane()
	ExtraPack.mounted.connect(_on_pack.unbind(1))


## Sul web la mappa si può aprire prima che siano arrivati gli aerei e i posti dei capitoli dopo.
func _on_pack() -> void:
	_find_plane()
	for place: int in _backs.keys():
		if _backs[place] == null:
			_backs.erase(place)


func _find_plane() -> void:
	if _plane == null and not ExtraPack.missing_for(1):
		_plane = SpriteLibrary.get_entry(Campaign.pilot(Profile.pilot).sprite)


## Porta la mappa su un volo. L'aereo ci arriva volando se è lì vicino.
func go_to(id: int, at_once := false) -> void:
	at_once = at_once or Settings.reduced_motion
	selected = id
	_speed = 0.0
	if at_once or absf(_parked() - _plane_at) > 3.0:
		_plane_at = _parked()
	_goal = _limit(_scroll_to(id))
	if at_once:
		_scroll = _goal
		_goal = NAN
	queue_redraw()


func _parked() -> float:
	return Sorties.number(selected) - 0.42


# ================= misure =================

func _free() -> Rect2:
	return clear_area if clear_area.has_area() else Rect2(Vector2.ZERO, size)


## La striscia riempie la parte libera, ma sugli schermi larghi non più di così: oltre, il terreno si vedrebbe sgranato.
func _width() -> float:
	return minf(_free().size.x, maxf(size.y * 1.05, 760.0))


func _left() -> float:
	return _free().get_center().x - _width() / 2.0


func _place_height() -> float:
	return _width() * TALL


func _step() -> float:
	return _place_height() * 0.36


## Quota di un volo.
func _rise(at: float) -> float:
	var i := clampi(floori(at), 0, _rises.size() - 2)
	return lerpf(_rises[i], _rises[i + 1], at - i) * _place_height()


func _y(rise: float) -> float:
	return _free().get_center().y + _scroll - rise


## Il sentiero serpeggia, mai uguale da un posto all'altro.
func _spot(at: float) -> Vector2:
	var swing := 0.27 * sin(at * 0.93 - 0.6) + 0.075 * sin(at * 0.37 + 1.0)
	return Vector2(_left() + _width() * (0.5 + swing), _y(_rise(at)))


## Dove si trova sullo schermo un volo.
func pin_at(id: int) -> Vector2:
	return _spot(Sorties.number(id))


func _scroll_to(id: int) -> float:
	return _rise(Sorties.number(id)) + _free().size.y * 0.06


## In fondo la mappa non scende sotto il primo volo e non sale oltre l'ultimo.
func _limit(to: float) -> float:
	var half := _free().size.y * 0.5
	var low := minf(half - 60.0, _rise(1))
	return clampf(to, low, maxf(low, Sorties.PLACES.size() * _place_height() - half + 40.0))


# ================= mani =================

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		_on_button(event)
	elif event is InputEventMouseMotion and _held:
		_dragged += absf(event.relative.y) + absf(event.relative.x)
		if _dragged > DRAG:
			_goal = NAN
			_scroll = _limit(_scroll + event.relative.y)
			_speed = lerpf(_speed, event.velocity.y, 0.5)
			queue_redraw()


func _on_button(event: InputEventMouseButton) -> void:
	match event.button_index:
		MOUSE_BUTTON_LEFT:
			_held = event.pressed
			if event.pressed:
				_dragged = 0.0
				_speed = 0.0
			elif _dragged <= DRAG:
				_tap(event.position)
		MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN:
			if event.pressed:
				var from := _scroll if is_nan(_goal) else _goal
				_goal = _limit(from + _step() * (1.5 if event.button_index == MOUSE_BUTTON_WHEEL_UP else -1.5))


func _tap(at: Vector2) -> void:
	var best := 0
	var near := TOUCH
	for id: int in _seen():
		var d := pin_at(id).distance_to(at)
		if d < near:
			near = d
			best = id
	if best > 0:
		flight_tapped.emit(best)


## I posti in mappa (da 1) che stanno sullo schermo, o appena fuori.
func _spots() -> Array:
	return range(1, Sorties.COUNT + 1).filter(func(n: int) -> bool: return _y(_rise(n)) > -160.0 and _y(_rise(n)) < size.y + 160.0)


## Gli stessi, come numeri di volo.
func _seen() -> Array:
	return _spots().map(func(n: int) -> int: return Sorties.at(n))


func _process(delta: float) -> void:
	if selected == 0 or not is_visible_in_tree():
		return
	if not Settings.reduced_motion:
		_t += delta
	if not is_nan(_goal):
		_scroll = lerpf(_goal, _scroll, exp(-delta * 7.0))
		if absf(_goal - _scroll) < 0.5:
			_scroll = _goal
			_goal = NAN
	elif not _held and absf(_speed) > 8.0:
		_scroll = _limit(_scroll + _speed * delta)
		_speed *= pow(SLIDE, delta)
	_plane_at = move_toward(_plane_at, _parked(), delta / FLIGHT_TIME)
	queue_redraw()


# ================= disegno =================

func _draw() -> void:
	if selected == 0:
		return
	var spots := _spots()
	var seen := _seen()
	var top_place := Sorties.PLACES.size() - 1
	var first := clampi(floori((_scroll - (size.y - _free().get_center().y)) / _place_height()), 0, top_place)
	var last := clampi(floori((_scroll + _free().get_center().y) / _place_height()) + 1, 0, top_place)
	for s in range(first, last + 1):
		_draw_place(s)
	_forget_far(first, last)
	_draw_shores()
	for s in range(first, last + 1):
		_draw_clouds(s)
	var next := Profile.next_sortie()
	var reached := Sorties.number(next)
	for n: int in spots:
		if n > 1:
			_dash(n, UiStyle.NAVY, 15.0, 0.6)
			_dash(n, UiStyle.YELLOW if n <= reached else UiStyle.CREAM, 7.0, 1.0 if n <= reached else 0.5)
	for s in range(first, last + 1):
		_draw_name(s)
	for id: int in seen:
		_draw_label(id)
		_draw_prize(id)
	for id: int in seen:
		if id != selected:
			_pin(id, next)
	if selected in seen:
		_pin(selected, next)
	_aircraft()
	# Sotto ai titoli e attorno alla scheda la mappa si spegne: si legge meglio.
	UiStyle.shade(self, Rect2(0.0, 0.0, size.x, _free().position.y + 40.0), Color(UiStyle.NAVY, 0.88), Color(UiStyle.NAVY, 0.0))
	if _free().end.y < size.y - 200.0:
		UiStyle.shade(self, Rect2(0.0, _free().end.y - 40.0, size.x, 260.0), Color(UiStyle.NAVY, 0.0), Color(UiStyle.NAVY, 0.82))
		draw_rect(Rect2(0.0, _free().end.y + 220.0, size.x, size.y), Color(UiStyle.NAVY, 0.82))


func _open_place(s: int) -> bool:
	return Profile.sortie_open(_first(s))


func _first(s: int) -> int:
	return Sorties.of_place(Sorties.PLACES[s])[0]


## Un posto sfuma in quello sotto. Sotto al primo e sopra all'ultimo c'è lo stesso terreno, specchiato.
func _draw_place(s: int) -> void:
	var tex := _back(Sorties.PLACES[s])
	var h := _place_height()
	var top := _y((s + 1) * h)
	var tint := Color.WHITE if _open_place(s) else CLOSED
	if tex == null:
		tint = Campaign.chapter(Campaign.chapter_of(Sorties.PLACES[s])).tint.darkened(0.55)
	var soft := h * BLEND if s > 0 else 0.0
	_slab(tex, top, h, 0.0, 1.0, tint, tint)
	if soft > 0.0:
		_slab(tex, top + h, soft, 1.0, 1.0 - BLEND, tint, Color(tint, 0.0))
	if s == 0:
		_slab(tex, top + h, h * 0.6, 1.0, 0.4, tint, tint)
	if s == Sorties.PLACES.size() - 1:
		_slab(tex, top - h * 0.5, h * 0.5, 0.5, 0.0, tint, tint)


func _slab(tex: Texture2D, y: float, h: float, v0: float, v1: float, above: Color, below: Color) -> void:
	var a := _left()
	var b := a + _width()
	var a0 := lerpf(SHOWN.x, SHOWN.y, v0)
	var a1 := lerpf(SHOWN.x, SHOWN.y, v1)
	draw_polygon(PackedVector2Array([Vector2(a, y), Vector2(b, y), Vector2(b, y + h), Vector2(a, y + h)]),
		PackedColorArray([above, above, below, below]),
		PackedVector2Array([Vector2(0, a0), Vector2(1, a0), Vector2(1, a1), Vector2(0, a1)]), tex)


func _back(place: int) -> Texture2D:
	if not _backs.has(place):
		var file := ART % place
		_backs[place] = load(file) if ResourceLoader.exists(file) else null
	return _backs[place]


## In memoria restano solo i posti sullo schermo e i loro vicini.
func _forget_far(first: int, last: int) -> void:
	for place: int in _backs.keys():
		var s := Sorties.PLACES.find(place)
		if s < first - 1 or s > last + 1:
			_backs.erase(place)


## Quando la striscia non riempie lo schermo i suoi bordi hanno un'ombra, come un foglio posato.
func _draw_shores() -> void:
	for x: float in [_left(), _left() + _width()]:
		if x > 1.0 and x < size.x - 1.0:
			draw_line(Vector2(x, 0.0), Vector2(x, size.y), Color(UiStyle.NAVY, 0.55), 18.0)
			draw_line(Vector2(x, 0.0), Vector2(x, size.y), Color(UiStyle.BRASS, 0.9), 4.0)


## Un banco di nuvole tra un posto e l'altro. Dopo l'ultimo posto aperto è più fitto: di là non si sa ancora.
func _draw_clouds(s: int) -> void:
	if s == 0:
		return
	var y := _y(s * _place_height())
	var k := _width() / 1080.0
	var thick := 1.0 if _open_place(s) else 1.45
	for i in CLOUDS.size():
		var c := CLOUDS[(i + s) % CLOUDS.size()]
		var tex := _clouds[(i + s) % _clouds.size()]
		var box := tex.get_size() * c.z * k * thick
		var x := _left() + _width() * (0.5 + c.x) + sin(_t * 0.16 + i * 1.7 + s) * 26.0
		draw_texture_rect(tex, Rect2(Vector2(x, y + c.y * k) - box / 2.0, box), false, Color(1.0, 1.0, 1.0, 0.82))


## Il nome del posto, sulle nuvole da cui si entra, dalla parte dove il sentiero non passa. Sotto, le stelle che ci si sono prese.
func _draw_name(s: int) -> void:
	var spot := Sorties.number(_first(s))
	var side := -1.0 if _spot(spot - 0.5).x > _left() + _width() * 0.5 else 1.0
	var room := _width() * 0.48
	var x := _left() + _width() * (0.5 + 0.23 * side)
	var y := _y(s * _place_height()) + 8.0
	if not _readable(y - 40.0):
		return
	var chapter := Campaign.chapter(Campaign.chapter_of(Sorties.PLACES[s]))
	var opens := chapter.places[0] == Sorties.PLACES[s]
	var name_of := Campaign.stage(Sorties.PLACES[s]).place()
	UiStyle.band(self, Rect2(x - room * 0.6, y - (104.0 if opens else 60.0), room * 1.2, 154.0 if opens else 110.0), Color(UiStyle.NAVY, 0.8))
	if opens:
		UiStyle.text(self, UiStyle.BOLD, Vector2(x, y - 58.0), "CHAPTER %d · %s" % [chapter.number, chapter.title], 34, UiStyle.YELLOW, HORIZONTAL_ALIGNMENT_CENTER, 10)
	UiStyle.text(self, UiStyle.TITLE, Vector2(x, y), name_of, UiStyle.fit(UiStyle.TITLE, name_of, room, 58), UiStyle.CREAM, HORIZONTAL_ALIGNMENT_CENTER, 12)
	if _open_place(s):
		var won := 0
		var here := Sorties.of_place(Sorties.PLACES[s])
		for other: int in here:
			won += Profile.sortie_stars.get(other, 0)
		_icon(&"ui_star", Vector2(x - 56.0, y + 24.0), 32.0, UiStyle.YELLOW)
		UiStyle.text(self, UiStyle.BOLD, Vector2(x - 32.0, y + 36.0), "%d / %d" % [won, here.size() * StarRow.MAX], 34, UiStyle.CREAM, HORIZONTAL_ALIGNMENT_LEFT, 8)


## Il tratto che arriva a un posto in mappa, a trattini.
func _dash(n: int, color: Color, width: float, alpha: float) -> void:
	for i in DASHES:
		draw_line(_spot(n - 1 + (i + 0.12) / DASHES), _spot(n - 1 + (i + 0.72) / DASHES), Color(color, alpha), width, true)


## Il nome del quadro e che tipo di volo è, accanto al suo numero, dalla parte dove c'è più posto.
func _draw_label(id: int) -> void:
	var p := pin_at(id)
	if not _readable(p.y):
		return
	var goal := Sorties.goal(id)
	var side := _roomy_side(p)
	var room := _width() * 0.42
	var x := p.x + side * (PIN + 26.0)
	var align := HORIZONTAL_ALIGNMENT_RIGHT if side < 0.0 else HORIZONTAL_ALIGNMENT_LEFT
	var tone := 1.0 if Profile.sortie_open(id) else 0.6
	var long := minf(room, maxf(UiStyle.BOLD.get_string_size(goal.name, HORIZONTAL_ALIGNMENT_LEFT, -1, 36).x, 210.0))
	UiStyle.band(self, Rect2(x - 40.0 if side > 0.0 else x - long - 50.0, p.y - 42.0, long + 90.0, 84.0), Color(UiStyle.NAVY, 0.72))
	UiStyle.text(self, UiStyle.BOLD, Vector2(x, p.y - 2.0), goal.name, UiStyle.fit(UiStyle.BOLD, goal.name, room, 36), Color(UiStyle.CREAM, tone), align, 8)
	UiStyle.text(self, UiStyle.BOLD, Vector2(x, p.y + 30.0), goal.type_name(), 26, Color(UiStyle.BRASS.lightened(0.2), tone), align, 8)


## Falso dove stanno il titolo e i pulsanti: lì sotto una scritta si confonde con le loro.
func _readable(y: float) -> bool:
	return y > _free().position.y and y < _free().end.y


func _roomy_side(p: Vector2) -> float:
	return -1.0 if p.x > _left() + _width() * 0.5 else 1.0


func _pin(id: int, next: int) -> void:
	var p := pin_at(id)
	var open := Profile.sortie_open(id)
	var stars: int = Profile.sortie_stars.get(id, 0)
	var goal := Sorties.goal(id)
	var boss := goal.has(Sorties.Goal.BOSS)
	var on := id == selected
	var r := PIN * (1.24 if boss else 1.0) * (1.1 if on else 1.0)
	if on or id == next:
		var beat := fposmod(_t * 0.8, 1.0)
		draw_arc(p, r + 8.0 + 26.0 * beat, 0, TAU, 40, Color(UiStyle.YELLOW, 0.85 * (1.0 - beat)), 6.0, true)
	draw_circle(p + Vector2(3.0, 7.0), r + 3.0, Color(UiStyle.NAVY, 0.5), true, -1.0, true)
	var rim := UiStyle.YELLOW if on else (UiStyle.CREAM if open else UiStyle.DIM.darkened(0.15))
	draw_circle(p, r, rim, true, -1.0, true)
	var inside := Color("3a4752")
	if open:
		inside = UiStyle.GREASE if boss else Color("2f6d8c") if stars > 0 else Color("1d4058")
	draw_circle(p, r - 7.0, inside, true, -1.0, true)
	# Un filo di luce in alto: il bottone è bombato, non un disco di carta.
	draw_arc(p, r - 12.0, PI * 1.15, PI * 1.85, 20, Color(1.0, 1.0, 1.0, 0.32 if open else 0.12), 5.0, true)
	if not open:
		_icon(&"ui_lock", p, 44.0, UiStyle.DIM)
		return
	var shown := Sorties.number(id)
	UiStyle.text(self, UiStyle.BOLD, p + Vector2(0.0, 18.0), str(shown), 50 if shown < 100 else 42, UiStyle.CREAM, HORIZONTAL_ALIGNMENT_CENTER, 0)
	if stars > 0:
		StarRow.paint(self, p + Vector2(0.0, r + 12.0), stars, 32.0)


## Il pilota che porta il suo aereo vincendo questo volo, &"" se nessuno o se è già in squadra.
func prize(id: int) -> StringName:
	var who := Garage.unlocked_by(Sorties.number(id))
	return &"" if who == &"" or Profile.can_fly(who) else who


## Il premio di un quadro, sopra al suo nome: il ritratto del pilota in una cornice d'ottone.
func _draw_prize(id: int) -> void:
	var who := prize(id)
	if who == &"":
		return
	var p := pin_at(id)
	var side := _roomy_side(p)
	var box := Vector2(132.0, 99.0)
	var at := p + Vector2(side * (PIN + 30.0 + box.x / 2.0), -112.0)
	var r := Rect2(at - box / 2.0, box)
	draw_rect(Rect2(r.position + Vector2(4.0, 9.0), box).grow(6.0), Color(UiStyle.NAVY, 0.5))
	draw_line(p + Vector2(side, -1.0).normalized() * PIN, r.get_center(), UiStyle.BRASS, 6.0)
	draw_rect(r.grow(6.0), UiStyle.BRASS)
	draw_rect(r.grow(2.0), UiStyle.NAVY)
	if not _faces.has(who):
		_faces[who] = load(PilotCell.FACE % who)
	draw_texture_rect(_faces[who], r, false)
	UiStyle.shade(self, Rect2(r.position + Vector2(0.0, box.y * 0.5), Vector2(box.x, box.y * 0.5)), Color(UiStyle.NAVY, 0.0), Color(UiStyle.NAVY, 0.9))
	UiStyle.text(self, UiStyle.BOLD, Vector2(at.x, r.end.y - 9.0), "NEW PLANE", 23, UiStyle.YELLOW, HORIZONTAL_ALIGNMENT_CENTER, 6)


func _icon(id: StringName, at: Vector2, side: float, color: Color) -> void:
	draw_texture_rect(UiStyle.icon(id), Rect2(at - Vector2(side, side) / 2.0, Vector2(side, side)), false, color)


func _aircraft() -> void:
	if _plane == null:
		return
	var at := _spot(_plane_at) + Vector2(0.0, sin(_t * 1.6) * 3.0)
	var dir := _spot(_plane_at + 0.05) - _spot(_plane_at - 0.05)
	var fw := _plane.texture.get_width() / float(_plane.frames)
	var src := Rect2(_plane.level * fw, 0, fw, _plane.texture.get_height())
	var s := src.size * (104.0 / fw)
	draw_set_transform(at + Vector2(12, 22), dir.angle() + PI / 2.0)
	draw_texture_rect_region(_plane.texture, Rect2(-s / 2.0, s), src, Color(0, 0, 0, 0.3))
	draw_set_transform(at, dir.angle() + PI / 2.0)
	draw_texture_rect_region(_plane.texture, Rect2(-s / 2.0, s), src)
	draw_set_transform(Vector2.ZERO)
