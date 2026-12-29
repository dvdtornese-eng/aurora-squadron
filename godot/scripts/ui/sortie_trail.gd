class_name SortieTrail
extends Control
## I quadri della campagna dentro l'illustrazione del loro capitolo: una scena per volta, da quattro a cinque quadri che salgono
## in diagonale. Passando da un quadro all'altro l'inquadratura si sposta e rimbalza; finita una scena si va nella prossima, che è
## un altro punto della stessa illustrazione, e finito il capitolo si cambia illustrazione.
## Un tocco sceglie un quadro, una strisciata di lato va avanti o indietro.

signal flight_tapped(id: int)
## Avanti (1) o indietro (-1) di un quadro.
signal stepped(by: int)

## Quanti quadri stanno in una scena: i posti non si dividono mai.
const MOST := 5
## Dove guarda ogni scena, per capitolo: il punto dell'illustrazione (0..1) al centro della parte libera, e quanto è vicina.
const LOOKS_TALL: Array = [
	[Vector3(0.52, 0.62, 1.70), Vector3(0.36, 0.36, 1.65), Vector3(0.60, 0.16, 1.35)],
	[Vector3(0.50, 0.66, 1.70), Vector3(0.28, 0.40, 1.55), Vector3(0.66, 0.22, 1.30)],
	[Vector3(0.72, 0.66, 1.70), Vector3(0.52, 0.42, 1.60), Vector3(0.30, 0.16, 1.30)],
	[Vector3(0.30, 0.68, 1.70), Vector3(0.36, 0.48, 1.60), Vector3(0.68, 0.22, 1.35)],
]
const LOOKS_WIDE: Array = [
	[Vector3(0.48, 0.66, 1.60), Vector3(0.14, 0.62, 1.60), Vector3(0.34, 0.20, 1.55)],
	[Vector3(0.58, 0.72, 1.80), Vector3(0.22, 0.40, 1.50), Vector3(0.44, 0.20, 1.60)],
	[Vector3(0.18, 0.72, 1.50), Vector3(0.38, 0.24, 1.60), Vector3(0.62, 0.46, 1.90)],
	[Vector3(0.18, 0.74, 1.55), Vector3(0.32, 0.46, 1.70), Vector3(0.62, 0.34, 1.90)],
]
## Quanto l'inquadratura si sposta verso il quadro scelto: poco in altezza, dove titolo e scheda sono vicini.
const LEAN := Vector2(0.22, 0.10)
## La molla: quanto è svelta e quanto frena. Sotto 1 passa il segno e torna indietro.
const SPRING := 7.5
const DAMP := 0.46
## La spinta che ogni passo dà alla vicinanza, e quanto più vicina parte un'illustrazione nuova.
const KICK := 0.55
const ENTER := 1.16
const TURN_TIME := 0.45
const PIN := 56.0
const TOUCH := 100.0
## Oltre questo spostamento il dito sta strisciando, non scegliendo; oltre quest'altro si passa di quadro.
const DRAG := 22.0
const SWIPE := 90.0
## Quanto l'illustrazione segue il dito.
const PULL := 0.4
## Millisecondi fra un passo e l'altro con la rotella: due dita sulla touchpad ne mandano decine.
const WHEEL_EVERY := 280
const FLIGHT_TIME := 0.7
const DASHES := 12
## Sugli schermi larghi l'unità di misura è più piccola: numeri e nomi crescono di tanto.
const WIDE_GROW := 1.45
const CLOSED := Color(0.42, 0.46, 0.55)
## Da dove arriva la rotta e dove va, in parti della zona libera.
const COMING := Vector2(-0.14, 1.06)
const GOING := Vector2(1.14, -0.04)

static var PAGES: Array[Array] = _all_pages()
## Per ogni scena: il capitolo, quale scena del capitolo è (da 0) e quante sono. Scritte una volta: servono a ogni fotogramma.
static var TURNS: Array[Vector3i] = _all_turns()

