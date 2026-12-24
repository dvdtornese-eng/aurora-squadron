extends SceneTree
## Le dieci partite per due (docs/DUO.md): schede, regole una per una, bolla, copilota, stelle, medaglie. E la misura di quanto sono dure.
## godot --headless --path . --script res://tests/collaudo/prova_duo.gd                         (pochi secondi)
## … -- misura=8                     ogni partita volata 8 volte da due giocatori simulati (qualche minuto); partite=901,905 per averne solo alcune
## … -- misura=8 abile=0             abile: 0 principianti, 1 medi (se non si dice), 2 esperti

const DT := 1.0 / 60.0
## Ritardo ed errore della mano dei due giocatori simulati.
const SKILL: Array[Vector2] = [Vector2(0.45, 13.0), Vector2(0.32, 8.0), Vector2(0.22, 4.0)]

var _errors := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		args[a.get_slice("=", 0)] = a.get_slice("=", 1)
	if args.has("misura"):
		_measure(int(args.misura), int(args.get("abile", "1")), args.get("partite", ""), float(args.get("passo", "0")), args.has("umano"))
		quit()
		return
	_cards()
	for test: Callable in [_bubble, _wire, _keys, _race, _potato, _shield, _colors, _net, _lantern, _twins, _together]:
		test.call()
	print("%d ERRORI" % _errors if _errors > 0 else "TUTTO BENE")
	quit(1 if _errors > 0 else 0)


func _check(ok: bool, what: String) -> void:
	print("  %s  %s" % ["ok " if ok else "NO!", what])
	_errors += 0 if ok else 1


func _sim(id: int, seed_number := 3) -> Sim:
	var s := Sim.new(Campaign.pilot(Campaign.PILOT_IDS[0]))
	s.rng.seed = seed_number
	s.start_sortie(id)
	return s


## Una partita ferma: niente copione né copilota, i due aerei dove si vuole.
func _still(id: int) -> Sim:
	var s := _sim(id)
	s.script_cues.clear()
	s.fade = 0.0
	s.fade_dir = 0
	s.duo.auto = false
	_put(s, Vector2(100, 480), Vector2(260, 480))
	return s


func _put(s: Sim, one: Vector2, two: Vector2) -> void:
	s.player.x = one.x
	s.player.y = one.y
	s.mate.x = two.x
	s.mate.y = two.y


func _wait(s: Sim, seconds: float, clear := true) -> void:
	for i in int(seconds / DT):
		s.filler.quiet = -9.0
		s.supply_cd = 9.0
		if clear:
			s.enemy_shots.clear()
		s.step(DT)


func _foe(s: Sim, at: Vector2, hp := 3.0) -> Enemy:
	var e := Spawner.new_enemy(Enemy.Kind.ROCK, &"raptor", hp, 14.0, 100)
	e.x = at.x
	e.y = at.y
	s.add_air(e)
	return e


# ================= schede =================

func _cards() -> void:
	print("Schede")
	var rules := {}
	var before := 0.0
	for id in DuoBook.ids():
		var r := DuoBook.row(id)
		var c := Sorties.card(id)
		rules[r.rule] = true
		_check(r.grade > before, "%s: più dura di quella prima" % r.name)
		before = r.grade
		_check(DuoRule.of(r.rule).get_script() != DuoRule, "%s ha la sua regola" % r.name)
		_check(r.how.size() == 2 and r.how.all(func(w: String) -> bool: return w.length() <= 60), "%s si spiega in due righe" % r.name)
		_check(Sorties.place_of(r.like) == r.place, "%s prende i nemici dal suo posto" % r.name)
		_check(c.seconds >= 30.0 and c.seconds <= 105.0, "%s è breve (%d s)" % [r.name, c.seconds])
		_check(not Screenplay.build(c).is_empty(), "%s ha il copione" % r.name)
	_check(rules.size() == 10, "dieci giochi diversi")
	_check(Sorties.COUNT == 50 and not (DuoBook.FIRST in Sorties.ORDER), "la campagna resta di 50 quadri")


# ================= regole =================

