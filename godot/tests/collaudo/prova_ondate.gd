extends SceneTree
## Modalità a ondate (gli zombie): una riga «BENE» o «DIFETTO» per regola, uscita 1 se ne resta almeno una.
## godot --headless --path . --script res://tests/collaudo/prova_ondate.gd [-- misura=6 seme=0 livello=medio]
##   misura=<partite> fa giocare quel numero di partite a ogni giocatore simulato, o solo a uno, e stampa a che ondata arriva

const Umano := preload("res://tests/collaudo/pilota_umano.gd")
const FILE := "user://collaudo_ondate.json"
const DT := 1.0 / 60.0

var _difetti := 0
var _prove := 0


func _initialize() -> void:
	_vai.call_deferred()


func _vai() -> void:
	var partite := 0
	var seme := 0
	var chi := Umano.LIVELLI.keys()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("misura="):
			partite = int(a.trim_prefix("misura="))
		if a.begins_with("seme="):
			seme = int(a.trim_prefix("seme="))
		if a.begins_with("livello="):
			chi = [StringName(a.trim_prefix("livello="))]
	if partite > 0:
		_misura(partite, seme, chi)
		quit()
		return
	_campagna_intatta()
	_partenza()
	_crescendo()
	_novita()
	_tornano()
	_pausa()
	_premi()
	_aiuti()
	_catena()
	_ritornanti()
	_dal_mare()
	_marea()
	_seconda_vita()
	_folla()
	_ripetibile()
	_profilo()
	_regola(_prove > 60, "La prova è arrivata in fondo", "%d regole" % _prove)
	print("%s: %d difetti su %d regole" % ["ERRORI" if _difetti else "TUTTO BENE", _difetti, _prove])
	quit(1 if _difetti else 0)


func _regola(vera: bool, testo: String, visto: Variant) -> void:
	_prove += 1
	_difetti += 0 if vera else 1
	print("%s  %s  [%s]" % ["BENE   " if vera else "DIFETTO", testo, visto])


func _sim(seme := 5, modo := &"normal") -> Sim:
	var s := Sim.new(Campaign.pilot(&"vega"))
	s.rng.seed = seme
	s.set_mode(Difficulty.of(modo))
	s.start_survival()
	return s


## Avanza finché `basta` è vero, senza che il giocatore possa morire né sparare. Restituisce i secondi passati.
func _fino(s: Sim, basta: Callable, al_massimo := 60.0) -> float:
	var t := 0.0
	while not basta.call() and t < al_massimo:
		s.inv = 9.0
		s.gun_cd = 9.0
		s.auto_missile_cd = 9.0
		s.crate_t = INF      # nemmeno con un'arma raccolta
		s.step(DT)
		t += DT
	return t


func _zombie(s: Sim) -> Array[Enemy]:
	return s.air.filter(func(e: Enemy) -> bool: return e.kind == Enemy.Kind.ZOMBIE and not e.dead)


func _in_volo(s: Sim) -> bool:
	return s.survival.state == Survival.State.WAVE and not _zombie(s).is_empty()


## Porta la partita all'inizio dell'ondata `n`.
func _ondata(s: Sim, n: int) -> void:
	s.survival.wave = n - 1
	s.survival.rest(s, 0.1)
	_fino(s, func() -> bool: return s.survival.wave == n and s.survival.state != Survival.State.BREAK)


## Abbatte tutto finché l'ondata è finita.
func _pulisci(s: Sim, al_massimo := 90.0) -> float:
	return _fino(s, func() -> bool:
		for e in _zombie(s):
			if not e.under and e.y > 10.0:
				Combat.hit_enemy(s, e, 9999.0)
		return s.survival.state == Survival.State.BREAK, al_massimo)


# ================= regole =================

func _campagna_intatta() -> void:
	var s := Sim.new(Campaign.pilot(&"vega"))
	s.start(1)
	_regola(s.survival == null, "Nella campagna le ondate non esistono", s.survival)
	_regola(not s.checkpoint.is_empty(), "La campagna ha i suoi punti di ripresa", s.checkpoint.keys())


