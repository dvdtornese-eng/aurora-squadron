extends SceneTree
## Le sortite: una riga «BENE» o «DIFETTO» per regola, uscita 1 se ne resta almeno una.
## godot --headless --path . --script res://tests/collaudo/prova_sortite.gd
##   -- misura=20 livello=medio [solo=4,5]   fa volare a un giocatore simulato ogni sortita tante volte: quante ne vince, quanto durano,
##   quante stelle prende e quanto gli manca quando perde. Serve per regolare obiettivi e soglie.

const Umano := preload("res://tests/collaudo/pilota_umano.gd")
const DT := 1.0 / 60.0
const SAVE := "user://prova_sortite.json"

var _difetti := 0
var _opt := {"misura": "0", "livello": "medio", "solo": ""}


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		_opt[a.get_slice("=", 0)] = a.get_slice("=", 1)
	_vai.call_deferred()


func _vai() -> void:
	if int(_opt.misura) > 0:
		_misura()
		quit()
		return
	_schede()
	_bersagli()
	_vinta()
	_strada_finita()
	_abbattuto()
	_boss()
	_stelle()
	_profilo()
	await _partita()
	print("%s: %d difetti" % ["ERRORI" if _difetti else "TUTTO BENE", _difetti])
	quit(1 if _difetti else 0)


func _regola(vera: bool, testo: String, visto: Variant) -> void:
	_difetti += 0 if vera else 1
	print("%s  %s  [%s]" % ["BENE   " if vera else "DIFETTO", testo, visto])


func _sim(id: int) -> Sim:
	var s := Sim.new(Campaign.pilot(&"vega"))
	s.rng.seed = 5
	s.terrain_factory = SceneryTerrain.for_stage
	s.start_sortie(id)
	return s


## Avanza senza farsi male finché `basta` è vero. Restituisce i secondi passati, -1 se non succede.
func _fino_a(s: Sim, basta: Callable, massimo := 120.0) -> float:
	var t := 0.0
	while not basta.call():
		if t > massimo:
			return -1.0
		s.lives = s.max_lives
		s.step(DT)
		t += DT
	return t


# ================= schede =================

func _schede() -> void:
	var per_posto := Sorties.PLACES.map(func(p: int) -> int: return Sorties.of_place(p).size())
	_regola(per_posto == [5, 5, 5] and Sorties.COUNT == 15, "Cinque sortite per ogni posto del capitolo 1", per_posto)
	var visti: Dictionary[StringName, bool] = {}
	for id in range(1, Sorties.COUNT + 1):
		var c := Sorties.card(id)
		var g := Sorties.goal(id)
		var last: bool = id == Sorties.of_place(c.number)[-1]
		_regola(c.has_boss() == last and (g.kind == Sorties.Goal.BOSS) == last, "Sortita %d: il boss c'è solo nell'ultima del posto" % id, c.boss_type)
		_regola(g.stars.size() == 2 and g.stars[0] < g.stars[1], "Sortita %d: la terza stella chiede più punti della seconda" % id, g.stars)
		var nuovi := Array(c.screenplay.split(" ", false)).filter(func(w: String) -> bool: return w.begins_with("debut:"))
		_regola(nuovi.size() <= 1, "Sortita %d: al massimo un nemico nuovo" % id, nuovi)
		for w: String in nuovi:
			visti[StringName(w.trim_prefix("debut:"))] = true
	var tutti: Array[StringName] = []
	for nemico: StringName in Roster.INFO:
		if Roster.first_stage(nemico) <= 3:
			tutti.append(nemico)
	_regola(tutti.all(func(n: StringName) -> bool: return visti.has(n)) and visti.size() == tutti.size(), "I nemici del capitolo si presentano tutti, una volta sola", visti.keys())
	var campagna := Campaign.stage(1)
	_regola(campagna.sortie == 0 and campagna.has_boss() and campagna.seconds == 0.0, "Le schede della campagna restano quelle di prima", campagna.boss_type)