## Le dieci partite per due, in due scene, e l'illustrazione di ognuna.
const DUO_TURNS: Array[Vector3i] = [Vector3i(1, 1, 1), Vector3i(2, 0, 1)]

var selected := 0
## Le scene di questa mappa, con la loro illustrazione: la campagna, o le partite per due.
var pages: Array[Array] = PAGES
var turns: Array[Vector3i] = TURNS
## Solo l'illustrazione, un po' spenta, senza rotta né numeri: ci si vede sopra la scenetta che spiega una partita.
var quiet := false:
	set(value):
		quiet = value
		queue_redraw()
## Parte dello schermo non coperta da titoli e scheda.
var clear_area := Rect2():
	set(value):
		var first := not clear_area.has_area()
		clear_area = value
		_routes.clear()
		_still = false
		if first and selected > 0:
			_settle()

var _page := 0
## La scena che si sta lasciando, e quanto se ne vede ancora.
var _left_page := -1
var _fade := 0.0
var _art: Texture2D
var _art_name := ""
var _old_art: Texture2D
var _turn := 1.0
## Dove guarda (x, y) e quanto è vicina (z), con la sua velocità.
var _look := Vector3(0.5, 0.5, 1.2)
var _speed := Vector3.ZERO
var _still := true
var _pop := 1.0
var _grow := 1.0
var _pop_speed := 0.0
## L'aereo sulla rotta della scena, in quadri: sul terzo vale 2.
var _plane_at := 0.0
var _facing := 1.0
var _plane: SpriteLibrary.Entry
var _held := false
var _pull := Vector2.ZERO
var _wheel_at := 0
var _t := 0.0
## La rotta di ogni scena in vista, in punti dell'illustrazione: si rifà solo quando cambiano schermo o illustrazione.
var _routes: Dictionary[int, PackedVector2Array] = {}
var _faces: Dictionary[StringName, Texture2D] = {}


## Le scene di tutta la campagna, in ordine: due o tre posti vicini, finché i quadri ci stanno.
static func _all_pages() -> Array[Array]:
	var out: Array[Array] = []
	for c in range(1, Campaign.CHAPTER_COUNT + 1):
		var page: Array = []
		for place in Campaign.chapter(c).places:
			var here := Sorties.of_place(place)
			if not page.is_empty() and page.size() + here.size() > MOST:
				out.append(page)
				page = []
			page.append_array(here)
		out.append(page)
	return out


func page_of(id: int) -> int:
	for i in pages.size():
		if id in pages[i]:
			return i
	return 0


static func _all_turns() -> Array[Vector3i]:
	var out: Array[Vector3i] = []
	var chapters := PAGES.map(func(page: Array) -> int: return Sorties.chapter_of(page[0]))
	for i in PAGES.size():
		out.append(Vector3i(chapters[i], i - chapters.find(chapters[i]), chapters.count(chapters[i])))
	return out


func _init(duo := false) -> void:
	if duo:
		pages = [DuoBook.ids().slice(0, MOST), DuoBook.ids().slice(MOST)]
		turns = DUO_TURNS


func _ready() -> void:
	clip_contents = true
	resized.connect(_on_resized)
	_find_plane()
	ExtraPack.mounted.connect(_on_pack.unbind(1))


## Sul web la campagna si può aprire prima che siano arrivati gli aerei e le illustrazioni dei capitoli dopo.
func _on_pack() -> void:
	_find_plane()
	_load_art()


func _on_resized() -> void:
	_grow = WIDE_GROW if size.x > size.y else 1.0
	_routes.clear()
	if selected > 0:
		_load_art()
		_settle()


func _find_plane() -> void:
	if _plane == null and not ExtraPack.missing_for(1):
		_plane = SpriteLibrary.get_entry(Campaign.pilot(Profile.pilot).sprite)