func _partenza() -> void:
	var s := _sim()
	_regola(s.survival != null and s.stage.number == Survival.STAGE, "Si vola nel quadro delle ondate", s.stage.number)
	_regola(s.checkpoint.is_empty(), "Niente punti di ripresa: ogni volo è a sé", s.checkpoint)
	_regola(s.mission == null and s.script_cues.is_empty(), "Niente copione e niente missioni", s.script_cues.size())
	_regola(s.survival.wave == 0 and s.air.is_empty(), "Si comincia con un respiro, senza nemici", s.survival.wave)
	var t := _fino(s, func() -> bool: return s.survival.wave == 1)
	_regola(t > 1.5 and t < 6.0, "La prima ondata arriva dopo pochi secondi", "%.1f s" % t)
	_fino(s, _in_volo.bind(s))
	_regola(_zombie(s).size() > 0, "E porta aerei zombie", _zombie(s).size())
	_regola(s.phase == Sim.Phase.RUN, "La fase è quella di volo", s.phase)


func _crescendo() -> void:
	var prima := 0
	var cresce := true
	for n in range(1, 31):
		if Survival.is_swarm(n) or Survival.is_tide(n):      # la marea e l'urlo fanno eccezione
			continue
		var tanti := Survival.size_of(n)
		cresce = cresce and tanti >= prima
		prima = tanti
	_regola(cresce, "Ogni ondata ha almeno gli aerei di quella prima", "fino a %d" % prima)
	_regola(Survival.size_of(1) <= 12, "La prima è piccola", Survival.size_of(1))
	_regola(Survival.size_of(31) <= 70, "Anche le ultime hanno un numero finito", Survival.size_of(31))
	_regola(Survival.toughness(12) > Survival.toughness(4) and Survival.toughness(30) > 3.0 * Survival.toughness(12),
			"La vita degli zombie continua a salire: prima o poi si cade", "%.1f, %.1f, %.1f" % [Survival.toughness(4), Survival.toughness(12), Survival.toughness(30)])
	var s := _sim()
	var livelli: Array[int] = []
	for n: int in [1, 4, 9, 16, 40]:
		_ondata(s, n)
		livelli.append(s.level)
		_regola(s.level >= 1 and s.level <= 11, "Ondata %d: la durezza resta tra 1 e 11" % n, s.level)
	_regola(livelli[0] == 1 and livelli[3] > livelli[1], "La durezza sale con le ondate", livelli)


func _novita() -> void:
	for id: StringName in Survival.TYPES:
		var primo: int = Survival.TYPES[id].first
		var s := _sim()
		var visti: Array[StringName] = []
		s.new_threat.connect(func(x: StringName) -> void: visti.append(x))
		var anticipo := false
		for n in range(1, primo):
			anticipo = anticipo or id in Survival.muster(n, s.rng)
		_regola(not anticipo, "«%s» non si vede prima dell'ondata %d" % [id, primo], primo)
		_ondata(s, primo)
		if id == &"wraith":
			continue      # nasce dalle ceneri di un altro: vedi _ritornanti
		_regola(id in s.survival.queue or _zombie(s).any(func(e: Enemy) -> bool: return e.id == id), "«%s» debutta all'ondata %d" % [id, primo], primo)
		_fino(s, func() -> bool: return id in visti, 40.0)
		_regola(visti.count(id) == 1, "«%s» si presenta una volta sola" % id, visti)
	var insieme := {}
	for id: StringName in Survival.TYPES:
		insieme[Survival.TYPES[id].first] = insieme.get(Survival.TYPES[id].first, 0) + 1
	_regola(insieme.values().max() == 1, "Una novità per ondata", insieme)


func _tornano() -> void:
	var s := _sim()
	_ondata(s, 1)
	_fino(s, _in_volo.bind(s))
	var e := _zombie(s)[0]
	var v := e.v0
	e.y = s.field_h + 40.0
	_fino(s, func() -> bool: return e.y < 0.0, 3.0)
	_regola(e.y < 0.0 and e in s.air, "Chi passa oltre il bordo in basso rientra dall'alto", "%.0f" % e.y)
	_regola(e.v0 > v, "E rientra più veloce", "%.0f, poi %.0f" % [v, e.v0])
	_fino(s, func() -> bool: return false, 40.0)
	_regola(s.survival.wave == 1 and s.survival.state == Survival.State.WAVE, "L'ondata non finisce finché resta uno zombie", s.survival.left(s))


