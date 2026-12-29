class_name WondersView
extends Node2D
## Le nove mosse di `Wonders` a video: `guard` la scorta in cerchio, `slash` i tagli di luce, `dragon` il drago di giada, `tide` le onde, `rift` il
## buco nero, `rain` i razzi dal cielo, `ice` il ghiaccio addosso ai nemici, `cyclone` le trombe d'aria, `bloom` i petali.
## Legge la simulazione e non la tocca. Tutto ciò che può comparire è elencato in `SPRITES` e caricato prima del decollo.

const CYCLONE := preload("res://shaders/view/cyclone.gdshader")
const TIDE := preload("res://shaders/view/tide.gdshader")
const RIFT := preload("res://shaders/view/rift.gdshader")
const SPRITES: Dictionary[StringName, Array] = {
	&"dragon": [&"dragon_head", &"dragon_body", &"dragon_tail"], &"ice": [&"ice_block"], &"bloom": [&"petal"],
}
const GUARD_SCALE := 0.70
const CUT_LIFE := 0.5
## Quanto la lama si vede più larga di quanto ferisce.
const CUT_EDGE := 3.0
const TIDE_TALL := 190.0
const TWISTER := Vector2(176.0, 206.0)
const SHARD_LIFE := 0.7
const SHADOW := Color(0.0, 0.02, 0.05, 0.30)
const SHADOW_BY := Vector2(16.0, 24.0)

var sim: Sim
var _shadows: Node2D
var _flight: Node2D
var _planes: Array[AircraftView] = []
var _leaving := false
var _waves: Array[ColorRect] = []
var _twisters: Array[ColorRect] = []
var _hole: ColorRect
var _hole_power := 0.0
var _twist_power := 0.0
var _frost := 0.0
## Figure piene (drago, ghiaccio, petali, razzi) e, sopra, la luce che si somma.
var _solid: Node2D
var _glow: Node2D
## I tagli già dati: { a, b, t }. Le schegge di ghiaccio: { at, v, turn, spin, t, size }.
var _cuts: Array[Dictionary] = []
var _shards: Array[Dictionary] = []
var _mote_t := 0.0
var _clock := 0.0
var _rng := RandomNumberGenerator.new()


static func sprites(pilot: PilotData) -> Array[StringName]:
	var out: Array[StringName] = []
	out.assign(SPRITES.get(pilot.special, []))
	return out


func _ready() -> void:
	_flight = Node2D.new()
	add_child(_flight)
	for i in int(Powers.at(&"tide", "waves", Powers.MAX)):
		_waves.append(Fx.quad(TIDE, self))
	_hole = Fx.quad(RIFT, self)
	_solid = Node2D.new()
	_solid.draw.connect(_draw_solid)
	add_child(_solid)
	for i in int(Powers.at(&"cyclone", "twisters", Powers.MAX)):
		_twisters.append(Fx.quad(CYCLONE, self))
	_glow = Node2D.new()
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_glow.material = add
	_glow.draw.connect(_draw_glow)
	add_child(_glow)


func bind(s: Sim, shadow_layer: Node2D) -> void:
	sim = s
	_shadows = shadow_layer
	s.special_used.connect(_on_used)
	s.special_beat.connect(_on_beat)
	s.special_ended.connect(_on_ended)


func clear() -> void:
	_drop_flight()
	_cuts.clear()
	_shards.clear()
	_hole_power = 0.0
	_twist_power = 0.0
	_frost = 0.0
	for r: ColorRect in _waves + _twisters + [_hole]:
		r.visible = false
	_solid.queue_redraw()
	_glow.queue_redraw()


func update(delta: float, light: Color) -> void:
	_clock += delta
	_flight.modulate = light
	_solid.modulate = light
	_mote_t -= delta
	_update_guard(delta)
	_update_waves()
	_update_hole(delta)
	_update_twisters(delta)
	_frost = move_toward(_frost, 1.0 if Specials.active(sim, &"ice") else 0.0, delta * 5.0)
	for i in range(_cuts.size() - 1, -1, -1):
		_cuts[i].t += delta
		if _cuts[i].t > CUT_LIFE:
			_cuts.remove_at(i)
	for i in range(_shards.size() - 1, -1, -1):
		var c := _shards[i]
		c.t += delta
		c.at += c.v * delta
		c.v *= exp(-delta * 2.4)
		c.turn += c.spin * delta
		if c.t > SHARD_LIFE:
			_shards.remove_at(i)
	_solid.queue_redraw()
	_glow.queue_redraw()


func _mote(every: float) -> bool:
	if _mote_t > 0.0:
		return false
	_mote_t = every
	return true


# ================= la scorta =================

