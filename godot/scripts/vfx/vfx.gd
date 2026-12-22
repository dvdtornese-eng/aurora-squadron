extends Node
## Vfx: unico punto di accesso agli effetti visivi. Va registrato come autoload "Vfx".
##
## Il gioco dice COSA è successo ("un caccia è esploso qui"), non come si disegna. Il sistema è solo grafica:
## usa un proprio generatore casuale e non tocca mai collisioni, punteggio, Engine.time_scale o la simulazione.
## Vedi docs/VFX.md.

## Un effetto è partito: utile per agganciare suoni e vibrazione.
signal played(id: StringName, position: Vector2, scale: float)
signal hit_stop_started
signal hit_stop_ended

enum Quality { LOW, MEDIUM, HIGH, ULTRA }

const WARM_GROUP := 3
const LIBRARY := "res://resources/vfx/library.tres"
const DENSITY: Array[float] = [0.4, 0.7, 1.0, 1.3]
const LIGHTS: Array[int] = [0, 0, 4, 8]
## Aloni e segni al suolo sono le superfici più larghe: nelle qualità basse si riducono, la forma dello scoppio no.
const GLOW_SIZE: Array[float] = [0.65, 0.82, 1.0, 1.0]
const DECAL_LIFE: Array[float] = [0.5, 0.75, 1.0, 1.0]
const HIT_FLASH_TIME: float = 0.07
const HIT_FLASH_GAP: float = 0.10
## Oltre questa durata l'orologio riparte da zero appena la scena è vuota, per non perdere precisione.
const CLOCK_RESET: float = 300.0

## Moltiplicatore del tempo del gioco: 1 normale, quasi 0 durante l'hit-stop. La simulazione lo applica al proprio delta.
var time_scale: float:
	get:
		return _hit_stop.scale
var quality: Quality = Quality.HIGH
## Fattore di quantità corrente: dipende dalla qualità scelta.
var density: float = 1.0
var tracers: VfxTracers
var shake_state := VfxShake.new()

var _unit: float = 1.0
var _library: VfxLibrary
var _presets: Dictionary[StringName, VfxPreset] = {}
var _emitter_presets: Dictionary[StringName, VfxEmitterPreset] = {}
var _ground: VfxStage
var _air: VfxStage
var _screen: VfxScreen
var _ambient: VfxAmbient
var _camera: Camera2D
var _camera_base: Vector2
var _camera_roll: float
var _hit_stop := VfxHitStop.new()
var _emitters: Array[VfxEmitter] = []
var _queue: Array[Dictionary] = []
var _lights: Array[PointLight2D] = []
var _light_state: Array[Vector2] = []     # (energia iniziale, secondi rimasti / durata)
var _flashing: Dictionary[int, float] = {}
var _now: float = 0.0
var _rng := RandomNumberGenerator.new()
var _reduced_motion: bool = false
var _reduced_flashes: bool = false
var _shake_level: float = 1.0
var _sun := Vector3(1.25, 1.15, 1.0)
var _ambient_color := Vector3(0.32, 0.38, 0.46)


func _ready() -> void:
	process_priority = 1000     # dopo il gioco: legge le posizioni già aggiornate


## Il catalogo si carica al primo uso e non all'avvio: sul web le sue immagini arrivano dopo il menu.
func _open_library() -> void:
	if _library != null:
		return
	_library = load(LIBRARY)
	for p: VfxPreset in _library.presets:
		_presets[p.id] = p
	for e: VfxEmitterPreset in _library.emitters:
		_emitter_presets[e.id] = e


