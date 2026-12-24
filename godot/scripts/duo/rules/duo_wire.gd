class_name DuoWire
extends RefCounted
## Il filo elettrico fra i due aerei: si accende vicini, si spezza lontani. Ferisce chi lo tocca e brucia i colpi nemici.

const LINK := 135.0
const BREAK := 215.0
const TICK := 0.1
## Danno a ogni scossa, prima della resistenza dei nemici.
const DAMAGE := 9.0
const HULL := 5.0
## Accanto agli aerei non protegge: lì si schiva.
const BARE := 20.0

var on := false
## Secondi da quando è acceso o spento, e da 0 a 1 quanto è teso.
var t := 0.0
var strain := 0.0
## Quanti nemici ha abbattuto da quando esiste.
var zapped := 0
var _cd := 0.0


## Quanti ne ha abbattuti in questo passo. `reach` allunga il filo.
func step(s: Sim, d: Duo, dt: float, allowed := true, reach := 1.0) -> int:
	var gap := d.gap(s)
	var lit := allowed and not d.anyone_down() and gap < (BREAK if on else LINK) * reach
	t += dt
	strain = clampf(gap / (BREAK * reach), 0.0, 1.0)
	if lit != on:
		on = lit
		t = 0.0
		d.happened.emit(&"link" if on else &"cut", d.at(s, Duo.ONE).lerp(d.at(s, Duo.TWO), 0.5))
	if not on:
		return 0
	for i in range(s.enemy_shots.size() - 1, -1, -1):
		var b := s.enemy_shots[i]
		var from := d.from_line(s, Vector2(b.x, b.y))
		if from.x < b.r + 4.0 and minf(from.y, 1.0 - from.y) * gap > BARE:
			s.enemy_shots.remove_at(i)
			s.impact.emit(Vector2(b.x, b.y), null)
	_cd -= dt
	if _cd > 0.0:
		return 0
	_cd = TICK
	var n := 0
	d.hand = Duo.BOTH
	for e in Arsenal.targets(s):
		if d.from_line(s, Vector2(e.x, e.y)).x < e.r + 5.0:
			Combat.hit_enemy(s, e, DAMAGE)
			s.impact.emit(Vector2(e.x, e.y), e)
			if e.dead:
				n += 1
				d.happened.emit(&"zap", Vector2(e.x, e.y))
	for k in 5:
		var p := d.at(s, Duo.ONE).lerp(d.at(s, Duo.TWO), (k + 0.5) / 5.0)
		if BossFight.hit(s, p.x, p.y, HULL):
			s.impact.emit(p, null)
			break
	zapped += n
	return n
