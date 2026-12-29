class_name DuoLayer
extends Node2D
## Quello che si vede e si sente di una partita per due (`Duo`): la bolla, i nomi sotto agli aerei e il gioco di ogni partita.
## Le forme piane di un fotogramma sono un disegno solo (`Shapes`); immagini e aloni uguali stanno in fila, e costano poco anche loro.

const GOLD := Color("ffd36b")
const SAFE := Color("8dffb0")
const ALARM := Color("ff6b4a")
const SPARK := Color("9fe8ff")
const DARK := Color(0.02, 0.04, 0.07)
const BUBBLE := 78.0
## Immagini in più che servono a queste partite: si leggono a schermo nero.
const SPRITES: Array[StringName] = [&"shield_bubble", &"thunder", &"chute_tesla", &"captive_a", &"captive_b", &"captive_free_a", &"captive_free_b"]
## Il suono di ogni momento: tutti già in catalogo.
const SOUNDS: Dictionary[StringName, StringName] = {
	&"zap": &"arma_tesla", &"key": &"ui_radio_apri", &"open": &"squadriglia", &"pass": &"combo", &"tick": &"ui_sposta", &"boom": &"esplosione_grande",
	&"launch": &"arma_mossa_strike", &"block": &"impatto_scudo", &"swap": &"scudo_attivo", &"catch": &"prigioniero_libero", &"miss": &"scudo_fine",
	&"crown": &"combo", &"link": &"arma_carica_pronta", &"duet": &"arma_mossa_nova", &"back": &"sirena_allarme",
}

var sim: Sim
var duo: Duo
var _shapes := Shapes.new()
var _bright := Node2D.new()
var _halo: GradientTexture2D
var _halos: Array[Array] = []
var _pictures: Array[Array] = []
var _words: Array[Array] = []
## Le linee di luce: punti, colore, larghezza.
var _lights: Array[Array] = []
var _t := 0.0
## Da quanto ognuno è stato liberato, e quanto manca al lampo del filo.
var _saved: Array[float] = [9.0, 9.0]
var _flare := 0.0


func _ready() -> void:
	z_index = 2
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_bright.material = add
	_bright.show_behind_parent = true
	_bright.draw.connect(_draw_bright)
	add_child(_bright)
	_halo = GradientTexture2D.new()
	_halo.width = 96
	_halo.height = 96
	_halo.fill = GradientTexture2D.FILL_RADIAL
	_halo.fill_from = Vector2(0.5, 0.5)
	_halo.fill_to = Vector2(1.0, 0.5)
	_halo.gradient = Gradient.new()
	_halo.gradient.offsets = PackedFloat32Array([0.0, 0.35, 1.0])
	_halo.gradient.colors = PackedColorArray([Color(1, 1, 1, 0.8), Color(1, 1, 1, 0.28), Color(1, 1, 1, 0)])


func bind(s: Sim) -> void:
	sim = s
	duo = s.duo if s != null else null
	visible = duo != null
	_flare = 0.0
	_saved = [9.0, 9.0]
	if duo == null:
		return
	duo.happened.connect(_on_happened)
	duo.fell.connect(_on_fell)
	duo.freed.connect(_on_freed)


func update(dt: float) -> void:
	if duo == null:
		return
	_t += dt
	_flare = maxf(0.0, _flare - dt * 3.0)
	_saved[0] += dt
	_saved[1] += dt
	queue_redraw()
	_bright.queue_redraw()


# ================= suoni ed effetti =================

