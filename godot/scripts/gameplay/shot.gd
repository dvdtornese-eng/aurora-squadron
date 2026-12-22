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
## Solo per i colpi del giocatore (vedi `Gun`): quota da cui è partito, nemici che può ancora attraversare e quelli già colpiti.
var from_y := 0.0
var pierce := 0
var passed: Array[Enemy] = []


func _init(px: float, py: float, pvx: float, pvy: float, radius := 4.0) -> void:
	x = px
	y = py
	vx = pvx
	vy = pvy
	r = radius