func _update_guard(delta: float) -> void:
	var ring := Wonders.guards(sim)
	if ring.is_empty():
		if not _planes.is_empty():      # se ne vanno in alto
			for plane in _planes:
				plane.place(plane.position + Vector2(0.0, -380.0 * delta), 0.0, 0.0, delta)
			if _planes.all(func(p: AircraftView) -> bool: return p.position.y < -40.0):
				_drop_flight()
		return
	if _planes.is_empty():
		var paint := PaintJob.material(sim.pilot.sprite, Profile.setup_of(sim.pilot.id))
		for at in ring:
			var plane := AircraftView.new().setup(sim.pilot.sprite, _shadows)
			_flight.add_child(plane)
			plane.shadow.scale *= GUARD_SCALE
			plane.scale = Vector2.ONE * GUARD_SCALE
			if paint != null:
				plane.sprite.material = paint
			plane.place(at, 0.0, 0.0, 0.0)
			_planes.append(plane)
	for i in ring.size():
		var side := (ring[i].x - _planes[i].position.x) / maxf(delta, 0.001)
		_planes[i].place(ring[i], 0.0, clampf(side * 0.22, -34.0, 34.0), delta)


func _drop_flight() -> void:
	for plane in _planes:
		if is_instance_valid(plane):
			plane.remove()
	_planes.clear()


# ================= onde, buco nero, trombe d'aria =================

func _update_waves() -> void:
	var n := Wonders.waves(sim)
	for i in _waves.size():
		var y := Wonders.wave_y(sim, i) if i < n else INF
		var r := _waves[i]
		r.visible = is_finite(y)
		if not r.visible:
			continue
		r.position = Vector2(-40.0, y - 28.0)
		r.size = Vector2(K.W + 80.0, TIDE_TALL)
		Fx.set_param(r, &"size", r.size)
		Fx.set_param(r, &"seed", i * 7.3 + 1.0)
		Fx.set_param(r, &"time", _clock)
		if _mote(0.07):
			Vfx.play(&"impact_water", Vector2(_rng.randf_range(10.0, K.W - 10.0), y + _rng.randf_range(-4.0, 10.0)), _rng.randf_range(0.8, 1.5))


func _update_hole(delta: float) -> void:
	var on := Specials.active(sim, &"rift")
	_hole_power = move_toward(_hole_power, 1.0 if on else 0.0, delta * (4.0 if on else 9.0))
	_hole.visible = _hole_power > 0.0
	if not _hole.visible:
		return
	var reach: float = Powers.at(&"rift", "radius", Specials.rank(sim)) * (0.35 + 0.65 * _hole_power)
	if on:      # un attimo prima di scoppiare si stringe
		reach *= lerpf(0.45, 1.0, smoothstep(0.0, 0.35, sim.special_t))
	_hole.position = sim.special_at - Vector2(reach, reach)
	_hole.size = Vector2(reach, reach) * 2.0
	Fx.set_param(_hole, &"color", sim.pilot.accent)
	Fx.set_param(_hole, &"eye", 0.19)
	Fx.set_param(_hole, &"time", _clock * (0.35 if Settings.reduced_motion else 1.0))
	Fx.set_param(_hole, &"power", _hole_power)
	if on and _mote(0.09):
		Vfx.shake(0.05)


func _update_twisters(delta: float) -> void:
	var on := Specials.active(sim, &"cyclone")
	_twist_power = move_toward(_twist_power, 1.0 if on else 0.0, delta * 3.0)
	for i in _twisters.size():
		var r := _twisters[i]
		r.visible = _twist_power > 0.0 and i < sim.special_marks.size()
		if not r.visible:
			continue
		var at := sim.special_marks[i].at
		var box := TWISTER * (0.6 + 0.4 * _twist_power)
		r.position = at - Vector2(box.x * 0.5, box.y * 0.62)
		r.size = box
		Fx.set_param(r, &"seed", i * 2.1)
		Fx.set_param(r, &"time", _clock * (0.4 if Settings.reduced_motion else 1.0))
		Fx.set_param(r, &"tint", sim.pilot.accent)
		Fx.set_param(r, &"power", _twist_power)
		if on and _mote(0.1):
			Vfx.play(&"smoke_puff", at + Vector2(_rng.randf_range(-24.0, 24.0), 50.0), 1.2)


# ================= segnali =================

func _on_used(kind: StringName, _title: String) -> void:
	_drop_flight()
	_cuts.clear()
	if kind == &"ice":
		Vfx.shockwave(Vector2(sim.special_plane().x, sim.special_plane().y), 420.0, 0.022, 0.8)


