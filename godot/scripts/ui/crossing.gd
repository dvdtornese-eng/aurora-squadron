class_name Crossing
extends Control
## Lo sfondo in movimento delle scene fra un luogo e l'altro: l'aereo del giocatore visto di fianco, i compagni dietro, e sotto la terra
## vera del luogo stesa in prospettiva (`shaders/ui/crossing.gdshader`). Tutto si disegna da immagini che il gioco ha già.

## Che cosa può succedere intorno (`see` nei copioni di `SceneBook`).
const SIGHTS: Array[StringName] = [&"smoke", &"petals", &"embers", &"guns", &"flash", &"spores", &"snow", &"storm", &"eyes", &"lights", &"stars",
		&"squadron"]
## Carte dei luoghi che non sono una terra da sorvolare, e la Luna, dove il cielo è nero e in alto c'è la Terra.
const SPACE := 15
const MOON := 14
## Le carte già scure: di notte non si scuriscono ancora.
const DARK: Array[int] = [9, 11, 22, 25]
const MAP := "res://assets/ui/saga/place_%02d.webp"
## Cielo in alto, orizzonte, luce sulla terra, sole, dov'è (in frazioni dello schermo) e quanto è grande, stelle, nuvole.
const LIGHTS: Dictionary[StringName, Dictionary] = {
	&"dawn": {"zenith": Color("3f6fa8"), "rim": Color("f6c3a4"), "tint": Color(0.98, 0.84, 0.80), "sun": Color("ffdba0"), "at": Vector2(0.80, 0.90), "size": 0.034,
			"stars": 0.12, "cloud": Color(1.0, 0.86, 0.80)},
	&"day": {"zenith": Color("2467b3"), "rim": Color("cfe8f2"), "tint": Color(1.06, 1.04, 0.98), "sun": Color("fff3cf"), "at": Vector2(0.84, 0.30), "size": 0.026,
			"stars": 0.0, "cloud": Color.WHITE},
	&"dusk": {"zenith": Color("3b2f68"), "rim": Color("f28f4e"), "tint": Color(0.92, 0.64, 0.54), "sun": Color("ffb35c"), "at": Vector2(0.74, 0.93), "size": 0.050,
			"stars": 0.25, "cloud": Color(0.98, 0.64, 0.52)},
	&"night": {"zenith": Color("050b1e"), "rim": Color("23406e"), "tint": Color(0.60, 0.70, 0.98), "sun": Color("dbe8ff"), "at": Vector2(0.80, 0.34), "size": 0.030,
			"stars": 1.0, "cloud": Color(0.26, 0.33, 0.52)},
	&"storm": {"zenith": Color("2b3440"), "rim": Color("7f8d99"), "tint": Color(0.60, 0.66, 0.74), "sun": Color("9aa7b2"), "at": Vector2(0.7, 0.4), "size": -1.0,
			"stars": 0.0, "cloud": Color(0.40, 0.44, 0.50)},
}
## L'aria di certi luoghi ha un colore suo, dopo il Lampo: quanto ne prende il cielo è nell'alfa.
const AIR: Dictionary[int, Color] = {
	4: Color(0.44, 0.78, 0.26, 0.45), 5: Color(0.45, 0.30, 0.62, 0.35), 6: Color(0.62, 0.28, 0.52, 0.40), 7: Color(0.86, 0.56, 0.30, 0.35),
	9: Color(0.72, 0.16, 0.08, 0.40), 10: Color(0.50, 0.24, 0.70, 0.45), 11: Color(0.36, 0.12, 0.62, 0.50), 12: Color(0.80, 0.22, 0.06, 0.45),
}
## Le inquadrature, una dopo l'altra: orizzonte, larghezza dell'aereo (in schermi e in altezze libere, vince la più piccola), dov'è,
## quota della telecamera, grandezza dei compagni rispetto a lui e dove sta il primo.
const SHOTS: Array[Dictionary] = [
	{"horizon": 0.44, "wide": Vector2(0.86, 0.95), "at": Vector2(0.47, 0.56), "height": 0.62, "mates": 0.46, "mate": Vector2(0.76, 0.24)},
	# Dall'alto: si vede bene il luogo.
	{"horizon": 0.26, "wide": Vector2(0.70, 0.72), "at": Vector2(0.42, 0.62), "height": 0.80, "mates": 0.46, "mate": Vector2(0.76, 0.32)},
	# In coppia: il compagno è quasi grande come lui.
	{"horizon": 0.50, "wide": Vector2(0.62, 0.66), "at": Vector2(0.34, 0.70), "height": 0.56, "mates": 0.86, "mate": Vector2(0.66, 0.36)},
]
## Quanto si avvicina il compagno che sta parlando.
const CLOSER := 1.22
## Le nuvole: a che altezza dello schermo (0 l'orizzonte, 1 in cima), larghezza in altezze di schermo, velocità, opacità, quale disegno.
const FAR_CLOUDS: Array = [[0.06, 0.55, 0.012, 0.75, 0], [0.16, 0.8, 0.018, 0.7, 1], [0.10, 0.5, 0.014, 0.6, 2], [0.42, 1.0, 0.028, 0.65, 0], [0.70, 1.3, 0.04, 0.5, 1]]
## Veli di nube in primo piano, che dicono la velocità: altezza sullo schermo, larghezza, spessore, velocità, opacità.
const VEILS: Array = [[0.09, 1.5, 0.10, 1.1, 0.20], [0.60, 1.9, 0.07, 1.5, 0.16], [0.80, 2.4, 0.16, 1.9, 0.26], [0.95, 1.7, 0.12, 2.3, 0.22]]
const CUT_OUT := 0.22
const CUT_IN := 0.45
const FLASH_TIME := 2.6

