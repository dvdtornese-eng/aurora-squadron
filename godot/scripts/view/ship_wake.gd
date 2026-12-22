class_name ShipWake
extends ColorRect
## La scia disegnata sotto una nave: ombra, baffi di prua e schiuma di poppa. Una per nave: nessuna particella.

const SHADER := preload("res://shaders/view/wake.gdshader")
const NOISE := "res://assets/enemies/sea/wake_noise.png"
## Larghezza e lunghezza dello scafo disegnato, in unità del mondo (le immagini hanno margini vuoti attorno).
const HULL := {
	&"torpedo_boat": Vector2(9, 28), &"gunboat": Vector2(13, 34), &"submarine": Vector2(8, 54),
	&"transport": Vector2(24, 96), &"torpedo": Vector2(4, 15),
	&"destroyer": Vector2(14, 87), &"carrier": Vector2(54, 234), &"battleship": Vector2(50, 187),
	&"carrier_shoho": Vector2(44, 238), &"carrier_shokaku": Vector2(52, 236), &"carrier_zuikaku": Vector2(52, 236), &"cruiser": Vector2(40, 190),
	&"skimmer": Vector2(24, 42), &"serpent": Vector2(9, 34), &"flagship": Vector2(84, 268), &"drowned_king": Vector2(66, 208),
}

static var _noise: Texture2D

var _mat: ShaderMaterial


## Si legge al primo uso e non con preload: sul web le immagini arrivano in un pacco dopo il menu.
static func noise() -> Texture2D:
	if _noise == null:
		_noise = load(NOISE)
	return _noise


## `flow` è la velocità dell'acqua lungo lo scafo.
func setup(ship: StringName, flow: float) -> ShipWake:
	var hull: Vector2 = HULL[ship]
	var lead := 8.0 + hull.x * 0.3
	size = Vector2(hull.x * 2.0 + hull.y * 0.9 + 16.0, lead + hull.y * 2.5 + 40.0)
	position = Vector2(-size.x * 0.5, -hull.y * 0.5 - lead)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	show_behind_parent = true
	_mat = ShaderMaterial.new()
	_mat.shader = SHADER
	_mat.set_shader_parameter(&"noise_tex", noise())
	_mat.set_shader_parameter(&"box", size)
	_mat.set_shader_parameter(&"hull", hull)
	_mat.set_shader_parameter(&"lead", lead)
	_mat.set_shader_parameter(&"flow", flow)
	_mat.set_shader_parameter(&"seed", randf() * 8.0)
	material = _mat
	return self


func set_strength(v: float) -> void:
	_mat.set_shader_parameter(&"strength", v)


## Quanto la nave sta ancora spingendo l'acqua: 0 quando è ferma e affonda.
func set_wash(v: float) -> void:
	_mat.set_shader_parameter(&"wash", v)
