class_name TogetherRule
extends DuoRule
## TOGETHER: da soli il Kraken si graffia appena. Tenendo insieme i due anelli si accende il filo e per qualche secondo si colpisce davvero.

const ALONE := 0.2
const DUET := 1.1
const LASTS := 9.0
const EVERY := 4.0

var keys := DuoKeys.new()
var wire := DuoWire.new()
## Secondi di colpo doppio che restano.
var duet := 0.0
var _wait := 2.5


func step(s: Sim, d: Duo, dt: float) -> void:
	wire.step(s, d, dt, duet > 0.0, 1.5)
	if duet > 0.0:
		duet -= dt
		if duet <= 0.0:
			d.happened.emit(&"cut", d.at(s, 0))
	if s.boss == null or s.boss.phase != Boss.Phase.FIGHT:
		keys.live = false
		return
	if keys.step(s, d, dt):
		duet = LASTS
		_wait = EVERY + LASTS
		d.count()
		var mid := d.at(s, 0).lerp(d.at(s, 1), 0.5)
		s.pop(mid.x, mid.y - 40.0, "DUET STRIKE!", Color("8dffb0"), 22, 1.4)
		d.happened.emit(&"duet", mid)
	if not keys.live:
		_wait -= dt
		if _wait <= 0.0:
			_wait = EVERY
			keys.place(s, d)


func hull() -> float:
	return DUET if duet > 0.0 else ALONE


func guns(_who: int) -> float:
	return 1.3 if duet > 0.0 else 1.0


func wish(_s: Sim, _d: Duo, who: int) -> Vector2:
	return keys.at[who] if keys.live else Vector2.INF
