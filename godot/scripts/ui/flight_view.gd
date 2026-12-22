class_name FlightView
extends Control
## L'aereo in volo del menu: un'immagine sola che entra da sinistra e poi resta a mezz'aria, con il respiro del vento.

const FOLDER := "res://assets/ui/art/flight/%s.webp"
const ENTRY := 1.6

var _tex: Texture2D
var _t := 0.0
var _in := 0.0


static func create(sprite: StringName) -> FlightView:
	var v := FlightView.new()
	v._tex = load(FOLDER % sprite)
	v._in = 1.0 if Settings.reduced_motion else 0.0
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return v


func _process(delta: float) -> void:
	if Settings.reduced_motion:
		return
	_t += delta
	_in = minf(1.0, _in + delta / ENTRY)
	queue_redraw()


func _draw() -> void:
	var ts := _tex.get_size()
	var k := minf(size.x / ts.x, size.y / ts.y)
	var late := pow(1.0 - _in, 3.0)
	# Due onde che non tornano mai insieme: non si vede il ciclo.
	var drift := Vector2(9.0 * sin(_t * 0.53) + 5.0 * sin(_t * 1.17), 13.0 * sin(_t * 0.71) + 5.0 * sin(_t * 1.63))
	var roll := deg_to_rad(1.3 * sin(_t * 0.61) + 0.5 * sin(_t * 1.41))
	var at := size / 2.0 + drift + Vector2(-1.25 * size.x, 0.34 * size.y) * late
	draw_set_transform(at, roll - 0.14 * late, Vector2(k, k) * (1.0 - 0.25 * late))
	draw_texture(_tex, -ts / 2.0)
	draw_set_transform(Vector2.ZERO)