## Collega il sistema alla scena di gioco.
## ground: livello dei mezzi a terra, sotto gli aerei. air: livello degli aerei.
## unit: pixel del progetto per ogni unità logica 360×640 (es. 3 se il gioco lavora a 1080×1920).
## screen_layer: CanvasLayer delle deformazioni, che deve stare sopra il mondo e sotto l'HUD.
func bind(ground: Node2D, air: Node2D, camera: Camera2D = null, unit: float = 1.0, screen_layer: int = 5) -> void:
	unbind()
	_open_library()
	_unit = unit
	_ground = VfxStage.new()
	_ground.name = "VfxGround"
	_air = VfxStage.new()
	_air.name = "VfxAir"
	for s: VfxStage in [_ground, _air]:
		s.unit = unit
	ground.add_child(_ground)
	air.add_child(_air)
	tracers = VfxTracers.new()
	tracers.name = "Tracers"
	tracers.z_index = 2         # sopra a tutto; z 1 resta al gioco per ciò che va davanti agli scoppi (monete, bonus)
	tracers.unit = unit
	tracers.setup(_library.tracers)
	air.add_child(tracers)
	_screen = VfxScreen.new()
	_screen.layer = screen_layer
	add_child(_screen)
	_ambient = VfxAmbient.new()
	_ambient.layer = screen_layer - 1
	add_child(_ambient)
	_camera = camera
	if camera:
		_camera_base = camera.offset
		_camera_roll = camera.rotation
	_make_lights()
	for parent: Node in [ground, air]:
		if not parent.tree_exiting.is_connected(unbind):
			parent.tree_exiting.connect(unbind)
	_apply_settings()


func unbind() -> void:
	if _screen == null:
		return
	for s: Variant in [_ground, _air]:
		if is_instance_valid(s) and s.get_parent() and s.get_parent().tree_exiting.is_connected(unbind):
			s.get_parent().tree_exiting.disconnect(unbind)
	clear()
	for n: Variant in [_ground, _air, tracers, _screen, _ambient]:
		if is_instance_valid(n):
			n.queue_free()
	_air = null
	_ground = null
	_screen = null
	_ambient = null
	_camera = null
	tracers = null
	_lights.clear()
	_light_state.clear()


func is_bound() -> bool:
	return is_instance_valid(_air) and is_instance_valid(_ground)


func has_effect(id: StringName) -> bool:
	_open_library()
	return _presets.has(id)


func effect_ids() -> Array[StringName]:
	_open_library()
	return _presets.keys()


func emitter_ids() -> Array[StringName]:
	_open_library()
	return _emitter_presets.keys()


## Fa partire un effetto. at: posizione globale. angle: rotazione dell'oggetto (0 = muso verso l'alto).
## velocity: velocità dell'oggetto colpito, in parte ereditata da fumo e detriti.
## follow: se l'effetto ha una catena (boss, navi), gli scoppi successivi inseguono questo nodo.
func play(id: StringName, at: Vector2, size: float = 1.0, angle: float = 0.0, velocity: Vector2 = Vector2.ZERO, follow: Node2D = null) -> void:
	var p: VfxPreset = _presets.get(id)
	if p == null:
		push_error("Effetto VFX sconosciuto: %s" % id)
		return
	if not is_bound():
		return
	var stage: VfxStage = _ground if p.on_ground else _air
	var pressure: float = maxf(stage.fields[VfxLayer.Field.FLIPBOOK].pressure(_now), stage.fields[VfxLayer.Field.SPARK].pressure(_now))
	var thin: float = density * lerpf(1.0, 0.35, clampf((pressure - 0.5) * 2.0, 0.0, 1.0) * (1.0 - p.priority))
	for l: VfxLayer in p.layers:
		if quality >= l.min_quality:
			emit_layer(l, stage, at, size, angle, velocity, thin)
	if p.shake > 0.0:
		shake(p.shake * clampf(size, 0.5, 1.5))
	if p.hit_stop > 0.0:
		hit_stop(p.hit_stop)
	if p.flash.a > 0.0:
		flash(p.flash)
	if p.shockwave_radius > 0.0:
		shockwave(at, p.shockwave_radius * size, p.shockwave_strength)
	if p.light_energy > 0.0:
		_light(at, p.light_radius * size, p.light_energy, p.light_color, p.light_time)
	_queue_chain(p, at, size, velocity, follow)
	played.emit(id, at, size)


## Aggancia un effetto continuo a un nodo. Si ferma con stop() o quando il nodo esce dalla scena.
func attach(id: StringName, target: Node2D, offset: Vector2 = Vector2.ZERO, size: float = 1.0) -> VfxEmitter:
	var p: VfxEmitterPreset = _emitter_presets.get(id)
	if p == null:
		push_error("Emettitore VFX sconosciuto: %s" % id)
		return null
	var e := VfxEmitter.new(p, target, offset, size)
	_emitters.append(e)
	return e


