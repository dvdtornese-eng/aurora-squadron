extends SceneTree
## Armi raccolte e mosse speciali: ognuna fa quello che promette, finisce, e le mitragliatrici tornano.
## Una riga per regola, uscita 1 se una è rotta.
## godot --headless --path . --script res://tests/prova_arsenale.gd   (pochi secondi)

const DT := 1.0 / 60.0

var _errors := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_cards()
	_crates()
	_weapons()
	_specials()
	print("TUTTO BENE" if _errors == 0 else "ERRORI: %d" % _errors)
	quit(mini(_errors, 1))


func _check(ok: bool, what: String) -> void:
	_errors += 0 if ok else 1
	print("  ok  " if ok else "  NO  ", what)


## Una partita ferma: niente comparse, i nemici si aggiungono a mano.
func _sim(pilot := &"vega") -> Sim:
	var s := Sim.new(Campaign.pilot(pilot))
	s.start(1)
	s.script_cues.clear()
	s.fade = 0.0
	s.fade_dir = 0
	s.crate_t = INF
	s.inv = 999.0
	return s


## Un quadro della campagna vuoto, con le sue casse.
func _flight(id: int) -> Sim:
	var s := Sim.new(Campaign.pilot(&"vega"))
	s.start_sortie(id)
	s.script_cues.clear()
	s.fade = 0.0
	s.fade_dir = 0
	s.inv = 999.0
	return s


func _drops(s: Sim) -> Array[StringName]:
	var out: Array[StringName] = []
	for it in s.pickups:
		if Arsenal.weapon_of(it.kind) != &"":
			out.append(Arsenal.weapon_of(it.kind))
	return out


func _target(s: Sim, x: float, y: float, hp: float) -> Enemy:
	var e := Enemy.new()
	e.kind = Enemy.Kind.ROCK      # sta fermo dov'è messo
	e.x = x
	e.y = y
	e.hp = hp
	e.max_hp = hp
	e.r = 12.0
	s.air.append(e)
	return e


## Passano i secondi; i bersagli restano fermi dove sono.
func _run_for(s: Sim, seconds: float, foes: Array[Enemy] = []) -> void:
	var at: Array[Vector2] = []
	for e in foes:
		at.append(Vector2(e.x, e.y))
	for i in roundi(seconds / DT):
		s.input_target = Vector2.INF
		s.step(DT)
		for k in foes.size():
			foes[k].x = at[k].x
			foes[k].y = at[k].y


func _cards() -> void:
	print("Schede")
	_check(Campaign.PILOT_IDS.all(func(id: StringName) -> bool:
		var p := Campaign.pilot(id)
		return Specials.KINDS.has(p.special) and p.special_name != ""), "ogni pilota ha la sua mossa speciale e il suo nome")
	var used := {}
	for id in Campaign.PILOT_IDS:
		used[Campaign.pilot(id).special] = true
	_check(used.size() == Specials.KINDS.size(), "tutte le mosse sono di qualcuno (%d su %d)" % [used.size(), Specials.KINDS.size()])
	_check(Arsenal.IDS.all(func(id: StringName) -> bool:
		return Arsenal.NAMES.has(id) and Arsenal.LETTERS.has(id) and Arsenal.COLORS.has(id) and Arsenal.weapon_of(Arsenal.pickup_of(id)) == id),
		"ogni arma ha nome, lettera, colore e cassa")


func _crates() -> void:
	print("Casse")
	var bare := _flight(12)
	_run_for(bare, 90.0)
	_check(bare.arsenal.is_empty() and _drops(bare).is_empty(), "nei primi quadri niente casse: le armi si vincono")
	for id: int in Ladder.PRIZES:
		var next := _flight(Sorties.after(id))
		var fresh := Ladder.fresh(next.stage)
		_run_for(next, Arsenal.FIRST_CRATE + 0.2)
		var first := _drops(next)
		_check(first.size() == 1 and first[0] in next.arsenal and (fresh == &"" or first[0] == fresh),
				"dopo «%s» la prima cassa porta %s" % [Sorties.goal(id).name, first])
	var alone := _flight(211)
	Arsenal.take(alone, &"rockets")
	Arsenal.drop_weapon(alone)
	alone.last_crate = &"rockets"
	alone.crate_t = 0.1
	_run_for(alone, 0.3)
	_check(_drops(alone) == [&"rockets"], "con un'arma sola continua ad arrivare quella")
	var last := _flight(Sorties.last())
	Arsenal.take(last, &"wings")
	_check(Arsenal.wingmen(last).size() == 4 and last.weapon_t > Arsenal.SECONDS * last.pilot.boost_mult, "alla fine quattro gregari, e le armi durano di più")
	Arsenal.drop_weapon(last)

	var s := _flight(Sorties.last())
	s.crate_t = Arsenal.FIRST_CRATE
	_run_for(s, Arsenal.FIRST_CRATE + 0.2)
	var crates := s.pickups.filter(func(it: Pickup) -> bool: return Arsenal.weapon_of(it.kind) != &"")
	_check(crates.size() == 1, "dopo %d secondi arriva una cassa d'armi" % roundi(Arsenal.FIRST_CRATE))
	if crates.is_empty():
		return
	var it: Pickup = crates[0]
	it.x = s.player.x
	it.y = s.player.y
	s.step(DT)
	_check(s.weapon == Arsenal.weapon_of(it.kind), "raccolta, l'arma è in mano")


