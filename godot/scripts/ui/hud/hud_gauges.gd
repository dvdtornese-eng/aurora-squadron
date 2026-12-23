class_name HudGauges
extends Control
## Strumenti in alto: aerei rimasti, scudo, mitragliatrici, punteggio, rotta verso il boss, barra del boss, combo.
## Fondo, cartucce e rotta cambiano di rado e hanno molte forme: stanno in nodi loro, che si ridisegnano solo quando serve.

const LIFE := 58.0
## Spazio per metà del punteggio più lungo («1,234,567»): lì le icone degli aerei non arrivano.
const SCORE_HALF := 188.0
## Fin dove arriva la barra del boss, contando da `top`.
const BOSS_END := 230.0
const ROUTE_W := 470.0

var sim: Sim
## Posizioni decise da Hud.arrange.
var left := 36.0
var right := 1044.0
var centre := 540.0
var top := 20.0
var _score := 0.0
var _boss_ghost := 1.0
## Vero mentre un cartellino del boss dice la stessa cosa del suggerimento.
var hush := false
var _boss_in := 0.0
var _hit := 0.0
var _last_hp := 1.0
var _combo_pop := 0.0
var _last_mult := 1.0
var _life_t := 0.0
var _last_lives := 0
var _t := 0.0
var _digits: Font
var _shade := Control.new()
var _guns := Control.new()
var _route := Control.new()
## Che cosa mostrano adesso: se non cambia, non si ridisegnano.
var _guns_shown := []
var _route_shown := []
var _shaded := Vector2.INF


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_digits = UiStyle.spaced(UiStyle.DIGITS, 1)
	for part: Control in [_shade, _guns, _route]:
		part.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(part)
	_shade.show_behind_parent = true
	_shade.draw.connect(func() -> void: UiStyle.shade(_shade, Rect2(centre - 540.0, 0, 1080.0, top + 210.0), Color(UiStyle.NAVY, 0.55), Color(UiStyle.NAVY, 0.0)))
	_guns.draw.connect(_draw_cartridges)
	_route.draw.connect(_draw_route)


func bind(s: Sim) -> void:
	sim = s
	_score = 0.0
	_boss_ghost = 1.0
	_boss_in = 0.0
	_last_lives = s.lives
	_last_mult = 1.0


func _process(delta: float) -> void:
	if sim == null or not is_visible_in_tree():
		return
	_t += delta
	_score = lerpf(_score, sim.score, 1.0 - exp(-12.0 * delta))
	if absf(_score - sim.score) < 1.0:
		_score = sim.score
	if sim.lives != _last_lives:
		_life_t = 1.0
		_last_lives = sim.lives
	_life_t = maxf(0.0, _life_t - delta * 1.6)
	if sim.multiplier > _last_mult:
		_combo_pop = 1.0
	_last_mult = sim.multiplier
	_combo_pop = maxf(0.0, _combo_pop - delta * 4.0)
	if sim.boss != null:
		var hp := clampf(sim.boss.hp / maxf(1.0, sim.boss.max_hp), 0.0, 1.0)
		_boss_in = minf(1.0, _boss_in + delta * 1.4)
		if hp < _last_hp:
			_hit = 1.0
		_last_hp = hp
		_hit = maxf(0.0, _hit - delta * 5.0)
		_boss_ghost = maxf(hp, _boss_ghost - delta * 0.16)
	else:
		_boss_in = 0.0
		_boss_ghost = 1.0
		_last_hp = 1.0
	queue_redraw()
	_refresh()


func _refresh() -> void:
	var guns := [sim.gun_level(), left, top]
	if guns != _guns_shown:
		_guns_shown = guns
		_guns.queue_redraw()
	_route.visible = sim.boss == null and sim.survival == null and sim.phase != Sim.Phase.TUTORIAL
	if _shaded != Vector2(centre, top):
		_shaded = Vector2(centre, top)
		_shade.queue_redraw()
	var route := [roundi(_along()), _target_color(), centre, top]
	if route != _route_shown:
		_route_shown = route
		_route.queue_redraw()


