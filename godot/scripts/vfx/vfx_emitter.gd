class_name VfxEmitter
extends RefCounted
## Maniglia di un effetto agganciato. Si ferma da solo quando l'oggetto sparisce; le particelle già nate finiscono la loro vita.

var intensity: float = 1.0
var target: Node2D
var offset: Vector2
var preset: VfxEmitterPreset
var scale: float = 1.0
## Colore del nastro al posto di quello del preset (le scie dell'officina); trasparente = quello del preset.
var tint := Color(0, 0, 0, 0)
var stopped: bool = false

var _last: Vector2 = Vector2.INF
var _due: PackedFloat32Array = []
var _ribbon: Line2D
var _times: PackedFloat64Array = []


func _init(p_preset: VfxEmitterPreset, p_target: Node2D, p_offset: Vector2, p_scale: float) -> void:
	preset = p_preset
	target = p_target
	offset = p_offset
	scale = p_scale
	_due.resize(preset.layers.size())


func stop() -> void:
	stopped = true


## Restituisce falso quando non ha più niente da fare e può essere tolto.
func tick(vfx: Node, stage: VfxStage, now: float, delta: float) -> bool:
	if not stopped and (not is_instance_valid(target) or not target.is_inside_tree()):
		stopped = true
	if not stopped and target.is_visible_in_tree() and intensity > 0.0:
		var here: Vector2 = target.get_global_transform() * offset
		if _last == Vector2.INF:
			_last = here
		var velocity: Vector2 = (here - _last) / maxf(delta, 0.0001)
		for i: int in preset.layers.size():
			_due[i] += preset.rates[i] * delta * intensity * vfx.density
			while _due[i] >= 1.0:
				_due[i] -= 1.0
				# Nascite distribuite lungo il tratto percorso: niente grumi a pochi fotogrammi al secondo.
				var back: float = _due[i] / maxf(preset.rates[i] * delta * intensity * vfx.density, 1.0)
				vfx.emit_layer(preset.layers[i], stage, here.lerp(_last, clampf(back, 0.0, 1.0)), scale, target.global_rotation, velocity, 1.0)
		_last = here
		if preset.ribbon_width > 0.0:
			_push_ribbon(stage, here, now)
	elif not stopped:
		# Nascosto o spento: alla ripresa si riparte da dove si trova, senza una striscia lungo il salto.
		_last = Vector2.INF
		if _ribbon:
			_ribbon.clear_points()
			_times.clear()
	if _ribbon:
		_age_ribbon(stage, now, delta)
	return not stopped or (_ribbon != null and _ribbon.get_point_count() > 1)


func release() -> void:
	if is_instance_valid(_ribbon):
		_ribbon.queue_free()
	_ribbon = null


func _push_ribbon(stage: VfxStage, here: Vector2, now: float) -> void:
	if _ribbon == null:
		_ribbon = Line2D.new()
		_ribbon.width = preset.ribbon_width * scale * stage.unit * maxf(1.0, preset.ribbon_tail)
		_ribbon.joint_mode = Line2D.LINE_JOINT_ROUND
		_ribbon.width_curve = _taper(preset.ribbon_tail)
		_ribbon.gradient = Gradient.new()
		var color := tint if tint.a > 0.0 else preset.ribbon_color
		_ribbon.gradient.colors = PackedColorArray([Color(color, 0.0), color])
		if preset.ribbon_shader:
			_ribbon.texture_mode = Line2D.LINE_TEXTURE_STRETCH      # senza, le UV lungo il nastro restano a zero
			_ribbon.material = ShaderMaterial.new()
			(_ribbon.material as ShaderMaterial).shader = preset.ribbon_shader
		stage.add_child(_ribbon)
		stage.move_child(_ribbon, 0)
	var p: Vector2 = stage.get_global_transform().affine_inverse() * here
	var n: int = _ribbon.get_point_count()
	# Un nastro largo non ha bisogno di punti fitti.
	var step: float = maxf(0.5, _ribbon.width * 0.05)
	if n > 0 and _ribbon.get_point_position(n - 1).distance_squared_to(p) < step * step:
		return
	_ribbon.add_point(p)
	_times.append(now)


func _age_ribbon(stage: VfxStage, now: float, delta: float) -> void:
	if stage.motion != Vector2.ZERO:
		for i: int in _ribbon.get_point_count():
			_ribbon.set_point_position(i, _ribbon.get_point_position(i) + stage.motion * delta)
	while _times.size() > 0 and now - _times[0] > preset.ribbon_time:
		_times.remove_at(0)
		_ribbon.remove_point(0)


static func _taper(tail: float) -> Curve:
	var c := Curve.new()
	c.add_point(Vector2(0.0, minf(tail, 1.0)))
	c.add_point(Vector2(1.0, minf(1.0 / tail, 1.0)))
	return c
