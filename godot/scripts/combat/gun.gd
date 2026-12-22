class_name Gun
extends RefCounted
## Come sparano le mitragliatrici di un aereo: da dove escono i colpi a ogni livello e che cosa fa ogni colpo.
## Cadenza e potenza stanno nella scheda del pilota: una raffica porta sempre il danno di tanti colpi quanti ne dice il livello,
## e l'arma decide in quanti si divide. Così un'arma cambia il modo di volare, non quanto si è forti.

const IDS: Array[StringName] = [&"standard", &"wings", &"cannon", &"fangs", &"waves", &"seekers", &"rail", &"fan"]
const SPEED := 600.0
## A che distanza si incrociano i colpi delle mitragliatrici alari.
const MEET := 230.0

var id := &"standard"
## Per ogni livello, scostamento x e angolo di ogni colpo.
var patterns := K.PATTERNS
var speed := SPEED
## Quanti nemici attraversa un colpo prima di fermarsi. Sul boss si ferma sempre.
var pierce := 0
## Danno a bruciapelo e da lontano, tra le due distanze.
var near := 1.0
var far := 1.0
var near_at := 70.0
var far_at := 380.0
## Quanto ondeggia un colpo, in unità per parte, e quante volte al secondo.
var sway := 0.0
var beat := 1.7
## Quanto può girare un colpo verso il bersaglio (radianti al secondo), fin dove vede e quanto di lato.
var turn := 0.0
var sight := 260.0
var cone := 1.0
## Grandezza del tracciante.
var size := 1.0


## Un nome sconosciuto vale «standard».
static func of(name: StringName) -> Gun:
	var g := Gun.new()
	match name:
		&"wings":
			g.id = name
			g.patterns = _converging([[14.0], [10.0, 17.0], [8.0, 13.0, 18.0], [7.0, 11.0, 15.0, 19.0]])
			g.size = 0.8
		&"cannon":
			g.id = name
			g.patterns = [
				[[0.0, 0.0]],
				[[0.0, 0.0]],
				[[-5.0, 0.0], [5.0, 0.0]],
				[[-5.0, 0.0], [5.0, 0.0]],
				[[0.0, 0.0], [-7.0, -0.07], [7.0, 0.07]],
				[[0.0, 0.0], [-7.0, -0.07], [7.0, 0.07]],
			]
			g.speed = 520.0
			g.pierce = 2
			g.size = 1.5
		&"fangs":
			g.id = name
			g.near = 1.6
			g.far = 0.9
		&"waves":
			g.id = name
			g.patterns = [
				[[0.0, 0.0], [0.0, 0.0]],
				[[0.0, 0.0], [0.0, 0.0]],
				[[-9.0, 0.0], [-9.0, 0.0], [9.0, 0.0], [9.0, 0.0]],
				[[-9.0, 0.0], [-9.0, 0.0], [9.0, 0.0], [9.0, 0.0]],
				[[-14.0, -0.05], [-14.0, -0.05], [0.0, 0.0], [0.0, 0.0], [14.0, 0.05], [14.0, 0.05]],
				[[-14.0, -0.05], [-14.0, -0.05], [0.0, 0.0], [0.0, 0.0], [14.0, 0.05], [14.0, 0.05]],
			]
			g.sway = 15.0
			g.speed = 520.0
			g.size = 0.95
		&"seekers":
			g.id = name
			g.patterns = [
				[[0.0, 0.0]],
				[[-19.0, 0.0], [19.0, 0.0]],
				[[0.0, 0.0], [-19.0, -0.12], [19.0, 0.12]],
				[[-19.0, 0.0], [19.0, 0.0], [-19.0, -0.24], [19.0, 0.24]],
				[[0.0, 0.0], [-19.0, 0.0], [19.0, 0.0], [-19.0, -0.24], [19.0, 0.24]],
				[[0.0, 0.0], [-19.0, 0.0], [19.0, 0.0], [-19.0, -0.24], [19.0, 0.24]],
			]
			g.turn = 3.4
			g.speed = 430.0
			g.size = 1.15
		&"rail":
			g.id = name
			g.patterns = _spread(3.2, 0.0, [1, 2, 3, 3, 4, 5])
			g.speed = 760.0
			g.size = 0.9
		&"fan":
			g.id = name
			g.patterns = _spread(2.6, 0.052, [3, 4, 6, 8, 10, 12])
			g.speed = 560.0
			g.size = 0.7
	return g


## A ogni livello tanti colpi in fila, a tante unità l'uno dall'altro, ognuno girato di tanto in fuori rispetto al vicino.
static func _spread(gap: float, lean: float, count: Array[int]) -> Array:
	return count.map(func(n: int) -> Array:
		return range(n).map(func(i: int) -> Array:
			var k := i - (n - 1) / 2.0
			return [k * gap, k * lean]))


## Coppie di mitragliatrici nelle ali, a tante unità dal centro, girate in dentro. Oltre il quarto livello non ce ne sono altre.
static func _converging(pairs: Array) -> Array:
	var out := []
	for level in K.MAX_GUN:
		var burst := []
		for x: float in pairs[mini(level, pairs.size() - 1)]:
			burst.append([-x, atan(x / MEET)])
			burst.append([x, -atan(x / MEET)])
		out.append(burst)
	return out


## La raffica di un livello, da un aereo che spara dal punto dato. `damage` è quello di un colpo normale del pilota.
func burst(x: float, y: float, level: int, damage: float) -> Array[Shot]:
	var out: Array[Shot] = []
	var pattern: Array = patterns[level - 1]
	for p: Array in pattern:
		var b := shot(x + p[0], y, p[1], damage * level / pattern.size())
		if sway > 0.0:
			b.sway = sway if out.size() % 2 == 0 else -sway      # a coppie: si allontanano e si incrociano
			b.beat = beat * TAU
		out.append(b)
	return out


func shot(x: float, y: float, angle: float, damage: float) -> Shot:
	var b := Shot.new(x, y, sin(angle) * speed, -cos(angle) * speed, 3.0)
	b.damage = damage
	b.pierce = pierce
	b.from_y = y
	return b


## Il danno di un colpo nel punto in cui è arrivato.
func force(b: Shot) -> float:
	return b.damage * remap(clampf(b.from_y - b.y, near_at, far_at), near_at, far_at, near, far)
