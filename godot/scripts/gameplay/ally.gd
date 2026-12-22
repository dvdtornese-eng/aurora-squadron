class_name Ally
extends RefCounted
## Una nave o un edificio da proteggere: solo dati. Lo muove scripts/campaign/mission.gd, lo disegna scripts/view/ally_view.gd.

## Punti di vita e mezze misure (larghezza, lunghezza) di ogni tipo.
const KINDS := {
	&"transport": [3, Vector2(12.0, 48.0)],
	&"hangar": [3, Vector2(26.0, 26.0)],
	&"fuel": [2, Vector2(14.0, 14.0)],
	&"radio": [2, Vector2(14.0, 14.0)],
	&"barracks": [2, Vector2(12.0, 18.0)],
}

var id: StringName
var x := 0.0
var y := Enemy.AWAY
## Posizione lungo il terreno, come per i mezzi nemici.
var wy := 0.0
var dir := -PI / 2.0
var hp := 1.0
var max_hp := 1.0
var half := Vector2(12.0, 12.0)
var dead := false
## Secondi passati dall'ultimo colpo, per il lampo dell'indicatore.
var hit_t := 9.0


func _init(kind: StringName, at_x: float, at_wy: float) -> void:
	id = kind
	x = at_x
	wy = at_wy
	max_hp = KINDS[kind][0]
	hp = max_hp
	half = KINDS[kind][1]


func is_ship() -> bool:
	return id == &"transport"


## Un punto del campo sta sopra l'alleato, allargato di `margin`.
func covers(at: Vector2, margin := 0.0) -> bool:
	var p := (at - Vector2(x, y)).rotated(-dir - PI / 2.0)
	return absf(p.x) < half.x + margin and absf(p.y) < half.y + margin