## Lampo bianco di uno sprite colpito. Il nodo deve usare shaders/vfx/sprite_fx.gdshader.
## Sotto una raffica continua lampeggia a intervalli, senza restare bianco.
func hit_flash(item: CanvasItem) -> void:
	if not is_bound():
		return
	var key: int = item.get_instance_id()
	if _flashing.get(key, 1.0) < HIT_FLASH_GAP:
		return
	_flashing[key] = 0.0
	item.set_instance_shader_parameter(&"hit_flash", 0.9)


func shake(amount: float, direction: Vector2 = Vector2.ZERO) -> void:
	if is_bound():
		shake_state.add(amount, direction)


func hit_stop(seconds: float) -> void:
	if is_bound() and _hit_stop.request(seconds):
		hit_stop_started.emit()


func flash(color: Color, duration: float = 0.16) -> void:
	if is_bound():
		_screen.add_flash(color, duration)


func shockwave(at: Vector2, radius: float, strength: float = 0.02, duration: float = 0.55) -> void:
	if is_bound():
		_screen.add_wave(_air, at, radius * _unit, strength, duration)


## Effetto ambientale continuo: rain, storm, ash, embers, spray, dust. Stringa vuota per spegnere.
func ambient(kind: StringName) -> void:
	if is_bound():
		_ambient.set_kind(kind, quality)


## Una sola particella di quell'effetto, per prepararne gli shader prima del volo (vedi ShaderWarmup).
func ambient_sample(kind: StringName) -> Node2D:
	return _ambient.sample(kind, quality)


func set_quality(value: Quality) -> void:
	quality = value
	_apply_settings()


## Riduce scossa, lampi e fermo immagine per chi è sensibile al movimento.
## Scelte del giocatore: forza delle scosse (0..1) e niente lampi a tutto schermo.
func set_comfort(shake_level: float, reduced_flashes: bool) -> void:
	_shake_level = shake_level
	_reduced_flashes = reduced_flashes
	_apply_settings()


func set_reduced_motion(value: bool) -> void:
	_reduced_motion = value
	_apply_settings()


## Luce dello scenario: tinge fumo, polvere e detriti (alba, tempesta, notte).
func set_lighting(sun: Color, ambient_light: Color) -> void:
	_sun = Vector3(sun.r, sun.g, sun.b)
	_ambient_color = Vector3(ambient_light.r, ambient_light.g, ambient_light.b)
	_apply_settings()


## Se la camera è ferma e scorre lo scenario: velocità con cui terreno e aria scorrono, in unità del progetto al secondo.
## Se invece è la camera a muoversi, non serve chiamarla.
func set_world_motion(ground_velocity: Vector2, air_velocity: Vector2) -> void:
	if is_bound():
		_ground.motion = ground_velocity
		_air.motion = air_velocity


## La scheda grafica prepara i suoi programmi la prima volta che disegna una cosa, e intanto ferma lo schermo: qui si prova tutto, un
## poco per fotogramma, prima di volare. `step` da 0 a `warm_steps` escluso: ogni campo da solo, poi con una luce accesa, poi gli effetti.
func warm(step: int, at: Vector2) -> void:
	clear()
	var fields: Array = _air.fields.keys()
	var first := fields.size() * (2 if has_lights() else 1)
	if step >= first:
		for id in effect_ids().slice((step - first) * WARM_GROUP, (step - first + 1) * WARM_GROUP):
			play(id, at)
		return
	for stage: VfxStage in [_ground, _air]:
		stage.spawn(fields[step % fields.size()], _now, _now, 1.0, stage.to_local(at), Vector2.ZERO, Color(20.0, 24.0, 1.0, 0.4), Color.WHITE)
	if step >= fields.size():
		_light(at, 120.0, 1.0, Color.WHITE, 1.0)


func warm_steps() -> int:
	return _air.fields.size() * (2 if has_lights() else 1) + ceili(effect_ids().size() / float(WARM_GROUP))


## Con la qualità media e bassa gli scoppi non illuminano il mondo: ogni shader si prepara una volta sola invece di due.
func has_lights() -> bool:
	return LIGHTS[quality] > 0


