class_name LivingBattleScene
extends RefCounted
## Base di una scena dello sfondo: sta in un punto del mondo (x, wy), ha le sue sagome e il suo ritmo. Quando scorre fuori sotto,
## o quando dice di aver finito, restituisce tutto.

## Tinte dei colpi: tenui, mai il rosso vivo, il giallo o il bianco del gioco.
const RED := Color(0.96, 0.46, 0.34, 0.74)
const TEAL := Color(0.34, 0.72, 0.66, 0.58)
const VIOLET := Color(0.62, 0.44, 0.92, 0.62)
const CYAN := Color(0.34, 0.70, 0.90, 0.56)

var bg: LivingBattle
var cfg: Dictionary = {}
var x := 0.0
var wy := 0.0
var t := 0.0
var airborne := false
## Mezza altezza di quello che occupa: oltre il bordo basso di tanto, si smonta.
var reach := 130.0
var units: Array[LivingBattleUnit] = []


func start() -> void:
	pass


## Falso quando la scena è finita da sé.
func update(_delta: float) -> bool:
	return true


func gone() -> bool:
	return bg.screen_y(wy) - reach > bg.field_h + 40.0


func end() -> void:
	for u in units:
		bg.release(u)
	units.clear()


func rng() -> RandomNumberGenerator:
	return bg.rng


## In bassa qualità metà della roba.
func some(n: int) -> int:
	return maxi(1, ceili(n / 2.0)) if bg.low else n


func color(key: String = "color", fallback: Color = RED) -> Color:
	return cfg.get(key, fallback)


func add(id: StringName, size: float, p: Vector2, shade := true, wake := false) -> LivingBattleUnit:
	var u := bg.unit(id, size, shade, wake)
	u.pos = p
	u.t = bg.fx_rng.randf() * 7.0
	units.append(u)
	return u


func drop(u: LivingBattleUnit) -> void:
	units.erase(u)
	bg.release(u)


## Il fuoco di chi brucia: fiammelle e una colonna di fumo, a ritmo suo (`u.tag` è il contatore).
func burn(u: LivingBattleUnit, delta: float, off := Vector2.ZERO, r := 3.6) -> void:
	u.tag -= delta
	if u.tag > 0.0:
		return
	u.tag = 0.16 if not bg.low else 0.3
	var at := bg.at(u.point(off))
	bg.flame(at + Vector2(bg.fx_rng.randf_range(-r, r), bg.fx_rng.randf_range(-r, r)) * 0.5, r * 0.75,
			bg.fx_rng.randf_range(0.5, 0.8), Vector2(2.0, -10.0), 0.62)
	if bg.fx_rng.randf() < 0.55:
		bg.smoke(at, r, 3.4, Vector2(bg.fx_rng.randf_range(4.0, 9.0), -13.0), 0.11, 0.62, 3.2)


## Il punto del mondo vicino a `p`, sparso di `by`.
func near(p: Vector2, by: float) -> Vector2:
	return p + Vector2(bg.fx_rng.randf_range(-by, by), bg.fx_rng.randf_range(-by, by))


## Muove chi va per la sua strada.
func advance(u: LivingBattleUnit, delta: float) -> void:
	u.t += delta
	u.pos += u.vel * delta


## Il primo ancora intero fra `list`, scelto a caso; null se non ce n'è.
func pick(list: Array[LivingBattleUnit]) -> LivingBattleUnit:
	var alive: Array[LivingBattleUnit] = []
	for u in list:
		if not u.dead:
			alive.append(u)
	return null if alive.is_empty() else alive[rng().randi() % alive.size()]