func _on_beat(at: Vector2, to: Vector2) -> void:
	match sim.pilot.special:
		&"slash":
			_cuts.append({"a": at, "b": to, "t": 0.0})
			Vfx.shake(0.22)
			Vfx.play(&"impact_metal", (at + to) / 2.0, 1.8)
		&"rift":
			Vfx.shockwave(at, 300.0, 0.045, 0.9)
			Vfx.play(&"nova_core", at)
			Vfx.shake(0.5)
		&"ice":
			_shatter(at, 1.0)
		&"tide":
			Vfx.shake(0.25)


func _on_ended(kind: StringName) -> void:
	if kind == &"ice":
		for e in Arsenal.targets(sim):
			_shatter(Vector2(e.x, e.y), clampf(e.r / 18.0, 0.6, 2.0))


func _shatter(at: Vector2, size: float) -> void:
	for i in 7:
		var way := Vector2.from_angle(TAU * i / 7.0 + _rng.randf_range(-0.3, 0.3))
		_shards.append({"at": at + way * 10.0 * size, "v": way * _rng.randf_range(70.0, 190.0), "turn": way.angle(), "spin": _rng.randf_range(-9.0, 9.0),
				"t": 0.0, "size": _rng.randf_range(4.0, 9.0) * size})


# ================= figure piene =================

func _draw_solid() -> void:
	if sim == null or not sim.playing:
		return
	for which in Wonders.dragons(sim):
		_draw_dragon(which)
	if Specials.active(sim, &"rain"):
		_draw_rockets()
	if _frost > 0.0:
		_draw_ice()
	if sim.pilot.special == &"bloom":
		_draw_petals()
	for c in _shards:
		var fade: float = 1.0 - c.t / SHARD_LIFE
		var a := Vector2.from_angle(c.turn)
		var n := a.orthogonal()
		var s: float = c.size
		_solid.draw_colored_polygon(PackedVector2Array([c.at + a * s, c.at + n * s * 0.45, c.at - a * s * 0.6]), Color(0.62, 0.86, 1.0, fade * 0.95))
		_solid.draw_colored_polygon(PackedVector2Array([c.at + a * s, c.at - a * s * 0.6, c.at - n * s * 0.4]), Color(0.93, 0.99, 1.0, fade * 0.95))


func _stamp(look: SpriteLibrary.Entry, at: Vector2, turn: float, grow: Vector2, tint := Color.WHITE) -> void:
	_solid.draw_set_transform(at, turn, grow)
	_solid.draw_texture_rect(look.texture, Rect2(-look.size / 2.0, look.size), false, tint)
	_solid.draw_set_transform(Vector2.ZERO)


func _draw_dragon(which: int) -> void:
	var head := SpriteLibrary.get_entry(&"dragon_head")
	var body := SpriteLibrary.get_entry(&"dragon_body")
	var tail := SpriteLibrary.get_entry(&"dragon_tail")
	var t := Wonders.elapsed(sim)
	var big := Specials.step_of(sim, "half") / Powers.at(&"dragon", "half", 1)
	for pass_ in 2:      # prima tutta l'ombra, poi il drago dalla coda alla testa
		var by := SHADOW_BY if pass_ == 0 else Vector2.ZERO
		var tint := SHADOW if pass_ == 0 else Color.WHITE
		for i in range(Wonders.DRAGON_BODY, -1, -1):
			var when := t - i * Wonders.DRAGON_LAG
			var at := Wonders.dragon_at(sim, which, when)
			var way := Wonders.dragon_at(sim, which, when + 0.02) - Wonders.dragon_at(sim, which, when - 0.02)
			var turn := way.angle() + PI / 2.0
			if i == Wonders.DRAGON_BODY:
				_stamp(tail, at - way.normalized() * 12.0 * big + by, turn, Vector2.ONE * big, tint)
			elif i > 0:
				var k := float(i) / Wonders.DRAGON_BODY
				_stamp(body, at + by, turn, Vector2.ONE * big * (0.92 + 0.22 * sin(k * PI) - 0.30 * k * k), tint)
			else:
				_stamp(head, at + way.normalized() * 14.0 * big + by, turn, Vector2.ONE * 1.12 * big, tint)


func _draw_rockets() -> void:
	var look := SpriteLibrary.get_entry(&"thunder")
	for m in sim.special_marks:
		var k := m.t / Wonders.RAIN_FALL
		var from := m.at + Vector2(60.0, -330.0)
		var at := from.lerp(m.at, k * k * 0.55 + k * 0.45)
		_stamp(look, at, (m.at - from).angle() + PI / 2.0, Vector2.ONE * lerpf(2.3, 0.95, k))


