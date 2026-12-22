class_name TalkingFace
extends Control
## Il volto di un personaggio in una cornice inclinata, da sala giochi. Mentre le parole escono la bocca si muove.

const SLANT := 0.12
const MOUTH_RATE := 7.0
## Secondi di disturbo quando la voce si aggancia.
const NOISE_TIME := 0.32

var who: StringName
## Lo decide chi scrive le parole.
var talking := false
var _shut: Texture2D
var _open: Texture2D
var _t := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func show_face(id: StringName) -> void:
	who = id
	_shut = Speaker.face(id)
	_open = Speaker.face(id, true)
	_t = 0.0
	queue_redraw()


func _process(delta: float) -> void:
	if who == &"" or not is_visible_in_tree():
		return
	_t += delta
	queue_redraw()


func _draw() -> void:
	if who == &"":
		return
	var tint := Speaker.tint(who)
	var still := Settings.reduced_motion
	var bob := 0.0 if still or not talking else sin(_t * 11.0) * size.y * 0.012
	var frame := _frame(Vector2.ZERO)
	draw_colored_polygon(_frame(Vector2(6, 8)), Color(UiStyle.NAVY, 0.55))
	var pose := _open if talking and _open != null and fposmod(_t * MOUTH_RATE, 1.0) < 0.55 else _shut
	if pose == null:
		draw_colored_polygon(frame, Color(tint, 0.35))
	else:
		# Un filo d'ingrandimento lascia spazio al movimento senza scoprire i bordi.
		var uv := PackedVector2Array()
		for p in frame:
			uv.append((p / size - Vector2(0.5, 0.5)) * 0.95 + Vector2(0.5, 0.5 - bob / size.y))
		draw_polygon(frame, PackedColorArray([Color.WHITE]), uv, pose)
	if _t < NOISE_TIME and not still:
		_draw_noise(tint, 1.0 - _t / NOISE_TIME)
	frame.append(frame[0])
	draw_polyline(frame, tint, maxf(4.0, size.y * 0.03), true)


func _frame(shift: Vector2) -> PackedVector2Array:
	var d := size.x * SLANT
	return PackedVector2Array([Vector2(d, 0) + shift, Vector2(size.x, 0) + shift, Vector2(size.x - d, size.y) + shift, Vector2(0, size.y) + shift])


## Righe di disturbo che si diradano, come una radio che trova la frequenza.
func _draw_noise(tint: Color, k: float) -> void:
	for i in 7:
		var y := fposmod(i * 0.37 + _t * (2.0 + i * 0.6), 1.0)
		var h := size.y * (0.02 + 0.05 * k)
		var d := size.x * SLANT * (1.0 - y)
		draw_rect(Rect2(d, y * (size.y - h), size.x * (1.0 - SLANT), h), Color(tint.lightened(0.4), 0.6 * k))
