class_name Boss
extends RefCounted
## Un boss in campo: solo dati. Il comportamento è in scripts/ai/bosses/, uno per tipo.

enum Phase { ENTER, FIGHT, DYING }
## Dove sta: in volo sopra a tutto, in mare con la sua scia, a terra tra i mezzi.
enum Place { AIR, SEA, LAND }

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
var place := Place.AIR
## Velocità, per chi si muove con inerzia, e punto dove vuole andare.
var vx := 0.0
var vy := 0.0
var goal := Vector2(180.0, 150.0)
## Dove guarda chi mira senza essere una parte (cannone centrale, occhio).
var aim := PI / 2.0
## Corazza sul punto debole: chiusa (0) dimezza i colpi, aperta (1) no.
var guarded := false
var open := 0.0
var beams: Array[Beam] = []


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
	## Tentacoli e chele: attacco sullo scafo, secondi dall'inizio del colpo (-1 a riposo) e dove cade.
	var root := Vector2.ZERO
	var strike := -1.0
	var to := Vector2.ZERO


	func _init(px: float, py: float, radius: float, health: float) -> void:
		ox = px
		oy = py
		r = radius
		hp = health


## Un raggio: prima si vede solo la linea (`warn`), poi brucia (`live`) e può girare. Parte da un punto del boss.
class Beam extends RefCounted:
	var at := Vector2.ZERO
	var angle := PI / 2.0
	var turn := 0.0
	var width := 10.0
	var length := 900.0
	var warn := 0.9
	var live := 1.0
	## Raggio che risucchia: trascina verso di sé invece di bruciare subito.
	var pull := false


	func burning() -> bool:
		return warn <= 0.0 and live > 0.0


func add_beam(at: Vector2, angle: float, width: float, warn: float, live: float, turn := 0.0) -> Beam:
	var m := Beam.new()
	m.at = at
	m.angle = angle
	m.width = width
	m.warn = warn
	m.live = live
	m.turn = turn
	beams.append(m)
	return m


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
