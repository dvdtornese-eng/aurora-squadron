class_name Tutorial
extends RefCounted
## Addestramento prima del primo quadro: un comando alla volta, si va avanti solo quando lo si è usato.
## Nessuno spara e non si perdono vite. I testi li scrive l'interfaccia, secondo il comando in uso.

const STEPS: Array[StringName] = [&"move", &"shoot", &"power", &"missiles", &"bomb", &"ready"]

var index := 0
var t := 0.0
var _flown := 0.0
var _last := Vector2.INF
var _kills_before := 0
var _wave_t := 0.0
## La salva vale solo se parte dopo che la si è chiesta.
var _salvo_ready := false


func current() -> StringName:
	return STEPS[index] if index < STEPS.size() else &""


## Restituisce falso quando l'addestramento è finito.
func step(s: Sim, dt: float) -> bool:
	t += dt
	s.inv = maxf(s.inv, 0.5)
	match current():
		&"move":
			var p := Vector2(s.player.x, s.player.y)
			if _last.is_finite():
				_flown += p.distance_to(_last)
			_last = p
			if _flown > 160.0 and t > 1.5:
				_next(s)
		&"shoot":
			_wave(s, dt, 5.0, func() -> void: Spawner.formation(s, Mulberry.new(s.rng.randi()), &"snake", 4))
			if s.kills - _kills_before >= 4:
				_next(s)
		&"power":
			if s.boost == 0 and not s.pickups.any(func(it: Pickup) -> bool: return it.kind == &"pow"):
				s.add_pickup(&"pow", K.W / 2.0, 60.0)
			if s.boost > 0:
				_next(s)
		&"missiles":
			s.missile_stock = maxi(s.missile_stock, 1)
			_wave(s, dt, 4.0, func() -> void: _jets(s))
			if s.salvo_left == 0:
				_salvo_ready = true
			elif _salvo_ready:
				_next(s)
		&"bomb":
			s.bombs = maxi(s.bombs, 1)
			_wave(s, dt, 4.0, func() -> void: _jets(s))
			if t > 1.5 and s.bomb_t > 0.0:
				_next(s)
		&"ready":
			if t > 2.5:
				return false
	return true


func _wave(s: Sim, dt: float, every: float, spawn: Callable) -> void:
	_wave_t -= dt
	if _wave_t <= 0.0 and s.air.size() < 6:
		_wave_t = every
		spawn.call()


func _jets(s: Sim) -> void:
	for i in 3:
		Spawner.jet(s, Mulberry.new(s.rng.randi()))


func _next(s: Sim) -> void:
	index += 1
	t = 0.0
	_wave_t = 0.6
	_kills_before = s.kills
	s.tutorial_changed.emit(current())
