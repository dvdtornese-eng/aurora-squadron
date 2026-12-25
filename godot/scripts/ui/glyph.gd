class_name Glyph
extends RefCounted
## Disegna un tasto, un pulsante del controller o il mouse. I pulsanti hanno il nome che si legge sul controller collegato.
## Un tasto è una parola («SPACE»); il resto è un numero: i codici di `Bindings.button` e le costanti qui sotto.

enum Family { XBOX, PLAYSTATION, NINTENDO }

const MOUSE := 100
const MOUSE_LEFT := 101
const MOUSE_RIGHT := 102
const STICK_LEFT := 103
const STICK_RIGHT := 104
## La croce direzionale, con destra e sinistra accese.
const DPAD_SIDES := 105
const NAMES := {
	JOY_BUTTON_A: ["A", "CROSS", "B"], JOY_BUTTON_B: ["B", "CIRCLE", "A"], JOY_BUTTON_X: ["X", "SQUARE", "Y"], JOY_BUTTON_Y: ["Y", "TRIANGLE", "X"],
	JOY_BUTTON_BACK: ["VIEW", "CREATE", "-"], JOY_BUTTON_START: ["MENU", "OPTIONS", "+"],
	JOY_BUTTON_LEFT_STICK: ["LS", "L3", "LS"], JOY_BUTTON_RIGHT_STICK: ["RS", "R3", "RS"],
	JOY_BUTTON_LEFT_SHOULDER: ["LB", "L1", "L"], JOY_BUTTON_RIGHT_SHOULDER: ["RB", "R1", "R"],
	-1 - JOY_AXIS_TRIGGER_LEFT: ["LT", "L2", "ZL"], -1 - JOY_AXIS_TRIGGER_RIGHT: ["RT", "R2", "ZR"],
	STICK_LEFT: ["L", "L", "L"], STICK_RIGHT: ["R", "R", "R"],
}
const TINTS := [Color("8fd06a"), Color("f07a63"), Color("7fbcf0"), Color("f6c94f")]


static var _pad := -1
static var _family := Family.XBOX


## I pulsanti da disegnare. Il nome si chiede una volta per controller: `forget` quando se ne collega un altro.
static func family() -> Family:
	if _pad != Bindings.pad:
		_pad = Bindings.pad
		_family = family_of(_pad_name(_pad))
	return _family


static func forget() -> void:
	_pad = -1


static func _pad_name(pad: int) -> String:
	if OS.has_feature("web"):
		return str(JavaScriptBridge.get_interface("auroraDisplay").padName(pad))
	return Input.get_joy_name(pad)


## Di che famiglia è un controller, dal nome che dà di sé.
static func family_of(words: String) -> Family:
	var n := words.to_lower()
	for w: String in ["ps3", "ps4", "ps5", "playstation", "dualshock", "dualsense", "sony", "054c"]:
		if n.contains(w):
			return Family.PLAYSTATION
	for w: String in ["nintendo", "switch", "joy-con", "057e"]:
		if n.contains(w):
			return Family.NINTENDO
	return Family.XBOX


## Il nome di un pulsante, da mettere in una frase.
static func word(code: int) -> String:
	return NAMES[code][family()] if NAMES.has(code) else "BUTTON %d" % code


static func width(what: Variant, h: float) -> float:
	if what is int and (_round(what) or what >= MOUSE):
		return h * (0.72 if what in [MOUSE, MOUSE_LEFT, MOUSE_RIGHT] else 1.0)
	return maxf(h, _font().get_string_size(_text(what), HORIZONTAL_ALIGNMENT_LEFT, -1, roundi(h * 0.56)).x + h * 0.56)


## `at` è il centro.
static func draw(on: CanvasItem, at: Vector2, what: Variant, h: float) -> void:
	var w := width(what, h)
	if what is int and what in [MOUSE, MOUSE_LEFT, MOUSE_RIGHT]:
		_mouse(on, at, what, Vector2(w, h))
	elif what is int and what == DPAD_SIDES:
		_dpad(on, at, h)
	elif what is int and (_round(what) or what >= MOUSE):
		var r := h / 2.0
		on.draw_circle(at + Vector2(0, h * 0.05), r, Color(UiStyle.NAVY, 0.7), true, -1.0, true)
		on.draw_circle(at, r, Color("1b2a37"), true, -1.0, true)
		on.draw_arc(at, r - h * 0.04, 0, TAU, 40, Color("7c919f"), h * 0.06, true)
		if what >= MOUSE:
			on.draw_circle(at, r * 0.62, Color("3a4d5c"), true, -1.0, true)
			_write(on, at, _text(what), h * 0.5, UiStyle.CREAM)
		elif family() == Family.PLAYSTATION:
			_shape(on, at, what, h * 0.24)
		else:
			_write(on, at, _text(what), h * 0.62, UiStyle.CREAM if family() == Family.NINTENDO else TINTS[what])
	else:
		var cap := StyleBoxFlat.new()
		cap.bg_color = Color("ded3b4") if what is String else Color("1b2a37")
		cap.border_color = Color("8d8468") if what is String else Color("7c919f")
		cap.set_corner_radius_all(roundi(h * 0.18 if what is String else h * 0.34))
		cap.set_border_width_all(maxi(1, roundi(h * 0.05)))
		cap.border_width_bottom = roundi(h * 0.12) if what is String else cap.border_width_top
		on.draw_style_box(cap, Rect2(at - Vector2(w, h) / 2.0, Vector2(w, h)))
		_write(on, at - Vector2(0, h * 0.03 if what is String else 0.0), _text(what), h * 0.56, UiStyle.INK if what is String else UiStyle.CREAM)