## Volando senza sparare si contano i bersagli che arrivano: devono bastare, e nessuno deve arrivare prima della sua presentazione.
func _bersagli() -> void:
	for id in range(1, Sorties.COUNT + 1):
		var s := _sim(id)
		var g := Sorties.goal(id)
		var presentati := Array(s.stage.met)
		for w in s.stage.screenplay.split(" ", false):
			if w.begins_with("debut:"):
				presentati.append(StringName(w.trim_prefix("debut:")))
		var arrivati := {"nemici": 0, "squadriglie": {}, "monete": {}, "gabbie": 0, "altri": []}
		s.enemy_added.connect(func(e: Enemy) -> void:
			if g.kind == Sorties.Goal.ANY or e.id == g.what:
				arrivati.nemici += 1
			if e.form != null:
				arrivati.squadriglie[e.form] = true
			if Roster.INFO.has(e.id) and Roster.first_stage(e.id) == s.stage.number and e.id not in presentati and e.id not in arrivati.altri:
				arrivati.altri.append(e.id))
		s.prisoners_seen.connect(func(_c: Captive) -> void: arrivati.gabbie += 1)
		s.gun_cd = INF
		var t := _fino_a(s, func() -> bool:
			s.gun_cd = INF
			for c in s.coins:
				arrivati.monete[c] = true
			return s.phase != Sim.Phase.RUN)
		_regola(t > 15.0 and t <= 75.0, "Sortita %d: dura circa un minuto" % id, snappedf(t, 0.1))
		_regola(arrivati.altri.is_empty(), "Sortita %d: nessun nemico non ancora presentato" % id, arrivati.altri)
		var quanti: int = {Sorties.Goal.SQUADS: arrivati.squadriglie.size(), Sorties.Goal.COINS: arrivati.monete.size(),
			Sorties.Goal.PRISONERS: arrivati.gabbie, Sorties.Goal.BOSS: 1}.get(g.kind, arrivati.nemici)
		# Le squadriglie abbattute lasciano altre monete: in fila ne basta una parte.
		_regola(quanti >= g.amount * (0.7 if g.kind == Sorties.Goal.COINS else 1.0), "Sortita %d: arrivano abbastanza bersagli" % id, "%d per %d" % [quanti, g.amount])


# ================= in volo =================

func _vinta() -> void:
	var s := _sim(1)
	var fine: Array[bool] = []
	s.finished.connect(func(won: bool) -> void: fine.append(won))
	_regola(s.sortie.done == 0 and s.sortie.left() == Sorties.goal(1).amount, "Il contatore parte da zero", s.sortie.done)
	var prima := s.sortie.done
	_fino_a(s, func() -> bool: return s.air.any(func(e: Enemy) -> bool: return e.form != null))
	var f: Enemy.Formation = s.air.filter(func(e: Enemy) -> bool: return e.form != null)[0].form
	_fino_a(s, func() -> bool:
		_abbatti(s, func(e: Enemy) -> bool: return e.form == f)
		return f.killed == f.count)
	_regola(s.sortie.done == prima + 1, "Una squadriglia intera vale uno", s.sortie.done)
	s.bombs = 2
	s.missile_stock = 3
	var t := _fino_a(s, func() -> bool:
		_abbatti(s, func(_e: Enemy) -> bool: return true)
		return s.phase == Sim.Phase.CLEAR)
	_regola(t > 0.0 and s.sortie.state == Sortie.State.WON and s.progress() < 1.0, "Raggiunto l'obiettivo la sortita è vinta subito", snappedf(s.progress(), 0.01))
	var punti := s.stage_points()
	var bombe := [0]
	s.bomb_dropped.connect(func(_at: Vector2) -> void: bombe[0] += 1)
	t = _fino_a(s, func() -> bool: return not fine.is_empty(), 20.0)
	_regola(bombe[0] == 2 and s.bombs == 0 and s.missile_stock == 0, "Nel gran finale scoppiano da soli bombe e missili rimasti", bombe[0])
	_regola(s.stage_points() >= punti + 2 * Sortie.BOMB_POINTS + 3 * Sortie.MISSILE_POINTS, "e diventano punti", "%d, poi %d" % [punti, s.stage_points()])
	_regola(fine == [true] and t < 10.0, "Poi il volo finisce, senza passare a un altro quadro", [fine, snappedf(t, 0.1)])


func _abbatti(s: Sim, chi: Callable) -> void:
	for lista: Array[Enemy] in [s.air, s.ground]:
		for e in lista:
			if not e.dead and chi.call(e):
				Combat.kill_enemy(s, e)


func _strada_finita() -> void:
	var s := _sim(3)
	var fine: Array[bool] = []
	s.finished.connect(func(won: bool) -> void: fine.append(won))
	var fatti := [0]
	s.enemy_destroyed.connect(func(e: Enemy) -> void: fatti[0] += 1 if e.id == &"raptor" else 0)      # anche chi gli va addosso
	_fino_a(s, func() -> bool:
		s.gun_cd = INF
		s.pickups.clear()
		for e in s.air:
			if e.id == &"raptor" and not e.dead and fatti[0] < 2:
				Combat.kill_enemy(s, e)
		return not fine.is_empty())
	_regola(fine == [false] and s.sortie.state == Sortie.State.LOST, "Finita la strada senza l'obiettivo la sortita è persa", fine)
	_regola(s.sortie.left() == Sorties.goal(3).amount - fatti[0] and s.sortie.left() > 0, "e si sa quanto mancava", s.sortie.left())
	_regola(s.sortie.stars(s) == 0, "Persa, niente stelle", s.sortie.stars(s))
	_regola(s.lives > 0 and not s.player.dead, "L'aereo torna a casa intero", s.lives)


