class_name SpecialsView
extends Node2D
## Le prime sei mosse speciali a video (le altre in WondersView): `lance` colonna di luce, `strike` la squadriglia che bombarda, `storm` il cielo che si
## chiude e le saette (le disegna ArsenalView), `chrono` il velo freddo del tempo fermo, `swarm` lo sciame di razzi, `nova` l'onda d'urto.
## Legge la simulazione e non la tocca.

const BEAM := preload("res://shaders/view/beam.gdshader")
const VEIL := preload("res://shaders/view/time_veil.gdshader")
const NOVA := preload("res://shaders/view/nova_ring.gdshader")
## La squadriglia, a punta di freccia: di quanto ognuno sta davanti alla linea delle bombe.
const FLIGHT: Array[Vector2] = [Vector2(0, -92), Vector2(-64, -66), Vector2(64, -66), Vector2(-128, -40), Vector2(128, -40)]
const FLIGHT_SCALE := 0.80
const BOMB_EVERY := 0.085
const BOMB_FALL := 0.24
const BLAST_EVERY := 0.055
const STORM_DARK := Color(0.03, 0.05, 0.14)

var sim: Sim
var _shadows: Node2D
var _storm: ColorRect
var _veil: ColorRect
var _lance: ColorRect
var _nova: ColorRect
var _under: Node2D
var _flight: Node2D
var _glow: Node2D
## Anelli attorno ai colpi fermi, sotto il colpo e sopra tutto il resto.
var _frozen: Node2D
var _planes: Array[AircraftView] = []
## Bombe che scendono: { from, to, t }.
var _bombs: Array[Dictionary] = []
var _bomb_t := 0.0
var _blast_t := 0.0
var _mote_t := 0.0
var _veil_power := 0.0
var _storm_power := 0.0
var _flicker := 0.0
var _lance_power := 0.0
var _cast := 0.0
var _clock := 0.0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_under = Node2D.new()
	_under.draw.connect(_draw_bombs)
	add_child(_under)
	_flight = Node2D.new()
	add_child(_flight)
	_storm = ColorRect.new()
	_storm.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_storm.visible = false
	add_child(_storm)
	_veil = Fx.quad(VEIL, self)
	_lance = Fx.quad(BEAM, self)
	Fx.set_param(_lance, &"column", true)
	_nova = Fx.quad(NOVA, self)
	_glow = Node2D.new()
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_glow.material = add
	_glow.draw.connect(_draw_glow)
	add_child(_glow)
	_frozen = Node2D.new()
	_frozen.z_index = 2
	_frozen.draw.connect(_draw_frozen)
	add_child(_frozen)


func bind(s: Sim, shadow_layer: Node2D) -> void:
	sim = s
	_shadows = shadow_layer
	s.special_used.connect(_on_used)
	s.special_beat.connect(func(at: Vector2, _to: Vector2) -> void: if s.pilot.special == &"nova": _burst(at))
	s.zap.connect(func(path: PackedVector2Array) -> void: if path[0].y < 0.0: _flicker = 1.0)
	s.missiles_launched.connect(_on_missiles)


func clear() -> void:
	_drop_flight()
	_bombs.clear()
	_veil_power = 0.0
	_storm_power = 0.0
	_lance_power = 0.0
	_cast = 0.0
	for r: ColorRect in [_storm, _veil, _lance, _nova]:
		r.visible = false
	_redraw()


func update(delta: float, light: Color) -> void:
	_clock += delta
	_flight.modulate = light
	_cast = maxf(0.0, _cast - delta * 2.2)
	_flicker = maxf(0.0, _flicker - delta * 6.0)
	_update_storm(delta)
	_update_veil(delta)
	_update_lance(delta)
	_update_nova()
	_update_strike(delta)
	_redraw()


func _redraw() -> void:
	_under.queue_redraw()
	_glow.queue_redraw()
	_frozen.queue_redraw()