func _on_happened(what: StringName, at: Vector2) -> void:
	if SOUNDS.has(what):
		Audio.suona(SOUNDS[what], at)
	match what:
		&"zap":
			Vfx.play(&"tesla_hit", at, 1.3)
		&"open":
			Vfx.shockwave(at, 150.0, 0.014, 0.4)
			Vfx.shake(0.3)
		&"pass", &"swap", &"crown":
			Vfx.play(&"pickup", at, 1.6)
		&"boom":
			Vfx.play(&"explosion_bomb", at, 0.8)
			Vfx.shake(0.6)
		&"launch":
			Vfx.play(&"muzzle_flash_heavy", at, 2.0)
		&"block":
			Vfx.play(&"impact_shield", at, 0.8)
		&"catch":
			Vfx.play(&"pickup", at, 1.8)
		&"miss":
			if duo.rule is NetRule:
				Vfx.play(&"splash_large", at, 0.5)
		&"link":
			_flare = 1.0
		&"duet":
			_flare = 1.0
			Vfx.shockwave(at, 220.0, 0.018, 0.5)
			Vfx.shake(0.4)


func _on_fell(who: int) -> void:
	var at := duo.at(sim, who)
	Audio.suona(&"giocatore_colpito", at)
	Audio.suona(&"sirena_allarme", at, 0.6)
	Vfx.play(&"explosion_small", at, 1.6)
	Vfx.shake(0.5)


func _on_freed(who: int) -> void:
	_saved[who] = 0.0
	var at := duo.at(sim, who)
	Audio.suona(&"prigioniero_libero", at)
	Vfx.play(&"pickup", at, 2.4)
	Vfx.shockwave(at, 90.0, 0.012, 0.35)


# ================= disegno =================

func _draw() -> void:
	_halos.clear()
	_lights.clear()
	if duo == null or not sim.playing:
		return
	if duo.state == Sortie.State.FLYING:
		_draw_rule()
	for who in 2:
		_plane(who)
	_shapes.flush(self)
	_pictures.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])      # le uguali in fila sono un disegno solo
	for p in _pictures:
		var look := SpriteLibrary.get_entry(p[0])
		draw_set_transform(p[1], p[2])
		var size: Vector2 = p[3]
		draw_texture_rect(look.texture, Rect2(-size / 2.0, size), false, p[4])
	_pictures.clear()
	for w in _words:
		draw_set_transform(w[0], 0.0, Vector2.ONE / 3.0)
		UiStyle.text(self, UiStyle.BOLD, Vector2.ZERO, w[1], w[2], w[3], HORIZONTAL_ALIGNMENT_CENTER, 10)
	_words.clear()
	draw_set_transform(Vector2.ZERO)


func _draw_bright() -> void:
	for h in _halos:
		var r: float = h[1]
		_bright.draw_texture_rect(_halo, Rect2(h[0] - Vector2(r, r), Vector2(r, r) * 2.0), false, h[2])
	for l in _lights:
		_shapes.strip(l[0], l[1], l[2])
	_shapes.flush(_bright)


func _glow(at: Vector2, r: float, color: Color) -> void:
	_halos.append([at, r, color])


func _light(line: PackedVector2Array, color: Color, width: float) -> void:
	_lights.append([line, color, width])


func _picture(id: StringName, at: Vector2, size: Vector2, turn := 0.0, tint := Color.WHITE) -> void:
	_pictures.append([id, at, turn, size, tint])


func _write(at: Vector2, words: String, body: int, color: Color) -> void:
	_words.append([at, words, body, color])


## Un battito fra 0 e 1, fermo per chi ha chiesto meno lampi.
func _beat(speed: float) -> float:
	return 0.6 if Settings.reduced_flashes else 0.5 + 0.5 * sin(_t * speed)


func _draw_rule() -> void:
	var r := duo.rule
	if r is WireRule:
		_wire((r as WireRule).wire, 1.0, true)
	elif r is KeysRule:
		_keys((r as KeysRule).keys)
	elif r is RaceRule:
		_race(r as RaceRule)
	elif r is PotatoRule:
		_potato(r as PotatoRule)
	elif r is ShieldRule:
		_shield(r as ShieldRule)
	elif r is ColorsRule:
		_colors(r as ColorsRule)
	elif r is NetRule:
		_net(r as NetRule)
	elif r is LanternRule:
		_lantern(r as LanternRule)
	elif r is TwinsRule:
		_twins(r as TwinsRule)
	elif r is TogetherRule:
		_together(r as TogetherRule)


