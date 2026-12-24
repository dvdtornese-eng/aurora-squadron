class_name BarsLayer
extends Node2D
## Vita dei bersagli robusti (una linea sottile, solo dopo il primo colpo) e di ogni parte dei boss (sempre, finché è intera).
## Sotto l'aereo, nel colore del pilota, la carica della sua abilità, quando ne ha una che si ricarica.
## Attorno alla gabbia dei prigionieri, il cerchio del tempo che passa mentre l'aereo resta vicino.
## Con un'arma raccolta in mano, sotto l'aereo c'è anche il tempo che le resta.
## In missione gli alleati hanno sempre la loro, azzurra, e chi sta per colpirli è chiuso in una cornice rossa.

const FRIEND := Color("6fd3ff")
const THREAT := Color("ff4a3a")
const HOPE := Color("8dffb0")
## Raggio del cerchio e altezza della scritta sopra la gabbia.
const DIAL := 27.0
const ACE_RING := 30.0

var sim: Sim
## Fin dove arriva, in punti dello schermo, la barra del boss: lì sopra le linee si confonderebbero con quella. Lo dice l'HUD.
var strip_end := func() -> float: return 0.0
var _screen: Transform2D
var _end := 0.0
## Tutte le barre, le cornici e i cerchi in un disegno solo; le scritte vengono dopo, sopra a tutto.
var _shapes := Shapes.new()
var _words: Array[Array] = []


func _draw() -> void:
	if sim == null:
		return
	_screen = get_global_transform_with_canvas()
	_end = strip_end.call()
	for list: Array[Enemy] in [sim.air, sim.ground]:
		for e in list:
			if e.ace:
				_ace(e)
				continue
			if e.max_hp >= 6.0 and e.hp < e.max_hp and not e.under and (e.kind != Enemy.Kind.ZOMBIE or e.heavy):
				_bar(Vector2(e.x, e.y - e.r - 9.0), minf(44.0, e.r * 2.0), e.hp / e.max_hp)
			if e.kind == Enemy.Kind.TORPEDO or e.payload > 0 and e.prey != null:
				_brackets(Vector2(e.x, e.y), e.r + 6.0)
	if sim.mission != null and sim.mission.state == Mission.State.RUNNING:
		for a in sim.mission.allies:
			if not a.dead:
				_bar(Vector2(a.x, a.y - a.half.y - 8.0), 34.0, a.hp / a.max_hp, Color.WHITE if a.hit_t < 0.15 else FRIEND)
	if sim.rescue != null:
		for c in sim.rescue.captives:
			_cage(c)
	var charge := Perks.charge(sim)
	if charge >= 0.0:
		_bar(Vector2(sim.player.x, sim.player.y + 31.0), 26.0, charge, Color(sim.pilot.accent, 1.0 if charge < 1.0 else 0.55))
	# Sotto l'aereo del secondo giocatore: chi è, e quante vite gli restano.
	if Wingman.flying(sim) and sim.duo == null:
		_bar(Vector2(sim.mate.x, sim.mate.y + 31.0), 24.0, float(sim.mate_lives) / Wingman.LIVES, Color("ffb86b"))
		_write(Vector2(sim.mate.x, sim.mate.y + 42.0), "P2", 30, Color("ffb86b"), 10)
		if sim.mate_shield > 0.0:
			_shapes.arc(Vector2(sim.mate.x, sim.mate.y), 30.0, 0.0, TAU, 32, Color(0.5, 0.86, 1.0, 0.8), 2.2)
	if sim.weapon != &"" and sim.playing:
		var armed := sim.weapon_plane()
		# Sotto il secondo aereo ci sono già la sua barra e «P2».
		_weapon_time(Vector2(armed.x, armed.y + (52.0 if armed == sim.mate else 39.0 if charge >= 0.0 else 33.0)))
	var b := sim.boss
	if b != null and b.phase == Boss.Phase.FIGHT:
		for p in b.parts:
			if p.alive:
				_part_bar(Vector2(p.x, p.y + p.r * 0.85), clampf(p.r * 1.8, 22.0, 42.0), p.hp / p.max_hp, p.flash > 0.0)
	_shapes.flush(self)
	for w in _words:
		draw_set_transform(w[0], 0.0, Vector2.ONE / 3.0)
		UiStyle.text(self, UiStyle.BOLD, Vector2.ZERO, w[1], w[2], w[3], HORIZONTAL_ALIGNMENT_CENTER, w[4])
	draw_set_transform(Vector2.ZERO)
	_words.clear()


func _write(at: Vector2, words: String, body: int, color: Color, outline: int) -> void:
	_words.append([at, words, body, color, outline])