## Porta l'inquadratura su un quadro. Cambia scena da sola quando serve.
func go_to(id: int, at_once := false) -> void:
	at_once = at_once or Settings.reduced_motion or selected == 0
	var to := page_of(id)
	var ahead := Sorties.number(id) > Sorties.number(selected) if selected > 0 else true
	selected = id
	if to != _page or _art == null:
		var other := _art != null and turns[to].x != turns[_page].x
		_left_page = -1 if at_once or other else _page
		_fade = 1.0
		_page = to
		_load_art()
		_plane_at = -0.9 if ahead else pages[to].size() - 0.1
		if other and not at_once:      # l'illustrazione nuova entra da vicino e si assesta
			var aim := _aim()
			_look = Vector3(aim.x, aim.y, aim.z * ENTER)
			_speed = Vector3.ZERO
	if at_once:
		_settle()
	else:
		_still = false
		_speed.z += KICK
		_pop = 0.72
	queue_redraw()


func _settle() -> void:
	_look = _aim()
	_speed = Vector3.ZERO
	_still = true
	_pop = 1.0
	_pop_speed = 0.0
	_left_page = -1
	_plane_at = _parked()


## L'aereo si ferma poco prima del numero, per non coprirlo.
func _parked() -> float:
	return pages[_page].find(selected) - 0.40


func _load_art() -> void:
	var wanted := "chapter_%d_%s" % [turns[_page].x, "h" if size.x > size.y else "v"]
	if not ResourceLoader.exists("res://assets/ui/art/%s.webp" % wanted):
		wanted = "menu_sky_" + wanted.right(1)
	if wanted == _art_name:
		return
	_old_art = null if Settings.reduced_motion else _art
	_turn = 0.0 if _old_art != null else 1.0
	_art_name = wanted
	_routes.clear()
	_art = load("res://assets/ui/art/%s.webp" % wanted)


# ================= misure =================

func _free() -> Rect2:
	return clear_area if clear_area.has_area() else Rect2(Vector2.ZERO, size)


## Dove cade l'illustrazione con questa inquadratura. Non lascia mai scoperto lo schermo.
func _rect_of(look: Vector3, tex: Texture2D) -> Rect2:
	var full := tex.get_size() * maxf(size.x / tex.get_width(), size.y / tex.get_height()) * maxf(look.z, 1.0)
	var at := _free().get_center() - Vector2(look.x, look.y) * full
	return Rect2(at.clamp(size - full, Vector2.ZERO), full)


## L'illustrazione com'è adesso: con un respiro lentissimo anche da ferma, e tirata dal dito.
func _shown(tex: Texture2D) -> Rect2:
	var r := _rect_of(_look + Vector3(sin(_t * 0.23) * 0.004, cos(_t * 0.19) * 0.003, sin(_t * 0.15) * 0.01), tex)
	r.position = (r.position + _pull * PULL).clamp(size - r.size, Vector2.ZERO)
	return r


func _page_look(page: int) -> Vector3:
	var looks: Array = LOOKS_WIDE if size.x > size.y else LOOKS_TALL
	var all: Array = looks[turns[page].x - 1]
	return all[mini(turns[page].y, all.size() - 1)]


## Il posto di un quadro nella zona libera, da 0 a 1: si sale in diagonale, con un filo di onda.
func _spot(i: int, many: int) -> Vector2:
	if i < 0:
		return COMING
	if i >= many:
		return GOING
	var k := 0.5 if many == 1 else i / (many - 1.0)
	if many < 4:
		k = lerpf(0.14, 0.86, k)
	return Vector2(lerpf(0.17, 0.83, k) + 0.015 * (1.0 if i % 2 == 0 else -1.0), lerpf(0.85, 0.20, k))


## Il punto dell'illustrazione su cui sta un posto della zona libera quando la scena è ferma.
func _on_art(spot: Vector2, page: int) -> Vector2:
	var rest := _rect_of(_page_look(page), _art)
	return (_free().position + spot * _free().size - rest.position) / rest.size


