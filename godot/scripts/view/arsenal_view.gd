class_name ArsenalView
extends Node2D
## Le armi raccolte, a video: il raggio del SOLAR LASER, la fiammata del DRAGON FLAME, le saette della TESLA COIL, i lampi dei
## THUNDER ROCKETS e i gregari di WINGMEN. Legge la simulazione e non la tocca; i razzi in volo li disegna ItemsLayer.

const BEAM := preload("res://shaders/view/beam.gdshader")
const FLAME := preload("res://shaders/view/flame_jet.gdshader")
const BEAM_WIDTH := 38.0
## Mezzo lato del rettangolo della fiammata oltre la sua mezza larghezza in punta.
const FLAME_MARGIN := 10.0
const WING_SCALE := 0.66
## Quanto ci mettono i gregari a raggiungere il loro posto, e ad andarsene.
const WING_TIME := 0.45

var sim: Sim
var bolts: BoltsLayer
var _shadows: Node2D
var _beam: ColorRect
var _flame: ColorRect
var _nozzle: Node2D
var _fire: VfxEmitter
var _glow: Node2D
var _flight: Node2D
var _wings: Array[AircraftView] = []
var _wing_t := 0.0
var _power := 0.0
var _burn_t := 0.0
## Cerchio che si apre quando l'arma passa in mano: da 1 a 0.
var _flare := 0.0
var _flare_color := Color.WHITE


func _ready() -> void:
	_flight = Node2D.new()
	add_child(_flight)
	_beam = Fx.quad(BEAM, self)
	_flame = Fx.quad(FLAME, self)
	_nozzle = Node2D.new()
	add_child(_nozzle)
	_glow = Node2D.new()
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_glow.material = add
	_glow.draw.connect(_draw_glow)
	add_child(_glow)
	bolts = BoltsLayer.new()
	add_child(bolts)


func bind(s: Sim, shadow_layer: Node2D) -> void:
	sim = s
	_shadows = shadow_layer
	s.weapon_taken.connect(_on_taken)
	s.weapon_ended.connect(_on_ended)
	s.zap.connect(_on_zap)
	s.rockets_fired.connect(_on_rockets)
	s.wings_fired.connect(_on_wings)
	s.rocket_burst.connect(_on_burst)


func clear() -> void:
	_drop_wings()
	_stop_fire()
	_beam.visible = false
	_flame.visible = false
	_power = 0.0
	_flare = 0.0
	bolts.clear()
	_glow.queue_redraw()


## `light` è la luce dello scenario, che tinge i gregari come gli altri aerei.
func update(delta: float, light: Color) -> void:
	_flight.modulate = light
	var firing := sim.playing and sim.phase != Sim.Phase.CLEAR and sim.twist.kind != Twist.JAM
	var kind := sim.weapon if firing else &""
	_power = move_toward(_power, 1.0 if kind == &"laser" or kind == &"flame" else 0.0, delta * 8.0)
	_update_beam(kind, delta)
	_update_flame(kind)
	_update_wings(delta)
	_flare = maxf(0.0, _flare - delta * 2.4)
	bolts.update(delta)
	_glow.queue_redraw()


func _nose() -> Vector2:
	return Vector2(sim.weapon_plane().x, sim.weapon_plane().y - 20.0)


func _update_beam(kind: StringName, delta: float) -> void:
	_beam.visible = kind == &"laser" and sim.beam_end < sim.weapon_plane().y - 30.0
	if not _beam.visible:
		return
	var nose := _nose()
	var top := maxf(-30.0, sim.beam_end - (6.0 if sim.beam_end > -20.0 else 0.0))
	_beam.position = Vector2(nose.x - BEAM_WIDTH / 2.0, top)
	_beam.size = Vector2(BEAM_WIDTH, maxf(4.0, nose.y + 4.0 - top))
	Fx.set_param(_beam, &"size", _beam.size)
	Fx.set_param(_beam, &"time", sim.time)
	Fx.set_param(_beam, &"power", _power)
	Fx.set_param(_beam, &"detail", 0.0 if Vfx.quality == Vfx.Quality.LOW else 1.0)
	# Sul boss il raggio si ferma: lì brucia e schizza.
	_burn_t -= delta
	if sim.beam_end > -20.0 and _burn_t <= 0.0:
		_burn_t = 0.07
		Vfx.play(&"laser_burn", Vector2(nose.x, sim.beam_end), 1.0, PI)


func _update_flame(kind: StringName) -> void:
	var on := kind == &"flame"
	_flame.visible = on
	if not on:
		_stop_fire()
		return
	var nose := _nose()
	var half := Arsenal.FLAME_FAR + FLAME_MARGIN
	var length := Arsenal.FLAME_RANGE + 12.0
	_flame.position = Vector2(nose.x - half, nose.y - length + 3.0)
	_flame.size = Vector2(half * 2.0, length)
	Fx.set_param(_flame, &"time", sim.time)
	Fx.set_param(_flame, &"power", _power)
	Fx.set_param(_flame, &"near_half", (Arsenal.FLAME_NEAR + 2.0) / half)
	Fx.set_param(_flame, &"far_half", (Arsenal.FLAME_FAR + 4.0) / half)
	_nozzle.position = nose
	if _fire == null:
		_fire = Vfx.attach(&"dragon_flame", _nozzle)


func _stop_fire() -> void:
	if _fire != null:
		_fire.stop()
		_fire = null