func _draw_ice() -> void:
	var look := SpriteLibrary.get_entry(&"ice_block")
	var spots: Array[Vector3] = []
	for e in Arsenal.targets(sim):
		spots.append(Vector3(e.x, e.y, clampf(e.r * 2.6, 34.0, 110.0)))
	if Specials.active(sim, &"ice"):
		for m in Arsenal.boss_marks(sim):
			spots.append(Vector3(m.x, m.y, 58.0))
	for p in spots:
		var grow := p.z / look.size.x * (0.55 + 0.45 * ease(_frost, 0.4))
		_stamp(look, Vector2(p.x, p.y), fmod(p.x * 0.7 + p.z, TAU), Vector2(grow, grow), Color(1, 1, 1, _frost * 0.92))


func _draw_petals() -> void:
	var look := SpriteLibrary.get_entry(&"petal")
	for b in sim.player_shots:
		if b.petal:
			var flip := 0.55 + 0.45 * sin(_clock * 13.0 + b.from_y)      # volteggiando si mostra di taglio
			_stamp(look, Vector2(b.x, b.y), Vector2(b.vx, b.vy).angle() + PI / 2.0 + 0.5 * sin(_clock * 8.0 + b.from_y), Vector2(0.95 * flip, 0.95))


# ================= luce =================

func _draw_glow() -> void:
	if sim == null or not sim.playing:
		return
	var spot := Fx.spot()
	var tint := sim.pilot.accent
	for c in _cuts:
		_draw_cut(c, tint)
	for which in Wonders.dragons(sim):
		var at := Wonders.dragon_at(sim, which, Wonders.elapsed(sim))
		_glow.draw_texture_rect(spot, Rect2(at - Vector2(70, 70), Vector2(140, 140)), false, Color(tint, 0.42))
	if Specials.active(sim, &"rain"):
		for m in sim.special_marks:
			var k := m.t / Wonders.RAIN_FALL
			var r := lerpf(34.0, 13.0, k)
			_glow.draw_arc(m.at, r, 0.0, TAU, 28, Color(tint, 0.35 + 0.6 * k), 2.0, true)
			for i in 4:
				var way := Vector2.from_angle(TAU * i / 4.0 + k * 1.5)
				_glow.draw_line(m.at + way * (r - 5.0), m.at + way * (r + 6.0), Color(tint, 0.9), 2.0, true)
			var from := m.at + Vector2(60.0, -330.0)
			var tail := from.lerp(m.at, k * k * 0.55 + k * 0.45) - (m.at - from).normalized() * 24.0
			_glow.draw_texture_rect(spot, Rect2(tail - Vector2(16, 26), Vector2(32, 52)), false, Color(1.0, 0.72, 0.35, 0.95))
	if sim.pilot.special == &"bloom":
		for b in sim.player_shots:
			if b.petal:
				_glow.draw_texture_rect(spot, Rect2(b.x - 11.0, b.y - 11.0, 22.0, 22.0), false, Color(tint, 0.6))
	if Specials.active(sim, &"guard"):
		var p := sim.special_plane()
		_glow.draw_arc(Vector2(p.x, p.y), Wonders.GUARD_RADIUS, 0.0, TAU, 64, Color(tint, 0.20), 1.5, true)


## Una lama di luce: larga in mezzo, a punta ai capi, che si assottiglia e resta un filo.
func _draw_cut(c: Dictionary, tint: Color) -> void:
	var a: Vector2 = c.a
	var b: Vector2 = c.b
	var k: float = c.t / CUT_LIFE
	var drawn := a.lerp(b, minf(1.0, k * 7.0))      # la lama passa in un attimo da un capo all'altro
	var side := (b - a).normalized().orthogonal()
	var wide := Powers.at(&"slash", "half", Specials.rank(sim)) + CUT_EDGE
	var layers: Array[Array] = [[1.0, Color(tint, 0.55)], [0.55, Color(tint.lerp(Color.WHITE, 0.45), 0.8)], [0.22, Color.WHITE]]
	for l in layers:
		var half := wide * pow(1.0 - k, 1.6) * float(l[0]) + 0.4
		var up := PackedVector2Array()
		var down := PackedVector2Array()
		for i in 13:
			var u := i / 12.0
			var at := a.lerp(drawn, u)
			var w := half * sin(PI * clampf(u, 0.02, 0.98))
			up.append(at + side * w)
			down.append(at - side * w * 0.6)
		down.reverse()
		var color: Color = l[1]
		color.a *= 1.0 - k * k
		_glow.draw_colored_polygon(up + down, color)
	if k < 0.4 and not Settings.reduced_flashes:
		_glow.draw_texture_rect(Fx.spot(), Rect2((a + b) / 2.0 - Vector2(60, 60), Vector2(120, 120)), false, Color(tint, 0.7 * (1.0 - k / 0.4)))
