class_name HudButton
extends Control
## Pulsante da usare in volo. Risponde a ogni dito, non solo al primo: si vola con uno e si lancia con l'altro.
## Prende per sé il tocco, così l'aereo non si muove.

signal pressed

@export var symbol: Texture2D
## Scritta sotto o dentro il pulsante.
@export var caption := ""
## Falso: tondo da plancia. Vero: targhetta con la scritta.
@export var plate := false

## -1: nessun contatore.
var count := -1: set = _set_count
var maximum := 0: set = _set_maximum
## Tasto o pulsante che fa la stessa cosa (vedi Glyph); null se si gioca con il dito.
var hint: Variant = null: set = _set_hint
## Richiama l'attenzione (addestramento, mossa carica).
var pulse := false
## Da 0 a 1: l'anello che si riempie attorno al pulsante; negativo se non ce n'è.
var charge := -1.0: set = _set_charge
var tint := Color.WHITE
var _t := 0.0
var _press := 0.0
var _ring: Texture2D = preload("res://assets/ui/kit/round.webp")
var _brass: Texture2D = preload("res://assets/ui/kit/round_brass.webp")


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP


func _set_count(v: int) -> void:
	if v != count:
		if v > count and count >= 0:
			_press = -1.0
		count = v
		queue_redraw()


func _set_maximum(v: int) -> void:
	if v != maximum:
		maximum = v
		queue_redraw()


func _set_charge(v: float) -> void:
	if absf(v - charge) > 0.004:
		charge = v
		queue_redraw()


func _set_hint(v: Variant) -> void:
	hint = v
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	accept_event()
	var hit := false
	if event is InputEventScreenTouch:
		hit = event.pressed
	elif event is InputEventMouseButton and event.device != InputEvent.DEVICE_ID_EMULATION:
		hit = event.pressed and event.button_index == MOUSE_BUTTON_LEFT
	if hit:
		press()


func press() -> void:
	_press = 1.0
	pressed.emit()
	queue_redraw()


func _process(delta: float) -> void:
	if _press != 0.0:
		_press = move_toward(_press, 0.0, delta * 6.0)
		queue_redraw()
	if pulse:
		_t += delta
		queue_redraw()


func _draw() -> void:
	var c := size / 2.0
	var k := 1.0 - 0.08 * _press
	var off := count == 0
	if plate:
		draw_set_transform(c, 0.0, Vector2(k, k))
		draw_style_box(UiStyle.box("btn_steel", 44, 12), Rect2(-c, size))
		var x := 0.0
		if hint != null:
			x = Glyph.width(hint, 46.0) / 2.0 + 8.0
			Glyph.draw(self, Vector2(-c.x + 22.0 + x, 0), hint, 46.0)
		UiStyle.text(self, UiStyle.spaced(UiStyle.BOLD, 3), Vector2(x, 13), caption, 36, UiStyle.CREAM, HORIZONTAL_ALIGNMENT_CENTER, 0)
		draw_set_transform(Vector2.ZERO)
		return
	var r := minf(size.x, size.y) / 2.0
	if pulse:
		var b := fposmod(_t * 1.1, 1.0)
		draw_arc(c, r * (0.96 + 0.5 * b), 0, TAU, 48, Color(UiStyle.YELLOW, 1.0 - b), 9.0, true)
	draw_set_transform(c, 0.0, Vector2(k, k))
	var full := Rect2(-r, -r, r * 2.0, r * 2.0)
	draw_texture_rect(_brass if pulse else _ring, full, false, Color(0.75, 0.78, 0.82, 0.62) if off else Color(1, 1, 1, 0.94))
	if symbol != null:
		var s := r * (1.16 if count >= 0 else 0.86)
		draw_texture_rect(symbol, Rect2(-s / 2.0, -s / 2.0 - (r * 0.1 if count >= 0 else 0.0), s, s), false, Color(0.5, 0.55, 0.6, 0.55) if off else (Color.WHITE if count >= 0 else UiStyle.CREAM))
	var shapes := Shapes.new()
	if maximum > 0:
		# Tacche attorno alla ghiera: quante se ne possono portare e quante ce ne sono.
		var span := deg_to_rad(214.0)
		var one := span / maximum
		for i in maximum:
			var a := PI / 2.0 + (TAU - span) / 2.0 + one * i + 0.05
			shapes.arc(Vector2.ZERO, r * 0.82, a, a + one - 0.10, 12, Color(UiStyle.NAVY, 0.8), 15.0)
			if i < count:
				shapes.arc(Vector2.ZERO, r * 0.82, a + 0.015, a + one - 0.115, 12, UiStyle.YELLOW, 9.0)
	if charge >= 0.0:
		shapes.arc(Vector2.ZERO, r * 0.82, 0.0, TAU, 56, Color(UiStyle.NAVY, 0.8), 15.0)
		if charge > 0.0:
			shapes.arc(Vector2.ZERO, r * 0.82, -PI / 2.0, -PI / 2.0 + TAU * minf(charge, 1.0), 56, tint if charge < 1.0 else UiStyle.YELLOW, 11.0)
	if count >= 0:
		var at := Vector2(0, r * 0.74)
		shapes.disc(at, 34.0, Color(UiStyle.NAVY, 0.92))
		shapes.arc(at, 34.0, 0, TAU, 32, Color("7c919f"), 4.0)
		shapes.flush(self)
		UiStyle.text(self, UiStyle.BOLD, at + Vector2(0, 17), str(count), 50, UiStyle.RED if off else UiStyle.CREAM, HORIZONTAL_ALIGNMENT_CENTER, 0)
	shapes.flush(self)
	draw_set_transform(Vector2.ZERO)
	if hint != null:
		Glyph.draw(self, Vector2(c.x, -30.0), hint, 50.0)
