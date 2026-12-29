class_name OptionRow
extends Control
## Una riga delle impostazioni: cursore, interruttore o scelta tra più voci. Si usa con dito, mouse, frecce e controller.

enum Kind { SLIDER, SWITCH, CHOICE }

## Quanto si può muovere un dito prima che non sia più un tocco. Vale anche per la lista che scorre.
const SLOP := 24.0

signal value_changed(value: float)

var kind := Kind.SLIDER
var title := ""
var value := 0.0
var low := 0.0
var high := 1.0
var step := 0.05
var names: PackedStringArray
## Il cursore scrive anche quanto vale, accanto al nome.
var percent := false
var _down := false
var _drag := false
var _start := Vector2.ZERO


static func create(k: Kind, words: String, start: float, on_change: Callable, options: PackedStringArray = []) -> OptionRow:
	var r := OptionRow.new()
	r.kind = k
	r.title = words
	r.value = start
	r.names = options
	if k == Kind.CHOICE:
		r.high = options.size() - 1.0
		r.step = 1.0
	r.value_changed.connect(on_change)
	return r


func _init() -> void:
	custom_minimum_size = Vector2(0, 96)
	focus_mode = Control.FOCUS_ALL
	mouse_filter = Control.MOUSE_FILTER_PASS      # il trascinamento deve arrivare anche alla lista


func _ready() -> void:
	focus_entered.connect(func() -> void:
		if not UiButton.quiet_focus:
			Audio.suona(&"ui_sposta")
		queue_redraw())
	focus_exited.connect(queue_redraw)
	resized.connect(queue_redraw)


## Zona del comando, a destra della scritta.
func _zone() -> Rect2:
	var w := minf(size.x * 0.46, 460.0)
	return Rect2(size.x - w - 18.0, 0, w, size.y)


## La stessa impostazione è cambiata altrove, per esempio con un tasto: si aggiorna solo il disegno.
func show_value(v: float) -> void:
	if not is_equal_approx(v, value):
		value = v
		queue_redraw()


func _set_value(v: float) -> void:
	v = clampf(snappedf(v, step), low, high)
	if is_equal_approx(v, value):
		return
	value = v
	value_changed.emit(v)
	Audio.suona(&"ui_sposta")
	queue_redraw()


func _nudge(by: int) -> void:
	match kind:
		Kind.SLIDER: _set_value(value + by * (high - low) / 10.0)
		Kind.SWITCH: _set_value(1.0 if value < 0.5 else 0.0)
		Kind.CHOICE: _set_value(wrapf(value + by, 0.0, names.size()))


## A sinistra un interruttore si spegne e a destra si accende: tenendo premuto non lampeggia.
func _push(way: int) -> void:
	if kind == Kind.SWITCH:
		_set_value(1.0 if way > 0 else 0.0)
	else:
		_nudge(way)


## Il tasto tenuto giù ripete; la levetta vale una volta per spinta, anche se trema.
func _pressed(event: InputEvent, action: StringName) -> bool:
	return Input.is_action_just_pressed_by_event(action, event) if event is InputEventJoypadMotion else event.is_action_pressed(action, true)


func _gui_input(event: InputEvent) -> void:
	if _pressed(event, &"ui_left"):
		_push(-1)
		accept_event()
	elif _pressed(event, &"ui_right"):
		_push(1)
		accept_event()
	elif event.is_action_pressed(&"ui_accept") and kind != Kind.SLIDER:
		_nudge(1)
		accept_event()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_down = true
			_start = event.position
			# Il mouse prende subito il cursore; con il dito si aspetta di capire se vuole scorrere la lista.
			_drag = _on_slider(_start.x) and event.device != InputEvent.DEVICE_ID_EMULATION
			if _drag:
				_from_x(_start.x)
		else:
			if _down and not _drag:
				_tap(event.position.x)
			_down = false
			_drag = false
	elif event is InputEventMouseMotion and _down:
		var way: Vector2 = event.position - _start
		if not _drag and way.length() > SLOP:
			_drag = _on_slider(_start.x) and absf(way.x) > absf(way.y)
			_down = _drag
		if _drag:
			_from_x(event.position.x)
			accept_event()


