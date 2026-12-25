class_name ControlsScreen
extends UiScreen
## I comandi per dito, mouse, tastiera e controller. Quelli di tastiera e controller si cambiano: si sceglie la riga e si preme il nuovo.

const TABS := ["TOUCH", "MOUSE", "KEYBOARD", "CONTROLLER"]
## Nella stessa posizione di TABS.
const DEVICES: Array[PlayerInput.Device] = [PlayerInput.Device.TOUCH, PlayerInput.Device.MOUSE, PlayerInput.Device.KEYBOARD, PlayerInput.Device.GAMEPAD]
const NAMES := {
	&"move_up": "Fly up", &"move_down": "Fly down", &"move_left": "Fly left", &"move_right": "Fly right",
	&"missiles": "Homing missiles", &"bomb": "Bomb", &"special": "Special move", &"precise": "Slow, precise flight (hold)",
}
const PATIENCE := 8.0

var _head: HBoxContainer
var _bar: HBoxContainer
var _panel: PanelContainer
var _list: VBoxContainer
var _note: Label
var _tab := 0
var _waiting: Row
var _left := 0.0


## Una riga: a sinistra cosa fa, a destra con che cosa.
class Row extends Control:
	signal chosen

	var title := ""
	var signs: Array = []
	var words := ""
	var action: StringName
	var waiting := false

	func _init() -> void:
		custom_minimum_size.y = 92
		mouse_filter = Control.MOUSE_FILTER_STOP

	func _ready() -> void:
		if action != &"":
			focus_mode = Control.FOCUS_ALL
			mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		focus_entered.connect(func() -> void:
			if not UiButton.quiet_focus:
				Audio.suona(&"ui_sposta")
			queue_redraw())
		focus_exited.connect(queue_redraw)

	func _gui_input(event: InputEvent) -> void:
		if action != &"" and (event.is_action_pressed(&"ui_accept") or (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT)):
			accept_event()
			chosen.emit()

	func _draw() -> void:
		var mid := size.y / 2.0
		draw_line(Vector2(0, size.y), Vector2(size.x, size.y), Color(UiStyle.NAVY, 0.5), 2.0)
		draw_line(Vector2(0, size.y + 2.0), Vector2(size.x, size.y + 2.0), Color(1, 1, 1, 0.06), 2.0)
		if has_focus(true) or waiting:
			draw_style_box(UiStyle.box("focus", 40, 0), Rect2(Vector2(-14, 2), size + Vector2(28, -4)))
		draw_string(UiStyle.SEMI, Vector2(12, mid + 14.0), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 40, UiStyle.CREAM)
		if waiting:
			UiStyle.text(self, UiStyle.spaced(UiStyle.BOLD, 2), Vector2(size.x - 14.0, mid + 12.0), words, 34, UiStyle.YELLOW, HORIZONTAL_ALIGNMENT_RIGHT, 0)
			return
		var x := size.x - 14.0
		if words != "":
			UiStyle.text(self, UiStyle.SEMI, Vector2(x, mid + 13.0), words, 38, UiStyle.BRASS, HORIZONTAL_ALIGNMENT_RIGHT, 0)
			x -= UiStyle.SEMI.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, 38).x + 18.0
		for i in range(signs.size() - 1, -1, -1):
			var w := Glyph.width(signs[i], 60.0)
			Glyph.draw(self, Vector2(x - w / 2.0, mid), signs[i], 60.0)
			x -= w + 12.0


func build() -> void:
	var back := Backdrop.create(&"hangar")
	back.shade_top = 0.8
	back.shade_bottom = 0.85
	add_child(back)
	_head = header("CONTROLS")
	add_child(_head)
	_bar = row(12)
	add_child(_bar)
	for i in TABS.size():
		var b := UiButton.create(TABS[i], _show.bind(i), false, &"", 120)
		b.clip_text = true
		_bar.add_child(b)
	_panel = panel()
	add_child(_panel)
	_list = column(2)
	_panel.add_child(_list)
	_tab = DEVICES.find(ui.device)
	_fill()


func _show(tab: int) -> void:
	_stop()
	_tab = tab
	_fill()
	_relayout()


func _fill() -> void:
	for i in TABS.size():
		mark_tab(_bar.get_child(i) as UiButton, i == _tab, 32)
	for c in _list.get_children():
		_list.remove_child(c)
		c.queue_free()
	var left := "Left button"
	var right := "Right button"
	match DEVICES[_tab]:
		PlayerInput.Device.TOUCH:
			_add("Fly", "Drag anywhere")
			_add("Homing missiles", left if Settings.left_handed else right)
			_add("Bomb", right if Settings.left_handed else left)
			_add("Pause", "Top right corner")
		PlayerInput.Device.MOUSE:
			_add("Fly", "Move the mouse", [Glyph.MOUSE])
			_add("Homing missiles", "", [Glyph.MOUSE_LEFT])
			_add("Bomb", "", [Glyph.MOUSE_RIGHT])
			_add("Pause", "", ["ESC"])
		PlayerInput.Device.KEYBOARD:
			for a in Bindings.KEYS:
				_add(NAMES[a], "", [Bindings.key_name(a)], a)
			_add("Pause", "", ["ESC", "P"])
			_add("Sound on or off", "", ["M"])
			if not OS.has_feature("mobile"):
				_add("Full screen", "", ["F"])
		PlayerInput.Device.GAMEPAD:
			_add("Fly", "or D-pad", [Glyph.STICK_LEFT])
			for a in Bindings.BUTTONS:
				_add(NAMES[a], "", [Bindings.button(a)], a)
			_add("Pause", "", [JOY_BUTTON_START])
	_note = label("", &"SmallLabel", HORIZONTAL_ALIGNMENT_CENTER)
	_note.custom_minimum_size.y = 110
	_note.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_list.add_child(_note)
	if DEVICES[_tab] in [PlayerInput.Device.KEYBOARD, PlayerInput.Device.GAMEPAD]:
		_list.add_child(UiButton.create("RESET TO DEFAULTS", _reset, false, &"ui_retry"))
	_say("")