## Tutto il campo visibile, con il margine delle scosse e dello sguardo che segue l'aereo.
func _field() -> Rect2:
	return Rect2(-40.0, -30.0, K.W + 80.0, maxf(sim.field_h, K.H) + 60.0)


func _update_storm(delta: float) -> void:
	_storm_power = move_toward(_storm_power, 1.0 if Specials.active(sim, &"storm") else 0.0, delta * 3.0)
	_storm.visible = _storm_power > 0.0
	if not _storm.visible:
		return
	var field := _field()
	_storm.position = field.position
	_storm.size = field.size
	# A ogni saetta il buio si schiarisce piano e torna: niente lampi bianchi.
	var lift := 0.0 if Settings.reduced_flashes else _flicker * 0.13
	_storm.color = Color(STORM_DARK.lerp(Color(0.25, 0.36, 0.62), lift * 3.0), (0.48 - lift) * _storm_power)


func _update_veil(delta: float) -> void:
	var on := Specials.active(sim, &"chrono") or Specials.active(sim, &"ice")
	# Gli ultimi istanti il velo pulsa via: il tempo sta per ripartire.
	var want := 1.0 if on else 0.0
	if on and sim.special_t < 1.2 and not Settings.reduced_flashes:
		want = 0.62 + 0.38 * absf(sin(sim.special_t * 9.0))
	_veil_power = move_toward(_veil_power, want, delta * 4.0)
	_veil.visible = _veil_power > 0.0
	if not _veil.visible:
		return
	var field := _field()
	_veil.position = field.position
	_veil.size = field.size
	Fx.set_param(_veil, &"size", field.size)
	Fx.set_param(_veil, &"centre", Vector2(sim.special_plane().x, sim.special_plane().y) - field.position)
	Fx.set_param(_veil, &"time", sim.time)
	Fx.set_param(_veil, &"power", _veil_power)
	Fx.set_param(_veil, &"dial", 1.0 if sim.pilot.special == &"chrono" else 0.0)
	Fx.set_param(_veil, &"motion", 0.0 if Settings.reduced_motion else 1.0)


func _update_lance(delta: float) -> void:
	var on := Specials.active(sim, &"lance")
	_lance_power = move_toward(_lance_power, 1.0 if on else 0.0, delta * (9.0 if on else 5.0))
	_lance.visible = _lance_power > 0.0
	if not _lance.visible:
		return
	var half := Specials.lance_half(sim) / 0.80
	var nose := Vector2(sim.special_plane().x, sim.special_plane().y - 14.0)
	_lance.position = Vector2(nose.x - half, -34.0)
	_lance.size = Vector2(half * 2.0, maxf(8.0, nose.y + 34.0))
	Fx.set_param(_lance, &"size", _lance.size)
	Fx.set_param(_lance, &"time", _clock)
	Fx.set_param(_lance, &"power", _lance_power)
	Fx.set_param(_lance, &"detail", 0.0 if Vfx.quality == Vfx.Quality.LOW else 1.0)
	Fx.set_param(_lance, &"edge_color", sim.pilot.accent)
	Fx.set_param(_lance, &"core_color", sim.pilot.accent.lerp(Color.WHITE, 0.88))
	_mote_t -= delta
	if on and _mote_t <= 0.0:
		_mote_t = 0.05
		var x := nose.x + _rng.randf_range(-1.0, 1.0) * Specials.lance_half(sim)
		Vfx.play(&"lance_mote", Vector2(x, _rng.randf_range(30.0, nose.y - 20.0)))
		Vfx.shake(0.06)


func _update_nova() -> void:
	var w := Specials.nova(sim)
	_nova.visible = w.z > 1.0
	if not _nova.visible:
		return
	var grow := Specials.nova_growth(sim)
	var thickness := lerpf(16.0, 34.0, grow)
	var side := (w.z + thickness * 2.0) * 2.0
	_nova.position = Vector2(w.x, w.y) - Vector2(side, side) / 2.0
	_nova.size = Vector2(side, side)
	Fx.set_param(_nova, &"radius", w.z)
	Fx.set_param(_nova, &"side", side)
	Fx.set_param(_nova, &"thickness", thickness)
	Fx.set_param(_nova, &"time", _clock)
	Fx.set_param(_nova, &"color", sim.pilot.accent.lerp(Color(0.75, 0.9, 1.0), 0.35))
	Fx.set_param(_nova, &"power", 1.0 - smoothstep(0.6, 1.0, grow))