func _pausa() -> void:
	var s := _sim()
	var finite: Array[int] = []
	s.survival.wave_cleared.connect(func(n: int) -> void: finite.append(n))
	_ondata(s, 1)
	_pulisci(s)
	_regola(finite == [1] and _zombie(s).is_empty(), "Abbattuti tutti, l'ondata è finita", finite)
	_regola(s.enemy_shots.is_empty(), "La pausa comincia senza colpi in volo", s.enemy_shots.size())
	var t := _fino(s, func() -> bool: return s.survival.wave == 2)
	_regola(t > 5.0 and t < 10.0, "La pausa è breve", "%.1f s" % t)


func _casse(s: Sim) -> Array[Pickup]:
	return s.pickups.filter(func(it: Pickup) -> bool: return Survival.PERKS.has(it.kind))


func _premi() -> void:
	var s := _sim()
	_ondata(s, 1)
	_pulisci(s)
	var casse := _casse(s)
	_regola(casse.size() == 3, "Nella pausa arrivano tre casse", casse.size())
	var tipi := {}
	for it in casse:
		tipi[it.kind] = true
	_regola(tipi.size() == 3, "Tutte diverse", tipi.keys())
	_regola(casse.all(func(it: Pickup) -> bool: return absf(it.x - casse[0].x) < 1.0 or absf(it.x - casse[0].x) > 80.0), "Lontane abbastanza da sceglierne una", casse.size())
	s.player.x = casse[1].x
	s.player.y = 400.0
	s.input_target = Vector2(casse[1].x, 400.0)
	var scelta := casse[1].kind
	_fino(s, func() -> bool: return s.survival.perks.has(scelta), 8.0)
	s.step(DT)
	_regola(s.survival.perks.get(scelta, 0) == 1 and _casse(s).is_empty(), "Presa una, le altre spariscono", s.survival.perks)
	# Con la calamita forte finirebbero tutte addosso a chi sta in mezzo, e non sceglierebbe più lui.
	var calamita := _sim()
	calamita.pilot.magnet = 170.0
	_ondata(calamita, 1)
	_pulisci(calamita)
	calamita.player.y = 300.0
	calamita.input_target = Vector2(120.0, 300.0)
	var spostata := [0.0]
	for i in 200:
		calamita.step(DT)
		for it in _casse(calamita):
			var vicina := Survival.CRATE_LANES.map(func(x: float) -> float: return absf(it.x - x)).min() as float
			spostata[0] = maxf(spostata[0], vicina)
	_regola(spostata[0] < 20.0, "La calamita non sposta le casse", spostata[0])
	var originale := Campaign.pilot(&"vega")
	var valori := [originale.damage, originale.fire_rate, originale.magnet, originale.max_bombs]
	for id: StringName in Survival.PERKS:
		var q := _sim()
		var prima := {"vite": q.max_lives, "danno": q.pilot.damage, "cadenza": q.pilot.fire_rate, "scudo": q.shield_time, "calamita": q.pilot.magnet, "bombe": q.pilot.max_bombs}
		q.survival.grant(q, id)
		var dopo := {"vite": q.max_lives, "danno": q.pilot.damage, "cadenza": q.pilot.fire_rate, "scudo": q.shield_time, "calamita": q.pilot.magnet, "bombe": q.pilot.max_bombs}
		_regola(prima != dopo or q.survival.perks.has(&"perk_switch"), "«%s» fa qualcosa" % id, Survival.PERKS[id].title)
		for i in 20:
			q.survival.grant(q, id)
		_regola(q.survival.perks[id] == Survival.PERKS[id].levels, "«%s» ha un limite" % id, q.survival.perks[id])
	_regola([originale.damage, originale.fire_rate, originale.magnet, originale.max_bombs] == valori, "La scheda del pilota non cambia", valori)
	var pieno := _sim()
	for id: StringName in Survival.PERKS:
		for i in 9:
			pieno.survival.grant(pieno, id)
	_ondata(pieno, 3)
	_pulisci(pieno)
	_regola(_casse(pieno).is_empty() and pieno.survival.state == Survival.State.BREAK, "Con tutti i premi al massimo la pausa resta, senza casse", _casse(pieno).size())