## Aereo del giocatore e dei piloti che parlano.
var hero: StringName = &"wildcat"
var guests: Array[StringName] = []
## Quanto schermo in basso è coperto dalle parole, da 0 a 1: aerei e orizzonte stanno sopra.
var covered := 0.32

var _place := 1
var _light: StringName = &"day"
var _sight: StringName
var _shot := -1
var _t := 0.0
## Da quanto si vede ciò che succede.
var _seen := 0.0
var _ground := ColorRect.new()
var _paint := ShaderMaterial.new()
var _far := Control.new()
var _near := Control.new()
var _loom: TextureRect
var _hero: FlightView
var _wings: Array[FlightView] = []
var _veil := ColorRect.new()
var _cut: Tween
var _cutting := false
var _coming: StringName
var _clouds: Array[Texture2D] = []
var _fleet: Array[Texture2D] = []

static var _dot: Texture2D


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	if _dot == null:
		_dot = _make_dot()
	for c in "abc":
		_clouds.append(load("res://assets/ui/art/cloud_%s.webp" % c))
	_paint.shader = preload("res://shaders/ui/crossing.gdshader")
	_paint.set_shader_parameter(&"fine", 0.0 if Settings.auto_level > 0 or Settings.quality == Settings.Quality.LOW else 1.0)
	_ground.material = _paint
	_veil.color = Color.BLACK
	for c: Control in [_ground, _far, _near, _veil]:
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(c)
		c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_far.draw.connect(_draw_far)
	_near.draw.connect(_draw_near)
	resized.connect(_arrange)


# ================= stacchi =================

## Uno stacco: dal nero compare un altro luogo, con un'altra inquadratura.
func cut_to(place: int, light: StringName) -> void:
	if _cut != null:
		_cut.kill()
	_cut = create_tween()
	_cutting = true
	_coming = &""
	if _hero != null and not Settings.reduced_motion:
		_cut.tween_property(_veil, ^"color:a", 1.0, CUT_OUT)
	_cut.tween_callback(_change.bind(place, light))
	_cut.tween_property(_veil, ^"color:a", 0.0, CUT_IN)


## Che cosa succede intorno: se uno stacco sta ancora diventando nero, entra con lui.
func see_next(sight: StringName) -> void:
	if _cutting:
		_coming = sight
	else:
		see(sight)


## Tutto nero e fermo lì: una scritta sola, oppure la scena è finita.
func go_dark() -> void:
	if _cut != null:
		_cut.kill()
	_cut = create_tween()
	_cut.tween_property(_veil, ^"color:a", 1.0, CUT_OUT)


