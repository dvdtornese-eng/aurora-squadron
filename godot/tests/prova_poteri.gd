extends SceneTree
## I poteri della stella (docs/POTERI.md): uno diverso per aereo, tre gradi, comprati con i punti della carriera. Una riga per regola, uscita 1 se
## una è rotta.
## godot --headless --path . --script res://tests/prova_poteri.gd   (pochi secondi; usa un suo file di salvataggio)

const FILE := "user://prova_poteri.json"
const DT := 1.0 / 60.0

var _errors := 0
var _profile: Node


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_profile = root.get_node("Profile")
	_one_each()
	_every_rank()
	_new_moves()
	_shop()
	_saves()
	await _in_flight()
	for end: String in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(FILE + end):
			DirAccess.remove_absolute(FILE + end)
	print("TUTTO BENE" if _errors == 0 else "ERRORI: %d" % _errors)
	quit(mini(_errors, 1))


func _check(ok: bool, what: String) -> void:
	_errors += 0 if ok else 1
	print("  ok  " if ok else "  NO  ", what)


func _who(kind: StringName) -> StringName:
	return Campaign.PILOT_IDS.filter(func(id: StringName) -> bool: return Campaign.pilot(id).special == kind)[0]


## Una partita ferma, con la mossa di quel tipo pronta: niente comparse, i nemici si aggiungono a mano.
func _sim(kind: StringName, rank: int) -> Sim:
	var card: PilotData = Campaign.pilot(_who(kind)).duplicate()
	card.special_rank = rank
	var s := Sim.new(card)
	s.start(1)
	s.script_cues.clear()
	s.fade = 0.0
	s.fade_dir = 0
	s.crate_t = INF
	s.charge = 1.0
	return s


func _foe(s: Sim, x: float, y: float, hp := 100000.0) -> Enemy:
	var e := Spawner.new_enemy(Enemy.Kind.ROCK, &"rock", hp, 12.0, 10)
	e.x = x
	e.y = y
	s.add_air(e)
	return e


func _run_for(s: Sim, seconds: float, foes: Array[Enemy] = []) -> void:
	var at := foes.map(func(e: Enemy) -> Vector2: return Vector2(e.x, e.y))
	for i in roundi(seconds / DT):
		s.gun_cd = 1.0      # solo la mossa: le mitragliatrici tacciono
		s.step(DT)
		for k in foes.size():
			foes[k].x = at[k].x
			foes[k].y = at[k].y


## Quanto toglie la mossa a otto nemici sparsi che non cadono.
func _harm(kind: StringName, rank: int) -> float:
	var s := _sim(kind, rank)
	var foes: Array[Enemy] = []
	for i in 8:
		foes.append(_foe(s, 60.0 + (i % 4) * 80.0, 150.0 + (i / 4) * 130.0))
	s.use_special()
	_run_for(s, Specials.seconds(kind, rank) + 1.5, foes)
	return foes.reduce(func(sum: float, e: Enemy) -> float: return sum + e.max_hp - e.hp, 0.0)


func _one_each() -> void:
	print("Uno per aereo")
	var kinds := Campaign.PILOT_IDS.map(func(id: StringName) -> StringName: return Campaign.pilot(id).special)
	var titles := Campaign.PILOT_IDS.map(func(id: StringName) -> String: return Campaign.pilot(id).special_name)
	_check(kinds.size() == Specials.KINDS.size() and Specials.KINDS.all(func(k: StringName) -> bool: return kinds.count(k) == 1), "ogni aereo ha una mossa solo sua (%d)" % kinds.size())
	_check(titles.all(func(t: String) -> bool: return titles.count(t) == 1), "e un nome solo suo")
	for kind in Specials.KINDS:
		_check(Powers.CARDS[kind].size() == Powers.MAX and Specials.SECONDS[kind].size() == Powers.MAX, "%s: tre gradi descritti e con la loro durata" % kind)