func _to_screen(on_art: Vector2) -> Vector2:
	var now := _shown(_art)
	return now.position + on_art * now.size


## Dove deve andare a guardare: la scena, un po' spostata verso il quadro scelto.
func _aim() -> Vector3:
	var look := _page_look(_page)
	var rest := _rect_of(look, _art)
	# Il centro vero, dopo che i bordi hanno detto la loro: se no la molla spingerebbe contro un muro.
	var middle := (_free().get_center() - rest.position) / rest.size
	var pin := _on_art(_spot(pages[_page].find(selected), pages[_page].size()), _page)
	var to := middle + (pin - middle) * LEAN
	return Vector3(to.x, to.y, look.z)


## Dove si trova sullo schermo un quadro. Quelli delle altre scene stanno fuori.
func pin_at(id: int) -> Vector2:
	var i: int = pages[_page].find(id)
	return _along(i, _page) if i >= 0 else Vector2(-1000.0, -1000.0)


## Un punto della rotta: 0 è il primo quadro della scena, 1.5 è a metà fra il secondo e il terzo.
func _along(at: float, page: int) -> Vector2:
	var many: int = pages[page].size()
	if not _routes.has(page):
		var points := PackedVector2Array()
		for i in range(-1, many + 1):
			points.append(_on_art(_spot(i, many), page))
		points.insert(0, points[0] * 2.0 - points[1])
		points.append(points[-1] * 2.0 - points[-2])
		_routes[page] = points
	var route := _routes[page]
	var i := clampi(floori(at), -1, many - 1)
	return _to_screen(route[i + 2].cubic_interpolate(route[i + 3], route[i + 1], route[i + 4], at - i))


# ================= mani =================

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		_on_button(event)
	elif event is InputEventMouseMotion and _held:
		_pull += event.relative
		queue_redraw()


func _on_button(event: InputEventMouseButton) -> void:
	match event.button_index:
		MOUSE_BUTTON_LEFT:
			var pulled := _pull
			_held = event.pressed
			_pull = Vector2.ZERO
			if event.pressed:
				return
			var full := _rect_of(_look, _art).size      # riparte da dove il dito l'ha lasciata
			_look -= Vector3(pulled.x / full.x, pulled.y / full.y, 0.0) * PULL
			_still = false
			if pulled.length() <= DRAG:
				_tap(event.position)
			elif absf(pulled.x) > SWIPE and absf(pulled.x) > absf(pulled.y):
				stepped.emit(-1 if pulled.x > 0.0 else 1)
		MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN, MOUSE_BUTTON_WHEEL_LEFT, MOUSE_BUTTON_WHEEL_RIGHT:
			if event.pressed and Time.get_ticks_msec() >= _wheel_at:
				_wheel_at = Time.get_ticks_msec() + WHEEL_EVERY
				stepped.emit(1 if event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_RIGHT] else -1)


func _tap(at: Vector2) -> void:
	var best := 0
	var near := TOUCH * _grow
	for id: int in pages[_page]:
		var d := pin_at(id).distance_to(at)
		if d < near:
			near = d
			best = id
	if best > 0:
		flight_tapped.emit(best)


# ================= movimento =================

func _process(delta: float) -> void:
	if selected == 0 or not is_visible_in_tree():
		return
	if not Settings.reduced_motion:
		_t += delta
	_turn = minf(1.0, _turn + delta / TURN_TIME)
	if _turn >= 1.0:
		_old_art = null
	_fade = maxf(0.0, _fade - delta / TURN_TIME)
	if _fade <= 0.0:
		_left_page = -1
	if not _still:
		_spring(minf(delta, 0.05))
	var to := _parked()
	if not is_equal_approx(to, _plane_at):
		_facing = signf(to - _plane_at)
		_plane_at = move_toward(_plane_at, to, maxf(1.0, absf(to - _plane_at)) * delta / FLIGHT_TIME)
	else:
		_facing = move_toward(_facing, 1.0, delta * 5.0)
	queue_redraw()