func _weapons() -> void:
	print("Armi")
	for id in Arsenal.IDS:
		var s := _sim()
		var near := _target(s, s.player.x + (0.0 if id != &"wings" else Arsenal.WING_AT[1].x), s.player.y - 90.0, 100000.0)
		var far := _target(s, near.x, s.player.y - 200.0 if id == &"flame" else s.player.y - (140.0 if id == &"rockets" else 190.0), 100000.0)
		Arsenal.take(s, id)
		var foes: Array[Enemy] = [near, far]
		_run_for(s, 2.0, foes)
		var hurt := near.max_hp - near.hp
		_check(hurt > 20.0, "%s ferisce chi ha davanti (%.0f in 2 s)" % [id, hurt])
		if id == &"laser" or id == &"flame" or id == &"tesla" or id == &"rockets":
			_check(far.hp < far.max_hp, "%s arriva anche al secondo nemico" % id)
		if id != &"wings":
			_check(s.player_shots.is_empty(), "%s: le mitragliatrici tacciono" % id)
		_run_for(s, Arsenal.SECONDS * s.pilot.boost_mult)
		_check(s.weapon == &"", "%s finisce da sola" % id)
		var fired := [0]
		s.player_fired.connect(func(_gun: int) -> void: fired[0] += 1)
		_run_for(s, 0.5)
		_check(fired[0] > 0, "%s: poi le mitragliatrici riprendono" % id)


func _specials() -> void:
	print("Mosse speciali")
	var s := _sim()
	s.charge = 0.0
	_check(not s.use_special(), "senza carica non parte")
	var kills := 0
	while s.charge < 1.0 and kills < 100:
		var e := _target(s, 40.0, 100.0, 2.0)
		Combat.kill_enemy(s, e)
		kills += 1
	_check(kills >= 8 and kills <= 45, "la carica si riempie abbattendo (%d nemici piccoli)" % kills)

	for kind in Specials.KINDS:
		var pilot: StringName = Campaign.PILOT_IDS.filter(func(id: StringName) -> bool: return Campaign.pilot(id).special == kind)[0]
		var sim := _sim(pilot)
		var foes: Array[Enemy] = [_target(sim, sim.player.x, sim.player.y - 120.0, 100000.0), _target(sim, sim.player.x + 30.0, sim.player.y - 220.0, 100000.0)]
		sim.add_enemy_shot(sim.player.x, sim.player.y - 100.0, 0.0, 10.0)
		sim.charge = 1.0
		sim.inv = 0.0
		var used := sim.use_special()
		_check(used and sim.charge == 0.0, "%s parte e consuma la carica" % kind)
		if kind == &"chrono":
			var shot: Shot = sim.enemy_shots[0]
			var from := shot.y
			_run_for(sim, 1.0, foes)
			_check(shot.y - from < 10.0 * 0.5 and shot.y > from, "chrono rallenta i colpi nemici (%.1f in 1 s)" % (shot.y - from))
		else:
			var steps := roundi(Specials.seconds(kind) / DT) + 90
			var at: Array[Vector2] = [Vector2(foes[0].x, foes[0].y), Vector2(foes[1].x, foes[1].y)]
			for i in steps:
				sim.step(DT)
				for k in 2:
					foes[k].x = at[k].x
					foes[k].y = at[k].y
			var hurt := foes[0].max_hp - foes[0].hp + foes[1].max_hp - foes[1].hp
			_check(hurt > 20.0, "%s ferisce i nemici (%.0f)" % [kind, hurt])
		_run_for(sim, Specials.seconds(kind) + 0.2)
		_check(sim.special_t == 0.0 and sim.lives == sim.pilot.armor, "%s finisce, senza danni subiti" % kind)
