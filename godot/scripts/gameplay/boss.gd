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
## A che punto è lo scontro: 0 intero, 1 corazza saltata, 2 furia. Sale e non torna indietro.
var stage_n := 0
## Secondi di urlo tra una fase e l'altra, in cui non attacca.
var shift_t := 0.0
## Secondi in cui l'attacco speciale lo tiene occupato, e quanti mancano al prossimo.
var busy_t := 0.0
var special_in := 7.0
var zones: Array[Zone] = []
var waves: Array[Wave] = []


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
	## Come si chiama, per dirlo quando salta.
	var name := ""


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


## Un punto che scoppia: il proiettile parte da `from`, l'ombra e il mirino dicono dove cade, poi brucia un istante.
class Zone extends RefCounted:
	var at := Vector2.ZERO
	var from := Vector2.ZERO
	var r := 26.0
	## Secondi prima che parta, poi secondi di volo (con il mirino in vista), poi di scoppio.
	var delay := 0.0
	var warn := 1.1
	var flight := 1.1
	var live := 0.22


## Un fronte che avanza e ha un solo varco: un anello che si allarga o si stringe, oppure un muro che scende.
class Wave extends RefCounted:
	var wall := false
	## Anello: centro, raggio e velocità (negativa = si stringe); varco come angolo e mezza apertura.
	var center := Vector2.ZERO
	var radius := 20.0
	var gap := PI / 2.0
	var half := 0.3
	## Muro: altezza, e centro e larghezza del varco.
	var y := 0.0
	var gap_x := 180.0
	var gap_w := 100.0
	var speed := 120.0
	var thick := 14.0
	var delay := 0.0
	var warn := 1.0
	var t := 0.0


	## Quanto è lontano `p` dal fronte: negativo dentro lo spessore. Nel varco è sempre lontano.
	func clearance(p: Vector2) -> float:
		if wall:
			if absf(p.x - gap_x) < gap_w / 2.0:
				return INF
			return absf(p.y - y) - thick / 2.0
		var d := p - center
		if absf(angle_difference(gap, d.angle())) < half:
			return INF
		return absf(d.length() - radius) - thick / 2.0


func add_zone(at: Vector2, from: Vector2, r: float, delay: float, warn := 1.1) -> Zone:
	var z := Zone.new()
	z.at = at
	z.from = from
	z.r = r
	z.delay = delay
	z.warn = warn
	z.flight = warn
	zones.append(z)
	return z


func add_ring(center: Vector2, radius: float, speed: float, gap: float, half: float, delay := 0.0, warn := 1.0) -> Wave:
	var w := Wave.new()
	w.center = center
	w.radius = radius
	w.speed = speed
	w.gap = gap
	w.half = half
	w.delay = delay
	w.warn = warn
	waves.append(w)
	return w


func add_wall(y: float, speed: float, gap_x: float, gap_w: float, delay := 0.0, warn := 1.0) -> Wave:
	var w := Wave.new()
	w.wall = true
	w.y = y
	w.speed = speed
	w.gap_x = gap_x
	w.gap_w = gap_w
	w.thick = 18.0
	w.delay = delay
	w.warn = warn
	waves.append(w)
	return w


func clear_hazards() -> void:
	beams.clear()
	zones.clear()
	waves.clear()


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


## La parte `i` c'è ancora: finché c'è, il boss può usare ciò che porta.
func has(i: int) -> bool:
	return i < parts.size() and parts[i].alive


func add_part(px: float, py: float, radius: float, health: float, title := "") -> Part:
	var p := Part.new(px, py, radius, health)
	p.name = title
	parts.append(p)
	return p


func parts_alive() -> int:
	var n := 0
	for p in parts:
		if p.alive:
			n += 1
	return n