func _notification(what: int) -> void:
	if what == NOTIFICATION_SCROLL_BEGIN:
		_down = false


func _on_slider(x: float) -> bool:
	return kind == Kind.SLIDER and x > _zone().position.x - 30.0


func _tap(x: float) -> void:
	var z := _zone()
	match kind:
		Kind.SLIDER:
			if _on_slider(x):
				_from_x(x)
		Kind.SWITCH: _nudge(1)
		Kind.CHOICE: _nudge(-1 if x < z.get_center().x and x > z.position.x else 1)


func _from_x(x: float) -> void:
	var z := _zone()
	_set_value(low + (high - low) * clampf((x - z.position.x) / z.size.x, 0.0, 1.0))


func _draw() -> void:
	var mid := size.y / 2.0
	draw_line(Vector2(0, size.y), Vector2(size.x, size.y), Color(UiStyle.NAVY, 0.5), 2.0)
	draw_line(Vector2(0, size.y + 2.0), Vector2(size.x, size.y + 2.0), Color(1, 1, 1, 0.06), 2.0)
	if has_focus(true):
		draw_style_box(UiStyle.box("focus", 40, 0), Rect2(Vector2(-14, 2), size + Vector2(28, -4)))
	draw_string(UiStyle.SEMI, Vector2(12, mid + 14.0), title + (" %d%%" % roundi(value * 100.0) if percent else ""), HORIZONTAL_ALIGNMENT_LEFT, _zone().position.x - 30.0, 40, UiStyle.CREAM)
	var z := _zone()
	match kind:
		Kind.SLIDER:
			var k := (value - low) / (high - low)
			draw_style_box(UiStyle.box("well", 12, 4), Rect2(z.position.x, mid - 13.0, z.size.x, 26.0))
			draw_rect(Rect2(z.position.x + 5.0, mid - 7.0, maxf(0.0, (z.size.x - 10.0) * k), 14.0), UiStyle.BRASS)
			var x := z.position.x + z.size.x * k
			draw_circle(Vector2(x, mid + 4.0), 27.0, Color(UiStyle.NAVY, 0.5), true, -1.0, true)
			draw_circle(Vector2(x, mid), 25.0, UiStyle.CREAM, true, -1.0, true)
			draw_circle(Vector2(x, mid), 17.0, UiStyle.BRASS, true, -1.0, true)
		Kind.SWITCH:
			var on := value > 0.5
			var r := Rect2(z.end.x - 150.0, mid - 32.0, 150.0, 64.0)
			draw_style_box(UiStyle.box("well", 24, 6), r)
			var half := Rect2(r.position + Vector2(77.0 if on else 6.0, 6.0), Vector2(67.0, 52.0))
			draw_rect(half, UiStyle.YELLOW if on else Color("6d8191"))
			draw_rect(Rect2(half.position, Vector2(half.size.x, 5.0)), Color(1, 1, 1, 0.35))
			var words := "ON" if on else "OFF"
			UiStyle.text(self, UiStyle.BOLD, Vector2(r.position.x + (42.0 if on else 108.0), mid + 12.0), words, 32,
					UiStyle.YELLOW if on else UiStyle.DIM, HORIZONTAL_ALIGNMENT_CENTER, 0)
		Kind.CHOICE:
			for side: Array in [[&"ui_arrow_left", z.position.x], [&"ui_arrow_right", z.end.x - 44.0]]:
				draw_texture_rect(UiStyle.icon(side[0]), Rect2(side[1], mid - 22.0, 44, 44), false, UiStyle.BRASS)
			UiStyle.text(self, UiStyle.spaced(UiStyle.BOLD, 2), Vector2(z.get_center().x, mid + 14.0), names[roundi(value)], 40, UiStyle.CREAM, HORIZONTAL_ALIGNMENT_CENTER, 0)