func _draw() -> void:
	if sim == null:
		return
	_draw_lives()
	_draw_guns()
	_draw_score()
	if sim.boss != null:
		_draw_boss()
	elif sim.survival != null:
		_draw_wave()
	if sim.survival != null and sim.survival.state != Survival.State.BREAK:
		_draw_powers()
	if _combo_shown():
		_draw_combo()
	# Il nome della mossa speciale lo annuncia già HudBanner, con il volto del pilota.
	if sim.message_t > 0.0 and sim.phase != Sim.Phase.WARN and not hush and sim.message != sim.pilot.special_name + "!":
		var a := clampf(sim.message_t * 4.0, 0.0, 1.0)
		# fascia scura dietro: sulla sabbia e sulla schiuma il giallo da solo non si legge
		var said := UiStyle.spaced(UiStyle.BOLD, 3)
		var wide := minf(said.get_string_size(sim.message, HORIZONTAL_ALIGNMENT_LEFT, -1, 42).x + 90.0, 1060.0)
		UiStyle.band(self, Rect2(centre - wide / 2.0, top + 238.0, wide, 66.0), Color(UiStyle.NAVY, 0.72 * a))
		UiStyle.text(self, UiStyle.spaced(UiStyle.BOLD, 3), Vector2(centre, top + 286.0), sim.message, 42, Color(UiStyle.YELLOW, a), HORIZONTAL_ALIGNMENT_CENTER, 12)


func _draw_lives() -> void:
	var e := SpriteLibrary.get_entry(sim.pilot.sprite)
	var fw := e.texture.get_width() / float(e.frames)
	var src := Rect2(e.level * fw, 0, fw, e.texture.get_height())
	var step := minf(LIFE + 4.0, (centre - SCORE_HALF - left) / sim.max_lives)
	var s := Vector2(1.0, src.size.y / src.size.x) * (step - 4.0) * 1.06
	# L'aereo è scuro come il mare e la giungla: dietro alle vite ci vuole un fondo.
	UiStyle.band(self, Rect2(left - 14.0, top - 2.0, sim.max_lives * step + 24.0, s.y + 16.0), Color(UiStyle.NAVY, 0.7))
	for i in sim.max_lives:
		var on := i < sim.lives
		var at := Vector2(left + i * step, top + 6.0)
		if on:
			draw_texture_rect_region(e.texture, Rect2(at + Vector2(3, 5), s), src, Color(0, 0, 0, 0.4))
		var blink := i == sim.lives and _life_t > 0.0 and fposmod(_life_t * 8.0, 1.0) > 0.5
		draw_texture_rect_region(e.texture, Rect2(at, s), src, Color.WHITE if on else (UiStyle.RED if blink else Color(0.05, 0.09, 0.14, 0.5)))
	if sim.shield > 0.0:
		var k := clampf(sim.shield / sim.shield_time, 0.0, 1.0)
		var w := sim.max_lives * step - 4.0
		var low := sim.shield < 3.0 and fposmod(_t * 4.0, 1.0) > 0.5
		draw_rect(Rect2(left, top + 62.0, w, 10.0), Color(UiStyle.NAVY, 0.6))
		draw_rect(Rect2(left + 2.0, top + 64.0, (w - 4.0) * k, 6.0), Color.WHITE if low else UiStyle.SKY)


## La riga sotto le cartucce è il tempo del potenziamento.
func _draw_guns() -> void:
	if sim.boost > 0:
		var y := top + 86.0
		var k := clampf(sim.boost_t / sim.boost_time, 0.0, 1.0)
		var low := sim.boost_t < 4.0 and fposmod(_t * 4.0, 1.0) > 0.5
		draw_rect(Rect2(left, y + 58.0, 162.0, 9.0), Color(UiStyle.NAVY, 0.6))
		draw_rect(Rect2(left + 2.0, y + 60.0, 158.0 * k, 5.0), UiStyle.RED if low else UiStyle.YELLOW)