func see(sight: StringName) -> void:
	_sight = sight
	_seen = 0.0
	if sight == &"squadron" and _fleet.is_empty():
		for id in Campaign.PILOT_IDS:
			_fleet.append(load(FlightView.SMALL % Campaign.pilot(id).sprite))
	for w in _wings:      # con lo stormo ci sono già tutti
		w.visible = sight != &"squadron"
	if _loom != null:
		_loom.queue_free()
		_loom = null
	if sight == &"eyes":
		_loom = TextureRect.new()
		_loom.texture = Speaker.face(&"shadow")
		_loom.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_loom.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_loom.material = ShaderMaterial.new()
		(_loom.material as ShaderMaterial).shader = preload("res://shaders/ui/loom.gdshader")
		add_child(_loom)
		move_child(_loom, _far.get_index() + 1)
	_arrange()


func _change(place: int, light: StringName) -> void:
	_shot = place + 1 if _shot < 0 else _shot + 1
	_t += 11.3      # altre nuvole
	_place = place
	_light = light
	_cutting = false
	for w in _wings:
		w.queue_free()
	_wings.clear()
	if _hero != null:
		_hero.queue_free()
	for id in guests:
		var w := FlightView.create(Campaign.pilot(id).sprite, true)
		w.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		_wings.append(w)
		add_child(w)
		move_child(w, _near.get_index())
	_hero = FlightView.create(hero)
	add_child(_hero)
	move_child(_hero, _near.get_index())
	_dress()
	see(_coming)


func _dress() -> void:
	var l := LIGHTS[_light]
	var air: Color = AIR.get(_place, Color.TRANSPARENT)
	var zenith: Color = (l.zenith as Color).lerp(Color(air, 1.0) * 0.45, air.a)
	var rim: Color = (l.rim as Color).lerp(Color(air, 1.0) * (0.55 if _light == &"night" else 1.0), air.a)
	var tint: Color = l.tint
	var stars: float = l.stars
	if _place == MOON:
		zenith = Color.BLACK
		rim = Color(0.05, 0.06, 0.09)
		stars = 1.0
	var map: Texture2D = load(MAP % (_place if ResourceLoader.exists(MAP % _place) else 1))
	# Le carte dei luoghi notturni sono già scure.
	if _light == &"night" and _place in DARK:
		tint = Color(0.80, 0.92, 1.12)
	_paint.set_shader_parameter(&"ground", map)
	_paint.set_shader_parameter(&"ground_size", map.get_size())
	_paint.set_shader_parameter(&"space", 1.0 if _place == SPACE else 0.0)
	_paint.set_shader_parameter(&"zenith", zenith)
	_paint.set_shader_parameter(&"rim", rim)
	_paint.set_shader_parameter(&"tint", Vector3(tint.r, tint.g, tint.b))
	_paint.set_shader_parameter(&"sun_color", l.sun)
	_paint.set_shader_parameter(&"stars", stars)
	_paint.set_shader_parameter(&"haze", 0.25 if _place == MOON else 1.0)
	for w in _wings:
		w.modulate = Color.WHITE.lerp(Color(tint.r, tint.g, tint.b), 0.7).lerp(rim, 0.12)
	_hero.modulate = Color.WHITE.lerp(Color(tint.r, tint.g, tint.b), 0.55)


# ================= misure =================

## Schermo largo.
func _wide() -> bool:
	return size.x > size.y * 1.05


func _frame() -> Dictionary:
	var i := posmod(_shot, SHOTS.size())
	return SHOTS[0 if i == 2 and _wings.is_empty() else i]


func _horizon() -> float:
	return _frame().horizon * (1.0 - covered) / 0.68