## Passi corti, perché a pochi fotogrammi al secondo la molla non scappi.
func _spring(delta: float) -> void:
	var aim := _aim()
	var steps := ceili(delta / 0.012)
	var dt := delta / steps
	for i in steps:
		_speed += ((aim - _look) * SPRING * SPRING - _speed * 2.0 * DAMP * SPRING) * dt
		_look += _speed * dt
		_pop_speed += ((1.0 - _pop) * 260.0 - _pop_speed * 13.0) * dt
		_pop += _pop_speed * dt
	if (aim - _look).length() < 0.0004 and _speed.length() < 0.002 and absf(_pop - 1.0) < 0.002:
		_look = aim
		_speed = Vector3.ZERO
		_pop = 1.0
		_still = true


# ================= disegno =================

func _draw() -> void:
	if selected == 0:
		return
	draw_rect(Rect2(Vector2.ZERO, size), UiStyle.NAVY)
	var tint := Color.WHITE if Profile.sortie_open(pages[_page][0]) and not quiet else CLOSED
	if _old_art != null:
		draw_texture_rect(_old_art, _shown(_old_art), false)
	draw_texture_rect(_art, _shown(_art), false, Color(tint, _turn))
	_draw_shades()
	if quiet:
		return
	if _left_page >= 0:
		_draw_page(_left_page, _fade)
	_draw_page(_page, 1.0 if _left_page < 0 and _old_art == null else clampf(_turn if _old_art != null else 1.0 - _fade, 0.0, 1.0))
	_aircraft()


func _draw_shades() -> void:
	var free := _free()
	UiStyle.shade(self, Rect2(0.0, 0.0, size.x, free.position.y + 110.0), Color(UiStyle.NAVY, 0.92), Color(UiStyle.NAVY, 0.0))
	if size.x > size.y:
		return
	UiStyle.shade(self, Rect2(0.0, free.end.y, size.x, size.y - free.end.y), Color(UiStyle.NAVY, 0.0), Color(UiStyle.NAVY, 0.72))


func _draw_page(page: int, alpha: float) -> void:
	if alpha <= 0.0:
		return
	draw_set_transform(Vector2.ZERO)
	var ids: Array = pages[page]
	var next := Profile.next_duo() if DuoBook.has(ids[0]) else Profile.next_sortie()
	var reached := Sorties.number(next)
	for i in ids.size() + 1:
		var gone: bool = i < ids.size() and Sorties.number(ids[i]) <= reached
		_dash(i, page, Color(UiStyle.NAVY, 0.6 * alpha), 15.0)
		_dash(i, page, Color(UiStyle.YELLOW if gone else UiStyle.CREAM, alpha * (1.0 if gone else 0.75)), 7.0)
	for i in ids.size():
		_draw_label(i, page, alpha)
		_draw_prize(i, page, alpha)
	for i in ids.size():
		if ids[i] != selected:
			_pin(i, page, next, alpha)
	if selected in ids:
		_pin(ids.find(selected), page, next, alpha)


## Il tratto che arriva a un quadro, a trattini.
func _dash(i: int, page: int, color: Color, width: float) -> void:
	for d in DASHES:
		draw_line(_along(i - 1 + (d + 0.12) / DASHES, page), _along(i - 1 + (d + 0.72) / DASHES, page), color, width, true)


## Nella metà bassa della diagonale il posto libero è a destra, in quella alta a sinistra.
func _side(i: int, many: int) -> float:
	return 1.0 if i <= (many - 1) / 2.0 else -1.0