# ================= i due aerei =================

## Sotto a ognuno il suo nome e i colpi che regge; nella bolla, il vetro e il richiamo per chi deve salvarlo.
func _plane(who: int) -> void:
	var at := duo.at(sim, who)
	var tint := Duo.TINTS[who]
	if duo.down[who]:
		var beat := _beat(5.0)
		var side := BUBBLE * (1.0 + 0.04 * sin(_t * 3.0))
		_glow(at, side * 0.75, Color(tint, 0.35 + 0.25 * beat))
		_picture(&"shield_bubble", at, Vector2.ONE * side, sin(_t * 0.8) * 0.2, Color.WHITE.lerp(tint, 0.35))
		_shapes.arc(at, side * 0.5 + 5.0 + 9.0 * fmod(_t * 0.9, 1.0), 0.0, TAU, 40, Color(tint, 0.8 * (1.0 - fmod(_t * 0.9, 1.0))), 2.0)
		_write(at + Vector2(0.0, -side * 0.5 - 6.0), "SAVE %s!" % Duo.NAMES[who], 40, Color.WHITE.lerp(tint, 0.4 + 0.6 * beat))
		_guide(duo.at(sim, 1 - who), at, tint)
		return
	if _saved[who] < 0.5:      # la bolla che scoppia
		var k := _saved[who] / 0.5
		_picture(&"shield_bubble", at, Vector2.ONE * BUBBLE * (1.0 + k * 0.8), 0.0, Color(1, 1, 1, 1.0 - k))
	var lives := sim.lives if who == Duo.ONE else sim.mate_lives
	var from := at + Vector2(-13.0, 32.0)
	for i in Duo.ARMOR:
		var box := Rect2(from + Vector2(i * 9.0, 0.0), Vector2(7.6, 3.4))
		_shapes.rect(box.grow(0.9), Color(DARK, 0.7))
		if i < lives:
			_shapes.rect(box, tint if lives > 1 else tint.lerp(ALARM, _beat(8.0)))
	_write(at + Vector2(0.0, 47.5), Duo.NAMES[who], 38, tint)
	var shielded := sim.shield if who == Duo.ONE else sim.mate_shield
	if who == Duo.TWO and shielded > 0.0:
		_picture(&"shield_bubble", at, Vector2.ONE * 66.0, 0.0, Color(1, 1, 1, 0.85))


## Una fila di puntini che corre da `from` a `to`.
func _guide(from: Vector2, to: Vector2, color: Color) -> void:
	var way := to - from
	var long := way.length()
	if long < 80.0:
		return
	var step := 16.0
	var d := 30.0 + fmod(_t * 40.0, step)
	while d < long - 42.0:
		_shapes.disc(from + way * (d / long), 1.9, Color(color, 0.75), 10)
		d += step


# ================= il filo =================

func _wire(w: DuoWire, reach: float, hints: bool) -> void:
	var a := duo.at(sim, Duo.ONE)
	var b := duo.at(sim, Duo.TWO)
	if duo.anyone_down():
		return
	var gap := a.distance_to(b)
	if gap < 1.0:
		return
	var way := (b - a) / gap
	var from := a + way * minf(14.0, gap * 0.3)
	var to := b - way * minf(14.0, gap * 0.3)
	if not w.on:
		if hints:      # quanto manca per riaccenderlo
			var near := clampf(1.0 - (gap - DuoWire.LINK * reach) / 150.0, 0.0, 1.0)
			_dashes(from, to, Color(SPARK, 0.18 + 0.5 * near))
		return
	var color := SPARK.lerp(ALARM, smoothstep(0.72, 1.0, w.strain))
	var frame := int(_t * 18.0)
	for i in 3:
		var rng := Mulberry.new(frame * 7 + i * 101)
		var line := _crooked(rng, from, to, 12, 7.0 + i * 3.0)
		if i == 0:
			_light(line, Color(color, 0.13 + 0.12 * _flare), 26.0)
			_light(line, Color(color, 0.28), 12.0)
		_light(line, Color(color, 0.5 if i > 0 else 0.7), 3.4 - i)
		_light(line, Color(1.0, 1.0, 1.0, 0.95 if i == 0 else 0.4), 1.3)
	for p: Vector2 in [from, to]:
		_glow(p, 20.0 + 8.0 * _beat(20.0), Color(color, 0.8))


