class_name Coin
extends RefCounted
## Una moneta: caduta da un nemico importante, o messa in fila nel cielo dei quadri bonus.

var x: float
var y: float
var vx: float
var vy: float
var t := 0.0
var phase := 0.0
var taken := false
## Velocità di discesa a cui si assesta e secondi prima di sparire.
var fall := 40.0
var life := 7.0


func _init(px: float, py: float, pvx: float, pvy: float, ph: float) -> void:
	x = px
	y = py
	vx = pvx
	vy = pvy
	phase = ph
