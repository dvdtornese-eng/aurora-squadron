class_name VfxShake
extends RefCounted
## Scossa della camera a "trauma": le richieste si sommano fino a un tetto e calano sempre fino a zero.
## Lo spostamento segue un rumore continuo, quindi vibra senza saltare e non lascia mai residui.

const MAX_OFFSET: float = 7.0       # unità logiche
const MAX_ROLL: float = 0.014       # radianti
const DECAY: float = 1.7            # trauma al secondo
const FREQUENCY: float = 17.0

var offset: Vector2 = Vector2.ZERO
var roll: float = 0.0
var trauma: float = 0.0
## 0 = spenta (accessibilità), 1 = piena.
var strength: float = 1.0

var _kick: Vector2 = Vector2.ZERO
var _time: float = 0.0
var _noise := FastNoiseLite.new()


func _init() -> void:
	_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX
	_noise.frequency = 1.0


func add(amount: float, direction: Vector2 = Vector2.ZERO) -> void:
	# Sommare solo ciò che manca al tetto: dieci scoppi piccoli non diventano un terremoto.
	trauma = minf(1.0, maxf(trauma, amount) + minf(trauma, amount) * 0.35)
	_kick += direction * amount * MAX_OFFSET


func tick(delta: float) -> void:
	if trauma <= 0.0 and _kick.length_squared() < 0.0001:
		reset()
		return
	_time += delta
	trauma = maxf(0.0, trauma - DECAY * delta)
	_kick *= exp(-14.0 * delta)
	var power: float = trauma * trauma * strength
	var t: float = _time * FREQUENCY
	offset = Vector2(_noise.get_noise_2d(t, 0.0), _noise.get_noise_2d(t, 91.0)) * power * MAX_OFFSET * 1.6 + _kick * strength
	roll = _noise.get_noise_2d(t, 211.0) * power * MAX_ROLL * 1.6


func reset() -> void:
	trauma = 0.0
	offset = Vector2.ZERO
	roll = 0.0
	_kick = Vector2.ZERO
