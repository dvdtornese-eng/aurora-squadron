class_name BossBrain
extends RefCounted
## Comportamento di un boss: base comune. Ogni tipo ridefinisce setup, move, attack e hull_hit.
## Un cervello non tiene stato: tutto ciò che cambia sta in Boss, così la partita si può esaminare e provare.

## Vita dello scafo rispetto agli altri boss, quota di arrivo e consiglio mostrato all'inizio.
var health := 1.0
var hover_y := 150.0
var hint := "TAKE IT DOWN!"


static func for_type(type: StringName) -> BossBrain:
	match type:
		&"carrier": return CarrierBrain.new()
		&"reapers": return AcesBrain.new()
		&"nightwing": return BomberBrain.new()
		&"hive": return HiveBrain.new()
		&"carrion": return CarrionBrain.new()
		_: return BattleshipBrain.new()


func setup(_b: Boss) -> void:
	pass


func move(_s: Sim, _b: Boss, _dt: float) -> void:
	pass


func attack(_s: Sim, _b: Boss, _dt: float) -> void:
	pass


## Il punto colpisce lo scafo (non il punto debole, non le parti).
func hull_hit(b: Boss, x: float, y: float) -> bool:
	var dx := (x - b.x) / b.half_w
	var dy := (y - b.y) / b.half_h
	return dx * dx + dy * dy < 1.0


# ---- attrezzi per gli attacchi ----

static func shot_speed(b: Boss) -> float:
	return (110.0 + b.level * 3.0) * (1.12 if b.enraged else 1.0) * b.shot_speed


## Vero quando la ricarica `key` è pronta; la prima volta aspetta metà del tempo.
static func ready(cooldowns: Dictionary[StringName, float], key: StringName, every: float, dt: float) -> bool:
	var left: float = cooldowns.get(key, every * 0.5) - dt
	if left <= 0.0:
		cooldowns[key] = every
		return true
	cooldowns[key] = left
	return false


static func aim(s: Sim, x: float, y: float) -> float:
	return atan2(s.player.y - y, s.player.x - x)


static func bullet(s: Sim, x: float, y: float, a: float, speed: float, r := 5.0) -> void:
	s.add_enemy_shot(x, y, cos(a) * speed, sin(a) * speed, r, true)


static func fan(s: Sim, x: float, y: float, a: float, n: int, spread: float, speed: float) -> void:
	for i in n:
		bullet(s, x, y, a + (i - (n - 1) / 2.0) * spread, speed)