func _bubble() -> void:
	print("Bolla")
	var s := _still(901)
	_check(s.mate != null and s.lives == Duo.ARMOR and s.mate_lives == Duo.ARMOR, "si parte in due, con gli stessi colpi")
	for i in Duo.ARMOR:
		s.inv = 0.0
		s.shield = 0.0
		Combat.hurt_player(s)
	_check(s.playing and s.duo.down[0], "chi cade resta nella bolla")
	s.player_shots.clear()
	_wait(s, 0.5)
	_check(not s.player_shots.any(func(b: Shot) -> bool: return b.by == 0), "nella bolla non si spara")
	_check(s.player.x > 100.0 and s.player.x < 200.0, "la bolla va piano verso il compagno")
	_put(s, Vector2(200, 480), Vector2(210, 480))
	_wait(s, 0.05)
	_check(not s.duo.down[0] and s.lives == Duo.RESCUED and s.duo.saves[1] == 1, "toccandola il compagno la libera")
	for who in 2:
		for i in Duo.ARMOR:
			s.inv = 0.0
			s.mate_inv = 0.0
			s.shield = 0.0
			_put(s, Vector2(60, 480), Vector2(300, 480))
			if who == 0:
				Combat.hurt_player(s)
			else:
				Wingman.hurt(s)
	_check(not s.playing, "caduti tutti e due si perde")
	# senza telefono guida il computer, e salva chi è caduto
	s = _sim(901)
	s.lives = 1
	s.inv = 0.0
	s.shield = 0.0
	Combat.hurt_player(s)
	for i in 600:
		s.step(DT)
		if not s.duo.down[0]:
			break
	_check(not s.duo.down[0], "il copilota viene a salvare il giocatore")


func _wire() -> void:
	print("LIVE WIRE")
	var s := _still(901)
	var r: WireRule = s.duo.rule
	_put(s, Vector2(60, 480), Vector2(320, 480))
	_wait(s, 0.1)
	_check(not r.wire.on, "lontani il filo è spento")
	_put(s, Vector2(120, 480), Vector2(240, 480))
	_wait(s, 0.1)
	_check(r.wire.on, "vicini si accende")
	var e := _foe(s, Vector2(180, 480), 4.0)
	s.add_enemy_shot(180.0, 478.0, 0.0, 10.0)
	_wait(s, 0.6, false)
	_check(e.dead and s.duo.goal.orders[0].done == 1, "chi lo tocca cade, e conta")
	_check(s.enemy_shots.is_empty(), "brucia i colpi")
	_check(s.lives == Duo.ARMOR, "a chi vola non fa niente")


func _keys() -> void:
	print("TWO KEYS")
	var s := _still(902)
	var r: KeysRule = s.duo.rule
	r.keys.place(s, s.duo)
	_put(s, r.keys.at[1], r.keys.at[0])
	_wait(s, 1.4)
	_check(r.keys.live, "ognuno vuole il suo anello")
	for i in 90:
		if r.keys.live:
			_put(s, r.keys.at[0], r.keys.at[1])
		s.step(DT)
	_check(s.duo.goal.orders[0].done == 1 and s.coins.size() + s.coin_count > 0, "tenuti insieme aprono la serratura e lasciano monete")


func _race() -> void:
	print("TREASURE RACE")
	var s := _still(903)
	for i in 5:
		s.duo.coin(0)
	_check(s.duo.coin(1) == 2 and s.duo.coin(0) == 1, "chi è indietro guadagna doppio")
	s.coins.append(Coin.new(s.mate.x, s.mate.y, 0.0, 0.0, 0.0))
	var had: int = s.duo.coins[1]
	_wait(s, 0.6)
	_check(s.duo.coins[1] > had, "ognuno raccoglie le sue")
	_check((s.duo.rule as RaceRule).king == 0, "chi è avanti ha la corona")


