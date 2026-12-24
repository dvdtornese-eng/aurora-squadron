class_name DuoDemo
extends Control
## Il gioco di una partita per due, mostrato prima di decollare: due aerei che lo fanno, in tondo. È una scenetta scritta, non una partita:
## la regola è quella vera, messa di volta in volta nel momento da mostrare, e la disegna lo stesso `DuoLayer` che si vede in volo.

## Quanto mondo si vede, in unità del gioco: i due aerei volano qui dentro.
const VIEW := Vector2(300.0, 250.0)
const FOE := &"raptor"
const HOT := Color("ff4a5c")

## La partita mostrata.
var match_id := DuoBook.FIRST

var _t := 0.0
var _sim: Sim
var _world := Node2D.new()
var _back := Node2D.new()      ## buio, ombre e colpi, sotto agli aerei
var _foes := Node2D.new()
var _layer: DuoLayer      ## nasce col pacco del volo
var _planes: Array[Sprite2D] = []
var _shadows: Array[Sprite2D] = []
var _was: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO]
var _shapes := Shapes.new()
var _dusk: GradientTexture2D
var _glow: GradientTexture2D
## Bagliori degli scoppi di questo fotogramma: dove, quanto grandi, quanto vecchi (0-1).
var _bursts: Array[Vector4] = []
var _coins: Array[Vector2] = []
var _hot: Array[Vector2] = []


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_world)
	_world.add_child(_back)
	_back.draw.connect(_draw_back)
	_world.add_child(_foes)
	_dusk = _radial([0.0, 0.2, 0.36, 0.7, 1.0], [Color(TwistLayer.NIGHT, 0.0), Color(TwistLayer.NIGHT, 0.1), Color(TwistLayer.NIGHT, 0.86), Color(TwistLayer.NIGHT, 0.7), Color(TwistLayer.NIGHT, 0.0)])
	_glow = _radial([0.0, 0.3, 1.0], [Color.WHITE, Color(1, 1, 1, 0.5), Color(1, 1, 1, 0.0)])
	show_match(match_id)


func _radial(offsets: PackedFloat32Array, colors: PackedColorArray) -> GradientTexture2D:
	var g := GradientTexture2D.new()
	g.width = 128
	g.height = 128
	g.fill = GradientTexture2D.FILL_RADIAL
	g.fill_from = Vector2(0.5, 0.5)
	g.fill_to = Vector2(1.0, 0.5)
	g.gradient = Gradient.new()
	g.gradient.offsets = offsets
	g.gradient.colors = colors
	return g


## Le immagini del volo sul web arrivano dopo il menu: fino ad allora non c'è niente da mostrare.
func show_match(id: int) -> void:
	match_id = id
	_t = 0.0
	if not is_node_ready() or not ExtraPack.has(ExtraPack.FLIGHT):
		return
	_sim = Sim.new(Campaign.pilot(Profile.pilot))
	_sim.duo = Duo.new(id)
	_sim.playing = true
	_sim.field_h = 400.0
	Wingman.join(_sim)
	_sim.lives = Duo.ARMOR
	if _planes.is_empty():
		var look := SpriteLibrary.get_entry(_sim.pilot.sprite)
		for who in 2:
			var shade := ActorView.make_sprite(look, _world, false)
			shade.self_modulate = Color(0.0, 0.02, 0.05, 0.4)
			_shadows.append(shade)
		for who in 2:
			var plane := ActorView.make_sprite(look, _world, false)
			plane.self_modulate = Color.WHITE if who == 0 else Color(1.0, 0.86, 0.58)
			_planes.append(plane)
		_layer = DuoLayer.new()
		_world.add_child(_layer)
		_layer.z_index = 0
	_layer.sim = _sim
	_layer.duo = _sim.duo
	_fly(Duo.ONE, Vector2(95.0, 170.0))
	_fly(Duo.TWO, Vector2(205.0, 170.0))
	_was = [_sim.duo.at(_sim, 0), _sim.duo.at(_sim, 1)]


