class_name Shot
extends RefCounted
## Un proiettile in volo, del giocatore o nemico.

var x: float
var y: float
var vx: float
var vy: float
var r: float
var damage := 1.0
## Solo per i colpi del giocatore: di quale aereo è (0 il primo, 1 il secondo), e se è un colpo nemico rimandato da uno scudo.
var by := 0
var back := false
## Un petalo della mossa `bloom`: lo disegna `WondersView`, e cerca chi colpire.
var petal := false
var hit := false
var boss := false
## Colpo nemico che ha già sfiorato il giocatore.
var grazed := false
## Solo per i colpi del giocatore (vedi `Gun`): quota da cui è partito, nemici che può ancora attraversare e quelli già colpiti.
var from_y := 0.0
var pierce := 0
var passed: Array[Enemy] = []
## Ondeggia di lato di tante unità, a tanti radianti al secondo: `vx` resta la spinta senza l'onda.
var sway := 0.0
var beat := 0.0
var age := 0.0
## Solo per i colpi nemici (vedi `FoeFire`): aspetto, se svanisce e ricompare, se ci è passato attraverso da svanito, secondi in cui
## accelera, quanto piega (radianti al secondo), a che età si spacca.
var look := 0
var phases := false
var through := false
var boost := 0.0
var turn := 0.0
var split := 0.0


func _init(px: float, py: float, pvx: float, pvy: float, radius := 4.0) -> void:
	x = px
	y = py
	vx = pvx
	vy = pvy
	r = radius


## Spinta di lato di questo istante, onda compresa: per muoverlo e per disegnarlo girato dalla parte giusta.
func drift() -> float:
	return vx + sway * beat * cos(age * beat) if sway != 0.0 else vx