## Toglie subito tutto: cambio livello, riavvio, ritorno al menu.
func clear() -> void:
	_queue.clear()
	for e: VfxEmitter in _emitters:
		e.release()
	_emitters.clear()
	for key: int in _flashing:
		var item: CanvasItem = instance_from_id(key) as CanvasItem
		if is_instance_valid(item):
			item.set_instance_shader_parameter(&"hit_flash", 0.0)
	_flashing.clear()
	shake_state.reset()
	if _hit_stop.scale < 1.0:
		_hit_stop.reset()
		hit_stop_ended.emit()
	_now = 0.0          # a ogni livello l'orologio riparte: la precisione non cala nelle partite lunghe
	_rest_camera()
	if is_bound():
		_ground.clear()
		_air.clear()
		_screen.clear()
		_ambient.set_kind(&"", quality)
		tracers.begin()
		tracers.commit(0.0)
		for l: PointLight2D in _lights:
			l.visible = false


func _rest_camera() -> void:
	if not is_instance_valid(_camera):
		return
	_camera.offset = _camera_base
	if not _camera.ignore_rotation:
		_camera.rotation = _camera_roll


func stats() -> Dictionary:
	if not is_bound():
		return {}
	var recycled: int = 0
	for s: VfxStage in [_ground, _air]:
		for f: VfxField in s.fields.values():
			recycled += f.recycled
	return {particles = _ground.alive(_now) + _air.alive(_now), recycled = recycled, emitters = _emitters.size(), waves = _screen.active_waves(), queued = _queue.size()}


## Uso interno (effetti ed emettitori): scrive nei campi le particelle di uno strato.
func emit_layer(l: VfxLayer, stage: VfxStage, at: Vector2, size: float, angle: float, velocity: Vector2, amount: float) -> void:
	var inv: Transform2D = stage.get_global_transform().affine_inverse()
	var origin: Vector2 = inv * at
	var base_velocity: Vector2 = inv.basis_xform(velocity) * l.inherit
	var s: float = size * _unit
	var n: int = l.count
	if l.can_thin and n > 1:
		n = maxi(1, roundi(n * amount))
	var half: float = deg_to_rad(l.cone) * 0.5
	var turn: float = _rng.randf() * TAU
	for i: int in n:
		var dir_angle: float = angle + _rng.randf_range(-half, half)
		if l.even:
			dir_angle = angle + turn + TAU * (i + _rng.randf_range(-0.3, 0.3)) / n
		var dir: Vector2 = Vector2.UP.rotated(dir_angle)
		var v: Vector2 = dir * _rng.randf_range(l.speed.x, l.speed.y) * s + base_velocity
		var from: Vector2 = origin + dir * l.spread * s * sqrt(_rng.randf())
		var birth: float = _now + _rng.randf_range(l.delay.x, l.delay.y)
		var life: float = _rng.randf_range(l.life.x, l.life.y)
		var r: float = _rng.randf_range(l.size.x, l.size.y) * s
		var seed: float = _rng.randf() * 0.98
		var kind: int = l.kind + (_rng.randi_range(0, l.kind_spread) if l.kind_spread > 0 else 0)
		var rot: float = angle + _rng.randf_range(-l.spin, l.spin)
		var color: Color = l.color.lerp(l.color_b, _rng.randf())
		var custom: Color
		match l.field:
			VfxLayer.Field.FLIPBOOK:
				# La luce è già nei fotogrammi: niente rotazione piena, ma un caso su due è specchiato.
				rot = _rng.randf_range(-l.spin, l.spin) + (10.0 if _rng.randf() < 0.5 else 0.0)
				custom = Color(r, r * l.growth, rot, kind + l.opacity * 0.498)
				color.a = l.param
			VfxLayer.Field.SPARK, VfxLayer.Field.DEBRIS:
				custom = Color(r, l.param * (_rng.randf_range(0.5, 1.5) if l.field == VfxLayer.Field.DEBRIS else 1.0), l.drag, seed)
			VfxLayer.Field.FLASH:
				if kind == VfxLayer.Flash.GLOW:
					r *= GLOW_SIZE[quality]
				custom = Color(r, r * l.growth, rot, kind + seed)
			VfxLayer.Field.RING:
				custom = Color(r, r * l.growth, l.param, kind + seed)
			VfxLayer.Field.DECAL:
				life *= DECAL_LIFE[quality]
				custom = Color(r, l.growth, _rng.randf() * TAU, kind + seed)
		stage.spawn(l.field, _now, birth, life, from, v, custom, color)
		if l.trail_puffs > 0 and quality >= Quality.MEDIUM:
			_trail(l, stage, from, v, birth, life, s)