func _arrange() -> void:
	if size.x < 1.0 or _hero == null:
		return
	var free := size.y * (1.0 - covered)
	var f := _frame()
	var w := minf(size.x * f.wide.x, free * f.wide.y)
	_put(_hero, Vector2(size.x, free) * f.at, w)
	# I compagni stanno più lontano, sopra e davanti: prima dell'aereo del giocatore, mai sotto le parole.
	var side := 0.80 if _wide() else 0.76
	var spots: Array[Vector2] = [f.mate + Vector2(side - 0.76, 0), Vector2(1.0 - side - (0.05 if _wide() else 0.0), 0.24), Vector2(0.62, 0.12)]
	for i in _wings.size():
		_put(_wings[i], Vector2(size.x, free) * spots[i % spots.size()], w * (f.mates - 0.07 * i))
	if _loom != null:
		var s := minf(size.x * 1.05, free * 0.80)
		_loom.size = Vector2(s, s)
		_loom.position = Vector2(size.x * 0.44 - s / 2.0, free * 0.24 - s * 0.36)
	var l := LIGHTS[_light]
	var h := _horizon()
	_paint.set_shader_parameter(&"aspect", size.x / size.y)
	_paint.set_shader_parameter(&"pixels", size.y)
	_paint.set_shader_parameter(&"horizon", h)
	_paint.set_shader_parameter(&"height", _frame().height * (0.52 if _wide() else 1.0))
	var at: Vector2 = l.at
	var r: float = l.size
	_paint.set_shader_parameter(&"sun", Vector3(at.x * size.x / size.y, at.y * h, r if _place != MOON else 0.022))
	_paint.set_shader_parameter(&"earth", Vector3(0.30 * size.x / size.y, 0.52 * h + 0.02, 0.085) if _place == MOON else Vector3.ZERO)
	_far.queue_redraw()
	_near.queue_redraw()


## Chi parla si avvicina, gli altri tornano al loro posto.
func look_at_plane(who: StringName) -> void:
	for i in _wings.size():
		var to := Vector2.ONE * (CLOSER if guests[i] == who else 1.0)
		_wings[i].pivot_offset = _wings[i].size / 2.0
		if Settings.reduced_motion:
			_wings[i].scale = Vector2.ONE
		elif _wings[i].scale != to:
			_wings[i].create_tween().tween_property(_wings[i], ^"scale", to, 1.1).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func _put(v: Control, mid: Vector2, w: float) -> void:
	v.size = Vector2(w, w * 0.62)
	v.position = mid - v.size / 2.0


# ================= movimento =================

func _process(delta: float) -> void:
	_seen += delta
	if not Settings.reduced_motion:
		_t += delta
	_paint.set_shader_parameter(&"travel", _t * 0.16 + _shot * 0.37)
	if _loom != null:
		var k := smoothstep(0.3, 2.4, _seen)
		(_loom.material as ShaderMaterial).set_shader_parameter(&"shown", k * (0.9 + 0.1 * sin(_seen * 1.7)))
	_far.queue_redraw()
	_near.queue_redraw()


func _draw_far() -> void:
	var h := size.y * _horizon()
	if _place != SPACE and _place != MOON:
		for c: Array in FAR_CLOUDS:
			_cloud(_far, c, h - c[0] * h)
	match _sight:
		&"smoke": _smoke(h)
		&"guns": _guns(h)
		&"flash": _blast(h)
		&"lights": _ships(h)
		&"storm": _lightning(h)
		&"squadron": _squadron()


func _draw_near() -> void:
	if _place != SPACE and _place != MOON:
		for i in VEILS.size():
			var v: Array = VEILS[i]
			var s := Vector2(v[1], v[2]) * size.y
			var road := (size.x + s.x) * 1.6
			var x := road - fposmod(_t * v[3] * size.y + road * _dice(i, 4), road) - s.x
			_near.draw_texture_rect(_dot, Rect2(Vector2(x, size.y * v[0] - s.y / 2.0), s), false, Color(_cloud_tint().lightened(0.2), v[4]))
	match _sight:
		&"petals": _drift(34, Color(1.0, 0.72, 0.80), Vector2(-0.22, 0.07), 0.010)
		&"embers": _drift(46, Color(1.0, 0.52, 0.16), Vector2(-0.16, -0.14), 0.006)
		&"spores": _drift(40, Color(0.66, 1.0, 0.42), Vector2(-0.10, -0.035), 0.009)
		&"snow": _drift(80, Color(0.95, 0.98, 1.0), Vector2(-0.50, 0.20), 0.007)
		&"storm": _rain()
		&"stars": _drift(26, Color(0.80, 0.90, 1.0), Vector2(-0.9, 0.0), 0.004)
		&"flash": _glare()


