class_name PilotCell
extends Button
## Una casella della fila dei piloti nell'hangar: volto, nome e bandiera. Quella scelta è accesa, le altre restano in penombra.

const FACE := "res://assets/ui/art/hangar_faces/%s.webp"
const FLAG := "res://assets/ui/art/hangar_flags/%s.webp"
const FLAG_SIZE := Vector2(48, 32)

var locked := false
## È chiuso, ma le monete per comprarlo ci sono.
var buyable := false
var chosen := false:
	set(value):
		chosen = value
		queue_redraw()
var _name: String
var _accent: Color
var _face: Texture2D
var _flag: Texture2D


static func create(p: PilotData, action: Callable) -> PilotCell:
	var c := PilotCell.new()
	c._name = p.pilot_name.get_slice(" ", 0)
	c._accent = p.accent
	c._face = load(FACE % p.id)
	c._flag = load(FLAG % p.nation)
	c.flat = true
	c.tooltip_text = p.pilot_name
	c.add_theme_stylebox_override(&"focus", StyleBoxEmpty.new())
	c.pressed.connect(action)
	return c


func _ready() -> void:
	mouse_entered.connect(queue_redraw)
	mouse_exited.connect(queue_redraw)


func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size)
	var light := 1.0 if chosen else (0.85 if is_hovered() else 0.62)
	draw_rect(r.grow(6.0 if chosen else 3.0), _accent if chosen else Color(UiStyle.NAVY, 0.9))
	if chosen:
		draw_rect(r.grow(2.0), UiStyle.NAVY)
	# Il volto riempie la casella, tagliato sopra e sotto o ai lati secondo la forma.
	var ts := _face.get_size()
	var part := size * minf(ts.x / size.x, ts.y / size.y)
	draw_texture_rect_region(_face, r, Rect2((ts - part) * Vector2(0.5, 0.35), part), Color(light, light, light))
	UiStyle.shade(self, Rect2(0, size.y * 0.55, size.x, size.y * 0.45), Color(UiStyle.NAVY, 0.0), Color(UiStyle.NAVY, 0.92))
	var at := Vector2(8, size.y - FLAG_SIZE.y - 8.0)
	draw_rect(Rect2(at, FLAG_SIZE).grow(2.0), UiStyle.NAVY)
	draw_texture_rect(_flag, Rect2(at, FLAG_SIZE), false, Color(light, light, light))
	if locked:
		draw_rect(r, Color(UiStyle.NAVY, 0.55))
		var lock := minf(size.x, size.y) * 0.4
		draw_texture_rect(UiStyle.face(&"coin") if buyable else UiStyle.icon(&"ui_lock"), Rect2((size - Vector2(lock, lock)) * Vector2(0.5, 0.3), Vector2(lock, lock)), false,
				Color.WHITE if buyable else UiStyle.BRASS)
	var room := size.x - FLAG_SIZE.x - 26.0
	UiStyle.text(self, UiStyle.BOLD, Vector2(size.x - 9.0, size.y - 13.0), _name, UiStyle.fit(UiStyle.BOLD, _name, room, 32),
			UiStyle.YELLOW if chosen else UiStyle.CREAM, HORIZONTAL_ALIGNMENT_RIGHT, 6)