## Scia di un detrito: il percorso è noto in anticipo, quindi gli sbuffi si scrivono subito con nascita futura.
func _trail(l: VfxLayer, stage: VfxStage, from: Vector2, v: Vector2, birth: float, life: float, s: float) -> void:
	var smoke := Color(0.16, 0.15, 0.145, 0.0)
	for k: int in l.trail_puffs:
		var t: float = life * 0.92 * (k + 0.4) / l.trail_puffs
		var p: Vector2 = from + v * (1.0 - exp(-l.drag * t)) / maxf(l.drag, 0.001)
		var shrink: float = 1.0 - 0.6 * k / l.trail_puffs
		var r: float = l.trail_size * s * shrink * _rng.randf_range(0.8, 1.2)
		smoke.a = l.trail_heat * maxf(0.0, 1.0 - 1.6 * k / l.trail_puffs)
		var book: int = VfxLayer.Book.FIREBALL_A if smoke.a > 0.05 else VfxLayer.Book.SMOKE
		stage.spawn(VfxLayer.Field.FLIPBOOK, _now, birth + t, _rng.randf_range(0.7, 1.2), p, v * 0.04, Color(r * 0.6, r * 1.9, _rng.randf_range(-0.35, 0.35) + (10.0 if k % 2 else 0.0), book + 0.36 * shrink), smoke)


func _process(delta: float) -> void:
	if not is_bound():
		return
	var real: float = minf(delta, 0.1)      # dopo una pausa del sistema niente salti
	var scaled: float = real * _hit_stop.scale
	_now += scaled
	if _hit_stop.tick(real):
		hit_stop_ended.emit()
	for q: Dictionary in _queue:
		if is_instance_valid(q.follow):       # se poi il boss sparisce, la catena finisce dove è stato visto l'ultima volta
			q.at = (q.follow as Node2D).global_position + q.offset
	while not _queue.is_empty() and _queue[0].time <= _now:
		var next: Dictionary = _queue.pop_front()
		play(next.id, next.at, next.size, _rng.randf() * TAU, next.velocity)
	for i: int in range(_emitters.size() - 1, -1, -1):
		var e: VfxEmitter = _emitters[i]
		if not e.tick(self, _ground if e.preset.on_ground else _air, _now, scaled):
			e.release()
			_emitters.remove_at(i)
	_keep_on_top()
	_ground.tick(_now, scaled)
	_air.tick(_now, scaled)
	_screen.tick(real, scaled, _now)
	_tick_lights(scaled)
	_tick_hit_flashes(real)
	shake_state.tick(real)
	if is_instance_valid(_camera):
		_camera.offset = _camera_base + shake_state.offset * _unit
		if not _camera.ignore_rotation:
			_camera.rotation = _camera_roll + shake_state.roll
	if _now > CLOCK_RESET and _emitters.is_empty() and _queue.is_empty() and _ground.is_idle() and _air.is_idle():
		_now = 0.0


## I nemici entrano nei livelli dopo bind(): senza questo coprirebbero le esplosioni. I proiettili restano sopra a tutto.
func _keep_on_top() -> void:
	var own: Array[Node] = [_ground, _air, tracers]
	for i: int in own.size():
		var parent: Node = own[i].get_parent()
		var last: int = parent.get_child_count() - 1
		for j: int in range(i + 1, own.size()):
			if own[j].get_parent() == parent:
				last -= 1
		if own[i].get_index() < last:
			parent.move_child(own[i], -1)