func _cloud(on: Control, c: Array, y: float) -> void:
	var tex := _clouds[c[4]]
	var w: float = c[1] * size.y
	var ts := Vector2(w, w * 0.5)
	var road := size.x + w
	var x := road - fposmod(_t * c[2] * size.y + hash(c[4] * 7 + int(c[1] * 100.0)) % 1000 * 0.001 * road, road) - w
	on.draw_texture_rect(tex, Rect2(Vector2(x, y - ts.y / 2.0), ts), false, Color(_cloud_tint(), c[3]))


func _cloud_tint() -> Color:
	var tint: Color = LIGHTS[_light].cloud
	return tint.lerp(Color(AIR[_place], 1.0), AIR[_place].a * 0.7) if AIR.has(_place) else tint


## Un numero fra 0 e 1, sempre uguale per la stessa coppia.
func _dice(i: int, salt: int) -> float:
	return fposmod(sin(i * 127.1 + salt * 311.7) * 43758.547, 1.0)


func _spot(on: Control, at: Vector2, r: float, tint: Color) -> void:
	on.draw_texture_rect(_dot, Rect2(at - Vector2(r, r), Vector2(r, r) * 2.0), false, tint)


# ================= ciò che succede =================

## Fiocchi, petali, braci: quanti, colore, velocità e raggio in altezze di schermo. I più grossi sono vicini e corrono di più.
func _drift(many: int, tint: Color, speed: Vector2, r: float) -> void:
	for i in many:
		var close := 0.45 + 1.1 * _dice(i, 1) * _dice(i, 2)
		var at := Vector2(_dice(i, 3), _dice(i, 4)) * Vector2(size.x / size.y + 0.2, 1.1) + speed * close * _t
		at.y += 0.012 * sin(_t * (0.8 + _dice(i, 5)) + i)
		at = Vector2(fposmod(at.x, size.x / size.y + 0.2) - 0.1, fposmod(at.y, 1.1) - 0.05) * size.y
		var rr := r * close * size.y
		_spot(_near, at, rr * 1.9, Color(tint, 0.28))
		_spot(_near, at, rr, Color(tint.lightened(0.35), 0.95))


func _rain() -> void:
	var pts := PackedVector2Array()
	for i in 90:
		var close := 0.5 + _dice(i, 1)
		var at := Vector2(_dice(i, 3), _dice(i, 4)) * Vector2(size.x / size.y + 0.3, 1.2) + Vector2(-0.9, 2.4) * close * _t
		at = Vector2(fposmod(at.x, size.x / size.y + 0.3) - 0.1, fposmod(at.y, 1.2) - 0.1) * size.y
		pts.append_array([at, at + Vector2(-0.016, 0.043) * close * size.y])
	_near.draw_multiline(pts, Color(0.85, 0.92, 1.0, 0.32), 2.5)


## Colonne di fumo all'orizzonte, con il fuoco alla base.
func _smoke(h: float) -> void:
	for n in 3:
		var foot := Vector2(size.x * (0.16 + 0.34 * n) - _t * 4.0, h + size.y * (0.012 + 0.016 * _dice(n, 2)))
		var k := size.y * (0.10 + 0.05 * _dice(n, 9))
		_spot(_far, foot, k * 0.34, Color(1.0, 0.55, 0.2, 0.5 + 0.15 * sin(_t * 9.0 + n * 2.0)))
		for i in 24:
			var up := fposmod(i / 24.0 + _t * 0.05, 1.0)
			var at := foot + Vector2(-0.9 * up * up * k * 1.6 + sin(up * 9.0 + n * 3.0 + _t * 0.3) * k * 0.10, -up * k * 2.0)
			_spot(_far, at, k * (0.10 + 0.32 * up), Color(0.13, 0.12, 0.13, 0.80 * (1.0 - up) * minf(1.0, up * 9.0)))


