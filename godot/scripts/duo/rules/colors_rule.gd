class_name ColorsRule
extends DuoRule
## YOUR COLOR, MY COLOR: ogni nemico ha il colore di uno dei due aerei. Col colore giusto i colpi fanno di più, con quello sbagliato quasi niente.

const RIGHT := 1.7
const WRONG := 0.1

var _of: Dictionary[int, int] = {}
var _squads: Dictionary[Enemy.Formation, int] = {}
var _next := 0
## Abbattuti da ognuno del suo colore: l'ordine conta quelli del più indietro.
var downed: Array[int] = [0, 0]


func enemy_added(_s: Sim, _d: Duo, e: Enemy) -> void:
	if e.form != null:      # una squadriglia intera ha un colore solo
		if not _squads.has(e.form):
			_squads[e.form] = _turn()
		_of[e.uid] = _squads[e.form]
	else:
		_of[e.uid] = _turn()


func _turn() -> int:
	_next += 1
	return _next % 2


func color_of(e: Enemy) -> int:
	return _of.get(e.uid, Duo.BOTH)


func force(_s: Sim, _d: Duo, who: int, e: Enemy) -> float:
	var c := color_of(e)
	return 1.0 if c == Duo.BOTH else RIGHT if c == who else WRONG


func enemy_down(_s: Sim, d: Duo, e: Enemy) -> void:
	var c := color_of(e)
	_of.erase(e.uid)
	if c == Duo.BOTH:
		return
	downed[c] += 1
	d.count(mini(downed[0], downed[1]) - d.goal.orders[0].done)


func likes(_s: Sim, _d: Duo, who: int, e: Enemy) -> bool:
	return color_of(e) != 1 - who
