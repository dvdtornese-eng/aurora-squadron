class_name Coin
extends RefCounted
## Una moneta caduta da un nemico importante.

var x: float
var y: float
var vx: float
var vy: float
var t := 0.0
var phase := 0.0
var taken := false


func _init(px: float, py: float, pvx: float, pvy: float, ph: float) -> void:
	x = px
	y = py
	vx = pvx
	vy = pvy
	phase = ph