func _crooked(rng: Mulberry, from: Vector2, to: Vector2, steps: int, swing: float) -> PackedVector2Array:
	var out := PackedVector2Array([from])
	var across := (to - from).normalized().orthogonal()
	for i in range(1, steps):
		var k := i / float(steps)
		out.append(from.lerp(to, k) + across * (rng.randf() - 0.5) * 2.0 * swing * sin(PI * k))
	out.append(to)
	return out


func _dashes(from: Vector2, to: Vector2, color: Color) -> void:
	var long := from.distance_to(to)
	var way := (to - from) / maxf(long, 1.0)
	var d := 0.0
	while d < long:
		_shapes.strip([from + way * d, from + way * minf(d + 6.0, long)], color, 1.4)
		d += 13.0


# ================= gli anelli =================

func _keys(k: DuoKeys) -> void:
	if not k.live:
		return
	var open := smoothstep(0.0, 0.35, k.t)
	var left := 1.0 - k.t / DuoKeys.LASTS
	var both := k.held[0] and k.held[1]
	var mid := k.at[0].lerp(k.at[1], 0.5)
	if both:
		_light([k.at[0], k.at[1]], Color(SAFE, 0.25), 16.0)
		_light([k.at[0], k.at[1]], Color(SAFE, 0.8), 3.0)
	else:
		_dashes(k.at[0], k.at[1], Color(1.0, 1.0, 1.0, 0.28 * open))
	for who in 2:
		var at := k.at[who]
		var tint := Duo.TINTS[who]
		var r := lerpf(90.0, DuoKeys.RADIUS, open)
		var held := k.held[who]
		_glow(at, r * 1.7, Color(tint, (0.5 if held else 0.22 + 0.12 * _beat(6.0)) * open))
		# un anello tondo: scuro sotto, il suo colore, una riga di luce in alto
		_shapes.arc(at + Vector2(0.0, 1.6), r, 0.0, TAU, 44, Color(DARK, 0.6 * open), 8.0)
		_shapes.arc(at, r, 0.0, TAU, 44, Color(tint.darkened(0.35), open), 6.0)
		_shapes.arc(at, r - 0.6, 0.0, TAU, 44, Color(tint, open), 3.4)
		_shapes.arc(at, r + 0.9, PI * 1.1, PI * 1.75, 16, Color(1.0, 1.0, 1.0, 0.75 * open), 1.3)
		for i in 4:      # quattro tacche che girano
			var way := Vector2.from_angle(_t * (1.2 if who == 0 else -1.2) + i * PI / 2.0)
			_shapes.strip([at + way * (r - 9.0), at + way * (r - 5.0)], Color(tint, open), 2.2)
		if k.charge > 0.0:
			_shapes.arc(at, r + 7.0, -PI / 2.0, -PI / 2.0 + TAU * k.charge, 40, SAFE, 3.6)
		if not held:
			_write(at + Vector2(0.0, 5.0), Duo.NAMES[who], 46, tint.lerp(Color.WHITE, 0.3))
	_glow(mid, 34.0, Color(SAFE if both else GOLD, 0.3 * open))
	_shapes.disc(mid, 13.0, Color(DARK, 0.75 * open))
	_shapes.arc(mid, 13.0, -PI / 2.0, -PI / 2.0 + TAU * left, 30, Color(GOLD if left > 0.3 else ALARM, open), 2.4)
	_picture(&"ui_lock", mid, Vector2.ONE * 17.0, 0.0, Color(SAFE if both else Color.WHITE, open))