## Il fuoco della contraerea: traccianti che salgono dall'orizzonte e scoppi nel cielo.
func _guns(h: float) -> void:
	_smoke(h)
	for i in 14:
		var life := fposmod(_t * (0.35 + 0.2 * _dice(i, 1)) + _dice(i, 2), 1.0)
		var turn := floori(_t * (0.35 + 0.2 * _dice(i, 1)) + _dice(i, 2))
		var from := Vector2(size.x * _dice(i, 3 + turn), h + size.y * 0.01)
		var to := from + Vector2((_dice(i, 5 + turn) - 0.5) * 0.5, -0.12 - 0.26 * _dice(i, 6 + turn)) * size.y
		if life < 0.45:
			var k := life / 0.45
			_far.draw_line(from.lerp(to, maxf(0.0, k - 0.16)), from.lerp(to, k), Color(1.0, 0.78, 0.40, 0.95), 4.0, true)
		else:
			var k := (life - 0.45) / 0.55
			var r := size.y * (0.012 + 0.022 * sqrt(k))
			_spot(_far, to, r * 1.6, Color(0.16, 0.15, 0.17, 0.75 * (1.0 - k)))
			_spot(_far, to, r * 1.7 * (1.0 - k), Color(1.0, 0.72, 0.35, maxf(0.0, 1.0 - k * 2.6)))


## La bomba: una cupola di luce che cresce e diventa un fungo di nube.
func _blast(h: float) -> void:
	var at := Vector2(size.x * 0.24, h + size.y * 0.02)
	var k := 1.0 - exp(-_seen * 0.55)
	var r := size.y * (0.07 + 0.075 * k)
	var heat := exp(-_seen * 0.22)
	_spot(_far, at, r * 3.4, Color(1.0, 0.86, 0.62, 0.65 * heat))
	for i in 12:
		var up := i / 11.0
		_spot(_far, at + Vector2(sin(i * 2.1 + _t * 0.2) * r * 0.10, -up * r * 1.5), r * 0.36, Color(0.95, 0.72, 0.56).lerp(Color(0.42, 0.36, 0.42), k * 0.7))
	for i in 18:
		var a := TAU * i / 18.0
		var ring := Vector2(cos(a) * 1.0, sin(a) * 0.42) * r * (0.62 + 0.08 * sin(_t * 0.5 + i * 1.7))
		var lit := 0.5 - 0.5 * sin(a)
		_spot(_far, at + Vector2(0, -r * 1.62) + ring, r * 0.46, Color(0.40, 0.27, 0.36).lerp(Color(1.0, 0.80, 0.58), clampf(lit * 0.8 + heat * 0.15, 0.0, 1.0)))
	_spot(_far, at + Vector2(0, -r * 1.66), r * 0.7, Color(1.0, 0.86, 0.62, 0.7 * heat))


func _glare() -> void:
	if not Settings.reduced_flashes and _seen < FLASH_TIME:
		_near.draw_rect(Rect2(Vector2.ZERO, size), Color(1.0, 0.98, 0.94, pow(1.0 - _seen / FLASH_TIME, 1.6)))


