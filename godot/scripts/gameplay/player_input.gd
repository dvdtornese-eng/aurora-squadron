class_name PlayerInput
extends Node
## Legge tastiera, mouse, dito e controller e li passa alla simulazione.
## Il dito trascina l'aereo da dovunque si tocchi, senza coprirlo. Anche il mouse lo trascina: conta quanto si muove, non dov'è,
## perché in volo il puntatore non si vede e sugli schermi larghi può finire lontano dal campo.
## `Settings.sensitivity` vale qui, una volta sola, per tutti i comandi (prova: tests/ui/prova_comandi.gd).
##
## Levetta, croce e tasti non hanno la finezza di un dito: uno stesso comando deve bastare per correggere di poco e per attraversare
## lo schermo. Lo decide quanto dura la spinta: parte piano e in un attimo è piena (`_push`). Il volo di precisione rallenta e basta.

enum Device { MOUSE, TOUCH, KEYBOARD, GAMEPAD }

## Parte di velocità del primo istante, e secondi per arrivare a tutta. La sensibilità cambia questi, non la velocità piena:
## chi l'abbassa per mirare meglio deve ancora poter scappare dall'altra parte.
const FIRST := 0.3
const BUILD := 0.25
## Quanto è fine la levetta vicino al centro: 1 è in proporzione, di più è più fine. In fondo è sempre a tutta.
const CURVE := 1.25
## Velocità nel volo di precisione (L1 o Maiuscole tenuti giù).
const PRECISE := 0.35
## Il puntatore vicino al bordo della finestra ha poca strada: per farla bastare l'aereo ne fa di più, ma non oltre questo.
const EDGE_GAIN := 3.0
## Un salto della vista più grande di così, in un fotogramma, è lo schermo che ha cambiato misura.
const VIEW_JUMP := 12.0

signal device_changed(device: Device)

var sim: Sim: set = _set_sim
## Trasforma un punto dello schermo in un punto del campo.
var to_field := Callable()
var device := first_device()
var _finger := -1
var _grab := Vector2.ZERO
var _touch := Vector2.ZERO
var _pointer := Vector2.INF
## Punto del campo nell'angolo dello schermo: dice di quanto si è spostata la vista.
var _corner := Vector2.INF
## Da quanti secondi si spinge da quella parte, col segno del verso.
var _held := Vector2.ZERO


## Prima di qualunque tocco: sul web si riconosce dallo schermo, sui telefoni è sempre il dito.
static func first_device() -> Device:
	return Device.TOUCH if OS.has_feature("mobile") or (OS.has_feature("web") and DisplayServer.is_touchscreen_available()) else Device.MOUSE


func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS      # un dito si può alzare anche in pausa
	process_priority = -1                   # prima di GameView: il comando vale già in questo fotogramma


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


func _process(delta: float) -> void:
	if sim == null:
		return
	_ride_view()
	# Un asse alla volta: in diagonale si va veloci quanto in orizzontale e in verticale insieme.
	var axis := Vector2(Input.get_axis(&"move_left", &"move_right"), Input.get_axis(&"move_up", &"move_down"))
	# Una levetta gira in tondo e in diagonale si ferma a 0,7: la si riporta sul quadrato.
	if axis != Vector2.ZERO:
		axis *= axis.length() / maxf(absf(axis.x), absf(axis.y))
		axis = axis.clamp(-Vector2.ONE, Vector2.ONE)
	sim.input_axis = Vector2(_push(0, axis.x, delta), _push(1, axis.y, delta))
	if Input.is_action_pressed(&"precise"):
		sim.input_axis *= PRECISE
	sim.aim_help = Settings.aim_assist and (device == Device.GAMEPAD or device == Device.KEYBOARD)
	if axis != Vector2.ZERO:
		_finger = -1
		sim.input_target = Vector2.INF