# ================= la corsa =================

func _race(r: RaceRule) -> void:
	var behind := r.behind(duo)
	for who in 2:
		if duo.down[who]:
			continue
		var at := duo.at(sim, who)
		var crowned := r.king == who
		if crowned:
			_crown(at + Vector2(0.0, -39.0 + sin(_t * 3.0) * 1.5))
		_write(at + Vector2(0.0, 58.0), "%d%s" % [duo.coins[who], "  x2" if behind == who else ""], 34 if behind != who else 38, GOLD if behind != who else SAFE)
	for e in r.couriers:
		if not e.dead:
			_glow(Vector2(e.x, e.y), 42.0, Color(GOLD, 0.45 + 0.25 * _beat(7.0)))
			_shapes.arc(Vector2(e.x, e.y), 25.0, _t * 3.0, _t * 3.0 + PI * 1.4, 24, GOLD, 1.8)


func _crown(at: Vector2) -> void:
	_glow(at, 22.0, Color(GOLD, 0.5))
	for k in 2:      # prima il bordo scuro, poi l'oro
		var g := 1.3 if k == 0 else 0.0
		var c := Color("4a2c08") if k == 0 else Color("f0b22e")
		_shapes.rect(Rect2(at + Vector2(-9.0, 1.0), Vector2(18.0, 4.5)).grow(g), c)
		for x: float in [-6.5, 0.0, 6.5]:
			_shapes.polygon([at + Vector2(x - 4.0 - g, 2.0), at + Vector2(x * 1.25, -8.0 - g * 1.6 - (2.0 if x == 0.0 else 0.0)), at + Vector2(x + 4.0 + g, 2.0)], c)
	_shapes.rect(Rect2(at + Vector2(-9.0, 1.0), Vector2(18.0, 1.3)), Color("ffe9a0"))
	for x: float in [-6.5, 0.0, 6.5]:
		_shapes.disc(at + Vector2(x * 1.25, -9.0 - (2.0 if x == 0.0 else 0.0)), 1.7, Color("fff2c0"), 10)
		_shapes.disc(at + Vector2(x, 3.7), 1.2, Color("d23b4a") if x == 0.0 else Color("2f7fd0"), 8)


# ================= la bomba =================

func _potato(r: PotatoRule) -> void:
	if r.rocket.is_finite():
		_bomb(r.rocket, 1.35, 0.0)
		_glow(r.rocket + Vector2(0.0, 28.0), 34.0, Color(GOLD, 0.9))
		_light([r.rocket + Vector2(0.0, 26.0), r.rocket + Vector2(0.0, 90.0)], Color(ALARM, 0.45), 12.0)
	if r.holder == Duo.BOTH or duo.down[r.holder]:
		return
	var at := duo.at(sim, r.holder)
	var you := duo.at(sim, 1 - r.holder)
	var k := clampf(r.fuse / r.fuse_time, 0.0, 1.0)
	var hurry := smoothstep(3.0, 0.5, r.fuse)
	var color := GOLD.lerp(ALARM, hurry)
	_glow(at, 46.0 + 12.0 * hurry * _beat(16.0), Color(color, 0.35 + 0.4 * hurry))
	_bomb(at + Vector2(0.0, 2.0), 1.0 + 0.12 * hurry * _beat(16.0), sin(_t * 9.0) * 0.08)
	_shapes.arc(at, 33.0, 0.0, TAU, 44, Color(DARK, 0.55), 6.0)
	_shapes.arc(at, 33.0, -PI / 2.0, -PI / 2.0 + TAU * k, 44, color, 3.6)
	var spark := at + Vector2.from_angle(-PI / 2.0 + TAU * k) * 33.0
	_glow(spark, 13.0 + 5.0 * _beat(30.0), Color(1.0, 0.85, 0.5, 1.0))
	_shapes.disc(spark, 2.2, Color.WHITE, 10)
	if r.fuse < 3.2:
		_write(at + Vector2(0.0, -40.0), str(ceili(r.fuse)), 60, color)
	if duo.anyone_down():
		return
	for i in r.LAUNCH:      # a che punto è la catena dei passaggi
		_shapes.disc(at + Vector2(-12.0 + i * 8.0, 54.0), 2.6, GOLD if i < r.chain else Color(DARK, 0.6), 12)
	if r.armed:
		_guide(at, you, color)
		_shapes.arc(you, PotatoRule.PASS * 0.75, 0.0, TAU, 36, Color(color, 0.35 + 0.45 * _beat(7.0)), 1.8)
	else:
		_write(at + Vector2(0.0, -40.0 if r.fuse >= 3.2 else -58.0), "SPLIT UP", 30, Color.WHITE)