## Il nome del quadro e che tipo di volo è, accanto al suo numero.
func _draw_label(i: int, page: int, alpha: float) -> void:
	var id: int = pages[page][i]
	var p := _along(i, page)
	var goal := Sorties.goal(id)
	# In due il tipo di volo è lo stesso per tutte: si legge il posto.
	var under := goal.type_name() if not DuoBook.has(id) else Campaign.stage(Sorties.place_of(id)).place()
	var big := int(38 * _grow)
	var small := int(27 * _grow)
	var side := _side(i, pages[page].size())
	var x := p.x + side * (_radius(id) + 26.0 * _grow)
	var room := maxf(180.0, (_free().end.x - x if side > 0.0 else x - _free().position.x) - 24.0)
	var align := HORIZONTAL_ALIGNMENT_RIGHT if side < 0.0 else HORIZONTAL_ALIGNMENT_LEFT
	var tone := alpha * (1.0 if Profile.sortie_open(id) else 0.6)
	var long := minf(room, maxf(UiStyle.BOLD.get_string_size(goal.name, HORIZONTAL_ALIGNMENT_LEFT, -1, big).x, UiStyle.BOLD.get_string_size(under, HORIZONTAL_ALIGNMENT_LEFT, -1, small).x))
	UiStyle.band(self, Rect2(x - 40.0 if side > 0.0 else x - long - 50.0, p.y - 44.0 * _grow, long + 90.0, 88.0 * _grow), Color(UiStyle.NAVY, 0.74 * alpha))
	UiStyle.text(self, UiStyle.BOLD, Vector2(x, p.y - 2.0 * _grow), goal.name, UiStyle.fit(UiStyle.BOLD, goal.name, room, big), Color(UiStyle.YELLOW if id == selected else UiStyle.CREAM, tone), align, 8)
	UiStyle.text(self, UiStyle.BOLD, Vector2(x, p.y + 31.0 * _grow), under, small, Color(UiStyle.BRASS.lightened(0.2), tone), align, 8)


## I boss hanno il bottone più grande, e il quadro scelto di più.
func _radius(id: int) -> float:
	return PIN * _grow * (1.16 if Sorties.goal(id).has(Sorties.Goal.BOSS) else 1.0) * (1.16 if id == selected else 1.0)


func _pin(i: int, page: int, next: int, alpha: float) -> void:
	var id: int = pages[page][i]
	var p := _along(i, page)
	var open := Profile.sortie_open(id)
	var stars: int = Profile.stars_of(id)
	var boss := Sorties.goal(id).has(Sorties.Goal.BOSS)
	var on := id == selected
	var r := _radius(id) * (_pop if on else 1.0)
	if on or id == next:
		var beat := fposmod(_t * 0.8, 1.0)
		draw_arc(p, r + 8.0 + 26.0 * beat, 0, TAU, 40, Color(UiStyle.YELLOW, 0.85 * (1.0 - beat) * alpha), 6.0, true)
	draw_circle(p + Vector2(3.0, 8.0), r + 3.0, Color(UiStyle.NAVY, 0.5 * alpha), true, -1.0, true)
	var rim := UiStyle.YELLOW if on else (UiStyle.CREAM if open else UiStyle.DIM.darkened(0.15))
	draw_circle(p, r, Color(rim, alpha), true, -1.0, true)
	var inside := Color("3a4752")
	if open:
		inside = UiStyle.GREASE if boss else Color("2f6d8c") if stars > 0 else Color("1d4058")
	draw_circle(p, r - 7.0, Color(inside, alpha), true, -1.0, true)
	# Un filo di luce in alto: il bottone è bombato, non un disco di carta.
	draw_arc(p, r - 12.0, PI * 1.15, PI * 1.85, 20, Color(1.0, 1.0, 1.0, (0.32 if open else 0.12) * alpha), 5.0, true)
	if not open:
		_icon(&"ui_lock", p, 44.0, Color(UiStyle.DIM, alpha))
		return
	UiStyle.text(self, UiStyle.BOLD, p + Vector2(0.0, 19.0) * _grow, str(Sorties.number(id)), int(54 * _grow), Color(UiStyle.CREAM, alpha), HORIZONTAL_ALIGNMENT_CENTER, 0)
	if stars > 0 and alpha > 0.5:
		StarRow.paint(self, p + Vector2(0.0, r + 12.0), stars, 32.0 * _grow)


