class_name AircraftSpin
extends Control
## L'aereo dell'hangar: 36 viste a 10 gradi l'una, da girare con il dito, il mouse o le frecce.
## Tiene in memoria solo l'aereo mostrato.

const FOLDER := "res://assets/hangar/"

var yaw := 0.0
var zoom := 1.6
## Quanto dondola: appeso al gancio o in volo.
var sway := 1.0
var _info: Dictionary = {}
var _sheets: Array[Texture2D] = []
var _speed := 0.0
var _target := NAN
var _t := randf() * 10.0
var _grabbed := false


func show_aircraft(sprite: StringName, spin_in := true) -> void:
	var all: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(FOLDER + "manifest.json"))
	_info = all[String(sprite)]
	_sheets.clear()
	for file: String in _info.files:
		_sheets.append(load(FOLDER + file))
	yaw = 0.0
	_speed = 0.0
	_target = NAN
	if spin_in and not Settings.reduced_motion:
		yaw = -300.0
		_target = 0.0
	queue_redraw()


func _process(delta: float) -> void:
	if _info.is_empty() or not is_visible_in_tree():
		return
	_t += delta
	if not is_nan(_target):
		yaw = lerpf(yaw, _target, 1.0 - exp(-4.2 * delta))
		if absf(yaw - _target) < 1.0:
			yaw = _target
			_target = NAN
	elif not _grabbed and absf(_speed) > 1.0:
		yaw += _speed * delta
		_speed *= exp(-2.6 * delta)
	if not Settings.reduced_motion or _grabbed or not is_nan(_target):
		queue_redraw()


func turn(degrees: float) -> void:
	_target = (yaw if is_nan(_target) else _target) + degrees


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_grabbed = event.pressed
		_target = NAN
		if event.pressed:
			_speed = 0.0
	elif event is InputEventMouseMotion and _grabbed:
		var d: float = event.relative.x * 0.36
		yaw += d
		_speed = lerpf(_speed, d / maxf(get_process_delta_time(), 0.004), 0.4)


func _draw() -> void:
	if _sheets.is_empty():
		return
	var n := posmod(roundi(yaw / float(_info.yaw_step)), int(_info.frames))
	var per := int(_info.per_file)
	var tex := _sheets[mini(n / per, _sheets.size() - 1)]
	var cell := Vector2(tex.get_width() / float(_info.cols), tex.get_height() / float(_info.rows))
	var i := n % per
	var src := Rect2(Vector2(i % int(_info.cols), i / int(_info.cols)) * cell, cell)
	var calm := 0.0 if Settings.reduced_motion else sway
	draw_set_transform(size / 2.0 + Vector2(4.0 * sin(_t * 0.7), 7.0 * sin(_t * 1.1)) * calm, deg_to_rad(0.9 * sin(_t * 0.83)) * calm, Vector2.ONE * zoom)
	draw_texture_rect_region(tex, Rect2(-cell / 2.0, cell), src)
	draw_set_transform(Vector2.ZERO)