func _bomb(at: Vector2, size: float, turn: float) -> void:
	var look := SpriteLibrary.get_entry(&"thunder")
	_picture(&"thunder", at, look.size * size * 34.0 / look.size.y, turn)


# ================= lo scudo =================

func _shield(r: ShieldRule) -> void:
	var soon := r.left < ShieldRule.WARN
	if soon and not duo.anyone_down():      # sta per passare all'altro
		var next := duo.at(sim, 1 - r.guard)
		_shapes.arc(next, ShieldRule.RADIUS * lerpf(1.0, 1.5, r.left / ShieldRule.WARN), 0.0, TAU, 44, Color(Duo.TINTS[1 - r.guard], 0.3 + 0.4 * _beat(9.0)), 2.0)
	if duo.down[r.guard]:
		return
	var at := duo.at(sim, r.guard)
	var tint := Duo.TINTS[r.guard]
	var fade := 0.55 + 0.45 * _beat(12.0) if soon else 1.0
	_glow(at, ShieldRule.RADIUS * 1.35, Color(tint, 0.24 * fade))
	_picture(&"shield_bubble", at, Vector2.ONE * ShieldRule.RADIUS * 2.1, 0.0, Color(Color.WHITE.lerp(tint, 0.45), fade))
	for i in 3:      # tre piastre di luce che girano attorno
		var from := _t * 1.3 + TAU * i / 3.0
		_shapes.arc(at, ShieldRule.RADIUS + 2.0, from, from + 1.3, 16, Color(tint, 0.9 * fade), 2.6)
	_shapes.arc(at, ShieldRule.RADIUS + 7.0, -PI / 2.0, -PI / 2.0 + TAU * clampf(r.left / ShieldRule.EVERY, 0.0, 1.0), 48, Color(1, 1, 1, 0.4), 1.2)
	if r.struck_t > 0.0:
		var way := (r.struck - at).angle()
		_shapes.arc(at, ShieldRule.RADIUS, way - 0.5, way + 0.5, 16, Color(1, 1, 1, r.struck_t / 0.2), 5.0)
		_glow(r.struck, 28.0, Color(1, 1, 1, r.struck_t / 0.2))


# ================= i colori =================

## Il cerchio è di P1, il rombo di P2: si riconoscono anche senza vedere i colori.
func _colors(r: ColorsRule) -> void:
	for list: Array[Enemy] in [sim.air, sim.ground]:
		for e in list:
			var c := r.color_of(e)
			if c == Duo.BOTH or e.dead or e.under or e.y < -20.0:
				continue
			_badge(c, Vector2(e.x, e.y), e.r + 7.0, 2.4)
			_glow(Vector2(e.x, e.y), e.r + 22.0, Color(Duo.TINTS[c], 0.35))
	for who in 2:
		if not duo.down[who]:
			_badge(who, duo.at(sim, who) + Vector2(0.0, -34.0), 5.0, 2.4)