## Il pilota che porta il suo aereo vincendo questo volo, &"" se nessuno o se è già in squadra.
func prize(id: int) -> StringName:
	var who := Garage.unlocked_by(Sorties.number(id)) if not DuoBook.has(id) else &""
	return &"" if who == &"" or Profile.can_fly(who) else who


## Il premio di un quadro, dalla parte opposta al nome: il ritratto del pilota in una cornice d'ottone.
func _draw_prize(i: int, page: int, alpha: float) -> void:
	var who := prize(pages[page][i])
	if who == &"":
		return
	var p := _along(i, page)
	var box := Vector2(132.0, 99.0) * _grow
	var side := -_side(i, pages[page].size())
	var at := p + Vector2(side * (_radius(pages[page][i]) + 26.0 * _grow + box.x / 2.0), -96.0 * _grow)
	at.x = clampf(at.x, box.x / 2.0 + 16.0, size.x - box.x / 2.0 - 16.0)
	var r := Rect2(at - box / 2.0, box)
	draw_line(p, r.get_center(), Color(UiStyle.BRASS, alpha), 6.0)
	draw_rect(Rect2(r.position + Vector2(4.0, 9.0), box).grow(6.0), Color(UiStyle.NAVY, 0.5 * alpha))
	draw_rect(r.grow(6.0), Color(UiStyle.BRASS, alpha))
	draw_rect(r.grow(2.0), Color(UiStyle.NAVY, alpha))
	if not _faces.has(who):
		_faces[who] = load(PilotCell.FACE % who)
	draw_texture_rect(_faces[who], r, false, Color(1.0, 1.0, 1.0, alpha))
	UiStyle.shade(self, Rect2(r.position + Vector2(0.0, box.y * 0.5), Vector2(box.x, box.y * 0.5)), Color(UiStyle.NAVY, 0.0), Color(UiStyle.NAVY, 0.9 * alpha))
	UiStyle.text(self, UiStyle.BOLD, Vector2(at.x, r.end.y - 9.0 * _grow), "NEW PLANE", int(23 * _grow), Color(UiStyle.YELLOW, alpha), HORIZONTAL_ALIGNMENT_CENTER, 6)


func _icon(id: StringName, at: Vector2, side: float, color: Color) -> void:
	draw_texture_rect(UiStyle.icon(id), Rect2(at - Vector2(side, side) / 2.0, Vector2(side, side)), false, color)


func _aircraft() -> void:
	if _plane == null:
		return
	if turns == DUO_TURNS:      # l'amico viene dietro sulla stessa rotta
		_wing(_plane_at - 0.24, Duo.MATE, 96.0)
	_wing(_plane_at, Color.WHITE, 112.0)


func _wing(along: float, paint: Color, wide: float) -> void:
	var at := _along(along, _page) + Vector2(0.0, sin(_t * 1.6 + along) * 3.0)
	var dir := _along(along + 0.05, _page) - _along(along - 0.05, _page)
	var turn := dir.angle() + PI / 2.0 + (1.0 - _facing) * PI / 2.0
	var fw := _plane.texture.get_width() / float(_plane.frames)
	var src := Rect2(_plane.level * fw, 0, fw, _plane.texture.get_height())
	var s := src.size * (wide * _grow / fw)
	draw_set_transform(at + Vector2(12, 22), turn)
	draw_texture_rect_region(_plane.texture, Rect2(-s / 2.0, s), src, Color(0, 0, 0, 0.3))
	draw_set_transform(at, turn)
	draw_texture_rect_region(_plane.texture, Rect2(-s / 2.0, s), src, paint)
	draw_set_transform(Vector2.ZERO)
