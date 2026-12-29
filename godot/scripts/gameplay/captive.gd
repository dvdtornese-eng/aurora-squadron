class_name Captive
extends RefCounted
## Una gabbia con un prigioniero: solo dati. La muove scripts/campaign/rescue.gd, la disegna scripts/view/captive_view.gd.

var x := 0.0
var y := Enemy.AWAY
## Posizione lungo il terreno, come per i mezzi a terra.
var wy := 0.0
## Sull'acqua la gabbia sta su una zattera.
var afloat := false
## Da 0 a 1: quanto è aperta. A 1 il prigioniero è libero.
var charge := 0.0
var freed := false
## Vero finché l'aereo è abbastanza vicino.
var near := false
## Secondi passati da quando è comparsa, e da quando è libera.
var t := 0.0
var freed_t := 0.0
var seen := false


func _init(at_x: float, at_wy: float, on_water := false) -> void:
	x = at_x
	wy = at_wy
	afloat = on_water