func _badge(who: int, at: Vector2, r: float, width: float) -> void:
	var tint := Duo.TINTS[who]
	if who == Duo.ONE:
		_shapes.arc(at, r, 0.0, TAU, 32, Color(DARK, 0.55), width + 2.0)
		_shapes.arc(at, r, 0.0, TAU, 32, tint, width)
		return
	var q := r * 1.22
	var line: PackedVector2Array = [at + Vector2(0, -q), at + Vector2(q, 0), at + Vector2(0, q), at + Vector2(-q, 0), at + Vector2(0, -q)]
	_shapes.strip(line, Color(DARK, 0.55), width + 2.0)
	_shapes.strip(line, tint, width)


# ================= la rete =================

func _net(r: NetRule) -> void:
	for p in r.sailors:
		_sailor(p)
	if duo.anyone_down():
		return
	var a := duo.at(sim, Duo.ONE)
	var b := duo.at(sim, Duo.TWO)
	if a.x > b.x:
		var was := a
		a = b
		b = was
	var gap := a.distance_to(b)
	if gap < 24.0:
		return
	if not r.on:
		_dashes(a, b, Color(ALARM, 0.65))
		_write(a.lerp(b, 0.5) + Vector2(0.0, -8.0), "TOO CLOSE" if gap <= NetRule.NEAR else "TOO FAR", 30, ALARM)
		return
	var tight := smoothstep(NetRule.FAR * 0.8, NetRule.FAR, gap)
	var rope := Color("f3e2b8").lerp(ALARM, tight * _beat(10.0))
	var sag := lerpf(20.0, 6.0, clampf(gap / NetRule.FAR, 0.0, 1.0))
	var steps := maxi(5, int(gap / 15.0))
	var rows: Array[PackedVector2Array] = [[], [], []]
	for i in steps + 1:
		var k := i / float(steps)
		var hollow := sin(PI * k) * sag + r.dip * 16.0 * exp(-pow(absf(k - r.dip_at) * 5.0, 2.0)) + sin(_t * 5.0 + k * 9.0) * 1.2
		for j in 3:
			rows[j].append(a.lerp(b, k) + Vector2(0.0, hollow * (0.55 + j * 0.45) + (j - 1) * 7.5))
	for j in 3:
		_shapes.strip(rows[j], Color(DARK, 0.45), 3.4 if j != 1 else 2.4)
	for j in 3:
		_shapes.strip(rows[j], rope if j != 1 else Color(rope, 0.8), 2.0 if j != 1 else 1.1)
	for i in steps:
		for j in 2:      # le maglie a rombo
			_shapes.strip([rows[j][i], rows[j + 1][i + 1]], Color(rope, 0.7), 0.9)
			_shapes.strip([rows[j + 1][i], rows[j][i + 1]], Color(rope, 0.7), 0.9)
	_glow(a.lerp(b, 0.5) + Vector2(0.0, sag), gap * 0.42, Color(SAFE, 0.12 + 0.3 * r.dip))


func _sailor(p: NetRule.Sailor) -> void:
	var at := p.at()
	var up := p.safe >= 0.0
	var fade := 1.0 - smoothstep(0.55, 0.9, p.safe)
	var pose: StringName = &"captive_free_a" if up else &"captive_a"
	if fmod(p.t, 0.4) >= 0.2:
		pose = &"captive_free_b" if up else &"captive_b"
	var body := SpriteLibrary.get_entry(pose)
	var swing := cos(p.t * 1.1 + p.phase) * 0.22
	if not up:
		var cloth := SpriteLibrary.get_entry(&"chute_tesla")
		var top := at + Vector2(0.0, -34.0).rotated(swing)
		for x: float in [-15.0, 15.0]:
			_shapes.strip([top + Vector2(x, 6.0).rotated(swing), at + Vector2(x * 0.25, -6.0)], Color("dccfa8"), 0.9)
		_picture(&"chute_tesla", top, cloth.size * 0.95, swing)
		_glow(at, 30.0, Color(GOLD, 0.22 + 0.15 * _beat(5.0)))
		if p.y > sim.field_h * 0.72:      # sta per cadere in acqua
			_write(at + Vector2(0.0, 26.0), "HELP!", 34, ALARM.lerp(Color.WHITE, _beat(9.0)))
	_picture(pose, at + Vector2(0.0, -absf(sin(p.t * 9.0)) * 5.0 if up else 0.0), body.size * 1.15, 0.0 if up else swing * 0.6, Color(1, 1, 1, fade))