func _process(delta: float) -> void:
	if _sim == null or not is_visible_in_tree():
		if _sim == null and ExtraPack.has(ExtraPack.FLIGHT):
			show_match(match_id)
		return
	var k := minf(size.x / VIEW.x, size.y / VIEW.y)
	_world.scale = Vector2.ONE * k
	_world.position = (size - VIEW * k) / 2.0
	_t += delta
	_bursts.clear()
	_coins.clear()
	_hot.clear()
	for old in _foes.get_children():
		(old as Node2D).hide()
	_play(_sim.duo.rule, delta)
	for who in 2:
		var at := _sim.duo.at(_sim, who)
		var lean := clampf((at.x - _was[who].x) / maxf(delta, 0.001) / 160.0, -1.0, 1.0)
		_was[who] = at
		for s: Sprite2D in [_planes[who], _shadows[who]]:
			s.position = at if s == _planes[who] else at + Vector2(12.0, 18.0)
			s.rotation = lerpf(s.rotation, lean * 0.22, 1.0 - exp(-8.0 * delta))
	_layer.update(delta)
	_back.queue_redraw()


func _fly(who: int, at: Vector2) -> void:
	var p := _sim.player if who == Duo.ONE else _sim.mate
	p.x = at.x
	p.y = at.y


## Un punto che va da `a` a `b` fra gli istanti `from` e `to`, partendo e arrivando piano.
static func _between(a: Vector2, b: Vector2, t: float, from: float, to: float) -> Vector2:
	return a.lerp(b, smoothstep(from, to, t))


func _foe(i: int, at: Vector2) -> void:
	while _foes.get_child_count() <= i:
		ActorView.make_sprite(SpriteLibrary.get_entry(FOE), _foes, false).rotation = PI
	var s: Sprite2D = _foes.get_child(i)
	s.visible = at.y > 0.0      # più su c'è la testata della schermata
	s.position = at


## Uno scoppio cominciato all'istante `when`.
func _burst(at: Vector2, when: float, now: float, size_to := 46.0) -> void:
	var k := (now - when) / 0.55
	if k > 0.0 and k < 1.0:
		_bursts.append(Vector4(at.x, at.y, size_to, k))


# ================= le dieci scenette =================

func _play(rule: DuoRule, dt: float) -> void:
	if rule is WireRule:
		_play_wire(rule as WireRule)
	elif rule is KeysRule:
		_play_keys((rule as KeysRule).keys, fmod(_t, 4.6))
	elif rule is RaceRule:
		_play_race(rule as RaceRule)
	elif rule is PotatoRule:
		_play_potato(rule as PotatoRule)
	elif rule is ShieldRule:
		_play_shield(rule as ShieldRule, dt)
	elif rule is ColorsRule:
		_play_colors(rule as ColorsRule)
	elif rule is NetRule:
		_play_net(rule as NetRule, dt)
	elif rule is LanternRule:
		_play_lantern(rule as LanternRule)
	elif rule is TwinsRule:
		_play_twins(rule as TwinsRule)
	elif rule is TogetherRule:
		_play_together(rule as TogetherRule)


## Si avvicinano, il filo si accende e tre nemici gli finiscono contro.
func _play_wire(r: WireRule) -> void:
	var t := fmod(_t, 5.0)
	var apart := lerpf(125.0, 55.0, smoothstep(0.4, 1.2, t) - smoothstep(4.2, 5.0, t))
	_fly(Duo.ONE, Vector2(150.0 - apart, 175.0))
	_fly(Duo.TWO, Vector2(150.0 + apart, 175.0))
	r.wire.on = apart < 66.0
	r.wire.strain = apart * 2.0 / DuoWire.BREAK
	for i in 3:
		var hit := 1.9 + i * 0.75
		var x := 150.0 + (i - 1) * 30.0
		if t < hit:
			_foe(i, Vector2(x, 175.0 - (hit - t) * 115.0))
		_burst(Vector2(x, 172.0), hit, t)