func _every_rank() -> void:
	print("Ogni mossa a ogni grado")
	for kind in Specials.KINDS:
		var harm: Array[float] = []
		for rank in [1, 2, 3]:
			var s := _sim(kind, rank)
			s.inv = 0.0
			s.add_enemy_shot(s.player.x, s.player.y - 60.0, 0.0, 10.0)
			var ended := [0]
			s.special_ended.connect(func(_k: StringName) -> void: ended[0] += 1)
			var used := s.use_special()
			_run_for(s, Specials.seconds(kind, rank) + 0.3)
			_check(used and s.special_t == 0.0 and ended[0] == 1 and s.lives >= s.pilot.armor, "%s %d: parte, finisce una volta sola e non fa male a chi la usa" % [kind, rank])
			harm.append(_harm(kind, rank))
		_check(harm[1] >= harm[0] * 0.98 and harm[2] >= harm[1] * 0.98, "%s: salendo di grado non perde forza %s" % [kind, harm.map(func(h: float) -> int: return roundi(h))])
		_check(kind == &"chrono" or harm[0] > 80.0, "%s: già il primo grado si sente (%.0f)" % [kind, harm[0]])


func _new_moves() -> void:
	print("Che cosa fa ognuna")
	var s := _sim(&"guard", 1)
	s.use_special()
	_run_for(s, 2.0)
	_check(Wonders.guards(s).size() == 3, "guard: tre aerei attorno")
	var at := Wonders.guards(s)[0]
	s.add_enemy_shot(at.x, at.y, 0.0, 0.0)
	s.step(DT)
	_check(s.enemy_shots.is_empty(), "guard: la scorta ferma i colpi che la toccano")
	s = _sim(&"guard", 3)
	_foe(s, 180.0, 100.0)
	s.use_special()
	_run_for(s, Specials.seconds(&"guard", 3) + 0.02)
	_check(s.missiles.size() >= 20, "guard al terzo grado: se ne vanno con una salva (%d razzi)" % s.missiles.size())

	for rank in [1, 3]:
		s = _sim(&"slash", rank)
		var cuts := [0]
		s.special_beat.connect(func(_a: Vector2, _b: Vector2) -> void: cuts[0] += 1)
		_foe(s, 180.0, 200.0)
		s.use_special()
		_run_for(s, Specials.seconds(&"slash", rank) + 0.1)
		_check(cuts[0] == (5 if rank == 1 else 16), "slash %d: %d tagli" % [rank, cuts[0]])

	_check(Wonders.dragon_at(_used(&"dragon", 1), 0, 2.2).y < 0.0, "dragon: arriva in cima")
	s = _used(&"dragon", 3)
	_check(Wonders.dragons(s) == 2 and Wonders.dragon_at(s, 0, 4.4).y > s.field_h, "dragon al terzo grado: due, e tornano giù")

	s = _sim(&"tide", 3)
	s.lives = 1
	for i in 10:
		s.add_enemy_shot(20.0 + i * 34.0, 300.0, 0.0, 0.0)
	s.use_special()
	_run_for(s, 2.0)
	_check(s.enemy_shots.is_empty(), "tide: l'onda lava via i colpi")
	_check(s.lives >= 2 or s.pickups.any(func(p: Pickup) -> bool: return p.kind == &"med"), "tide al terzo grado: ripara l'aereo")

	for rank in [1, 3]:
		s = _used(&"rift", rank)
		for i in 12:
			s.add_enemy_shot(s.special_at.x + 90.0 * cos(i), s.special_at.y + 90.0 * sin(i), 0.0, 60.0)
		_run_for(s, 2.0)
		_check(s.enemy_shots.is_empty() and s.special_count >= 10, "rift %d: ingoia i colpi (%d)" % [rank, s.special_count])
		_run_for(s, s.special_t + 0.02)
		_check((s.missiles.size() > 0) == (rank == 3), "rift %d: %d razzi restituiti" % [rank, s.missiles.size()])

	s = _used(&"rain", 1)
	_foe(s, 100.0, 200.0)
	_run_for(s, 0.7)
	_check(not s.special_marks.is_empty(), "rain: i razzi scendono sui bersagli")

	s = _sim(&"ice", 3)
	var e := Spawner.new_enemy(Enemy.Kind.FIGHTER, &"viper", 100000.0, 17.0, 10)
	e.x = 180.0
	e.y = 200.0
	e.v0 = 90.0
	s.add_air(e)
	var near := _foe(s, 230.0, 200.0)
	s.use_special()
	var from := e.y
	_run_for(s, 1.0, [near] as Array[Enemy])
	_check(is_equal_approx(e.y, from), "ice: i nemici restano fermi")
	var whole := e.hp
	Combat.hit_enemy(s, e, 10.0)
	_check(is_equal_approx(whole - e.hp, 10.0 * Wonders.BRITTLE), "ice: chi è gelato si rompe prima (%.0f invece di 10)" % (whole - e.hp))
	whole = near.hp
	Combat.kill_enemy(s, e)
	_check(near.hp < whole, "ice al terzo grado: le schegge feriscono chi è vicino")
	_run_for(s, Specials.seconds(&"ice", 3))
	_check(Specials.time_factor(s) == 1.0 and Specials.boss_time(s) == 1.0, "ice: poi il tempo riparte")

	for rank in [1, 3]:
		s = _used(&"cyclone", rank)
		_foe(s, 60.0, 120.0, 3.0)
		var coins := s.coins.size()
		_run_for(s, 3.0)
		_check(s.special_marks.size() == rank and (s.coins.size() > coins) == (rank == 3), "cyclone %d: %d trombe d'aria, monete %s" % [rank, s.special_marks.size(), rank == 3])

	s = _sim(&"bloom", 1)
	_foe(s, 180.0, 90.0)
	for i in 10:
		s.add_enemy_shot(30.0 + i * 30.0, 300.0, 0.0, 60.0)
	s.use_special()
	s.step(DT)
	_check(s.enemy_shots.is_empty() and s.player_shots.filter(func(b: Shot) -> bool: return b.petal).size() >= 10, "bloom: i colpi nemici diventano petali miei")