func _aiuti() -> void:
	var s := _sim()
	_ondata(s, 4)
	_fino(s, func() -> bool: return _zombie(s).size() >= 5)
	s.survival.power(s, &"overkill")
	var duro := _zombie(s)[0]
	duro.under = false
	duro.y = 100.0
	duro.hp = 500.0
	s.step(DT)
	Combat.hit_enemy(s, duro, 0.5)
	_regola(duro.dead, "OVERKILL: basta un colpo", duro.hp)
	_fino(s, func() -> bool: return not s.survival.powers.has(&"overkill"), 20.0)
	_regola(not s.survival.powers.has(&"overkill"), "E poi finisce", s.survival.powers)
	var punti := s.add_points(100)
	s.survival.power(s, &"payday")
	_regola(s.add_points(100) == punti * 2, "PAYDAY: punti doppi", punti)
	_fino(s, func() -> bool: return not s.survival.powers.has(&"payday"), 30.0)
	_regola(s.add_points(100) == punti, "E poi tornano normali", punti)
	s.bombs = 0
	s.missile_stock = 0
	s.survival.power(s, &"racks")
	_regola(s.bombs == s.pilot.max_bombs and s.missile_stock == s.pilot.max_missiles, "FULL RACKS: bombe e missili al massimo", [s.bombs, s.missile_stock])
	_fino(s, func() -> bool: return _zombie(s).size() >= 5)
	s.survival.power(s, &"purge")
	_regola(_zombie(s).filter(func(e: Enemy) -> bool: return not e.under and e.y > 0.0).is_empty(), "PURGE: via tutti quelli sullo schermo", _zombie(s).size())
	# si raccolgono come gli altri bonus
	var q := _sim()
	_ondata(q, 2)
	q.add_pickup(&"payday", q.player.x, q.player.y, true)
	_fino(q, func() -> bool: return q.survival.powers.has(&"payday"), 1.0)
	_regola(q.survival.powers.has(&"payday"), "Si raccolgono in volo", q.survival.powers)
	# in una partita lunga ne arrivano, e tutti i tipi
	var visti := {}
	var g := _sim(9)
	_ondata(g, 6)
	for n in range(6, 10):
		_fino(g, func() -> bool:
			for it in g.pickups:
				if Survival.POWERS.has(it.kind):
					visti[it.kind] = true
			for e in _zombie(g):
				if not e.under and e.y > 60.0:
					Combat.hit_enemy(g, e, 9999.0)
			return g.survival.wave > n, 120.0)
	_regola(visti.size() == Survival.POWERS.size(), "In quattro ondate cadono tutti gli aiuti speciali", visti.keys())


func _catena() -> void:
	var s := _sim()
	_ondata(s, 4)
	s.survival.queue.clear()
	for e in s.air:
		e.gone = true
	s.step(DT)
	var gonfio := s.survival.spawn(s, &"bloater", 180.0, 200.0)
	var vicino := s.survival.spawn(s, &"husk", 215.0, 205.0)
	var lontano := s.survival.spawn(s, &"husk", 330.0, 60.0)
	Combat.hit_enemy(s, gonfio, 9999.0)
	_fino(s, func() -> bool: return vicino.dead, 1.0)
	_regola(vicino.dead and not lontano.dead, "Chi scoppia porta via i vicini e non i lontani", [vicino.dead, lontano.dead])
	_regola(s.enemy_shots.size() >= 6, "E lascia una nuvola di schizzi da evitare", s.enemy_shots.size())