## Navi che nessuno conosce, ferme sopra l'orizzonte con il loro fascio di luce.
func _ships(h: float) -> void:
	for n in 5:
		var near := 0.5 + 0.5 * _dice(n, 3)
		var come := 1.0 - exp(-maxf(0.0, _seen - n * 0.35) * 1.4)
		var at := Vector2(size.x * (0.10 + 0.20 * n) + sin(_t * 0.4 + n) * 12.0, h * (0.30 + 0.38 * _dice(n, 7)) - (1.0 - come) * h)
		var r := size.y * 0.052 * near
		var foot := h + size.y * 0.02 * near
		# Il fascio è fatto di spicchi uno dentro l'altro: al centro è più chiaro, i bordi si perdono.
		var lit := Color(0.62, 1.0, 0.86, 0.075 * come)
		for i in 7:
			var k := (i + 1) / 7.0
			var beam := PackedVector2Array([at + Vector2(-r * 0.26 * k, r * 0.12), at + Vector2(r * 0.26 * k, r * 0.12), Vector2(at.x + r * 1.05 * k, foot), Vector2(at.x - r * 1.05 * k, foot)])
			_far.draw_polygon(beam, PackedColorArray([lit, lit, Color(lit, 0.0), Color(lit, 0.0)]))
		_spot(_far, Vector2(at.x, foot), r * 0.9, Color(0.62, 1.0, 0.86, 0.35 * come))
		# Il disco: pancia scura, orlo chiaro, cupola, lampade che girano.
		_ellipse(at, Vector2(r, r * 0.24), Color(0.12, 0.13, 0.22))
		_ellipse(at - Vector2(0, r * 0.05), Vector2(r * 0.98, r * 0.17), Color(0.44, 0.50, 0.64))
		_ellipse(at - Vector2(0, r * 0.13), Vector2(r * 0.42, r * 0.24), Color(0.40, 0.86, 0.82))
		_ellipse(at - Vector2(r * 0.12, r * 0.22), Vector2(r * 0.14, r * 0.08), Color(0.90, 1.0, 1.0, 0.8))
		for i in 7:
			var a := TAU * i / 7.0 + _t * 1.3
			if sin(a) > -0.2:
				_spot(_far, at + Vector2(cos(a) * r * 0.82, sin(a) * r * 0.13), r * 0.13, Color(1.0, 0.86, 0.5))


func _ellipse(at: Vector2, r: Vector2, tint: Color) -> void:
	var pts := PackedVector2Array()
	var tints := PackedColorArray()
	for i in 24:
		var a := TAU * i / 24.0
		pts.append(at + Vector2(cos(a), sin(a)) * r)
		tints.append(tint.lightened(0.18) if sin(a) < 0.0 else tint.darkened(0.25))
	_far.draw_polygon(pts, tints)


func _lightning(h: float) -> void:
	var beat := fposmod(_t, 3.4)
	if beat > 0.28 or Settings.reduced_flashes:
		return
	var turn := floori(_t / 3.4)
	var at := Vector2(size.x * (0.2 + 0.6 * _dice(turn, 1)), -10.0)
	var pts := PackedVector2Array([at])
	for i in 9:
		at += Vector2((_dice(i, turn) - 0.5) * size.y * 0.09, h / 8.6)
		pts.append(at)
	var k := 1.0 - beat / 0.28
	_far.draw_rect(Rect2(0, 0, size.x, size.y), Color(0.80, 0.88, 1.0, 0.20 * k))
	_far.draw_polyline(pts, Color(0.75, 0.86, 1.0, 0.35 * k), 16.0, true)
	_far.draw_polyline(pts, Color(1.0, 1.0, 1.0, k), 5.0, true)


## Tutti e quindici, a punta di freccia, che entrano uno dopo l'altro.
func _squadron() -> void:
	var free := size.y * (1.0 - covered)
	var w := minf(size.x * 0.25, free * 0.24)
	var tint := _hero.modulate.lerp(LIGHTS[_light].rim, 0.15)
	for i in range(_fleet.size() - 1, -1, -1):
		var line := (i + 1) / 2
		var side := -1.0 if i % 2 == 0 else 1.0
		var far := 1.0 - 0.055 * line
		var at := Vector2(size.x * (0.90 - 0.112 * line), free * (0.25 + side * 0.024 * line + 0.004 * line))
		var late := 1.0 if Settings.reduced_motion else 1.0 - exp(-maxf(0.0, _seen - 0.12 * i) * 1.5)
		at.x -= (1.0 - late) * size.x * 1.2
		at += Vector2(sin(_t * 0.6 + i), cos(_t * 0.8 + i * 2.0)) * 5.0
		var s := Vector2(w, w * _fleet[i].get_height() / _fleet[i].get_width()) * far
		_far.draw_texture_rect(_fleet[i], Rect2(at - s / 2.0, s), false, tint)


static func _make_dot() -> Texture2D:
	var g := Gradient.new()
	g.set_color(0, Color.WHITE)
	g.set_color(1, Color(1, 1, 1, 0))
	g.add_point(0.35, Color(1, 1, 1, 0.72))
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	return t