func _used(kind: StringName, rank: int) -> Sim:
	var s := _sim(kind, rank)
	s.use_special()
	return s


func _fresh(points: int) -> void:
	_profile.load_from(FILE)
	_profile.erase()
	_profile.career = points
	_profile.save()


func _shop() -> void:
	print("Negozio")
	_check(Powers.price(1) > 0 and Powers.price(2) > Powers.price(1) and Powers.price(3) == 0 and Powers.price(0) == 0, "il grado dopo costa di più, dopo il terzo non c'è altro")
	_fresh(Powers.price(1) - 1)
	_check(_profile.power_rank(&"mei") == 1 and not _profile.buy_power(&"mei") and _profile.powers.is_empty(), "il primo grado c'è già; con un punto in meno il secondo non si compra")
	_fresh(Powers.price(1) + Powers.price(2) + 7)
	var grade: int = _profile.grade()
	_check(_profile.buy_power(&"mei") and _profile.power_rank(&"mei") == 2 and _profile.power_rank(&"vega") == 1, "coi punti giusti si compra, e solo per quell'aereo")
	_check(_profile.buy_power(&"mei") and not _profile.buy_power(&"mei") and _profile.power_points() == 7, "si paga ogni grado una volta sola e resta il resto")
	_check(_profile.career == Powers.price(1) + Powers.price(2) + 7 and _profile.grade() == grade, "spendere non toglie carriera né grado")
	_check(_profile.wallet() == 0 and _profile.coins_spent == 0, "le monete dell'hangar non c'entrano")
	_check(not _profile.buy_power(&"nessuno"), "un pilota che non esiste non si paga")


func _saves() -> void:
	print("Salvataggi")
	_fresh(400000)
	_profile.buy_power(&"zyx")
	var left: int = _profile.power_points()
	_profile.load_from(FILE)
	_check(_profile.powers == {&"zyx": 2} and _profile.power_points() == left, "gli acquisti restano dopo aver chiuso il gioco")
	var odd: Dictionary = _profile.cleaned({"version": 3, "career": 10, "powers": {"zyx": 99, "mei": -2, "vega": "x", "nessuno": 3, "ooma": 1}})
	_check(odd.powers == {"zyx": 3.0}, "un salvataggio rovinato non dà gradi impossibili: %s" % odd.powers)
	_check(_profile.cleaned({"version": 3, "career": 90000.0}).powers == {}, "chi giocava già parte dai suoi punti, senza gradi comprati")
	_profile.erase()
	_check(_profile.powers.is_empty() and _profile.power_points() == 0, "azzerare i progressi toglie punti e poteri")


func _in_flight() -> void:
	print("In volo")
	_fresh(Powers.price(1))
	var game := root.get_node("Game")
	_profile.tutorial_done = true
	_profile.pilot = &"colette"
	await game._begin(3, {})
	_check(game.sim.pilot.special_rank == 1, "senza acquisti si vola col primo grado")
	game.sim.lose()
	_profile.buy_power(&"colette")
	await game._begin(3, {})
	_check(game.sim.pilot.special_rank == 2 and Campaign.pilot(&"colette").special_rank == 1, "il grado comprato vale dal volo dopo, e la scheda del pilota non cambia")
