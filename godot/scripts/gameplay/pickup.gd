class_name Pickup
extends RefCounted
## Un bonus che galleggia: pow (potenza), shield, med (vita), bomb, msl (missili).

var kind: StringName
var x: float
var y: float
var vx := 0.0
var vy := 0.0
var t := 0.0
var phase := 0.0
## Paracadutato dagli alleati: scende dritto e non scappa.
var supply := false
## Velocità a cui scende un paracadutato.
var fall := 38.0
var taken := false


func _init(k: StringName, px: float, py: float, ph: float, from_supply := false) -> void:
	kind = k
	x = px
	y = py
	phase = ph
	supply = from_supply
