class_name Missile
extends RefCounted
## Un razzo a ricerca del giocatore. `mini` è quello automatico dei livelli alti del cannone.

var x: float
var y: float
var vx: float
var vy: float
var speed: float
var t := 0.0
var mini := false
var done := false
## Razzo pesante dell'arma THUNDER ROCKETS: tira dritto e scoppia largo.
var heavy := false
## Quanto scoppia in largo un razzo a ricerca; 0 se ferisce solo chi prende.
var blast := 0.0
## Bersaglio: uno solo dei tre, o nessuno.
var enemy: Enemy
var part: Boss.Part
var boss: Boss


func _init(px: float, py: float, pvx: float, pvy: float, sp: float, is_mini := false) -> void:
	x = px
	y = py
	vx = pvx
	vy = pvy
	speed = sp
	mini = is_mini