func _abbattuto() -> void:
	var s := _sim(2)
	var fine: Array[bool] = []
	s.finished.connect(func(won: bool) -> void: fine.append(won))
	s.lose()
	for i in 240:
		s.step(DT)
	_regola(fine == [false] and s.sortie.state != Sortie.State.WON, "Chi cade perde la sortita, una volta sola", fine)


func _boss() -> void:
	var s := _sim(5)
	var fine: Array[bool] = []
	s.finished.connect(func(won: bool) -> void: fine.append(won))
	_regola(s.gun_level() >= Sim.BOSS_RETRY_GUN, "Contro il boss si decolla già armati", s.gun_level())
	var t := _fino_a(s, func() -> bool: return s.boss != null)
	_regola(t > 0.0 and t < 40.0, "Il boss arriva presto", snappedf(t, 0.1))
	_fino_a(s, func() -> bool: return s.boss.phase == Boss.Phase.FIGHT)
	BossFight.kill(s, s.boss)
	_fino_a(s, func() -> bool: return not fine.is_empty())
	_regola(fine == [true] and s.sortie.done == 1, "Caduto il boss la sortita è vinta", fine)


func _stelle() -> void:
	var s := _sim(1)
	var soglie: Array = Sorties.goal(1).stars
	s.sortie.state = Sortie.State.WON
	var viste := []
	for punti: int in [0, soglie[0] - 1, soglie[0], soglie[1]]:
		s.points = punti
		viste.append(s.sortie.stars(s))
	_regola(viste == [1, 1, 2, 3], "Vinta vale una stella, le altre due vengono dai punti", viste)
	var facile := _sim(1)
	facile.set_mode(Difficulty.of(&"easy"))
	facile.sortie.state = Sortie.State.WON
	facile.add_points(soglie[1])
	_regola(facile.sortie.stars(facile) == 3, "In facile i punti sono la metà, le stelle no", facile.sortie.stars(facile))


# ================= salvataggi =================

func _profilo() -> void:
	var p := root.get_node("Profile")
	_pulisci()
	p.load_from(SAVE)
	_regola(p.sortie_open(1) and not p.sortie_open(2) and p.next_sortie() == 1, "All'inizio è aperta solo la prima", p.next_sortie())
	p.record_sortie(1, 0, 900)
	_regola(not p.sortie_open(2), "Una sortita persa non apre la seconda", p.sortie_stars)
	p.record_sortie(1, 3, 5000)
	p.record_sortie(1, 1, 200)
	_regola(p.sortie_stars.get(1, 0) == 3 and p.sortie_best.get(1, 0) == 5000, "Le stelle non si perdono", [p.sortie_stars, p.sortie_best])
	_regola(p.sortie_open(2) and p.next_sortie() == 2, "Con una stella si apre la seconda", p.next_sortie())
	p.load_from(SAVE)
	_regola(p.sortie_stars.get(1, 0) == 3 and p.sortie_total() == 3, "Le stelle si ritrovano al prossimo avvio", p.sortie_stars)
	_regola(p.missions_cleared() == 1, "Un volo vinto più volte conta una volta sola", p.missions_cleared())
	_regola(p.stage_reached == 1 and p.stage_best.is_empty() and p.checkpoint.is_empty(), "La campagna non si è mossa", p.stage_reached)
	var f := FileAccess.open(SAVE, FileAccess.WRITE)
	f.store_string('{"version": 2, "stage_reached": 3, "sortie_stars": {"1": 9, "2": "x", "99": 3, "3": -2}, "sortie_best": 7}')
	f.close()
	p.load_from(SAVE)
	_regola(p.sortie_stars.get(1, 0) == 3 and p.sortie_total() == 3 and p.sortie_best.is_empty() and p.stage_reached == 3, "Un salvataggio rovinato si aggiusta", p.sortie_stars)
	for id in range(1, Sorties.COUNT + 1):
		p.record_sortie(id, 1, 10)
	_regola(p.next_sortie() == Sorties.COUNT, "Finite tutte, si resta sull'ultima", p.next_sortie())