## Quanto resta dell'arma raccolta: la sua lettera e una barra del suo colore sotto l'aereo. Agli ultimi secondi lampeggia.
func _weapon_time(at: Vector2) -> void:
	var color: Color = Arsenal.COLORS[sim.weapon]
	var k := clampf(sim.weapon_t / sim.weapon_time, 0.0, 1.0)
	var show := 1.0
	if sim.weapon_t < 2.5 and not Settings.reduced_flashes:
		show = 0.4 + 0.6 * absf(sin(sim.weapon_t * 8.0))
	var box := Rect2(at + Vector2(-17.0, -2.2), Vector2(40.0, 4.4))
	_shapes.rect(box.grow(1.1), Color(0.02, 0.04, 0.06, 0.72 * show))
	_shapes.rect(Rect2(box.position, Vector2(box.size.x * k, box.size.y)), Color(color, show))
	_shapes.rect(Rect2(box.position, Vector2(box.size.x * k, 1.3)), Color(color.lerp(Color.WHITE, 0.6), show))
	var badge := at + Vector2(-23.0, 0.0)
	_shapes.disc(badge, 6.4, Color(0.02, 0.04, 0.06, 0.82 * show), 20)
	_shapes.arc(badge, 6.4, 0.0, TAU, 24, Color(color, show), 1.3)
	_write(badge + Vector2(0.0, 3.2), Arsenal.LETTERS[sim.weapon], 28, Color(Color.WHITE, show), 6)


## «HELP!» sopra la gabbia; avvicinandosi si apre il cerchio e si riempie in senso orario.
func _cage(c: Captive) -> void:
	if c.freed or not c.seen:
		return
	var at := Vector2(c.x, c.y)
	if c.charge <= 0.0:
		_write(at + Vector2(0.0, -DIAL - sin(c.t * 4.0) * 2.0), "HELP!", 40, Color("ffe27a"), 12)
		return
	_shapes.arc(at, DIAL, 0.0, TAU, 48, Color(0.02, 0.04, 0.06, 0.7), 6.5)
	_shapes.arc(at, DIAL, -PI / 2.0, -PI / 2.0 + TAU * c.charge, 48, HOPE if c.near else Color(HOPE, 0.55), 4.0)


## L'asso ha il suo nome e la vita in cerchio attorno; nell'arco di fuori, il tempo prima che se ne vada.
func _ace(e: Enemy) -> void:
	if e.dead or e.y < -20.0:
		return
	var at := Vector2(e.x, e.y)
	_shapes.arc(at, ACE_RING, 0.0, TAU, 56, Color(0.02, 0.04, 0.06, 0.6), 5.0)
	_shapes.arc(at, ACE_RING, -PI / 2.0, -PI / 2.0 + TAU * clampf(e.hp / e.max_hp, 0.0, 1.0), 56, THREAT.lerp(Color("ffd36b"), e.hp / e.max_hp), 3.0)
	if e.stay < 1e6:
		_shapes.arc(at, ACE_RING + 5.0, -PI / 2.0, -PI / 2.0 + TAU * clampf(1.0 - e.t / e.stay, 0.0, 1.0), 56, Color(1.0, 1.0, 1.0, 0.45), 1.2)
	_write(at + Vector2(0.0, -ACE_RING - 11.0), sim.sortie.ace_name(e) if sim.sortie != null else "ACE", 34, Color("ffd36b"), 12)


func _brackets(at: Vector2, r: float) -> void:
	for c: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		var p := at + c * r
		_shapes.strip([p - Vector2(c.x * r * 0.5, 0.0), p, p - Vector2(0.0, c.y * r * 0.5)], THREAT, 1.4)


## La vita di un pezzo di boss, subito sotto di lui: cornice scura e chiara, dal verde al rosso; lampeggia quando è colpito.
func _part_bar(at: Vector2, width: float, k: float, hit: bool) -> void:
	var show := clampf(((_screen * at).y - _end) / 30.0, 0.0, 1.0)
	if show <= 0.0:
		return
	k = clampf(k, 0.0, 1.0)
	var box := Rect2(at - Vector2(width / 2.0, 2.0), Vector2(width, 4.0))
	_shapes.rect(box.grow(1.4), Color(0.02, 0.04, 0.06, 0.82 * show))
	_shapes.frame(box.grow(1.4), Color(0.75, 0.82, 0.88, 0.55 * show), 0.5)
	var color := Color("ff4a3a").lerp(Color("ffd34a"), clampf(k * 2.0, 0.0, 1.0)).lerp(Color("6fe27a"), clampf(k * 2.0 - 1.0, 0.0, 1.0))
	if hit:
		color = color.lerp(Color.WHITE, 0.55)
	_shapes.rect(Rect2(box.position, Vector2(width * k, 4.0)), Color(color, show))
	_shapes.rect(Rect2(box.position, Vector2(width * k, 1.4)), Color(1, 1, 1, 0.3 * show))


func _bar(at: Vector2, width: float, k: float, color := Color.TRANSPARENT) -> void:
	var show := clampf(((_screen * at).y - _end) / 30.0, 0.0, 1.0)
	if show <= 0.0:
		return
	k = clampf(k, 0.0, 1.0)
	var box := Rect2(at - Vector2(width / 2.0, 1.2), Vector2(width, 2.4))
	_shapes.rect(box.grow(0.8), Color(0.02, 0.04, 0.06, 0.62 * show))
	if color.a == 0.0:
		color = Color("ff5a48").lerp(Color("ffd36b"), k)
	_shapes.rect(Rect2(box.position, Vector2(width * k, 2.4)), Color(color, color.a * show))
