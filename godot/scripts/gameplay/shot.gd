class_name Shot
extends RefCounted
## Un proiettile in volo, del giocatore o nemico.

var x: float
var y: float
var vx: float
var vy: float
var r: float
var damage := 1.0
var hit := false
var boss := false


func _init(px: float, py: float, pvx: float, pvy: float, radius := 4.0) -> void:
	x = px
	y = py
	vx = pvx
	vy = pvy
	r = radius