func _update_wings(delta: float) -> void:
	var on := sim.weapon == &"wings" and sim.playing
	if on and _wings.is_empty():
		_make_wings()
	if _wings.is_empty():
		return
	_wing_t = move_toward(_wing_t, 1.0 if on else 0.0, delta / WING_TIME)
	if not on and _wing_t <= 0.0:
		_drop_wings()
		return
	# Entrano dai fianchi e da sotto, e se ne vanno per la stessa strada.
	var away := 1.0 - (1.0 - pow(1.0 - _wing_t, 3.0))
	var p := Vector2(sim.weapon_plane().x, sim.weapon_plane().y)
	for i in _wings.size():
		var side := signf(Arsenal.WING_AT[i].x)
		var at := p + Arsenal.WING_AT[i]
		at += Vector2(side * 170.0, 190.0) * away
		at.y += 0.0 if Settings.reduced_motion else sin(sim.time * 3.1 + i * 2.4) * 1.6
		var plane := _wings[i]
		plane.place(at, side * away * -0.35 + sim.weapon_plane().bank * 0.1, sim.weapon_plane().bank * 30.0 - side * away * 30.0, delta)
		plane.scale = Vector2.ONE * WING_SCALE


func _make_wings() -> void:
	var setup := Profile.setup_of(sim.pilot.id)
	var paint := PaintJob.material(sim.pilot.sprite, setup)
	_wing_t = 0.0
	for i in Arsenal.wingmen(sim).size():
		var plane := AircraftView.new().setup(sim.pilot.sprite, _shadows, 0.9)
		_flight.add_child(plane)
		plane.shadow.scale *= WING_SCALE
		if paint != null:
			plane.sprite.material = paint
		plane.place(Vector2(sim.weapon_plane().x, sim.field_h + 120.0), 0.0, 0.0, 0.0)
		_wings.append(plane)


func _drop_wings() -> void:
	for plane in _wings:
		if is_instance_valid(plane):
			plane.remove()
	_wings.clear()
	_wing_t = 0.0


func _on_taken(id: StringName) -> void:
	_flare = 1.0
	_flare_color = Arsenal.COLORS[id]
	Vfx.shockwave(Vector2(sim.weapon_plane().x, sim.weapon_plane().y), 70.0, 0.012, 0.35)


func _on_ended(id: StringName) -> void:
	if id != &"wings":
		Vfx.play(&"smoke_puff", _nose(), 1.6)


func _on_zap(path: PackedVector2Array) -> void:
	var sky := path[0].y < 0.0
	bolts.strike(path, sky)
	for i in range(1, path.size()):
		Vfx.play(&"tesla_hit", path[i], 1.5 if sky else 1.0)


func _on_rockets() -> void:
	var nose := _nose()
	Vfx.play(&"muzzle_flash_heavy", nose + Vector2(0.0, 4.0), 1.7)
	Vfx.play(&"smoke_puff", nose + Vector2(0.0, 30.0), 1.8)


func _on_wings() -> void:
	for plane in _wings:
		Vfx.play(&"muzzle_flash", plane.position + Vector2(0.0, -10.0), 0.9)


func _on_burst(at: Vector2, radius: float) -> void:
	Vfx.play(&"thunder_burst", at, radius / Arsenal.SPLASH)


func _draw_glow() -> void:
	if sim == null:
		return
	var spot := Fx.spot()
	var p := Vector2(sim.weapon_plane().x, sim.weapon_plane().y)
	if _flare > 0.0:
		var r := 16.0 + 54.0 * (1.0 - _flare)
		_glow.draw_arc(p, r, 0.0, TAU, 48, Color(_flare_color, _flare), 1.0 + 4.0 * _flare, true)
		_glow.draw_texture_rect(spot, Rect2(p - Vector2(r, r), Vector2(r, r) * 2.0), false, Color(_flare_color, _flare * 0.55))
	if not sim.playing or sim.twist.kind == Twist.JAM:
		return
	var nose := _nose()
	var beat := 1.0 if Settings.reduced_flashes else 0.86 + 0.14 * sin(sim.time * 41.0)
	if _beam.visible:
		_blob(spot, nose + Vector2(0.0, -1.0), 17.0 * beat, Color(Arsenal.COLORS[&"laser"], _power))
		_blob(spot, nose + Vector2(0.0, -1.0), 7.0 * beat, Color(1.0, 0.96, 0.9, _power))
		if sim.beam_end > -20.0:
			var hit := Vector2(sim.weapon_plane().x, sim.beam_end)
			_blob(spot, hit, 26.0 * beat, Color(Arsenal.COLORS[&"laser"], _power))
			_blob(spot, hit, 11.0 * beat, Color(1.0, 0.95, 0.85, _power))
	elif _flame.visible:
		_blob(spot, nose + Vector2(0.0, -4.0), 24.0 * beat, Color(1.0, 0.45, 0.1, 0.8 * _power))
		# Il riverbero del fuoco sul mondo.
		_blob(spot, nose + Vector2(0.0, -Arsenal.FLAME_RANGE * 0.55), 110.0, Color(1.0, 0.36, 0.05, 0.20 * _power))
	elif sim.weapon == &"tesla" and sim.phase != Sim.Phase.CLEAR:
		_blob(spot, nose, 11.0 * beat, Color(Arsenal.COLORS[&"tesla"], 0.85))


func _blob(spot: Texture2D, at: Vector2, r: float, color: Color) -> void:
	_glow.draw_texture_rect(spot, Rect2(at - Vector2(r, r), Vector2(r, r) * 2.0), false, color)