func _potato() -> void:
	print("HOT POTATO")
	var s := _still(904)
	var r: PotatoRule = s.duo.rule
	_wait(s, 4.2)
	_check(r.holder != Duo.BOTH, "la bomba arriva")
	var first := r.holder
	_put(s, Vector2(180, 480), Vector2(190, 480))
	_wait(s, 0.05)
	_check(r.holder == 1 - first, "toccandosi passa")
	_wait(s, 0.3)
	_check(r.holder == 1 - first, "restando attaccati non rimbalza")
	for i in 3:
		_put(s, Vector2(60, 480), Vector2(300, 480))
		_wait(s, 0.05)
		_put(s, Vector2(180, 480), Vector2(190, 480))
		_wait(s, 0.05)
	_check(r.rocket.is_finite() and s.duo.goal.orders[0].done == 4, "al quarto passaggio parte")
	_put(s, Vector2(60, 480), Vector2(300, 480))
	_wait(s, 4.0)
	var who := r.holder
	_wait(s, r.fuse + 0.1)
	_check((s.lives if who == 0 else s.mate_lives) == Duo.ARMOR - 1, "chi se la tiene ci rimette un colpo")


func _shield() -> void:
	print("SWORD AND SHIELD")
	var s := _still(905)
	var r: ShieldRule = s.duo.rule
	_wait(s, 0.5)
	_check(not s.player_shots.any(func(b: Shot) -> bool: return b.by == r.guard) and not s.player_shots.is_empty(), "spara solo chi non ha lo scudo")
	s.enemy_shots.clear()
	s.mate_inv = 0.0
	s.add_enemy_shot(s.mate.x, s.mate.y - 40.0, 0.0, 60.0)
	_wait(s, 0.1, false)
	_check(s.player_shots.any(func(b: Shot) -> bool: return b.back) and s.duo.goal.orders[0].done == 1, "lo scudo rimanda i colpi")
	_wait(s, ShieldRule.EVERY)
	_check(r.guard == 0, "dopo un po' ci si scambia")


func _colors() -> void:
	print("YOUR COLOR, MY COLOR")
	var s := _still(906)
	var r: ColorsRule = s.duo.rule
	var e := _foe(s, Vector2(180, 200), 40.0)
	_wait(s, 0.02)
	var c := r.color_of(e)
	_check(c != Duo.BOTH, "ogni nemico ha un colore")
	_check(r.force(s, s.duo, c, e) > 1.0 and r.force(s, s.duo, 1 - c, e) < 0.2, "solo il colore giusto fa male")
	Combat.kill_enemy(s, e)
	_wait(s, 0.02)
	_check(s.duo.goal.orders[0].done == 0, "uno solo non basta: ne vuole da tutti e due")
	e = _foe(s, Vector2(180, 200))
	_wait(s, 0.02)
	Combat.kill_enemy(s, e)
	_wait(s, 0.02)
	_check(s.duo.goal.orders[0].done == 1, "uno per colore conta uno")


func _net() -> void:
	print("THE NET")
	var s := _still(907)
	var r: NetRule = s.duo.rule
	var p := NetRule.Sailor.new()
	p.x = 180.0
	p.y = 440.0
	r.sailors.append(p)
	_put(s, Vector2(110, 480), Vector2(250, 480))
	_wait(s, 1.2)
	_check(s.duo.goal.orders[0].done == 1, "la rete tesa lo prende")
	_put(s, Vector2(20, 480), Vector2(340, 480))
	_wait(s, 0.05)
	_check(not r.on, "troppo larga si chiude")


func _lantern() -> void:
	print("ONE LANTERN")
	var s := _still(908)
	var r: LanternRule = s.duo.rule
	_check(r.guns(r.holder) == 0.0 and r.guns(1 - r.holder) > 1.0, "chi fa luce non spara")
	var far := _foe(s, Vector2(330, 120))
	_check(r.force(s, s.duo, 1, far) == 0.0, "al buio non si colpisce")
	var near := _foe(s, r.center(s, s.duo))
	_check(r.force(s, s.duo, 1, near) == 1.0, "in luce sì")
	r.left = 2.0
	var small := r.radius()
	_put(s, Vector2(180, 480), Vector2(190, 480))
	_wait(s, 0.05)
	_check(r.holder == 1 and r.radius() > small, "passandola si ravviva")


