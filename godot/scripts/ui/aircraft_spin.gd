class_name AircraftSpin
extends Control
## L'aereo dell'hangar: 36 viste a 10 gradi l'una, da girare con il dito, il mouse o le frecce.
## Tiene in memoria solo l'aereo mostrato. Sul web le viste degli altri aerei arrivano dopo l'hangar: intanto c'è un disegno fermo.

const FOLDER := "res://assets/hangar/"
## Disegno piccolo degli aerei che hanno un pacco loro.
const SMALL := "res://assets/ui/art/hangar_planes/%s.webp"
## Chi scorre la fila di volti in fretta non fa partire un download per ogni aereo che passa.
const ASK_AFTER := 0.35

var yaw := 0.0
var zoom := 1.6
## Quanto dondola: appeso al gancio o in volo.
var sway := 1.0
var _info: Dictionary = {}
var _sheets: Array[Texture2D] = []
var _sprite: StringName = &""
var _still: Texture2D
var _speed := 0.0
var _ask_in := 0.0
var _target := NAN
var _t := randf() * 10.0
var _grabbed := false
## L'allestimento dell'officina da mostrare, e i materiali dei due fogli dell'hangar.
var _setup: Dictionary = {}
var _paint: Array[ShaderMaterial] = []
var _sheet := -1


func _ready() -> void:
	ExtraPack.mounted.connect(func(pack: StringName) -> void:
		if _sheets.is_empty() and not _sprite.is_empty():
			show_aircraft(_sprite, true, _setup)
		elif pack == PaintJob.pack_of(_sprite):
			repaint(_setup))


## Cambia vernice all'aereo mostrato senza farlo ripartire.
func repaint(setup: Dictionary) -> void:
	_setup = setup
	_paint.clear()
	_sheet = -1
	material = null
	if Garage.painted(setup):
		ExtraPack.hurry(PaintJob.pack_of(_sprite))
		for tag: String in ["a", "b"]:
			var m := PaintJob.material(_sprite, setup, tag, true)
			if m != null:
				_paint.append(m)
	queue_redraw()


func show_aircraft(sprite: StringName, spin_in := true, setup: Dictionary = {}) -> void:
	var all: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(FOLDER + "manifest.json"))
	_info = all[String(sprite)]
	_sprite = sprite
	_sheets.clear()
	_still = null
	_ask_in = 0.0 if ExtraPack.has(ExtraPack.gallery_of(sprite)) else ASK_AFTER
	if ResourceLoader.exists(FOLDER + String(_info.files[0])):
		for file: String in _info.files:
			_sheets.append(load(FOLDER + file))
	else:
		for file: String in [FlightView.FOLDER % sprite, SMALL % sprite]:
			if _still == null and ResourceLoader.exists(file):
				_still = load(file)
	yaw = 0.0
	_speed = 0.0
	_target = NAN
	if spin_in and not Settings.reduced_motion:
		yaw = -300.0
		_target = 0.0
	repaint(setup)


func _process(delta: float) -> void:
	if _info.is_empty() or not is_visible_in_tree():
		return
	_t += delta
	if _ask_in > 0.0:
		_ask_in -= delta
		if _ask_in <= 0.0:
			ExtraPack.hurry(ExtraPack.gallery_of(_sprite))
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
	if _sheets.is_empty() and _still == null:
		return
	var calm := 0.0 if Settings.reduced_motion else sway
	draw_set_transform(size / 2.0 + Vector2(4.0 * sin(_t * 0.7), 7.0 * sin(_t * 1.1)) * calm, deg_to_rad(0.9 * sin(_t * 0.83)) * calm, Vector2.ONE * zoom)
	if _sheets.is_empty():
		var room := Vector2(_info.w, _info.h) * float(_info.scale)
		var still := _still.get_size() * minf(room.x / _still.get_width(), room.y / _still.get_height())
		draw_texture_rect(_still, Rect2(-still / 2.0, still), false)
	else:
		var n := posmod(roundi(yaw / float(_info.yaw_step)), int(_info.frames))
		var per := int(_info.per_file)
		var tex := _sheets[mini(n / per, _sheets.size() - 1)]
		var sheet := mini(n / per, _sheets.size() - 1)
		if sheet != _sheet:
			_sheet = sheet
			# Il materiale vale per tutto il controllo: un foglio, la sua mappa.
			material = _paint[sheet] if sheet < _paint.size() else null
		var cell := Vector2(tex.get_width() / float(_info.cols), tex.get_height() / float(_info.rows))
		var i := n % per
		draw_texture_rect_region(tex, Rect2(-cell / 2.0, cell), Rect2(Vector2(i % int(_info.cols), i / int(_info.cols)) * cell, cell))
	draw_set_transform(Vector2.ZERO)