## La vista si sposta di lato con l'aereo: senza questo l'aereo resterebbe indietro rispetto al dito che lo tiene.
func _ride_view() -> void:
	var corner: Vector2 = to_field.call(Vector2.ZERO)
	var step := corner - _corner
	_corner = corner
	if _finger >= 0 and sim.playing and not get_tree().paused and step != Vector2.ZERO and step.length() < VIEW_JUMP:
		_drag_by(step)


## La spinta di un asse, da quanto si preme e da quanto tempo. Cambiare verso è una correzione: riparte piano.
func _push(i: int, want: float, delta: float) -> float:
	if want == 0.0 or want * _held[i] < 0.0:
		_held[i] = 0.0
	if want == 0.0:
		return 0.0
	var feel: float = Settings.sensitivity
	var grown := minf(1.0, absf(_held[i]) * feel / BUILD)
	_held[i] += signf(want) * delta
	return signf(want) * pow(absf(want), CURVE / sqrt(feel)) * lerpf(minf(1.0, FIRST * feel), 1.0, grown * grown) * maxf(1.0, feel)


## Il dito alzato conta sempre: anche in pausa, sopra un pulsante o a partita finita. Così il puntatore, che si segue dovunque sia.
func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and event.device != InputEvent.DEVICE_ID_EMULATION:
		_on_pointer(event.position)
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
	elif Input.is_action_just_pressed_by_event(&"special", event):
		sim.use_special()
	elif event is InputEventScreenTouch:
		_on_touch(event)
	elif event is InputEventScreenDrag and event.index == _finger:
		_use(Device.TOUCH)
		_drag_by((to_field.call(event.position) - to_field.call(event.position - event.relative)) * Settings.sensitivity)
	elif event is InputEventMouse and event.device != InputEvent.DEVICE_ID_EMULATION:
		_on_mouse(event)


func _drag_by(step: Vector2) -> void:
	_touch += step
	# Oltre il bordo il dito non accumula strada: tornando indietro l'aereo risponde subito.
	var goal := (_touch + _grab).clamp(_low(), _high())
	_touch = goal - _grab
	sim.input_target = goal


func _on_touch(event: InputEventScreenTouch) -> void:
	_use(Device.TOUCH)
	if event.pressed and (_finger < 0 or _finger == event.index):
		_finger = event.index
		_touch = to_field.call(event.position)
		_grab = Vector2(sim.player.x, sim.player.y) - _touch


func _on_mouse(event: InputEventMouse) -> void:
	_use(Device.MOUSE)
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_LEFT:
			sim.use_missiles()
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			sim.use_bomb()
		elif event.button_index == MOUSE_BUTTON_MIDDLE:
			sim.use_special()


static func _low() -> Vector2:
	return Vector2(Player.MARGIN, Player.TOP)


func _high() -> Vector2:
	return Vector2(K.W - Player.MARGIN, sim.field_h - Player.BOTTOM)


## Il puntatore si è spostato: l'aereo fa la stessa strada, da dov'è diretto.
func _on_pointer(at: Vector2) -> void:
	var from := _pointer
	_pointer = at      # si segue anche in pausa: alla ripresa conta solo quello che si muove da lì
	if sim == null or not sim.playing or get_tree().paused or not from.is_finite() or at == from:
		return
	_use(Device.MOUSE)
	var goal := sim.input_target if sim.input_target.is_finite() else Vector2(sim.player.x, sim.player.y)
	var old: Vector2 = to_field.call(from)
	var step: Vector2 = to_field.call(at) - old
	var window := get_viewport().get_visible_rect().size
	for i in 2:
		var ahead := step[i] > 0.0
		var room := absf((_high() if ahead else _low())[i] - goal[i])
		var way := absf((to_field.call(window if ahead else Vector2.ZERO) as Vector2)[i] - old[i])
		goal[i] += step[i] * maxf(Settings.sensitivity, minf(EDGE_GAIN, room / maxf(way, 1.0)))
	sim.input_target = goal.clamp(_low(), _high())