func _ritornanti() -> void:
	var s := _sim()
	_ondata(s, Survival.TYPES[&"wraith"].first)
	var visti: Array[StringName] = []
	s.enemy_added.connect(func(e: Enemy) -> void: visti.append(e.id))
	var abbattuti := {}
	s.enemy_destroyed.connect(func(e: Enemy) -> void: abbattuti[e.id] = abbattuti.get(e.id, 0) + 1)
	_pulisci(s)
	_regola(&"wraith" in visti, "Dall'ondata %d qualcuno torna dalle sue ceneri" % Survival.TYPES[&"wraith"].first, visti.count(&"wraith"))
	_regola(abbattuti.get(&"wraith", 0) == visti.count(&"wraith") and visti.count(&"wraith") < visti.count(&"husk"), "Una volta sola, e non tutti", abbattuti)


func _dal_mare() -> void:
	for n: int in [1, 6]:
		var s := _sim()
		_ondata(s, n)
		var visti := {}      # uid: risale dal mare
		var male := [0]
		var a_terra := [0]
		_fino(s, func() -> bool:
			for e in _zombie(s):
				if visti.has(e.uid):
					continue
				visti[e.uid] = e.under
				if not e.under:
					continue
				if e.y > s.field_h * 0.55 or Vector2(e.x - s.player.x, e.y - s.player.y).length() < 120.0:
					male[0] += 1
				if not s.terrain.is_water(e.x, s.scroll + K.H - e.y):
					a_terra[0] += 1
			for e in _zombie(s):      # il posto si libera e arriva chi resta
				if not e.under and e.y > 60.0:
					Combat.hit_enemy(s, e, 9999.0)
			return s.survival.state == Survival.State.BREAK, 60.0)
		var risaliti := visti.values().count(true)
		_regola(risaliti >= visti.size() * 0.55, "Ondata %d: quasi tutti emergono dall'acqua" % n, "%d su %d" % [risaliti, visti.size()])
		_regola(male[0] == 0, "Mai addosso al giocatore", male[0])
		_regola(a_terra[0] == 0, "E mai dalla terraferma", a_terra[0])


## Ogni cinque ondate la marea: nessun boss, ma dall'acqua esce una folla.
func _marea() -> void:
	for n: int in [Survival.TIDE_EVERY, Survival.TIDE_EVERY * 2, Survival.TIDE_EVERY * 4]:
		var s := _sim()
		var fasi: Array[Sim.Phase] = []
		s.phase_changed.connect(func(p: Sim.Phase) -> void: fasi.append(p))
		s.lives = 1
		_ondata(s, n)
		_regola(Survival.is_tide(n) and s.survival.queue.size() + _zombie(s).size() > Survival.size_of(n - 1), "Ondata %d, la marea: più zombie di prima" % n, Survival.size_of(n))
		var dal_cielo := [0]
		var visti := {}
		_fino(s, func() -> bool:
			for e in _zombie(s):
				if not visti.has(e.uid):
					visti[e.uid] = true
					dal_cielo[0] += 0 if e.under else 1
			return visti.size() >= 12, 30.0)
		_regola(dal_cielo[0] <= visti.size() * 0.2, "Escono dall'acqua, non dal cielo", "%d su %d dal cielo" % [dal_cielo[0], visti.size()])
		_pulisci(s)
		_regola(fasi.is_empty() and s.boss == null, "Nessun boss e nessun allarme", fasi)
		_regola(s.pickups.any(func(it: Pickup) -> bool: return it.kind == &"med"), "Passata la marea arriva una vita", s.lives)
		_fino(s, func() -> bool: return s.survival.wave == n + 1, 14.0)
		_regola(s.survival.wave == n + 1, "E poi l'ondata dopo", s.survival.wave)


func _seconda_vita() -> void:
	var s := _sim()
	_ondata(s, 2)
	s.survival.grant(s, &"perk_switch")
	s.lives = 1
	s.shield = 0.0
	s.inv = 0.0
	Combat.hurt_player(s)
	_regola(s.playing and s.lives > 0 and s.inv > 1.0, "DEAD MAN'S SWITCH: al posto della fine si riparte", s.lives)
	s.lives = 1
	s.inv = 0.0
	Combat.hurt_player(s)
	_regola(not s.playing, "Una volta sola", s.lives)
	var finita := [false]
	s.finished.connect(func(vinta: bool) -> void: finita[0] = not vinta)
	for i in 120:
		s.step(DT)
	_regola(finita[0], "Poi la partita finisce", finita)