func _play_keys(k: DuoKeys, t: float) -> void:
	k.at = [Vector2(80.0, 110.0), Vector2(220.0, 140.0)]
	var opened := 2.9
	_fly(Duo.ONE, _between(_between(Vector2(110.0, 205.0), k.at[0], t, 0.4, 1.4), Vector2(110.0, 205.0), t, 3.4, 4.5))
	_fly(Duo.TWO, _between(_between(Vector2(190.0, 205.0), k.at[1], t, 0.7, 1.8), Vector2(190.0, 205.0), t, 3.4, 4.5))
	k.live = t < opened
	k.t = t
	k.charge = clampf((t - 1.8) / DuoKeys.HOLD, 0.0, 1.0)
	k.held = [t > 1.25, t > 1.65]
	for at in k.at:
		_burst(at, opened, t, 90.0)
	if t > opened and t < opened + 1.1:
		for i in 10:
			var way := Vector2.from_angle(i * 0.63) * (18.0 + i * 4.0) * minf(1.0, (t - opened) * 2.5)
			_coins.append(k.at[i % 2] + way + Vector2(0.0, (t - opened) * 26.0))


## Uno raccoglie di più e ha la corona, l'altro guadagna doppio.
func _play_race(r: RaceRule) -> void:
	var t := fmod(_t, 6.0)
	_fly(Duo.ONE, Vector2(88.0 + sin(t * TAU / 3.0) * 34.0, 165.0))
	_fly(Duo.TWO, Vector2(212.0 + sin(t * TAU / 3.0 + 1.4) * 34.0, 178.0))
	for i in 14:
		var side := i % 2
		var when := 0.5 + i * 0.4
		var x := (88.0 + sin(when * TAU / 3.0) * 34.0) if side == 0 else 212.0 + sin(when * TAU / 3.0 + 1.4) * 34.0
		var y := (150.0 if side == 0 else 163.0) - (when - t) * 85.0
		if t < when and y > 0.0:
			_coins.append(Vector2(x, y))
	_sim.duo.coins = [6 + int(t * 1.6), 1 + int(t * 1.4)]
	r.king = Duo.ONE


## Si toccano e la bomba cambia aereo; al quarto passaggio parte.
func _play_potato(r: PotatoRule) -> void:
	var t := fmod(_t, 8.0)
	var turns := t / 1.4
	var n := mini(int(turns), 4)
	var apart := absf(sin(PI * minf(turns, 4.0))) * 62.0 + 16.0 if turns < 4.0 else lerpf(16.0, 70.0, smoothstep(4.0, 5.0, turns))
	_fly(Duo.ONE, Vector2(150.0 - apart, 180.0))
	_fly(Duo.TWO, Vector2(150.0 + apart, 180.0))
	r.holder = Duo.BOTH if n >= 4 else n % 2
	r.chain = n
	r.fuse_time = 6.0
	r.fuse = 6.0 - fmod(turns, 1.0) * 1.4
	r.armed = fmod(turns, 1.0) > 0.45
	r.rocket = Vector2(150.0, 170.0 - (turns - 4.0) * 130.0) if turns > 4.0 and turns < 5.0 else Vector2.INF
	for i in 3:
		if turns < 5.0:
			_foe(i, Vector2(110.0 + i * 40.0, 38.0 + absf(i - 1.0) * -14.0 + sin(_t * 2.0 + i) * 3.0))
		_burst(Vector2(110.0 + i * 40.0, 38.0), 5.0 * 1.4 + i * 0.07, t, 64.0)


## Lo scudo ferma i colpi e li rimanda; a metà ci si scambia.
func _play_shield(r: ShieldRule, dt: float) -> void:
	var t := fmod(_t, 8.0)
	r.guard = Duo.TWO if t < 4.0 else Duo.ONE
	r.left = ShieldRule.EVERY * (1.0 - fmod(t, 4.0) / 4.0)
	r.struck_t = maxf(0.0, r.struck_t - dt)
	var swap := smoothstep(3.7, 4.6, t) - smoothstep(7.7, 8.0, t)
	_fly(Duo.TWO, Vector2(150.0, 135.0).lerp(Vector2(150.0, 210.0), swap) + Vector2(sin(PI * swap) * 60.0, 0.0))
	_fly(Duo.ONE, Vector2(150.0, 210.0).lerp(Vector2(150.0, 135.0), swap) - Vector2(sin(PI * swap) * 60.0, 0.0))
	var at := _sim.duo.at(_sim, r.guard)
	for i in 2:
		var from := Vector2(80.0 + i * 140.0, 18.0)
		_foe(i, from + Vector2(sin(_t * 1.7 + i * 2.0) * 6.0, 0.0))
		var way := (at - from).normalized()
		var edge := at - way * ShieldRule.RADIUS
		var c := fmod(t + i * 0.55, 1.1) / 1.1
		if c < 0.5:
			_hot.append(from.lerp(edge, c * 2.0))
		else:      # torna indietro col colore di chi para
			_shot(edge.lerp(from, c * 2.0 - 1.0), -way, Duo.TINTS[r.guard])
			if c < 0.56:
				r.struck = edge
				r.struck_t = 0.2


