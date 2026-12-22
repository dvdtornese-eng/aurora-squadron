class_name ShipWake
extends ColorRect
## La scia disegnata sotto una nave. Una per nave: nessuna particella.

const SHADER := preload("res://shaders/view/wake.gdshader")
## Larghezza e lunghezza dello scafo disegnato, in unità del mondo (le immagini hanno margini vuoti attorno).
const HULL := {
	&"torpedo_boat": Vector2(9, 28), &"gunboat": Vector2(13, 34), &"submarine": Vector2(8, 54),
	&"destroyer": Vector2(14, 87), &"carrier": Vector2(54, 234), &"battleship": Vector2(50, 187),
	&"carrier_shoho": Vector2(44, 238), &"carrier_shokaku": Vector2(52, 236), &"carrier_zuikaku": Vector2(52, 236), &"cruiser": Vector2(40, 190),
}

var _mat: ShaderMaterial


## `flow` è la velocità dell'acqua lungo lo scafo.
func setup(ship: StringName, flow: float) -> ShipWake:
	var hull: Vector2 = HULL[ship]
	var lead := 4.0 + hull.x * 0.12
	size = Vector2(hull.x * 1.4 + hull.y * 0.75, lead + hull.y * 2.4)
	position = Vector2(-size.x * 0.5, -hull.y * 0.5 - lead)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	show_behind_parent = true
	_mat = ShaderMaterial.new()
	_mat.shader = SHADER
	_mat.set_shader_parameter(&"box", size)
	_mat.set_shader_parameter(&"hull", hull)
	_mat.set_shader_parameter(&"lead", lead)
	_mat.set_shader_parameter(&"flow", flow)
	_mat.set_shader_parameter(&"seed", randf() * 512.0)
	material = _mat
	return self


func set_strength(v: float) -> void:
	_mat.set_shader_parameter(&"strength", v)
