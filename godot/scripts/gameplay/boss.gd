class_name Boss
extends RefCounted
## Un boss in campo: solo dati. Il comportamento è in scripts/ai/bosses/, uno per tipo.

enum Phase { ENTER, FIGHT, DYING }

var type: StringName
var name: String
## Nome dello sprite; vuoto = quello di base del suo tipo.
var look: StringName
var level := 1
var x := K.W / 2.0
var y := -180.0
## Velocità dei suoi colpi rispetto a quella di base, secondo la difficoltà.
var shot_speed := 1.0
## Quota a cui si ferma.
var hover_y := 150.0
var t := 0.0
var phase := Phase.ENTER
var hp := 1.0
var max_hp := 1.0
var flash := 0.0
var enraged := false
var death_t := 0.0
## Mezze misure dello scafo, per le collisioni e per gli scoppi finali.
var half_w := 50.0
var half_h := 50.0
## Punto debole rispetto al centro, e suo raggio (0 = non ce l'ha).
var core_y := 0.0
var core_r := 28.0
var parts: Array[Part] = []
## Vero se la vita è la somma delle parti (la coppia di assi).
var sum_parts := false
var cooldowns: Dictionary[StringName, float] = {}
var launched := 0


## Torretta, motore o aereo gregario: si distrugge da solo.
class Part extends RefCounted:
	var ox := 0.0
	var oy := 0.0
	## Posizione sullo schermo.
	var x := -999.0
	var y := -999.0
	var r := 12.0
	var hp := 1.0
	var max_hp := 1.0
	var alive := true
	var flash := 0.0
	var aim := PI / 2.0
	var tilt := 0.0
	var side := 1
	## Se vero la posizione la calcola il comportamento, non segue lo scafo.
	var free := false
	var prev_x := NAN
	var cooldowns: Dictionary[StringName, float] = {}


	func _init(px: float, py: float, radius: float, health: float) -> void:
		ox = px
		oy = py
		r = radius
		hp = health


func add_part(px: float, py: float, radius: float, health: float) -> Part:
	var p := Part.new(px, py, radius, health)
	parts.append(p)
	return p


func parts_alive() -> int:
	var n := 0
	for p in parts:
		if p.alive:
			n += 1
	return n
