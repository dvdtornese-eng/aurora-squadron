class_name Enemy
extends RefCounted
## Un nemico in campo: solo dati. Lo muovono scripts/ai/*, lo colpisce scripts/combat/combat.gd,
## lo disegna scripts/view/*. Le coordinate sono in unità logiche dello schermo; i mezzi a terra hanno anche `wy`.

enum Kind { PROP, JET, DART, FIGHTER, BOMBER, HELI, TANK, TRUCK, TURRET, RAIL, SHIP, TORPEDO, ZOMBIE, ROCK, TENTACLE }
enum Ship { GUNBOAT, TORPEDO, DESTROYER, SUBMARINE }

const AWAY := -999.0

var uid := 0
var kind := Kind.PROP
## Nome nel roster e dello sprite (hornet, raptor, tank, gunboat, loco…).
var id: StringName
## La parte che fa nel copione: uguale al nome, finché il cast del capitolo non la dà a un attore (vedi Roster).
var role: StringName
var x := AWAY
var y := AWAY
## Posizione lungo il terreno (cresce verso l'alto); NAN per chi vola.
var wy := NAN
var hp := 1.0
var max_hp := 1.0
## Mezzo lato del riquadro di collisione.
var r := 12.0
var points := 0
## Monete che lascia sempre a chi lo distrugge, oltre a quelle delle serie.
var purse := 0
var heavy := false
## L'asso di un quadro (`Spawner.ace`): se ne va da solo, e a toccarlo non cade.
var ace := false
var dead := false
var gone := false
## Colpito da poco: secondi di lampo rimasti.
var flash := 0.0
## Istante in cui è comparso sullo schermo, -1 se non ancora.
var born := -1.0
## Numero casuale fisso del nemico: decide bottino e ritmi sempre uguali a ogni partita.
var luck := -1.0

# ---- movimento ----
var t := 0.0
var v0 := 100.0
var phase := 0.0
var vx := 0.0
var vy := 0.0
var path: StringName
var form: Formation
var form_index := 0
var plan: FlightPlan
## Direzione di volo (0 = destra, PI/2 = verso il basso) e inclinazione delle ali (-0.45..0.45).
var heading := NAN
var bank := 0.0
var prev_x := NAN
var prev_y := NAN
## Direzione dello scafo a terra o in mare.
var dir := PI / 2.0
var turn_to := NAN
var turns := 0
## Direzione della canna.
var aim := PI / 2.0
var on_road := false
var stay := 0.0
var target_y := 0.0

# ---- fuoco ----
var cd := 1.0
var volley := 0
var burst := 0
var burst_t := 0.0
## Quanto si è caricato prima di sparare, da 0 a 1: si vede, così il colpo si può evitare.
var charge := 0.0
## Momento della manovra in corso (Species) e da quanto dura.
var stance := 0
var stance_t := 0.0

# ---- navi e treni ----
var ship := Ship.GUNBOAT
var x0 := 0.0
var sway := 0.0
var under := false
## Emersione del sommergibile, da 0 (sotto) a 1 (a galla).
var rise := 1.0
var train: Train
var car_index := 0
## Lanciato dalla portaerei nemica.
var from_carrier := false

# ---- tentacoli ----
## Dove esce dall'acqua, dove frusta e la linea del braccio in questo istante (vedi TentacleAI).
var root := Vector2.ZERO
var to := Vector2.ZERO
var spine := PackedVector2Array()

# ---- missioni ----
## Alleato preso di mira, siluri o bombe ancora a bordo, e se quello che porta è un siluro.
var prey: Ally
var payload := 0
var torpedo := false


func is_ground() -> bool:
	return not is_nan(wy)


func is_ship() -> bool:
	return kind == Kind.SHIP


## Squadriglia di aerei che seguono la stessa rotta: abbatterli tutti dà un premio.
class Formation extends RefCounted:
	var count := 0
	var killed := 0
	var speed := 100.0
	var cx := 180.0
	var amp := 40.0
	var freq := 1.6
	var split_y := 140.0
	var side := 1
	var from_left := true


class FlightPlan extends RefCounted:
	var x0 := 0.0
	var y0 := 0.0
	var vy := 0.0
	var amp := 0.0
	var freq := 1.0
	var phase := 0.0
	var dive := 0.0
	var t0 := 0.0
	var tau := 1.0


class Train extends RefCounted:
	var v := 0.0
	var wy := 0.0
	var cars_left := 0
	var loco_alive := true
