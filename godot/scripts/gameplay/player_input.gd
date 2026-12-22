class_name PlayerInput
extends Node
## Legge tastiera, mouse, dito e controller e li passa alla simulazione.
## Il dito trascina l'aereo da dovunque si tocchi, senza coprirlo; il mouse lo guida direttamente.

enum Device { MOUSE, TOUCH, KEYBOARD, GAMEPAD }

signal device_changed(device: Device)

var sim: Sim: set = _set_sim
## Trasforma un punto dello schermo in un punto del campo.
var to_field := Callable()
var device := first_device()
var _finger := -1
var _grab := Vector2.ZERO
var _touch := Vector2.ZERO


## Prima di qualunque tocco: sul web si riconosce dallo schermo, sui telefoni è sempre il dito.
static func first_device() -> Device:
	return Device.TOUCH if OS.has_feature("mobile") or (OS.has_feature("web") and DisplayServer.is_touchscreen_available()) else Device.MOUSE


func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS      # un dito si può alzare anche in pausa


func _use(d: Device) -> void:
	if d != device:
		device = d
		device_changed.emit(d)


func release() -> void:
	_finger = -1


func _set_sim(value: Sim) -> void:
	if value != null and value != sim:
		value.stage_started.connect(_on_stage_started)
	sim = value


## Il quadro nuovo rimette l'aereo al centro: un dito rimasto giù lo guida da lì.
func _on_stage_started(_n: int) -> void:
	_grab = Vector2(sim.player.x, sim.player.y) - _touch


func _process(_delta: float) -> void:
	if sim == null:
		return
	# Un asse alla volta: in diagonale si va veloci quanto in orizzontale e in verticale insieme.
	var axis := Vector2(Input.get_axis(&"move_left", &"move_right"), Input.get_axis(&"move_up", &"move_down"))
	sim.input_axis = axis
	if axis != Vector2.ZERO:
		_finger = -1
		sim.input_target = Vector2.INF


## Il dito alzato conta sempre: anche in pausa, sopra un pulsante o a partita finita.
func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch and not event.pressed and event.index == _finger:
		_finger = -1      # l'aereo finisce il movimento già chiesto


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey:
		_use(Device.KEYBOARD)
	elif event is InputEventJoypadButton or (event is InputEventJoypadMotion and absf(event.axis_value) > 0.3):
		_use(Device.GAMEPAD)
	if sim == null or not sim.playing or get_tree().paused:
		return
	# «Appena premuto», non «premuto»: un grilletto manda decine di eventi mentre scende e ognuno varrebbe un lancio.
	if Input.is_action_just_pressed_by_event(&"bomb", event):
		sim.use_bomb()
	elif Input.is_action_just_pressed_by_event(&"missiles", event):
		sim.use_missiles()
	elif event is InputEventScreenTouch:
		_on_touch(event)
	elif event is InputEventScreenDrag and event.index == _finger:
		_use(Device.TOUCH)
		_touch += (to_field.call(event.position) - to_field.call(event.position - event.relative)) * Settings.touch_sensitivity
		# Oltre il bordo il dito non accumula strada: tornando indietro l'aereo risponde subito.
		var goal := (_touch + _grab).clamp(Vector2(Player.MARGIN, Player.TOP), Vector2(K.W - Player.MARGIN, sim.field_h - Player.BOTTOM))
		_touch = goal - _grab
		sim.input_target = goal
	elif event is InputEventMouse and event.device != InputEvent.DEVICE_ID_EMULATION:
		_on_mouse(event)


func _on_touch(event: InputEventScreenTouch) -> void:
	_use(Device.TOUCH)
	if event.pressed and (_finger < 0 or _finger == event.index):
		_finger = event.index
		_touch = to_field.call(event.position)
		_grab = Vector2(sim.player.x, sim.player.y) - _touch


func _on_mouse(event: InputEventMouse) -> void:
	_use(Device.MOUSE)
	if event is InputEventMouseMotion:
		sim.input_target = to_field.call(event.position)
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_LEFT:
			sim.use_missiles()
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			sim.use_bomb()