func _queue_chain(p: VfxPreset, at: Vector2, size: float, velocity: Vector2, follow: Node2D) -> void:
	# L'effetto può partire lontano dall'origine del nodo seguito: conta solo di quanto il nodo si sposta da qui in poi.
	var start: Vector2 = at - follow.global_position if follow != null else Vector2.ZERO
	for i: int in p.chain_count:
		var offset: Vector2 = start + Vector2.RIGHT.rotated(_rng.randf() * TAU) * sqrt(_rng.randf()) * p.chain_radius * size * _unit
		var t: float = _now + p.chain_time * (i + _rng.randf_range(0.1, 0.9)) / p.chain_count
		_queue.append({time = t, id = p.chain[_rng.randi() % p.chain.size()], at = at + offset - start, offset = offset, size = size * _rng.randf_range(0.75, 1.15), velocity = velocity, follow = follow})
	if p.finale != &"":
		_queue.append({time = _now + p.chain_time, id = p.finale, at = at, offset = start, size = size, velocity = velocity, follow = follow})
	if p.chain_count > 0 or p.finale != &"":
		_queue.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.time < b.time)


func _make_lights() -> void:
	var tex := GradientTexture2D.new()
	tex.width = 128
	tex.height = 128
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.gradient = Gradient.new()
	tex.gradient.offsets = PackedFloat32Array([0.0, 0.3, 1.0])
	tex.gradient.colors = PackedColorArray([Color.WHITE, Color(0.45, 0.45, 0.45), Color.BLACK])
	for i: int in LIGHTS[Quality.ULTRA]:
		var l := PointLight2D.new()
		l.texture = tex
		l.height = 40.0 * _unit
		l.visible = false
		_air.add_child(l)
		_lights.append(l)
		_light_state.append(Vector2.ZERO)


func _light(at: Vector2, radius: float, energy: float, color: Color, duration: float) -> void:
	var best: int = -1
	for i: int in LIGHTS[quality]:
		if not _lights[i].visible:
			best = i
			break
		if best < 0 or _lights[i].energy < _lights[best].energy:
			best = i
	if best < 0 or (_lights[best].visible and _lights[best].energy > energy):
		return
	var l: PointLight2D = _lights[best]
	l.global_position = at
	l.texture_scale = radius * _unit / 64.0
	l.color = color
	l.energy = energy
	l.visible = true
	_light_state[best] = Vector2(energy, 1.0 / maxf(duration, 0.02))


## Una luce su tutto lo schermo, oppure nessuna luce: serve a preparare gli shader nelle due versioni (vedi ShaderWarmup).
func light_all(at: Vector2, on: bool) -> void:
	for l: PointLight2D in _lights:
		l.visible = false
	if on:
		_light(at, 1000.0, 1.0, Color.WHITE, 10.0)


func _tick_lights(delta: float) -> void:
	for i: int in _lights.size():
		var l: PointLight2D = _lights[i]
		if l.visible:
			l.energy -= _light_state[i].x * _light_state[i].y * delta
			l.visible = l.energy > 0.0


func _tick_hit_flashes(delta: float) -> void:
	for key: int in _flashing.keys():
		var item: CanvasItem = instance_from_id(key) as CanvasItem
		var t: float = _flashing[key] + delta
		_flashing[key] = t
		if not is_instance_valid(item):
			_flashing.erase(key)
			continue
		item.set_instance_shader_parameter(&"hit_flash", 0.9 * clampf(1.0 - t / HIT_FLASH_TIME, 0.0, 1.0))
		if t >= HIT_FLASH_GAP:
			_flashing.erase(key)


func _apply_settings() -> void:
	density = DENSITY[quality]
	shake_state.strength = 0.0 if _reduced_motion else _shake_level
	_hit_stop.enabled = not _reduced_motion
	if not is_bound():
		return
	_screen.warp_enabled = quality >= Quality.HIGH and not _reduced_motion
	_screen.flash_strength = 0.0 if _reduced_flashes else (0.25 if _reduced_motion else 1.0)
	var hdr: float = 1.5 if get_viewport().use_hdr_2d and RenderingServer.get_current_rendering_method() != "gl_compatibility" else 1.0
	for s: VfxStage in [_ground, _air]:
		s.set_param(&"sun_color", _sun)
		s.set_param(&"ambient_color", _ambient_color)
		s.set_param(&"hdr_gain", hdr)
		s.set_param(&"blend_frames", quality >= Quality.MEDIUM)
	(tracers.material as ShaderMaterial).set_shader_parameter(&"hdr_gain", hdr)
	for i: int in range(LIGHTS[quality], _lights.size()):
		_lights[i].visible = false
	if _ambient.current != &"":
		_ambient.set_kind(_ambient.current, quality)
