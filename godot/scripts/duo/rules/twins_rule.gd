class_name TwinsRule
extends DuoRule
## THE TWINS: Castor e Pollux, due assi. Se ne cade uno solo, dopo sette secondi l'altro lo riporta in volo. Vanno abbattuti quasi insieme.

const TITLES: Array[String] = ["CASTOR", "POLLUX"]
const ENTER := 0.2
const RETURN := 7.0
const HP := 190.0
const HP_PER_LEVEL := 14.0
## Con quanta vita torna chi viene riportato in volo: ogni volta un po' meno.
const AGAIN: Array[float] = [0.45, 0.35, 0.25]

var twins: Array[Enemy] = [null, null]
## Secondi prima che chi è caduto ritorni; sotto zero nessuno è a terra.
var back_in := -1.0
var fallen := -1
var fell_at := Vector2.ZERO
var returns := 0
var _over := false


func step(s: Sim, d: Duo, dt: float) -> void:
	if twins[0] == null:
		if s.phase == Sim.Phase.RUN and s.progress() >= ENTER:
			for i in 2:
				_send(s, i, 1.0)
			s.ace_arrived.emit(twins[0])
		return
	if _over or back_in < 0.0:
		return
	var before := int(ceilf(back_in))
	back_in -= dt
	if int(ceilf(back_in)) != before and back_in > 0.0:
		d.happened.emit(&"tick", fell_at)
	if back_in <= 0.0:
		_send(s, fallen, AGAIN[mini(returns, AGAIN.size() - 1)])
		returns += 1
		back_in = -1.0
		s.say("%s IS BACK!" % TITLES[fallen], 2.0)
		d.happened.emit(&"back", Vector2(twins[fallen].x, 40.0))
		fallen = -1


func _send(s: Sim, i: int, health: float) -> void:
	var full := roundf((HP + HP_PER_LEVEL * s.level) * s.mode.boss_health * Pacer.boss_health(s.pace) / s.hide)
	var e := Spawner.new_enemy(Enemy.Kind.FIGHTER, &"viper" if s.cast.has(&"viper") else &"raptor", full, 17.0, 2500)
	e.max_hp = full
	e.hp = full * health
	e.ace = true
	e.purse = 12
	e.x = K.W * (0.28 if i == 0 else 0.72)
	e.y = -40.0
	e.phase = PI * i
	e.target_y = 120.0 + 60.0 * i
	e.stay = 1e9
	e.cd = 1.4 + i * 0.8
	twins[i] = e
	s.add_air(e)


func enemy_down(s: Sim, d: Duo, e: Enemy) -> void:
	var i := twins.find(e)
	if i < 0:
		d.count()
		return
	if fallen >= 0:      # è caduto anche l'altro, in tempo
		_over = true
		back_in = -1.0
		s.foe.clear()
		s.enemy_shots.clear()
		s.pop(e.x, e.y - 30.0, "BOTH DOWN! +%s" % K.fmt_int(s.add_points(4000 * s.level)), Color("ffd36b"), 20, 1.6)
		d.goal.main.done = 1
		return
	fallen = i
	back_in = RETURN
	fell_at = Vector2(e.x, e.y)
	s.say("NOW %s! QUICK!" % TITLES[1 - i], 2.0)


func may_end() -> bool:
	return _over


func title(e: Enemy) -> String:
	return TITLES[maxi(0, twins.find(e))]


func other(i: int) -> Enemy:
	return twins[1 - i]


## Ognuno il suo, finché non ne resta uno: allora tutti su quello. Chi ha quasi finito aspetta l'altro.
func likes(_s: Sim, _d: Duo, who: int, e: Enemy) -> bool:
	var i := twins.find(e)
	if i < 0 or fallen >= 0:
		return true
	return i == who
