extends SceneTree
## Ogni velivolo del capitolo 1 e ogni attore dei capitoli 2, 3 e 4 nella parte che gli spetta: entra, si muove davvero (niente sagome ferme in aria), non salta da un
## punto all'altro, manda più o meno i colpi della parte che ha preso, e alla fine se ne va.
## godot --headless --path . --script res://tests/collaudo/prova_specie.gd

const Boss2D := preload("res://tests/collaudo/prova_boss.gd")
const DT := 1.0 / 60.0
const GAMES := 12
## Come si chiede al copione ognuna delle parti di volo, e il nemico del primo capitolo che la faceva.
const CALL := {&"hornet": &"formation", &"wasp": &"formation", &"raptor": &"jet", &"lancer": &"dart", &"gunship": &"heli", &"viper": &"fighter", &"titan": &"bomber",
	&"tank": &"tank", &"flak": &"turret", &"torpedo_boat": &"boat", &"hammer": &"heli"}

var _rules := 0
var _errors := 0


func _init() -> void:
	for id: StringName in Roster.INFO:
		if not Species.RADIUS.has(id) and Roster.roles(id).is_empty():
			continue
		var info := Boss2D._manifest(id)
		_check(not info.is_empty(), "%s: è disegnato" % id, "")
		_check(Species.RADIUS.has(id), "%s: ha la sua misura" % id, "")
		if not info.is_empty():
			var half: float = (info.w + info.h) / 4.0
			_check(Species.RADIUS[id] < half * 1.2 and Species.RADIUS[id] > half * 0.4, "%s: si colpisce dove si vede" % id, [Species.RADIUS[id], half])
		var role: StringName = id if Roster.roles(id).is_empty() else Roster.roles(id)[0]
		if role in [&"tank", &"flak", &"torpedo_boat", &"sloop", &"galleon", &"tentacle"]:      # mezzi di mare e di terra, e le braccia del Kraken
			continue
		_air(id, role)
	print("%s: %d difetti su %d regole" % ["ERRORI" if _errors else "TUTTO BENE", _errors, _rules])
	quit(1 if _errors else 0)


func _check(ok: bool, what: String, seen: Variant) -> void:
	_rules += 1
	if not ok:
		_errors += 1
		print("DIFETTO  %s  [%s]" % [what, seen])


func _air(id: StringName, role: StringName) -> void:
	var stage := Roster.first_stage(id)
	var mine := _fly(role, id, stage)
	var base := _fly(role, role, stage)
	_check(mine.left == mine.born, "%s: prima o poi se ne va" % id, "%d su %d" % [mine.left, mine.born])
	_check(mine.seen >= mine.born * 0.95, "%s: entra in campo" % id, "%d su %d" % [mine.seen, mine.born])
	_check(mine.still < 0.8, "%s: non resta fermo a mezz'aria" % id, "%.1f s" % mine.still)
	_check(mine.jump < 14.0, "%s: vola senza salti" % id, "%.1f per fotogramma" % mine.jump)
	_check(mine.turn < 0.42, "%s: gira con il suo peso" % id, "%.2f radianti per fotogramma" % mine.turn)
	_check(mine.shots <= base.shots * 1.6 + 1.5, "%s: non spara molto più della parte che ha preso" % id, "%.1f contro %.1f" % [mine.shots, base.shots])
	print("%-11s vita %4.1f s (%4.1f)  colpi %4.1f (%4.1f)  fermo %.1f s  passo %.1f" % [id, mine.life, base.life, mine.shots, base.shots, mine.still, mine.jump])


## Vola `GAMES` comparse di questa parte fatta da `actor`, contro un giocatore che si sposta e non spara. Medie per aereo.
func _fly(role: StringName, actor: StringName, stage: int) -> Dictionary:
	var out := {"born": 0, "left": 0, "seen": 0, "still": 0.0, "jump": 0.0, "turn": 0.0, "shots": 0.0, "life": 0.0}
	for game in GAMES:
		var s := Sim.new(Campaign.pilot(&"vega"))
		s.start(stage)
		s.scroll = s.stage_length * 0.5
		s.enemies_may_fire = true
		var cue := Screenplay.Cue.new()
		cue.action = CALL[role]
		cue.arg = &"swoop"
		cue.arg2 = 4
		cue.rng_seed = game * 7919 + 13
		cue.top = role == &"hammer"
		cue.tier = 1 if role == &"hammer" else 0
		cue.cast = {role: actor} as Dictionary[StringName, StringName]
		s.enemy_fired.connect(func(_a: Vector2, _b: float, _e: Enemy) -> void: pass)
		Spawner.run_cue(s, cue)
		var crew := s.air.duplicate()
		out.born += crew.size()
		var last := {}
		var seen := {}
		var still := {}
		for i in 60 * 45:
			s.time += DT
			s.inv = 1.0
			s.player.x = K.W / 2.0 + 110.0 * sin(i * DT * 0.9)
			s.player.y = 540.0
			AirAI.step(s, DT)
			out.shots += s.enemy_shots.size()
			s.enemy_shots.clear()
			var alive := 0
			for e: Enemy in crew:
				if e.gone or e not in s.air:
					continue
				alive += 1
				out.life += DT
				var at := Vector2(e.x, e.y)
				var inside := e.y > 0.0 and e.y < 640.0 and e.x > 0.0 and e.x < K.W
				if inside:
					seen[e] = true
				if last.has(e) and inside and last[e].z != INF:
					var step := at.distance_to(Vector2(last[e].x, last[e].y))
					out.jump = maxf(out.jump, step)
					if not is_nan(e.heading):
						out.turn = maxf(out.turn, absf(K.ang_diff(e.heading, last[e].z)))
					still[e] = still.get(e, 0.0) + DT if step < 0.06 else 0.0
					out.still = maxf(out.still, still[e])
				last[e] = Vector3(e.x, e.y, INF if is_nan(e.heading) or not inside else e.heading)
			s.air = s.air.filter(func(e: Enemy) -> bool: return not e.gone)
			if alive == 0:
				break
		out.seen += seen.size()
		for e: Enemy in crew:
			out.left += 1 if e.gone else 0
	out.shots /= maxf(1.0, out.born)
	out.life /= maxf(1.0, out.born)
	return out
