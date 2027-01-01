class_name Bindings
extends RefCounted
## Comandi scelti dal giocatore per tastiera e controller, salvati in user://controls.cfg.
## Le frecce volano sempre e le voci dei menu (frecce, Invio, Esc) non cambiano mai: non si può restare chiusi fuori.

const PATH := "user://controls.cfg"
const KEYS: Array[StringName] = [&"move_up", &"move_down", &"move_left", &"move_right", &"missiles", &"bomb", &"special", &"precise"]
const BUTTONS: Array[StringName] = [&"missiles", &"bomb", &"special", &"precise"]
const ARROWS: Array[int] = [KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT]
## Azioni con un compito fisso: i loro tasti non si possono dare ad altro.
const FIXED: Array[StringName] = [&"pause", &"mute", &"toggle_fullscreen", &"skip_training"]
## Pulsanti del controller nei menu: Godot di suo ci mette solo le direzioni.
const MENU := {&"ui_accept": JOY_BUTTON_A, &"ui_cancel": JOY_BUTTON_B, &"ui_page_up": JOY_BUTTON_LEFT_SHOULDER, &"ui_page_down": JOY_BUTTON_RIGHT_SHOULDER,
		&"ui_home": -1 - JOY_AXIS_TRIGGER_LEFT, &"ui_end": -1 - JOY_AXIS_TRIGGER_RIGHT}

## L'ultimo controller usato.
static var pad := 0
static var _path := PATH
## Windows, nel browser o installato: lì cinque colpi di Maiuscole aprono la finestra «Tasti permanenti» sopra il gioco.
static var windows := OS.has_feature("web_windows") or OS.has_feature("windows")


static func start(path := PATH) -> void:
	_path = path
	_defaults()
	var cfg := ConfigFile.new()
	if cfg.load(path) != OK:
		return
	for a in KEYS:
		var code: Variant = cfg.get_value("keys", a, 0)
		if code is int and code != 0:
			_put(a, _key_event(code))
	for a in BUTTONS:
		var code: Variant = cfg.get_value("pad", a, null)
		if code is int:
			_put(a, _pad_event(code))


static func reset() -> void:
	DirAccess.remove_absolute(_path)
	_defaults()


static func _defaults() -> void:
	InputMap.load_from_project_settings()
	if windows:
		_put(&"precise", _key_event(KEY_Z))
	for a: StringName in MENU:
		InputMap.action_add_event(a, _pad_event(MENU[a]))


## Il tasto di un'azione (codice fisico, cioè la posizione sulla tastiera). Per il volo, quello oltre alla freccia.
static func key(action: StringName) -> int:
	for e in InputMap.action_get_events(action):
		if e is InputEventKey and _code(e) not in ARROWS:
			return _code(e)
	return 0


## Il pulsante del controller di un'azione: da 0 in su i pulsanti, sotto zero i grilletti (-1 - asse).
static func button(action: StringName) -> int:
	for e in InputMap.action_get_events(action):
		if e is InputEventJoypadButton:
			return e.button_index
		if e is InputEventJoypadMotion:
			return -1 - e.axis
	return 0


## Falso se il tasto ha già un compito fisso. Se era di un'altra azione, le due si scambiano.
static func set_key(action: StringName, code: int) -> bool:
	if code in ARROWS or _is_fixed(_key_event(code)):
		return false
	_swap(action, KEYS, key, code, _key_event)
	return true


static func set_button(action: StringName, code: int) -> bool:
	if code in [JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_RIGHT] or _is_fixed(_pad_event(code)):
		return false
	_swap(action, BUTTONS, button, code, _pad_event)
	return true


static func key_name(action: StringName) -> String:
	var code := key(action)
	if DisplayServer.get_name() != "headless" and OS.has_feature("pc"):      # altrove Godot non conosce la disposizione dei tasti
		code = DisplayServer.keyboard_get_label_from_physical(code)
	return OS.get_keycode_string(code).to_upper()


static func _swap(action: StringName, all: Array[StringName], read: Callable, code: int, make: Callable) -> void:
	var before: int = read.call(action)
	for other in all:
		if other != action and InputMap.action_has_event(other, make.call(code)):
			_put(other, make.call(before))
	_put(action, make.call(code))
	var cfg := ConfigFile.new()
	for a in KEYS:
		cfg.set_value("keys", a, key(a))
	for a in BUTTONS:
		cfg.set_value("pad", a, button(a))
	cfg.save(_path)


## Un solo tasto (o pulsante) per azione, più le frecce e la levetta che restano dove sono.
static func _put(action: StringName, event: InputEvent) -> void:
	for e in InputMap.action_get_events(action):
		if e is InputEventKey == (event is InputEventKey) and not (e is InputEventKey and _code(e) in ARROWS):
			InputMap.action_erase_event(action, e)
	InputMap.action_add_event(action, event)


static func _is_fixed(event: InputEvent) -> bool:
	return FIXED.any(func(a: StringName) -> bool: return InputMap.action_has_event(a, event))


static func _code(e: InputEventKey) -> int:
	return e.physical_keycode if e.physical_keycode != 0 else e.keycode


static func _key_event(code: int) -> InputEventKey:
	var e := InputEventKey.new()
	e.physical_keycode = code as Key
	return e


static func _pad_event(code: int) -> InputEvent:
	if code < 0:
		var m := InputEventJoypadMotion.new()
		m.device = -1
		m.axis = (-1 - code) as JoyAxis
		m.axis_value = 1.0
		return m
	var b := InputEventJoypadButton.new()
	b.device = -1
	b.button_index = code as JoyButton
	return b