# ================= la lanterna =================

## Il buio lo stende `TwistLayer`; qui la luce calda e la lanterna di chi la porta.
func _lantern(r: LanternRule) -> void:
	var at := duo.at(sim, r.holder)
	var low := smoothstep(LanternRule.LOW, 0.0, r.left)
	var flicker := 1.0 - 0.25 * low * _beat(18.0)
	_glow(r.center(sim, duo), r.radius() * 1.05, Color(1.0, 0.82, 0.5, 0.17 * flicker))
	_glow(at + Vector2(0.0, -20.0), 26.0, Color(1.0, 0.86, 0.55, 0.9 * flicker))
	_shapes.disc(at + Vector2(0.0, -20.0), 3.4, Color("fff3cf"), 14)
	_shapes.arc(at, 33.0, 0.0, TAU, 44, Color(DARK, 0.5), 5.0)
	_shapes.arc(at, 33.0, -PI / 2.0, -PI / 2.0 + TAU * r.left / LanternRule.BURNS, 44, GOLD.lerp(ALARM, low), 2.8)
	if low > 0.0 and not duo.anyone_down():
		_guide(at, duo.at(sim, 1 - r.holder), GOLD)
		_write(at + Vector2(0.0, -40.0), "PASS IT!", 36, GOLD.lerp(ALARM, _beat(9.0)))


# ================= i gemelli =================

func _twins(r: TwinsRule) -> void:
	for i in 2:
		var e := r.twins[i]
		if e != null and not e.dead and not e.gone and e.y > -20.0:
			_glow(Vector2(e.x, e.y), 48.0, Color(Duo.TINTS[i], 0.3))
	if r.back_in <= 0.0 or r.fallen < 0:
		return
	var at := Vector2(clampf(r.fell_at.x, 60.0, K.W - 60.0), clampf(r.fell_at.y, 190.0, sim.field_h * 0.5))
	var k := r.back_in / TwinsRule.RETURN
	_glow(at, 50.0, Color(ALARM, 0.3 + 0.2 * _beat(8.0)))
	_shapes.disc(at, 21.0, Color(DARK, 0.65))
	_shapes.arc(at, 21.0, -PI / 2.0, -PI / 2.0 + TAU * k, 40, GOLD.lerp(ALARM, 1.0 - k), 4.0)
	_write(at + Vector2(0.0, 7.0), str(ceili(r.back_in)), 62, Color.WHITE)
	_write(at + Vector2(0.0, 36.0), "%s RETURNS" % TwinsRule.TITLES[r.fallen], 32, GOLD)


# ================= insieme =================

func _together(r: TogetherRule) -> void:
	_keys(r.keys)
	if r.duet <= 0.0:
		return
	_wire(r.wire, 1.5, true)
	var k := clampf(r.duet / TogetherRule.LASTS, 0.0, 1.0)
	for who in 2:
		if not duo.down[who]:
			var at := duo.at(sim, who)
			_glow(at, 52.0, Color(SAFE, 0.35 + 0.2 * _beat(10.0)))
			_shapes.arc(at, 31.0, -PI / 2.0, -PI / 2.0 + TAU * k, 40, SAFE, 3.0)
