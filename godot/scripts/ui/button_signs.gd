class_name ButtonSigns
extends Control
## I tasti da premere nei menu, disegnati sopra ai pulsanti che comandano: la croce su quello scelto, il cerchio su «indietro», L1 e R1 dove si
## scorre. Si vedono solo con tastiera e controller, e non occupano posto: compaiono e spariscono senza spostare niente.

const GLYPH := 60.0
const LEFT := Vector2.ZERO
const RIGHT := Vector2(1.0, 0.0)
const FADE := 0.12

var ui: GameUI
## Che cosa si vede adesso: [segno, centro, altezza, parole]. Si ridisegna solo quando cambia.
var _shown: Array = []


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Vero se il giocatore ha in mano qualcosa che ha dei tasti.
func wanted() -> bool:
	return ui.greeted and ui.top() != null and ui.device in [PlayerInput.Device.KEYBOARD, PlayerInput.Device.GAMEPAD]


func refresh() -> void:
	if visible != wanted():
		visible = not visible
		modulate.a = 1.0
		if visible and not Settings.reduced_motion:
			modulate.a = 0.0
			create_tween().tween_property(self, ^"modulate:a", 1.0, FADE)
	_look()


## I pulsanti si muovono (liste che scorrono, scelta che cambia): i segni li seguono.
func _process(_delta: float) -> void:
	if visible:
		_look()


func _look() -> void:
	var now := _signs() if visible else []
	if now != _shown:
		_shown = now
		queue_redraw()


func _signs() -> Array:
	var out: Array = []
	var s := ui.top()
	if s == null:
		return out
	var side := 1 if ui.device == PlayerInput.Device.GAMEPAD else 2
	var h := GLYPH * clampf(s.big, 0.9, 1.3)
	var chosen := get_viewport().gui_get_focus_owner()
	var told := false      # la schermata ha già detto lei dove va la croce
	for hint: Array in s.hints():
		var on: Control = hint[0]
		if on == null or not on.is_visible_in_tree() or hint[side] == null:
			continue
		told = told or (on == chosen and hint[1] is int and hint[1] == JOY_BUTTON_A)
		out.append(_put(on, hint[side], hint[3] if hint.size() > 3 else LEFT, h, hint[4] if hint.size() > 4 else ""))
	if told or chosen == null or not s.is_ancestor_of(chosen) or not chosen.has_focus(true) or not chosen.is_visible_in_tree():
		return out
	if chosen is BaseButton and chosen.disabled or chosen == s._arrow:      # sulla freccia c'è già il cerchio, che fa la stessa cosa
		return out
	var what: Variant = JOY_BUTTON_A if side == 1 else "ENTER"
	if chosen is OptionRow and chosen.kind != OptionRow.Kind.SWITCH:
		what = Glyph.DPAD_SIDES if side == 1 else null      # le frecce della tastiera si vedono già da sole
	if what == null or _cut(chosen):
		return out
	var mine := _put(chosen, what, RIGHT, h, "")
	if out.any(func(o: Array) -> bool: return o[1].distance_to(mine[1]) < h):
		mine = _put(chosen, what, Vector2.ONE, h, "")
	out.append(mine)
	return out


## Il segno sta a cavallo dell'angolo, mai fuori dallo schermo.
func _put(on: Control, what: Variant, corner: Vector2, h: float, words: String) -> Array:
	var r := _rect(on)
	var w := Glyph.width(what, h)
	var at := r.position + r.size * corner
	at.x += (w - h) / 2.0 * (1.0 if corner.x < 0.5 else -1.0 if corner.x > 0.5 else 0.0)      # i tasti larghi crescono verso l'interno
	var half := Vector2(w, h) / 2.0 + Vector2(6.0, 6.0)
	return [what, at.clamp(half, (size - half).max(half)), h, words]


func _rect(c: Control) -> Rect2:
	return get_global_transform().affine_inverse() * (c.get_global_transform() * Rect2(Vector2.ZERO, c.size))


## Vero se la riga scelta è scorsa via dalla sua lista.
func _cut(c: Control) -> bool:
	var p := c.get_parent()
	while p != null and not p is ScrollContainer:
		p = p.get_parent()
	return p != null and not _rect(p as Control).grow(4.0).has_point(_rect(c).get_center())


func _draw() -> void:
	for s: Array in _shown:
		Glyph.draw(self, s[1], s[0], s[2])
		if s[3] != "":
			var font := UiStyle.spaced(UiStyle.BOLD, 3)
			UiStyle.text(self, font, s[1] + Vector2(Glyph.width(s[0], s[2]) / 2.0 + 12.0, s[2] * 0.21), s[3], roundi(s[2] * 0.6), UiStyle.CREAM)