func _twins() -> void:
	print("THE TWINS")
	var s := _still(909)
	var r: TwinsRule = s.duo.rule
	s.scroll = s.stage_origin + s.stage_length * 0.25
	_wait(s, 0.2)
	_check(r.twins[0] != null and r.twins[1] != null, "arrivano in due")
	Combat.kill_enemy(s, r.twins[0])
	s.mate_inv = 99.0
	s.inv = 99.0
	_wait(s, TwinsRule.RETURN + 0.3)
	_check(not r.twins[0].dead and r.twins[0].hp < r.twins[0].max_hp and r.returns == 1, "se ne cade uno solo, ritorna")
	_check(not r.may_end(), "la partita non finisce finché volano")
	Combat.kill_enemy(s, r.twins[0])
	_wait(s, 1.0)
	Combat.kill_enemy(s, r.twins[1])
	_wait(s, 0.1)
	_check(s.sortie.state == Sortie.State.WON, "abbattuti insieme si vince")


func _together() -> void:
	print("TOGETHER")
	var s := _still(910)
	var r: TogetherRule = s.duo.rule
	_check(s.stage.has_boss() and s.stage.boss_type == &"kraken", "in fondo c'è il Kraken")
	_check(r.hull() < 1.0, "da soli si graffia appena")
	s.scroll = s.stage_origin + s.stage_length
	for i in 900:
		s.inv = 9.0
		s.mate_inv = 9.0
		if r.keys.live:
			_put(s, r.keys.at[0], r.keys.at[1])
		s.step(DT)
		if r.duet > 0.0:
			break
	_check(r.duet > 0.0 and r.hull() > 1.5, "coi due anelli si colpisce davvero")
	_put(s, Vector2(180, 480), Vector2(180, 500))
	_check(s.duo.medals().any(func(m: Dictionary) -> bool: return m.title == "UNSINKABLE PAIR"), "le medaglie")


# ================= misura =================

func _measure(flights: int, skill: int, only: String, pace: float, umano: bool) -> void:
	var hand := SKILL[skill]
	for id in DuoBook.ids():
		if only != "" and str(id) not in only.split(","):
			continue
		var won := 0
		var sum := {"falls": 0.0, "order": 0.0, "time": 0.0, "p1": 0.0, "p2": 0.0, "coins": 0.0, "stars": 0.0, "h1": 0.0, "h2": 0.0}
		var notes := []
		for n in flights:
			var s := Sim.new(Campaign.pilot(Campaign.PILOT_IDS[0]))
			s.rng.seed = 100 + n
			s.pace = pace
			s.start_sortie(id)
			var one := Copilot.new(Duo.ONE, 1000 + n)
			for c: Copilot in [one, s.duo.copilot]:
				c.late = hand.x
				c.shaky = hand.y
			var human: RefCounted = load("res://tests/collaudo/pilota_umano.gd").new([&"novizio", &"medio", &"esperto"][skill], n) if umano else null
			var hurt := [0]
			s.mate_hurt.connect(func(_at: Vector2) -> void: hurt[0] += 1)
			var t := 0.0
			while s.playing and s.sortie.state == Sortie.State.FLYING and t < 400.0:
				if human != null and not s.duo.down[0]:
					human.muovi(s, DT)
				else:
					s.input_target = Vector2.INF
					s.input_axis = one.steer(s, s.duo, DT)
				s.step(DT)
				t += DT
			var ok := s.sortie.state == Sortie.State.WON
			won += int(ok)
			sum.falls += s.duo.falls
			sum.h1 += s.hits
			sum.h2 += hurt[0]
			sum.order += s.duo.goal.orders[0].done / float(s.duo.goal.orders[0].amount)
			sum.time += t
			sum.p1 += s.duo.kills[0]
			sum.p2 += s.duo.kills[1]
			sum.coins += s.duo.coins[0] + s.duo.coins[1]
			sum.stars += s.duo.marks(s).count(true) if ok else 0
			notes.append("%s%d%%" % ["" if ok else "x", s.progress() * 100.0])
		for k: String in sum:
			sum[k] /= flights
		print("%d %-22s vinte %d/%d  cadute %.1f (colpi %.1f+%.1f)  ordine %3d%%  %3d s  abbattuti %d+%d  monete %d  stelle %.1f  %s" % [id, DuoBook.row(id).name, won, flights,
			sum.falls, sum.h1, sum.h2, sum.order * 100.0, sum.time, sum.p1, sum.p2, sum.coins, sum.stars, " ".join(notes)])
