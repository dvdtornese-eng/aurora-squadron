class_name KeysRule
extends DuoRule
## TWO KEYS: ogni tanto due anelli, uno a testa. Tenuti insieme aprono la serratura: scoppio, monete, e una volta su tre un premio.

const EVERY := 3.6

var keys := DuoKeys.new()
var _wait := 5.0
var _opened := 0


func step(s: Sim, d: Duo, dt: float) -> void:
	if keys.step(s, d, dt):
		_open(s, d)
	if keys.live or s.phase != Sim.Phase.RUN or s.progress() > 0.96:
		return
	_wait -= dt
	if _wait <= 0.0:
		_wait = EVERY
		keys.place(s, d)


func _open(s: Sim, d: Duo) -> void:
	_opened += 1
	d.count()
	var mid := keys.at[0].lerp(keys.at[1], 0.5)
	for p in keys.at:
		d.burst(s, p, 110.0, 8.0, 7)
	s.pop(mid.x, mid.y - 26.0, "OPEN! +%s" % K.fmt_int(s.add_points(500 * s.level)), Color("8dffb0"), 18, 1.2)
	d.happened.emit(&"open", mid)
	if _opened % 3 == 0:
		s.add_pickup(&"pow" if _opened % 2 == 1 else &"shield", mid.x, mid.y - 40.0)


func wish(_s: Sim, _d: Duo, who: int) -> Vector2:
	return keys.at[who] if keys.live else Vector2.INF
