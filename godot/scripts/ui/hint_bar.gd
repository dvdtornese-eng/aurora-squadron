class_name HintBar
extends Control
## La riga in basso che dice quali tasti usare nei menu. Si vede solo con tastiera e controller.

const HEIGHT := 84.0
const GLYPH := 46.0

var ui: GameUI


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func refresh() -> void:
	visible = ui.greeted and ui.top() != null and ui.device in [PlayerInput.Device.KEYBOARD, PlayerInput.Device.GAMEPAD]
	queue_redraw()


func _draw() -> void:
	var pad := ui.device == PlayerInput.Device.GAMEPAD
	var font := UiStyle.spaced(UiStyle.BOLD, 3)
	var parts: Array = []
	var total := 0.0
	for h: Array in ui.top().hints():
		var signs: Array = h[1] if pad else h[2]
		if signs.is_empty():
			continue
		var w := font.get_string_size(h[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 30).x + 14.0
		for g: Variant in signs:
			w += Glyph.width(g, GLYPH) + 8.0
		parts.append([h[0], signs, w])
		total += w + 44.0
	var area := ui.safe_area()
	var y := area.end.y - HEIGHT / 2.0
	draw_rect(Rect2(0, area.end.y - HEIGHT, size.x, size.y - area.end.y + HEIGHT), Color(UiStyle.NAVY, 0.72))
	draw_line(Vector2(0, area.end.y - HEIGHT), Vector2(size.x, area.end.y - HEIGHT), Color(UiStyle.BRASS, 0.5), 2.0)
	var x := area.get_center().x - (total - 44.0) / 2.0
	for p: Array in parts:
		var at := x
		for g: Variant in p[1]:
			var w := Glyph.width(g, GLYPH)
			Glyph.draw(self, Vector2(at + w / 2.0, y), g, GLYPH)
			at += w + 8.0
		UiStyle.text(self, font, Vector2(at + 6.0, y + 11.0), p[0], 30, UiStyle.CREAM, HORIZONTAL_ALIGNMENT_LEFT, 0)
		x += p[2] + 44.0