func _folla() -> void:
	var s := _sim()
	_ondata(s, 24)
	var tanti := [0]
	var spari := [0]
	_fino(s, func() -> bool:
		tanti[0] = maxi(tanti[0], _zombie(s).size())
		spari[0] = maxi(spari[0], s.enemy_shots.size())
		return false, 30.0)
	_regola(tanti[0] <= Survival.CROWD and tanti[0] >= Survival.CROWD - 4, "Mai più zombie di quelli che il telefono regge", tanti[0])
	_regola(spari[0] < 90, "E i colpi restano pochi", spari[0])


func _ripetibile() -> void:
	var esiti: Array[String] = []
	for i in 2:
		var s := _sim(21)
		var u := Umano.new(&"medio", 21)
		while s.playing and s.time < 70.0:
			u.muovi(s, DT)
			s.step(DT)
		esiti.append("%d %d %d" % [s.survival.wave, s.score, s.kills])
	_regola(esiti[0] == esiti[1], "Stesso seme, stessa partita", esiti)


func _profilo() -> void:
	var p := root.get_node("Profile")
	for fine: String in ["", ".bak", ".tmp"]:
		DirAccess.remove_absolute(FILE + fine)
	p.load_from(FILE)
	p.best_score = 1234
	p.record_survival({"wave": 7, "score": 9000, "kills": 80})
	var meglio: bool = p.record_survival({"wave": 5, "score": 9500, "kills": 60})
	_regola(p.survival == {"wave": 7, "score": 9500, "kills": 140, "runs": 2} and meglio, "Il primato tiene il meglio di ogni volo", p.survival)
	_regola(p.best_score == 1234 and p.top_runs.is_empty() and p.checkpoint.is_empty(), "Quello della campagna non cambia", p.best_score)
	p.load_from(FILE)
	_regola(p.survival == {"wave": 7, "score": 9500, "kills": 140, "runs": 2}, "Si salva e si rilegge", p.survival)
	for fine: String in ["", ".bak", ".tmp"]:
		DirAccess.remove_absolute(FILE + fine)
	p.load_from(FILE)
	_regola(p.survival == {"wave": 0, "score": 0, "kills": 0, "runs": 0}, "Senza salvataggio parte da zero", p.survival)


# ================= misura =================

func _misura(partite: int, seme: int, chi: Array) -> void:
	for livello: StringName in chi:
		var ondate: Array[int] = []
		var tempi: Array[float] = []
		var punti := 0
		for i in partite:
			var s := _sim(seme + i * 7 + 1)
			var u := Umano.new(livello, seme + i)
			var conto := {}      # ondata: [secondi, colpi presi]
			var ferito := func() -> void: conto[s.survival.wave][1] += 1
			s.player_hurt.connect(ferito)
			s.shield_broken.connect(ferito)
			while s.playing and s.survival.wave < 30:
				u.muovi(s, DT)
				if s.lives == 1 and s.inv <= 0.0 and s.enemy_shots.size() + _zombie(s).size() > 14:
					s.use_bomb()
				if _zombie(s).size() > 12:
					s.use_missiles()
				if not conto.has(s.survival.wave):
					conto[s.survival.wave] = [0.0, 0]
				conto[s.survival.wave][0] += DT
				s.step(DT)
			ondate.append(s.survival.wave)
			tempi.append(s.time)
			punti += s.score
			print("  %s: ondata %d, %.0f s, secondi e ferite per ondata: %s" % [livello, s.survival.wave, s.time,
				" ".join(conto.values().map(func(c: Array) -> String: return "%.0f/%d" % c))])
		ondate.sort()
		tempi.sort()
		print("%s: ondate %s, a metà %d, tempo a metà %.0f s, punti in media %d" % [livello, ondate, ondate[partite / 2], tempi[partite / 2], punti / partite])