## Ognuno abbatte i suoi.
func _play_colors(r: ColorsRule) -> void:
	var t := fmod(_t, 4.8)
	_fly(Duo.ONE, Vector2(lerpf(75.0, 195.0, smoothstep(2.0, 2.7, t) - smoothstep(4.3, 4.8, t)), 185.0))
	_fly(Duo.TWO, Vector2(lerpf(225.0, 105.0, smoothstep(2.0, 2.7, t) - smoothstep(4.3, 4.8, t)), 200.0))
	_sim.air.clear()
	for i in 4:
		var late := i / 2
		var x := [75.0, 225.0, 195.0, 105.0][i] as float
		var hit := 1.6 + late * 2.4
		var at := Vector2(x, 62.0 - (hit - t) * 26.0)
		if t < hit and t > late * 1.6:
			_foe(i, at)
			var e := Spawner.new_enemy(Enemy.Kind.FIGHTER, FOE, 4.0, 15.0, 0)
			e.uid = 9000 + i
			e.x = at.x
			e.y = at.y
			r._of[e.uid] = i % 2
			_sim.air.append(e)
		_burst(Vector2(x, 62.0), hit, t)


## La rete tesa prende i marinai che scendono.
func _play_net(r: NetRule, dt: float) -> void:
	var t := fmod(_t, 6.0)
	var x := lerpf(120.0, 180.0, smoothstep(1.9, 3.4, t) - smoothstep(5.0, 6.0, t))
	_fly(Duo.ONE, Vector2(x - 62.0, 185.0))
	_fly(Duo.TWO, Vector2(x + 62.0, 185.0))
	r.on = true
	r.dip = maxf(0.0, r.dip - dt * 2.0)
	if r.sailors.is_empty():
		for i in 2:
			r.sailors.append(NetRule.Sailor.new())
	for i in 2:
		var p := r.sailors[i]
		var caught := 1.9 + i * 2.4
		p.x = 120.0 + i * 60.0
		p.phase = 0.4 + i
		p.t = t
		p.y = 192.0 - maxf(0.0, caught - t) * 72.0
		p.safe = -1.0 if t < caught else minf(t - caught, 0.9)
		if t >= caught and t - dt < caught:
			r.dip = 1.0
			r.dip_at = 0.5


## Uno fa luce, l'altro spara a quello che si vede.
func _play_lantern(r: LanternRule) -> void:
	var t := fmod(_t, 8.0)
	var swap := smoothstep(3.2, 4.0, t) - smoothstep(7.2, 8.0, t)
	r.holder = Duo.ONE if t < 3.6 or t > 7.6 else Duo.TWO
	r.left = LanternRule.BURNS * 0.8
	var meet := sin(PI * swap) * 26.0
	_fly(Duo.ONE, Vector2(82.0 + meet, 175.0))
	_fly(Duo.TWO, Vector2(218.0 - meet, 175.0))
	for i in 2:
		var hit := 2.4 + i * 4.0
		var at := Vector2(110.0 if i == 0 else 190.0, 70.0 + sin(_t * 2.0) * 4.0)
		if t < hit:
			_foe(i, at)
		_burst(at, hit, t)


