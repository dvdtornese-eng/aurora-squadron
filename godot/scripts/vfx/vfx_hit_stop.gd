class_name VfxHitStop
extends RefCounted
## Fermo immagine sui colpi importanti. Misura tempo reale e ha un tetto: non può mai lasciare il gioco bloccato.
## Non tocca Engine.time_scale: il gioco legge `scale` e la applica al proprio passo.

const MAX_STOP: float = 0.09
## In ogni finestra di un secondo il gioco resta fermo al massimo per questo tempo.
const BUDGET: float = 0.16
const FROZEN_SCALE: float = 0.06

var scale: float = 1.0
var enabled: bool = true

var _left: float = 0.0
var _budget: float = BUDGET


func request(seconds: float) -> bool:
	if not enabled or seconds <= 0.0:
		return false
	# Le richieste sovrapposte non si sommano: vale la più lunga, dentro il tetto rimasto.
	var want: float = minf(minf(seconds, MAX_STOP), _budget)
	if want <= _left or want < 0.008:
		return false
	_budget -= want - _left
	_left = want
	scale = FROZEN_SCALE
	return true


## delta reale. Restituisce vero nel fotogramma in cui il fermo finisce.
func tick(delta: float) -> bool:
	_budget = minf(BUDGET, _budget + BUDGET * delta)
	if _left <= 0.0:
		return false
	_left -= delta
	if _left > 0.0:
		return false
	reset()
	return true


func reset() -> void:
	_left = 0.0
	scale = 1.0
