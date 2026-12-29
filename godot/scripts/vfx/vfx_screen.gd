class_name VfxScreen
extends CanvasLayer
## Effetti a schermo intero: deformazione delle onde d'urto e lampo. Sta sopra il mondo e sotto l'HUD.

const MAX_WAVES: int = 6
## Fotosensibilità: mai più di 3 lampi al secondo.
const MIN_FLASH_GAP: float = 0.34

var warp_enabled: bool = true
var flash_strength: float = 1.0

var _warp := ColorRect.new()
var _flash := ColorRect.new()
var _material := ShaderMaterial.new()
var _waves: Array[Dictionary] = []
var _flash_alpha: float = 0.0
var _flash_decay: float = 1.0
var _since_flash: float = 1.0


func _init() -> void:
	_material.shader = preload("res://shaders/vfx/screen_warp.gdshader")
	_warp.material = _material
	for r: ColorRect in [_warp, _flash]:
		if r == _flash:      # il rettangolo delle onde si stringe attorno agli anelli, a ogni fotogramma
			r.set_anchors_preset(Control.PRESET_FULL_RECT)
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		r.visible = false
		add_child(r)


## position in coordinate del canvas del mondo; radius in pixel del mondo.
func add_wave(world: CanvasItem, position: Vector2, radius: float, strength: float, duration: float) -> void:
	if not warp_enabled:
		return
	if _waves.size() >= MAX_WAVES:
		_waves.pop_front()
	_waves.append({world = world, position = position, radius = radius, strength = strength, duration = duration, age = 0.0})


func add_flash(color: Color, duration: float) -> void:
	var alpha: float = color.a * flash_strength
	if alpha <= 0.01 or _since_flash < MIN_FLASH_GAP:
		return
	_since_flash = 0.0
	_flash.color = Color(color, alpha)
	_flash_alpha = alpha
	_flash_decay = alpha / maxf(duration, 0.02)
	_flash.visible = true


func tick(delta: float, scaled_delta: float, now: float) -> void:
	_since_flash += delta
	if _flash.visible:
		_flash_alpha -= _flash_decay * delta
		_flash.color.a = maxf(_flash_alpha, 0.0)
		_flash.visible = _flash_alpha > 0.0
	if _waves.is_empty():
		_warp.visible = false
		return
	var view: Vector2 = _warp.get_viewport_rect().size
	var data := PackedVector4Array()
	var shape := PackedVector2Array()
	var area := Rect2()
	for i: int in range(_waves.size() - 1, -1, -1):
		var w: Dictionary = _waves[i]
		w.age += scaled_delta
		if w.age >= w.duration or not is_instance_valid(w.world):
			_waves.remove_at(i)
			continue
		var xf: Transform2D = (w.world as CanvasItem).get_canvas_transform()
		# Coordinate logiche, senza lo stiramento della finestra: valgono a ogni risoluzione.
		var t: float = w.age / w.duration
		var ease_out: float = 1.0 - pow(1.0 - t, 2.6)
		var uv: Vector2 = xf * (w.position as Vector2) / view
		var r: float = w.radius * xf.get_scale().y / view.y
		data.append(Vector4(uv.x, uv.y, r * ease_out, w.strength * (1.0 - t) * (1.0 - t)))
		var thickness: float = maxf(r * lerpf(0.20, 0.11, t), 0.012)
		shape.append(Vector2(thickness, (1.0 - t) * minf(w.strength * 22.0, 1.0)))
		# Oltre tre spessori dall'anello la deformazione è nulla: lì lo schermo non si ridisegna.
		var reach: float = (r * ease_out + thickness * 3.0) * view.y
		var bounds := Rect2(uv * view, Vector2.ZERO).grow(reach)
		area = bounds if area.size == Vector2.ZERO else area.merge(bounds)
	area = area.intersection(Rect2(Vector2.ZERO, view))
	_warp.visible = not data.is_empty() and area.has_area()
	_warp.position = area.position
	_warp.size = area.size
	if not _warp.visible:
		return
	_material.set_shader_parameter(&"wave_count", data.size())
	data.resize(MAX_WAVES)
	shape.resize(MAX_WAVES)
	_material.set_shader_parameter(&"waves", data)
	_material.set_shader_parameter(&"shape", shape)
	_material.set_shader_parameter(&"aspect", view.x / view.y)
	_material.set_shader_parameter(&"now", now)


func active_waves() -> int:
	return _waves.size()


func clear() -> void:
	_waves.clear()
	_warp.visible = false
	_flash.visible = false
	_flash_alpha = 0.0