## Ne cade uno, comincia il conto, e l'altro deve seguirlo in tempo.
func _play_twins(r: TwinsRule) -> void:
	var t := fmod(_t, 6.5)
	_fly(Duo.ONE, Vector2(lerpf(90.0, 185.0, smoothstep(2.2, 3.0, t) - smoothstep(5.7, 6.5, t)), 195.0))
	_fly(Duo.TWO, Vector2(220.0, 205.0))
	r.fallen = 0 if t > 2.0 and t < 4.6 else -1
	r.back_in = TwinsRule.RETURN - (t - 2.0) if r.fallen == 0 else -1.0
	r.fell_at = Vector2(90.0, 190.0)
	for i in 2:
		var hit := 2.0 if i == 0 else 4.6
		var at := Vector2(90.0 if i == 0 else 210.0, 55.0 + sin(_t * 1.8 + i * 2.0) * 7.0)
		if t < hit:
			_foe(i, at)
		_burst(at, hit, t, 80.0)


## Prima gli anelli, poi il filo.
func _play_together(r: TogetherRule) -> void:
	var t := fmod(_t, 7.0)
	_play_keys(r.keys, minf(t, 3.3))
	r.duet = TogetherRule.LASTS * (1.0 - (t - 2.9) / 4.1) if t > 2.9 else 0.0
	r.wire.on = t > 2.9
	r.wire.strain = 0.4
	if t > 3.3:
		var beat := smoothstep(3.3, 4.0, t) - smoothstep(6.3, 7.0, t)
		_fly(Duo.ONE, Vector2(80.0, 110.0).lerp(Vector2(85.0, 165.0), beat) if t < 6.3 else Vector2(110.0, 205.0).lerp(Vector2(85.0, 165.0), beat))
		_fly(Duo.TWO, Vector2(220.0, 140.0).lerp(Vector2(215.0, 165.0), beat) if t < 6.3 else Vector2(190.0, 205.0).lerp(Vector2(215.0, 165.0), beat))


# ================= disegno =================

func _shot(at: Vector2, way: Vector2, color: Color) -> void:
	for layer: Array in [[4.6, 15.0, Color(color, 0.28)], [3.0, 13.0, Color(color, 0.9)], [1.5, 9.0, Color(1, 1, 1, 0.95)]]:
		_shapes.disc(at, layer[0] / 2.0, layer[2], 10)
		_shapes.disc(at - way * layer[1], layer[0] / 2.0, layer[2], 10)
		_shapes.strip([at - way * layer[1], at], layer[2], layer[0])


func _draw_back() -> void:
	if _sim == null:
		return
	var duo := _sim.duo
	if duo.rule is LanternRule:
		var r := Vector2.ONE * 290.0
		_back.draw_texture_rect(_dusk, Rect2((duo.rule as LanternRule).center(_sim, duo) - r, r * 2.0), false)
	for who in 2:
		if duo.guns(who) <= 0.0:
			continue
		var at := duo.at(_sim, who)
		for i in 3:
			var y := at.y - 24.0 - fmod(_t * 260.0 + i * 52.0 + who * 20.0, 156.0)
			if y > 4.0:
				_shot(Vector2(at.x, y), Vector2.UP, Duo.TINTS[who])
	for p in _hot:
		_shapes.disc(p, 6.0, Color(HOT, 0.45), 16)
		_shapes.disc(p, 3.6, HOT, 14)
		_shapes.disc(p, 1.7, Color.WHITE, 10)
	_shapes.flush(_back)
	if not _coins.is_empty():
		var coin := SpriteLibrary.get_entry(&"coin")
		var px := coin.texture.get_height()
		for i in _coins.size():
			_back.draw_texture_rect_region(coin.texture, Rect2(_coins[i] - Vector2.ONE * 6.0, Vector2.ONE * 12.0), Rect2(int(_t * 14.0 + i) % coin.frames * px, 0, px, px))
	for b in _bursts:
		var r := b.z * (0.4 + 0.6 * sqrt(b.w))
		_back.draw_texture_rect(_glow, Rect2(b.x - r, b.y - r, r * 2.0, r * 2.0), false, Color(1.0, lerpf(0.85, 0.3, b.w), lerpf(0.5, 0.1, b.w), 1.0 - b.w))
		var core := r * 0.5 * (1.0 - b.w)
		_back.draw_texture_rect(_glow, Rect2(b.x - core, b.y - core, core * 2.0, core * 2.0), false, Color.WHITE)