func _partita() -> void:
	var p := root.get_node("Profile")
	var g := root.get_node("Game")
	_pulisci()
	p.load_from(SAVE)
	p.tutorial_done = true
	var esiti: Array[Dictionary] = []
	g.run_ended.connect(func(r: Dictionary) -> void: esiti.append(r))
	g.start_sortie(6)
	await process_frame
	var s: Sim = g.sim
	_regola(s.stage.number == 2 and s.sortie.id == 6 and s.mission == null, "La sortita 6 si vola a Port Moresby", s.stage.place())
	s.coin_count = 12
	s.points = 4000
	s.sortie.win(s)
	_fino_a(s, func() -> bool: return not esiti.is_empty(), 20.0)
	var r: Dictionary = esiti[0]
	_regola(r.won and r.sortie == 6 and r.stars >= 1 and r.done == 0 and r.amount == Sorties.goal(6).amount, "Il risultato dice sortita, stelle e obiettivo", r)
	_regola(p.sortie_stars.get(6, 0) == r.stars and r.new_stars == r.stars, "Le stelle sono salvate", p.sortie_stars)
	_regola(p.total_coins == s.coin_count, "Le monete vanno nel borsellino", p.total_coins)
	_regola(p.stage_reached == 1 and p.stage_best.is_empty() and p.top_runs.is_empty() and p.best_score == 0 and p.checkpoint.is_empty(),
			"Campagna, primati e punto di ripresa restano com'erano", [p.stage_reached, p.stage_best, p.top_runs, p.checkpoint])
	g.retry_stage()
	await process_frame
	_regola(g.sim != s and g.sim.sortie != null and g.sim.sortie.id == 6 and g.sim.coin_count == 0, "«Rifai» ricomincia la stessa sortita", g.sim.sortie.id)
	g.start_sortie(10)
	await process_frame
	_fino_a(g.sim, func() -> bool: return g.sim.phase == Sim.Phase.BOSS)
	_regola(p.stage_reached == 1 and p.checkpoint.is_empty(), "Il boss di una sortita non sposta la campagna", p.checkpoint)
	g.start(1)
	await process_frame
	_regola(g.sim.sortie == null, "Dopo, la campagna è quella di sempre", g.sim.stage.heading())
	_pulisci()


func _pulisci() -> void:
	for f: String in ["", ".bak", ".tmp"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE + f))


# ================= misura =================

func _misura() -> void:
	for id in range(1, Sorties.COUNT + 1):
		if _opt.solo != "" and str(id) not in _opt.solo.split(","):
			continue
		var vinte := 0
		var cadute := 0
		var secondi: Array[float] = []
		var punti: Array[int] = []
		var mancava: Array[int] = []
		var stelle := [0, 0, 0, 0]
		for i in int(_opt.misura):
			var s := _sim(id)
			s.rng.seed = 100 + i
			var u := Umano.new(StringName(_opt.livello), 100 + i)
			var fine := {"stop": false}
			s.finished.connect(func(_w: bool) -> void: fine.stop = true)
			var t := 0.0
			var in_volo := 0.0
			while not fine.stop and t < 400.0:
				if s.playing:
					u.muovi(s, DT)
					if s.rescue != null:      # il giocatore simulato non sa delle gabbie: ci va quando le vede
						for c in s.rescue.captives:
							if c.seen and not c.freed and c.y < s.field_h - 60.0:
								s.input_target = s.input_target.lerp(Vector2(c.x, maxf(c.y, 200.0) + 30.0), 0.75)
				s.step(DT)
				t += DT
				if s.phase != Sim.Phase.CLEAR:
					in_volo = t
			stelle[s.sortie.stars(s)] += 1
			if s.sortie.state == Sortie.State.WON:
				vinte += 1
				secondi.append(in_volo)
				punti.append(roundi(s.stage_points() / s.mode.score))
			else:
				mancava.append(s.sortie.left())
				cadute += 1 if s.player.dead else 0
		punti.sort()
		var quarti := [0.25, 0.5, 0.75].map(func(q: float) -> int: return punti[int(q * (punti.size() - 1))] if not punti.is_empty() else 0)
		print("MISURA %2d %-26s vinte %2d/%d  cadute %d  secondi %.0f  punti %s  stelle %s  mancava %s" % [id, Sorties.goal(id).title, vinte, int(_opt.misura), cadute,
			secondi.reduce(func(a: float, b: float) -> float: return a + b, 0.0) / maxi(1, secondi.size()), quarti, stelle, mancava])