func _update_strike(delta: float) -> void:
	var y := Specials.strike_y(sim)
	var on := is_finite(y)
	if on and _planes.is_empty():
		_make_flight()
	for i in range(_bombs.size() - 1, -1, -1):
		var b := _bombs[i]
		b.t += delta / BOMB_FALL
		if b.t >= 1.0:
			Vfx.play(&"explosion_ground_small", b.to, 1.15)
			_bombs.remove_at(i)
	if not on:
		# La mossa è finita: chi è ancora in scena tira avanti fino a uscire.
		for plane in _planes:
			plane.place(plane.position + Vector2(0.0, -420.0 * delta), 0.0, 0.0, delta)
		if not _planes.is_empty() and _planes.all(func(p: AircraftView) -> bool: return p.position.y < -50.0):
			_drop_flight()
		return
	for i in _planes.size():
		var bob := 0.0 if Settings.reduced_motion else sin(_clock * 4.0 + i * 1.7) * 2.0
		var at := Vector2(K.W / 2.0, y) + FLIGHT[i] + Vector2(bob, 0.0)
		_planes[i].place(at, 0.0, bob * 3.0, delta)
		_planes[i].scale = Vector2.ONE * FLIGHT_SCALE
	_bomb_t -= delta
	if _bomb_t <= 0.0:
		_bomb_t = BOMB_EVERY
		var from: Vector2 = _planes[_rng.randi() % _planes.size()].position
		var to := Vector2(from.x + _rng.randf_range(-22.0, 22.0), y + _rng.randf_range(-18.0, 30.0))
		if from.y > -20.0 and from.y < sim.field_h:
			_bombs.append({"from": from, "to": to, "t": 0.0})
	_blast_t -= delta
	if _blast_t <= 0.0:
		_blast_t = BLAST_EVERY
		if y > 0.0 and y < sim.field_h:
			var at := Vector2(_rng.randf_range(14.0, K.W - 14.0), y + _rng.randf_range(-6.0, 20.0))
			Vfx.play(&"explosion_small", at, _rng.randf_range(0.8, 1.25))
			Vfx.shake(0.07)


func _make_flight() -> void:
	var setup := Profile.setup_of(sim.pilot.id)
	var paint := PaintJob.material(sim.pilot.sprite, setup)
	_bomb_t = 0.0
	for i in FLIGHT.size():
		var plane := AircraftView.new().setup(sim.pilot.sprite, _shadows)
		_flight.add_child(plane)
		plane.shadow.scale *= FLIGHT_SCALE
		if paint != null:
			plane.sprite.material = paint
		plane.place(Vector2(K.W / 2.0, sim.field_h + 120.0) + FLIGHT[i], 0.0, 0.0, 0.0)
		_planes.append(plane)


func _drop_flight() -> void:
	for plane in _planes:
		if is_instance_valid(plane):
			plane.remove()
	_planes.clear()


func _on_used(kind: StringName, _title: String) -> void:
	_cast = 1.0
	_drop_flight()
	_bombs.clear()
	var at := Vector2(sim.special_plane().x, sim.special_plane().y)
	Vfx.shake(0.3)
	if kind == &"nova":
		_burst(at)
	else:
		Vfx.shockwave(at, 100.0, 0.018, 0.45)


func _burst(at: Vector2) -> void:
	Vfx.shockwave(at, Specials.NOVA_RADIUS * 0.75, 0.034, 1.0)
	Vfx.play(&"nova_core", at)