static func _round(code: int) -> bool:
	return code >= JOY_BUTTON_A and code <= JOY_BUTTON_Y


static func _text(what: Variant) -> String:
	return what if what is String else word(what)


static func _font() -> Font:
	return UiStyle.spaced(UiStyle.BOLD, 1)


static func _write(on: CanvasItem, at: Vector2, words: String, size: float, color: Color) -> void:
	UiStyle.text(on, _font(), at + Vector2(0, size * 0.35), words, roundi(size), color, HORIZONTAL_ALIGNMENT_CENTER, 0)


static func _shape(on: CanvasItem, at: Vector2, code: int, r: float) -> void:
	var tint: Color = [Color("9db7ee"), Color("f0897c"), Color("e7a3cf"), Color("7fd3b6")][code]
	var line := r * 0.34
	match code:
		JOY_BUTTON_A:
			on.draw_line(at - Vector2(r, r) * 0.9, at + Vector2(r, r) * 0.9, tint, line, true)
			on.draw_line(at + Vector2(-r, r) * 0.9, at + Vector2(r, -r) * 0.9, tint, line, true)
		JOY_BUTTON_B:
			on.draw_arc(at, r, 0, TAU, 32, tint, line, true)
		JOY_BUTTON_X:
			on.draw_rect(Rect2(at - Vector2(r, r) * 0.88, Vector2(r, r) * 1.76), tint, false, line, true)
		_:
			var p := PackedVector2Array()
			for i in 5:
				p.append(at + Vector2(0, r * 0.14) + Vector2.from_angle(-PI / 2.0 + i * TAU / 3.0) * r * 1.12)
			on.draw_polyline(p, tint, line, true)


static func _dpad(on: CanvasItem, at: Vector2, h: float) -> void:
	on.draw_circle(at + Vector2(0, h * 0.05), h / 2.0, Color(UiStyle.NAVY, 0.7), true, -1.0, true)
	on.draw_circle(at, h / 2.0, Color("1b2a37"), true, -1.0, true)
	on.draw_arc(at, h * 0.46, 0, TAU, 40, Color("7c919f"), h * 0.06, true)
	var arm := h * 0.2
	on.draw_rect(Rect2(at - Vector2(arm, h * 0.68) / 2.0, Vector2(arm, h * 0.68)), Color("56707f"))
	on.draw_rect(Rect2(at - Vector2(h * 0.68, arm) / 2.0, Vector2(h * 0.68, arm)), UiStyle.CREAM)
	on.draw_rect(Rect2(at - Vector2(arm, arm) / 2.0, Vector2(arm, arm)), Color("56707f"))


static func _mouse(on: CanvasItem, at: Vector2, code: int, s: Vector2) -> void:
	var body := StyleBoxFlat.new()
	body.bg_color = Color("1b2a37")
	body.border_color = Color("7c919f")
	body.set_corner_radius_all(roundi(s.x * 0.48))
	body.set_border_width_all(maxi(1, roundi(s.y * 0.05)))
	var r := Rect2(at - s / 2.0, s)
	on.draw_style_box(body, r)
	if code != MOUSE:
		var lit := StyleBoxFlat.new()
		lit.bg_color = UiStyle.YELLOW
		var half := Rect2(r.position + Vector2(s.x * 0.09, s.y * 0.06), Vector2(s.x * 0.38, s.y * 0.38))
		if code == MOUSE_LEFT:
			lit.corner_radius_top_left = roundi(s.x * 0.36)
		else:
			lit.corner_radius_top_right = roundi(s.x * 0.36)
			half.position.x = at.x + s.x * 0.03
		on.draw_style_box(lit, half)
	on.draw_line(at + Vector2(0, -s.y * 0.46), at + Vector2(0, -s.y * 0.04), Color("7c919f"), s.y * 0.04, true)
	on.draw_line(at + Vector2(-s.x * 0.46, -s.y * 0.04), at + Vector2(s.x * 0.46, -s.y * 0.04), Color("7c919f"), s.y * 0.04, true)
