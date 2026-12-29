extends Node
## L'app per iPad aperta sul Mac: il puntatore che arriva da platforms/ios/puntatore.swift diventa un mouse, come nel browser.
## Godot su iOS vede solo tocchi, cioè il puntatore mentre si preme. Qui i tocchi si fermano e al loro posto partono movimenti e clic.
## Deve stare in fondo alla radice: gli eventi arrivano prima agli ultimi nodi.

const PLACE := "AURORA_POINTER"      # c'è solo sul Mac: lo guarda DeviceProfile

var _at := Vector2.INF
var _button := MOUSE_BUTTON_NONE
var _scrolled := 0.0


func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	process_priority = -2      # prima di PlayerInput: il movimento vale già in questo fotogramma
	Input.emulate_mouse_from_touch = false


func _exit_tree() -> void:
	Input.emulate_mouse_from_touch = true


func _process(_delta: float) -> void:
	_follow()


func _input(event: InputEvent) -> void:
	if event is InputEventScreenDrag:
		get_viewport().set_input_as_handled()
	elif event is InputEventScreenTouch:
		get_viewport().set_input_as_handled()
		if event.pressed == (_button != MOUSE_BUTTON_NONE):
			return      # tenendo premuto, dopo mezzo secondo Godot manda un secondo tocco
		_follow()
		if event.pressed:
			_button = [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT, MOUSE_BUTTON_MIDDLE][clampi(roundi(_said()[2]), 0, 3)]
		var click := InputEventMouseButton.new()
		click.button_index = _button
		click.pressed = event.pressed
		if not event.pressed:
			_button = MOUSE_BUTTON_NONE
		_send(click)


## Dov'è il puntatore, da 0 a 1 nella finestra, il pulsante giù (1 sinistro, 2 destro, 3 centrale) e quanto si è scorso con due dita.
func _said() -> PackedFloat64Array:
	return OS.get_environment(PLACE).split_floats(" ", false)


## Un movimento, se il puntatore non è più dov'era, e lo scorrimento.
func _follow() -> void:
	var said := _said()
	if said[0] < 0.0 or said[1] < 0.0 or said[0] > 1.0 or said[1] > 1.0:
		return
	_scroll(said[3])
	var at := Vector2(said[0], said[1]) * Vector2(get_window().size)
	if at == _at:
		return
	var move := InputEventMouseMotion.new()
	move.relative = at - _at if _at.is_finite() else Vector2.ZERO
	_at = at
	_send(move)


## Come la rotella nel browser, ma a misura: `ScrollContainer` va avanti di un ottavo di quello che si vede per ogni scatto intero.
func _scroll(total: float) -> void:
	var step := total - _scrolled
	if step == 0.0 or not _at.is_finite():
		return
	_scrolled = total
	var wheel := InputEventMouseButton.new()
	wheel.button_index = MOUSE_BUTTON_WHEEL_UP if step > 0.0 else MOUSE_BUTTON_WHEEL_DOWN
	wheel.factor = absf(step) * 10.0
	for down: bool in [true, false]:
		var event := wheel.duplicate() as InputEventMouseButton
		event.pressed = down
		_send(event)


func _send(event: InputEventMouse) -> void:
	event.position = _at
	event.global_position = _at
	if _button != MOUSE_BUTTON_NONE:
		event.button_mask = 1 << (_button - 1) as MouseButtonMask
	Input.parse_input_event(event)
	Input.flush_buffered_events()