## Sei cartucce: quante mitragliatrici sparano adesso.
func _draw_cartridges() -> void:
	if sim == null:
		return
	var shapes := Shapes.new()
	for i in K.MAX_GUN:
		_cartridge(shapes, Vector2(left + 4.0 + i * 27.0, top + 86.0), i < sim.gun_level())
	shapes.flush(_guns)


func _cartridge(shapes: Shapes, at: Vector2, on: bool) -> void:
	var tip := PackedVector2Array([at + Vector2(3, 18), at + Vector2(5, 7), at + Vector2(9, 0), at + Vector2(13, 7), at + Vector2(15, 18)])
	if on:
		shapes.rect(Rect2(at + Vector2(2, 3), Vector2(18, 50)), Color(UiStyle.NAVY, 0.45))
		shapes.polygon(tip, Color("c0683c"))
		shapes.rect(Rect2(at + Vector2(1, 18), Vector2(16, 27)), Color("d9a83f"))
		shapes.rect(Rect2(at + Vector2(4, 18), Vector2(4, 27)), Color("ffe9a6"))
		shapes.rect(Rect2(at + Vector2(0, 46), Vector2(18, 5)), Color("a97a26"))
	else:
		shapes.polygon(tip, Color(UiStyle.NAVY, 0.5))
		shapes.rect(Rect2(at + Vector2(1, 18), Vector2(16, 33)), Color(UiStyle.NAVY, 0.5))


func _draw_score() -> void:
	# Spiagge e nuvole sono chiare: dietro alla riga piccola ci vuole un fondo scuro.
	UiStyle.band(self, Rect2(centre - 260.0, top + 74.0, 520.0, 56.0), Color(UiStyle.NAVY, 0.78))
	UiStyle.text(self, _digits, Vector2(centre, top + 72.0), K.fmt_int(_score), 88, UiStyle.CREAM, HORIZONTAL_ALIGNMENT_CENTER, 14)
	var km := K.fmt_km(sim.total_distance())
	UiStyle.text(self, _digits, Vector2(centre - 18.0, top + 116.0), km, 38, UiStyle.CREAM, HORIZONTAL_ALIGNMENT_RIGHT, 12)
	var coin := UiStyle.icon(&"coin")
	draw_texture_rect_region(coin, Rect2(centre + 14.0, top + 86.0, 34, 34), Rect2(0, 0, coin.get_width() / 8.0, coin.get_height()))
	UiStyle.text(self, _digits, Vector2(centre + 56.0, top + 116.0), str(sim.coin_count), 38, UiStyle.YELLOW, HORIZONTAL_ALIGNMENT_LEFT, 12)


## Quanta rotta è già fatta, nella misura del disegno.
func _along() -> float:
	return ROUTE_W * clampf(sim.progress(), 0.0, 1.0)


func _target_color() -> Color:
	return UiStyle.RED if sim.phase != Sim.Phase.WARN or fposmod(_t * 3.0, 1.0) > 0.5 else UiStyle.YELLOW


func _draw_route() -> void:
	if sim == null:
		return
	var y := top + 146.0
	var a := centre - ROUTE_W / 2.0
	var done := _along()
	var shapes := Shapes.new()
	shapes.strip([Vector2(a, y), Vector2(a + ROUTE_W, y)], Color(UiStyle.NAVY, 0.6), 12.0)
	for i in 24:
		if (i + 0.5) / 24.0 > done / ROUTE_W:
			var x := a + (i + 0.25) * ROUTE_W / 24.0
			shapes.rect(Rect2(x, y - 2.0, ROUTE_W / 48.0, 4.0), Color(UiStyle.CREAM, 0.55))
	if done > 0.0:
		shapes.strip([Vector2(a, y), Vector2(a + done, y)], UiStyle.BRASS, 6.0)
	# Il bersaglio in fondo alla rotta.
	var e := Vector2(a + ROUTE_W + 24.0, y)
	var hot := _target_color()
	shapes.disc(e, 15.0, Color(UiStyle.NAVY, 0.6))
	shapes.arc(e, 11.0, 0.0, TAU, 24, hot, 4.0)
	shapes.disc(e, 4.0, hot)
	var p := Vector2(a + done, y)
	# La freccia ha la coda rientrante: due triangoli.
	for side: float in [-13.0, 13.0]:
		shapes.polygon([p + Vector2(20, 0), p + Vector2(-10, side), p + Vector2(-4, 0)], UiStyle.YELLOW)
	shapes.flush(_route)


