class_name TalkingFace
extends Control
## Il volto di un personaggio in una cornice inclinata, da sala giochi. Mentre le parole escono la bocca si muove.

const SLANT := 0.12
## Il passo di chi parla: per ogni sillaba secondi a bocca aperta e poi chiusa (x, y), disuguali come in una voce vera e con
## qualche respiro. Circa tre aperture al secondo: di più sembra un pupazzo.
const SYLLABLES: Array[Vector2] = [Vector2(0.17, 0.12), Vector2(0.13, 0.14), Vector2(0.21, 0.12), Vector2(0.14, 0.30),
		Vector2(0.18, 0.13), Vector2(0.12, 0.13), Vector2(0.22, 0.24)]
## Secondi per aprire o chiudere: la bocca passa da una posa all'altra senza scattare.
const EASE := 0.07
## Nessuna battuta dura tanto: se chi scrive le parole si dimentica di dire basta, la bocca si ferma lo stesso.
const MAX_TALK := 12.0
## Secondi di disturbo quando la voce si aggancia.
const NOISE_TIME := 0.32

var who: StringName
## Lo decide chi scrive le parole.
var talking := false
var _shut: Texture2D
var _open: Texture2D
var _crop := Rect2(0, 0, 1, 1)
var _t := 0.0
## Da quanto sta parlando e quanto è aperta la bocca, da 0 a 1.
var _said := 0.0
var _mouth := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func show_face(id: StringName) -> void:
	who = id
	_shut = Speaker.face(id)
	_open = Speaker.face(id, true) if Speaker.CAST.has(id) else null
	_crop = Speaker.crop(id)
	_t = 0.0
	_said = 0.0
	_mouth = 0.0
	queue_redraw()


func mouth_open() -> float:
	return _mouth


func _process(delta: float) -> void:
	if who == &"" or not is_visible_in_tree():
		return
	_t += delta
	_said = _said + delta if talking else 0.0
	_mouth = move_toward(_mouth, 1.0 if _syllable_open() else 0.0, delta / EASE)
	queue_redraw()


func _syllable_open() -> bool:
	if not talking or _said > MAX_TALK or Settings.reduced_motion:
		return false
	var cycle := 0.0
	for s in SYLLABLES:
		cycle += s.x + s.y
	var at := fposmod(_said, cycle)
	for s in SYLLABLES:
		if at < s.x + s.y:
			return at < s.x
		at -= s.x + s.y
	return false


func _draw() -> void:
	if who == &"":
		return
	var tint := Speaker.tint(who)
	var still := Settings.reduced_motion
	var bob := 0.0 if still or not talking else sin(_t * 11.0) * size.y * 0.012
	var frame := _frame(Vector2.ZERO)
	draw_colored_polygon(_frame(Vector2(6, 8)), Color(UiStyle.NAVY, 0.55))
	if _shut == null:
		draw_colored_polygon(frame, Color(tint, 0.35))
	else:
		# Un filo d'ingrandimento lascia spazio al movimento senza scoprire i bordi.
		var uv := PackedVector2Array()
		for p in frame:
			uv.append(_crop.position + _crop.size * ((p / size - Vector2(0.5, 0.5)) * 0.95 + Vector2(0.5, 0.5 - bob / size.y)))
		draw_polygon(frame, PackedColorArray([Color.WHITE]), uv, _shut)
		if _mouth > 0.0 and _open != null:
			draw_polygon(frame, PackedColorArray([Color(Color.WHITE, _mouth)]), uv, _open)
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
