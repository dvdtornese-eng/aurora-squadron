class_name PotatoRule
extends DuoRule
## HOT POTATO: una bomba accesa in groppa a un aereo. Toccandosi passa all'altro; ogni quattro passaggi parte verso i nemici. Chi se la tiene
## finché scoppia perde un colpo.

const FUSE := Vector2(9.0, 6.5)
const LAUNCH := 4
## Quanto ci si deve allontanare prima di poterla ripassare.
const APART := 115.0
const PASS := 40.0

var holder := Duo.BOTH
var fuse := 0.0
var fuse_time := 9.0
## Vero quando ci si è allontanati abbastanza: il prossimo tocco la passa.
var armed := false
## Passaggi da quando è accesa: a LAUNCH parte.
var chain := 0
var passes := 0
## In volo dopo il lancio: dove si trova (INF se non vola).
var rocket := Vector2.INF
var _wait := 4.0
var _last := Duo.TWO
var _beep := 0


func step(s: Sim, d: Duo, dt: float) -> void:
	if rocket.is_finite():
		rocket.y -= 420.0 * dt
		if rocket.y < 190.0:
			var at := rocket
			rocket = Vector2.INF
			d.burst(s, at, 190.0, 16.0, 12)
			s.flash_t = 0.3
			d.happened.emit(&"boom", at)
	if holder == Duo.BOTH:
		_wait -= dt
		if _wait <= 0.0 and s.phase == Sim.Phase.RUN and not d.anyone_down():
			_light(s, d)
		return
	fuse -= dt
	var here := d.at(s, holder)
	if int(ceilf(fuse)) != _beep:
		_beep = int(ceilf(fuse))
		if _beep <= 3:
			d.happened.emit(&"tick", here)
	if fuse <= 0.0:
		_explode(s, d)
		return
	var gap := d.gap(s)
	armed = armed or gap > APART
	if armed and gap < PASS and not d.anyone_down():
		_pass(s, d)


func _light(s: Sim, d: Duo) -> void:
	holder = 1 - _last if _last != Duo.BOTH else Duo.ONE
	_last = holder
	chain = 0
	armed = d.gap(s) > PASS + 20.0
	_wind()
	var p := d.at(s, holder)
	s.pop(p.x, p.y - 40.0, "BOMB ON %s!" % Duo.NAMES[holder], Color("ff7a5c"), 16, 1.3)
	d.happened.emit(&"key", p)


func _wind() -> void:
	fuse_time = lerpf(FUSE.x, FUSE.y, minf(1.0, passes / 12.0))
	fuse = fuse_time
	_beep = 99


func _pass(s: Sim, d: Duo) -> void:
	passes += 1
	chain += 1
	d.count()
	var p := d.at(s, holder)
	holder = 1 - holder
	_last = holder
	armed = false
	_wind()
	d.happened.emit(&"pass", p)
	if chain < LAUNCH:
		s.pop(p.x, p.y - 40.0, "PASS %d! +%s" % [chain, K.fmt_int(s.add_points(120 * s.level * chain))], Color("ffd36b"), 15 + chain, 1.0)
		return
	rocket = p
	holder = Duo.BOTH
	_wait = 3.0
	s.pop(p.x, p.y - 40.0, "LAUNCH! +%s" % K.fmt_int(s.add_points(900 * s.level)), Color("8dffb0"), 20, 1.3)
	d.happened.emit(&"launch", p)


func _explode(s: Sim, d: Duo) -> void:
	var p := d.at(s, holder)
	var who := holder
	holder = Duo.BOTH
	_wait = 3.5
	d.happened.emit(&"boom", p)
	d.burst(s, p, 90.0, 6.0)
	s.pop(p.x, p.y - 40.0, "TOO LATE!", Color("ff6b6b"), 18, 1.2)
	if who == Duo.ONE:
		s.shield = 0.0
		s.inv = 0.0
		Combat.hurt_player(s)
	else:
		s.mate_inv = 0.0
		Wingman.hurt(s)


## Chi cade la lascia cadere: si riaccende quando si è di nuovo in due.
func grounded(_s: Sim, _d: Duo, who: int) -> void:
	if who == holder:
		holder = Duo.BOTH
		_wait = 3.0


func guns(who: int) -> float:
	return 2.0 if who == holder else 1.0


func wish(s: Sim, d: Duo, who: int) -> Vector2:
	if holder == Duo.BOTH:
		return Vector2.INF
	var me := d.at(s, who)
	var you := d.at(s, 1 - who)
	if armed:      # chi ce l'ha va dall'altro; chi l'aspetta gli va incontro quando la miccia è corta
		return you if who == holder or fuse < 4.5 else Vector2.INF
	if d.gap(s) > APART:
		return Vector2.INF
	return Vector2(you.x + (150.0 if you.x < K.W / 2.0 else -150.0), me.y)