## Al posto della rotta: a che ondata si è, quanti zombie mancano, e in pausa quanto manca alla prossima.
func _draw_wave() -> void:
	var s := sim.survival
	var y := top + 172.0
	var f := UiStyle.spaced(UiStyle.BOLD, 3)
	UiStyle.band(self, Rect2(centre - 250.0, y - 40.0, 500.0, 58.0), Color(UiStyle.NAVY, 0.78))
	if s.state == Survival.State.BREAK:
		UiStyle.text(self, f, Vector2(centre, y), "WAVE %d IN %d" % [s.wave + 1, ceili(s.break_time - s.t)], 38, Survival.COLOR, HORIZONTAL_ALIGNMENT_CENTER, 12)
		return
	UiStyle.text(self, f, Vector2(centre - 14.0, y), "WAVE %d" % s.wave, 38, UiStyle.CREAM, HORIZONTAL_ALIGNMENT_RIGHT, 12)
	UiStyle.text(self, f, Vector2(centre + 14.0, y), "%d LEFT" % s.left(sim), 38, Survival.COLOR, HORIZONTAL_ALIGNMENT_LEFT, 12)


## Gli aiuti in corso, con la riga che si accorcia.
func _draw_powers() -> void:
	var powers := sim.survival.powers
	var y := top + (260.0 if sim.boss != null else 222.0)
	var x := centre - (powers.size() - 1) * 130.0
	for id: StringName in powers:
		var k := clampf(powers[id] / Survival.POWERS[id].time, 0.0, 1.0)
		var hot := Color.WHITE if powers[id] < 3.0 and fposmod(_t * 4.0, 1.0) > 0.5 else Survival.COLOR
		UiStyle.text(self, UiStyle.spaced(UiStyle.BOLD, 2), Vector2(x, y), Survival.POWERS[id].title, 34, hot, HORIZONTAL_ALIGNMENT_CENTER, 10)
		draw_rect(Rect2(x - 90.0, y + 10.0, 180.0, 9.0), Color(UiStyle.NAVY, 0.6))
		draw_rect(Rect2(x - 88.0, y + 12.0, 176.0 * k, 5.0), hot)
		x += 260.0


func _draw_boss() -> void:
	var b := sim.boss
	var w := 640.0
	var y := top + 166.0
	var a := centre - w / 2.0
	var hp := clampf(b.hp / maxf(1.0, b.max_hp), 0.0, 1.0)
	var fade := _boss_in
	var title := b.name
	var room := w - (150.0 if b.enraged else 0.0)
	var fs := UiStyle.fit(UiStyle.spaced(UiStyle.BOLD, 2), title, room, 34)
	UiStyle.text(self, UiStyle.spaced(UiStyle.BOLD, 2), Vector2(a, y - 6.0), title, fs, Color(UiStyle.CREAM, fade), HORIZONTAL_ALIGNMENT_LEFT, 10)
	if b.enraged:
		UiStyle.text(self, UiStyle.spaced(UiStyle.BOLD, 2), Vector2(a + w, y - 6.0), "ENRAGED", 30, UiStyle.ORANGE if fposmod(_t * 2.0, 1.0) > 0.4 else UiStyle.YELLOW, HORIZONTAL_ALIGNMENT_RIGHT, 10)
	var r := Rect2(a, y + 4.0, w * fade, 30.0)
	draw_rect(r.grow(4.0), Color(UiStyle.NAVY, 0.82))
	draw_rect(r.grow(4.0), Color("8fa3b0"), false, 3.0)
	var shown := minf(hp, fade)
	draw_rect(Rect2(r.position, Vector2(w * minf(_boss_ghost, fade), 30.0)), Color(UiStyle.CREAM, 0.65))
	var fill := UiStyle.ORANGE if b.enraged else UiStyle.RED
	draw_rect(Rect2(r.position, Vector2(w * shown, 30.0)), fill.lerp(Color.WHITE, _hit * 0.35))
	draw_rect(Rect2(r.position, Vector2(w * shown, 9.0)), Color(1, 1, 1, 0.22))
	for i in range(1, 4):
		var x := a + w * i / 4.0
		if x < r.end.x:
			draw_line(Vector2(x, r.position.y), Vector2(x, r.end.y), Color(UiStyle.NAVY, 0.7), 4.0)
	_draw_boss_parts(Rect2(a, r.end.y + 12.0, w * fade, 12.0))