func _add(title: String, words: String, signs: Array = [], action: StringName = &"") -> void:
	var r := Row.new()
	r.name = "Row%d" % _list.get_child_count()
	r.title = title
	r.words = words
	r.signs = signs
	r.action = action
	r.chosen.connect(_listen.bind(r))
	_list.add_child(r)


func _say(words: String) -> void:
	if words == "":
		words = "Your guns fire on their own.\nThe arrow keys always fly the plane." if DEVICES[_tab] == PlayerInput.Device.KEYBOARD else "Your guns fire on their own."
		if DEVICES[_tab] in [PlayerInput.Device.KEYBOARD, PlayerInput.Device.GAMEPAD]:
			words = words.replace("Your guns fire on their own.", "Your guns fire on their own. Choose a line to change it.")
	_note.text = words


func arrange() -> void:
	place(_head, Rect2(area.position + Vector2(36, 32), Vector2(area.size.x - 72, 124)))
	var top := area.position.y + 180.0
	# L'elenco della tastiera è lungo: si ingrandisce solo quanto ci sta.
	big = minf(big, (area.end.y - top - 60.0) / (_bar.get_combined_minimum_size().y + _panel.get_combined_minimum_size().y))
	var w := minf(1080.0 * big, area.size.x - 50.0)
	var x := size.x / 2.0 - w / 2.0
	var bar_h := tall(_bar)
	place_big(_bar, Rect2(x, top, w, bar_h))
	place_big(_panel, Rect2(x, top + bar_h + 24.0, w, tall(_panel)))


func hints() -> Array:
	return super() + shoulder_hints(_bar.get_child(0), _bar.get_child(-1)) if _waiting == null else []


func _unhandled_input(event: InputEvent) -> void:
	if ui.top() == self and (event.is_action_pressed(&"ui_page_up") or event.is_action_pressed(&"ui_page_down")):
		_show(wrapi(_tab + (-1 if event.is_action_pressed(&"ui_page_up") else 1), 0, TABS.size()))
		first_focus().grab_focus()


func first_focus() -> Control:
	return _bar.get_child(_tab) as Control


func _reset() -> void:
	Bindings.reset()
	ui.hud.update_hints()
	_refill(&"")


## Rifà l'elenco lasciando la scelta sulla riga da cui si veniva.
func _refill(action: StringName) -> void:
	_fill()
	_relayout()
	for r in _list.get_children():
		if r is Row and r.action == action and action != &"":
			r.grab_focus()
			return
	first_focus().grab_focus()


# ================= in attesa del tasto nuovo =================

func _listen(r: Row) -> void:
	_stop()
	_waiting = r
	_left = PATIENCE
	r.waiting = true
	r.words = "PRESS A KEY" if DEVICES[_tab] == PlayerInput.Device.KEYBOARD else "PRESS A BUTTON"
	r.queue_redraw()
	_say("Esc to leave it as it is." if DEVICES[_tab] == PlayerInput.Device.KEYBOARD else "%s to leave it as it is." % Glyph.word(JOY_BUTTON_START).capitalize())
	Audio.suona(&"ui_conferma")


func _stop() -> void:
	if _waiting != null:
		_waiting.waiting = false
		_waiting.words = ""
		_waiting.queue_redraw()
		_waiting = null
		_say("")


func _process(delta: float) -> void:
	if _waiting != null:
		_left -= delta
		if _left <= 0.0:
			_stop()


func _input(event: InputEvent) -> void:
	if _waiting == null or not event.is_pressed() or event.is_echo():
		return
	var done := false
	var action := _waiting.action
	if event is InputEventMouseButton or event is InputEventScreenTouch or event.is_action(&"pause"):
		_stop()
	elif DEVICES[_tab] == PlayerInput.Device.KEYBOARD and event is InputEventKey:
		done = Bindings.set_key(action, event.physical_keycode if event.physical_keycode != 0 else event.keycode)
	elif DEVICES[_tab] == PlayerInput.Device.GAMEPAD and event is InputEventJoypadButton:
		done = Bindings.set_button(action, event.button_index)
	elif DEVICES[_tab] == PlayerInput.Device.GAMEPAD and event is InputEventJoypadMotion and event.axis >= JOY_AXIS_TRIGGER_LEFT and event.axis_value > 0.6:
		done = Bindings.set_button(action, -1 - event.axis)
	else:
		return
	get_viewport().set_input_as_handled()
	if done:
		_waiting = null
		Audio.suona(&"ui_conferma")
		ui.hud.update_hints()
		_refill(action)
	elif _waiting != null:
		_say("That one already has a job. Try another.")
		Audio.suona(&"ui_indietro")