func _on_missiles() -> void:
	if Specials.active(sim, &"swarm"):
		Vfx.play(&"muzzle_flash_heavy", Vector2(sim.special_plane().x, sim.special_plane().y - 8.0), 1.8, _rng.randf_range(-1.6, 1.6))
		Vfx.play(&"smoke_puff", Vector2(sim.special_plane().x, sim.special_plane().y + 8.0), 1.6)


func _draw_bombs() -> void:
	if sim == null or _bombs.is_empty():
		return
	var look := SpriteLibrary.get_entry(&"bomb")
	for b in _bombs:
		var k: float = b.t
		var at: Vector2 = (b.from as Vector2).lerp(b.to, k)
		var turn: float = ((b.to as Vector2) - (b.from as Vector2)).angle() + PI / 2.0
		_under.draw_set_transform(at, turn, Vector2.ONE * lerpf(1.6, 0.8, k))
		_under.draw_texture_rect(look.texture, Rect2(-look.size / 2.0, look.size), false)
	_under.draw_set_transform(Vector2.ZERO)


func _draw_glow() -> void:
	if sim == null or not sim.playing:
		return
	var spot := Fx.spot()
	var p := Vector2(sim.special_plane().x, sim.special_plane().y)
	var tint := sim.pilot.accent
	if _cast > 0.0:
		var r := 20.0 + 90.0 * (1.0 - _cast)
		_glow.draw_arc(p, r, 0.0, TAU, 64, Color(tint.lerp(Color.WHITE, 0.3), _cast), 1.0 + 5.0 * _cast, true)
		_glow.draw_texture_rect(spot, Rect2(p - Vector2(r, r), Vector2(r, r) * 2.0), false, Color(tint, _cast * 0.6))
	if _lance.visible:
		var r := 58.0
		_glow.draw_texture_rect(spot, Rect2(p + Vector2(-r, -20.0 - r * 0.55), Vector2(r * 2.0, r * 1.1)), false, Color(tint, _lance_power))
		_glow.draw_texture_rect(spot, Rect2(p + Vector2(-22.0, -34.0), Vector2(44.0, 28.0)), false, Color(1.0, 0.97, 0.9, _lance_power))
	if Specials.active(sim, &"swarm"):
		var spin := 0.0 if Settings.reduced_motion else _clock * 7.0
		for i in 3:
			var from := spin + TAU * i / 3.0
			_glow.draw_arc(p, 34.0, from, from + 1.35, 20, Color(tint, 0.9), 3.0, true)
			_glow.draw_arc(p, 42.0, -from, -from + 0.8, 14, Color(tint.lerp(Color.WHITE, 0.5), 0.8), 1.6, true)
		_glow.draw_texture_rect(spot, Rect2(p - Vector2(46, 46), Vector2(92, 92)), false, Color(tint, 0.55))
		for m in sim.missiles:
			if not m.heavy and not m.mini:
				var back := Vector2(m.x, m.y) - Vector2(m.vx, m.vy).normalized() * 9.0
				_glow.draw_texture_rect(spot, Rect2(back - Vector2(8, 8), Vector2(16, 16)), false, tint)
	if Specials.active(sim, &"strike"):
		for plane in _planes:
			var tail := plane.position + Vector2(0.0, 17.0)
			_glow.draw_texture_rect(spot, Rect2(tail - Vector2(4, 9), Vector2(8, 22)), false, Color(1.0, 0.7, 0.35, 0.5))


func _draw_frozen() -> void:
	if sim == null or _veil_power <= 0.0:
		return
	for b in sim.enemy_shots:
		var at := Vector2(b.x, b.y)
		var v := Vector2(b.vx, b.vy).normalized()
		var r := b.r + 3.6
		_frozen.draw_line(at - v * r, at - v * (r + 11.0), Color(0.62, 0.88, 1.0, 0.5 * _veil_power), 2.2, true)
		_frozen.draw_circle(at, r, Color(0.55, 0.82, 1.0, 0.22 * _veil_power), true, -1.0, true)
		_frozen.draw_arc(at, r, 0.0, TAU, 16, Color(0.85, 0.96, 1.0, 0.85 * _veil_power), 0.9, true)