## Sotto la barra del boss una tacca per ogni suo pezzo, con la vita che gli resta: quelli saltati restano vuoti.
func _draw_boss_parts(row: Rect2) -> void:
	var parts := sim.boss.parts
	if parts.is_empty():
		return
	var step := row.size.x / parts.size()
	for i in parts.size():
		var p := parts[i]
		var cell := Rect2(row.position.x + i * step + 4.0, row.position.y, step - 8.0, row.size.y)
		draw_rect(cell.grow(3.0), Color(UiStyle.NAVY, 0.82))
		if p.alive:
			var k := clampf(p.hp / p.max_hp, 0.0, 1.0)
			var color := UiStyle.RED.lerp(UiStyle.YELLOW, clampf(k * 2.0, 0.0, 1.0)).lerp(Color("6fe27a"), clampf(k * 2.0 - 1.0, 0.0, 1.0))
			draw_rect(Rect2(cell.position, Vector2(cell.size.x * k, cell.size.y)), color.lerp(Color.WHITE, 0.6 if p.flash > 0.0 else 0.0))
		else:
			draw_line(cell.position, cell.end, Color(UiStyle.DIM, 0.6), 2.0)


## Quanto posto prende il combo: lì le scritte del mondo non vanno.
func combo_box() -> Rect2:
	return Rect2(right - 230.0, top + 136.0, 230.0, 136.0) if sim != null and _combo_shown() else Rect2()


## Tra un'ondata e l'altra lì passa una delle casse da scegliere.
func _combo_shown() -> bool:
	return sim.combo > 1 and (sim.survival == null or sim.survival.state != Survival.State.BREAK)


## Fin dove arriva, sotto `top`, quello che sta al centro in alto.
func middle_end() -> float:
	if sim.boss != null:
		return 350.0
	if sim.survival != null:
		return 268.0 if not sim.survival.powers.is_empty() else 206.0
	return 256.0 if sim.sortie != null else 190.0


func _draw_combo() -> void:
	var y := top + 208.0
	var hot := UiStyle.YELLOW.lerp(UiStyle.ORANGE, clampf((sim.multiplier - 1.0) / 3.0, 0.0, 1.0))
	if sim.multiplier > 1.0:
		# Il corpo resta fermo e si ingrandisce il disegno: ogni corpo nuovo farebbe rifare il carattere, con uno scatto.
		draw_set_transform(Vector2(right, y), 0.0, Vector2.ONE * (1.0 + 0.4 * _combo_pop))
		UiStyle.text(self, UiStyle.TITLE, Vector2.ZERO, "×%s" % String.num(sim.multiplier, 1).trim_suffix(".0"), 74, hot, HORIZONTAL_ALIGNMENT_RIGHT, 14)
		draw_set_transform(Vector2.ZERO)
	UiStyle.text(self, UiStyle.spaced(UiStyle.BOLD, 2), Vector2(right, y + 40.0), "COMBO %d" % sim.combo, 34, UiStyle.CREAM, HORIZONTAL_ALIGNMENT_RIGHT, 10)
	var k := clampf(sim.combo_t / sim.combo_time, 0.0, 1.0)
	draw_rect(Rect2(right - 170.0, y + 52.0, 170.0, 9.0), Color(UiStyle.NAVY, 0.6))
	draw_rect(Rect2(right - 168.0 + 166.0 * (1.0 - k), y + 54.0, 166.0 * k, 5.0), hot)
