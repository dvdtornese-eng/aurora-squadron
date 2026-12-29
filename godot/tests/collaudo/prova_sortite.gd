extends SceneTree
## La campagna: una riga «BENE» o «DIFETTO» per regola, uscita 1 se ne resta almeno una.
## godot --headless --path . --script res://tests/collaudo/prova_sortite.gd   (-- passo=1 vola tutti i quadri, non uno su tre)
## Quanto è difficile lo misura `tools/tara_voli.py`.

const DT := 1.0 / 60.0
const SAVE := "user://prova_sortite.json"
## I pezzi del treno corazzato hanno il loro disegno, ma nell'elenco dei nemici il treno è uno solo.
const TRENO: Array[StringName] = [&"loco", &"wagon", &"flak_car"]
const MOMENTI: Array[String] = ["start", "mission", "boss", "rage", "cage", "freed", "octopus", "rush", "dark", "jam", "bolts", "clear", "ace", "aced", "away"]

var _difetti := 0
var _opt := {"passo": "3"}


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		_opt[a.get_slice("=", 0)] = a.get_slice("=", 1)
	_vai.call_deferred()


func _vai() -> void:
	root.get_node("Profile").everything_open = false      # qui si provano i lucchetti: il gioco in prova li tiene aperti (vedi Profile.everything_open)
	_schede()
	_crescendo()
	_passo()
	_soccorsi()
	_calamita()
	_respiro()
	_bersagli()
	_vinta()
	_memoria()
	_tratti()
	_luci()
	_ordini()
	_missioni()
	_svolte()
	_asso()
	_abbattuto()
	_boss()
	_stelle()
	_profilo()
	_vecchi_salvataggi()
	_prova()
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
	_regola(per_posto.all(func(n: int) -> bool: return n == 2 or n == 3) and Sorties.COUNT == SortieBook.PLACES.values().reduce(func(n: int, r: Array) -> int: return n + r.size(), 0),
			"Pochi quadri per posto, e tutti sulla mappa", [Sorties.PLACES.size(), Sorties.COUNT])
	_regola(Sorties.first() == 11 and Sorties.place_of(263) == 26 and Sorties.of_place(26) == [261, 262, 263] and not Sorties.has(264) and not Sorties.has(1), "Il numero di un quadro dice il posto", Sorties.of_place(26))
	_regola(range(1, Sorties.COUNT + 1).all(func(n: int) -> bool: return Sorties.number(Sorties.at(n)) == n) and Sorties.before(Sorties.first()) == 0 and Sorties.after(Sorties.last()) == Sorties.last(),
			"La mappa si percorre avanti e indietro", [Sorties.first(), Sorties.last()])
	for c in range(1, Campaign.CHAPTER_COUNT + 1):
		var suoi := Campaign.chapter(c).places
		var tipi: Dictionary[StringName, bool] = {}
		for p: int in suoi:
			for id: int in Sorties.of_place(p):
				tipi[Sorties.goal(id).type] = true
		_regola(suoi.size() >= 5 and Array(suoi).all(func(p: int) -> bool: return Campaign.chapter_of(p) == c) and tipi.size() >= 6, "Capitolo %d: almeno cinque posti e sei tipi di quadro" % c, tipi.keys())
	var visti: Dictionary[StringName, int] = {}
	var nomi: Dictionary[String, bool] = {}
	var prima := false
	var usati: Dictionary[StringName, bool] = {}
	for n in range(1, Sorties.COUNT + 1):      # nell'ordine della mappa: i nemici si presentano lì
		var id := Sorties.at(n)
		var c := Sorties.card(id)
		var g := Sorties.goal(id)
		var problemi: Array[String] = []
		for nuovo in Sorties.debuts(c.screenplay):
			if visti.has(nuovo):
				problemi.append("%s si presenta due volte" % nuovo)
			visti[nuovo] = n
		if (g.main.kind == Sorties.Goal.BOSS) != c.has_boss():
			problemi.append("il boss non è l'obiettivo")
		if prima and c.has_boss():
			problemi.append("due boss di fila")
		prima = c.has_boss()
		if g.orders.is_empty() or g.orders.size() > 2 or g.orders.any(func(t: Sorties.Task) -> bool: return t.amount < 1) or g.hits < 1:
			problemi.append("ordini %s" % g.orders_text())
		if g.brief == "" or nomi.has(g.name) or c.calls.is_empty():
			problemi.append("senza storia, o con il nome di un altro")
		nomi[g.name] = true
		if c.light not in SceneryLight.ALL or c.is_space() and c.light == &"storm":
			problemi.append("luce %s" % c.light)
		for riga in c.calls:
			var momento := riga.get_slice(" ", 0)
			if momento not in MOMENTI and not momento.is_valid_int():
				problemi.append("nessuno dice mai «%s»" % momento)
			elif momento in ["rush", "dark", "jam", "bolts", "ace"] and "@" + momento not in c.screenplay:
				problemi.append("parla di %s, che non c'è" % momento)
		if ("@ace" in c.screenplay) != g.has(Sorties.Goal.ACE):
			problemi.append("l'asso e il suo ordine non vanno insieme")
		if "@ace" in c.screenplay and Roster.cast_at(c).get(&"viper", Roster.cast_at(c).get(&"raptor", &"raptor")) not in Roster.on_stage(c):
			problemi.append("l'aereo dell'asso non si carica")
		var aperta := &""
		for parola in c.screenplay.split(" ", false):
			if parola.begins_with("@") and parola != "@ace":
				var quale := StringName(parola.substr(1))
				if (quale == Twist.CLEAR) == (aperta == &"") or quale != Twist.CLEAR and not Twist.TITLES.has(quale):
					problemi.append("svolte fuori posto: " + parola)
				aperta = &"" if quale == Twist.CLEAR else quale
				usati[quale] = true
		if aperta != &"" and not c.has_boss():
			problemi.append("svolta mai chiusa")
		if not problemi.is_empty():
			_regola(false, "Quadro %d" % id, problemi)
	_regola(Twist.TITLES.keys().all(func(k: StringName) -> bool: return usati.has(k)), "Ogni svolta si incontra", usati.keys())
	_regola(SortieBook.TYPES.keys().all(func(k: StringName) -> bool: return Sorties.ORDER.any(func(id: int) -> bool: return Sorties.goal(id).type == k)), "Ogni tipo di quadro si incontra", SortieBook.TYPES.size())
	var boss := Sorties.ORDER.filter(func(id: int) -> bool: return Sorties.card(id).has_boss()).size()
	_regola(boss * 3 <= Sorties.COUNT and boss >= Campaign.CHAPTER_COUNT, "Un mostro ogni tanto, non in ogni quadro", "%d su %d" % [boss, Sorties.COUNT])
	var tutti: Array = Roster.INFO.keys().filter(func(n: StringName) -> bool: return Roster.first_stage(n) < Survival.STAGE and n != &"torpedo")
	_regola(tutti.all(func(n: StringName) -> bool: return visti.has(n)), "Ogni nemico della campagna si presenta", tutti.filter(func(n: StringName) -> bool: return not visti.has(n)))
	var ultimo: Dictionary[StringName, int] = {}
	var scambiati: Array[StringName] = []
	for n: StringName in Roster.INFO:
		for parte: StringName in Roster.roles(n):
			if visti.get(n, 0) < ultimo.get(parte, 0):
				scambiati.append(n)
			ultimo[parte] = visti.get(n, 0)
	_regola(scambiati.is_empty(), "Gli attori arrivano nell'ordine in cui si passano le parti", scambiati)
	var capitolo := Campaign.stage(1)
	_regola(capitolo.sortie == 0 and capitolo.has_boss() and capitolo.seconds == 0.0 and capitolo.start == 0.0 and capitolo.grade == 0.0, "Le schede dei capitoli restano quelle di prima", capitolo.boss_type)


## La difficoltà disegnata: sale piano, con un respiro all'inizio di ogni posto, e mai un salto.
func _crescendo() -> void:
	var gradi := range(1, Sorties.COUNT + 1).map(Pacer.authored)
	_regola(Sorties.ORDER.all(func(id: int) -> bool: return SortieTuning.TRIM.has(id)), "Ogni quadro ha la sua correzione misurata", SortieTuning.TRIM.size())
	_regola(Sorties.ORDER.all(func(id: int) -> bool:
		var c := Sorties.card(id)
		return is_equal_approx(c.grade, Pacer.authored(Sorties.number(id)) + (0.0 if c.has_boss() else SortieTuning.TRIM[id]))),
		"e arriva in volo: sulla strada, o sul boss dove c'è", 0)
	var salto := 0.0
	var medie: Array[float] = []
	for i in range(1, gradi.size()):
		salto = maxf(salto, gradi[i] - gradi[i - 1])
	for p in Sorties.PLACES:
		var suoi := Sorties.of_place(p).map(func(id: int) -> float: return Pacer.authored(Sorties.number(id)))
		medie.append(suoi.reduce(func(a: float, b: float) -> float: return a + b) / suoi.size())
	_regola(range(1, medie.size()).all(func(i: int) -> bool: return medie[i] > medie[i - 1]), "Ogni posto è un po' più duro di quello prima", [snappedf(medie[0], 0.1), snappedf(medie[-1], 0.1)])
	_regola(salto < 0.9 and gradi[0] < 2.0 and gradi[-1] > 10.5, "e non c'è mai uno scalino", snappedf(salto, 0.01))
	var primo := Sorties.goal(Sorties.first())
	var quote := range(1, Sorties.COUNT + 1).map(Pacer.target)
	_regola(primo.orders.size() <= 2 and quote[0] > quote[-1], "Andando avanti ci si aspetta più fatica", [quote[0], quote[-1]])


## Il passo impara da come si vola: sale per chi non si fa toccare, scende per chi cade, e non corre mai.
func _passo() -> void:
	var vola := func(sa: Dictionary, n: int, vinto: bool, colpi: int) -> Dictionary: return Pacer.learn(sa, n, vinto, Pacer.read(vinto, colpi, 3, 0.6))
	var bravo := {}
	var normale := {}
	var piu_lungo := 0.0
	for n in range(1, 21):
		var prima: float = bravo.get("offset", 0.0)
		bravo = vola.call(bravo, n, true, 0)
		piu_lungo = maxf(piu_lungo, absf(bravo.offset - prima))
		normale = vola.call(normale, n, true, 1)
	_regola(bravo.offset > 1.0 and bravo.offset <= Pacer.MOST and piu_lungo <= Pacer.STRIDE, "Chi vola senza un graffio trova più filo da torcere, un poco alla volta", [snappedf(bravo.offset, 0.01), snappedf(piu_lungo, 0.01)])
	_regola(absf(normale.offset) < 1.0, "Chi prende un colpo a volo resta vicino al disegno", snappedf(normale.offset, 0.01))
	var fermo := vola.call({}, 9, false, 3) as Dictionary
	var primo: float = fermo.offset
	var secondo: float = (vola.call(fermo, 9, false, 3) as Dictionary).offset
	_regola(primo < 0.0 and secondo - primo < primo, "Chi perde due volte lo stesso quadro trova più respiro la seconda", [snappedf(primo, 0.01), snappedf(secondo, 0.01)])
	for i in 30:
		fermo = vola.call(fermo, 9, false, 3)
	_regola(fermo.offset == Pacer.LEAST and vola.call(fermo, 9, true, 0).offset > Pacer.LEAST, "fino a un limite, e poi si risale", fermo.offset)
	_regola(vola.call({"offset": 1.0, "flights": 9}, 9, false, 0).offset < 1.0, "Perdere non fa mai salire", 1.0)
	# che cosa cambia in volo
	var prova := {}
	for passo: float in [-2.0, 0.0, 2.0]:
		var s := Sim.new(Campaign.pilot(&"vega"))
		s.pace = passo
		s.start_sortie(141)
		s.step(DT)
		prova[passo] = [s.shot_speed, s.fire_pause, s.speed, Sorties.goal(141).orders_text()]
	_regola(prova[-2.0][0] < prova[0.0][0] and prova[0.0][0] < prova[2.0][0] and prova[-2.0][1] > prova[0.0][1] and prova[0.0][1] > prova[2.0][1], "Il passo cambia i colpi: velocità e cadenza", [prova[-2.0].slice(0, 2), prova[2.0].slice(0, 2)])
	_regola(prova[-2.0][3] == prova[2.0][3], "e lascia stare gli ordini", prova[0.0][3])
	var copione := Screenplay.build(Sorties.card(141))
	var entrano := [1.0, 5.0, 9.0].map(func(g: float) -> Array: return copione.filter(func(c: Screenplay.Cue) -> bool: return Pacer.enters(g, c)))
	_regola(entrano[0].size() < entrano[1].size() and entrano[1].size() < entrano[2].size() and entrano[0].all(func(c: Screenplay.Cue) -> bool: return c in entrano[1])
			and entrano[1].all(func(c: Screenplay.Cue) -> bool: return c in entrano[2]), "Salendo entrano più riserve, e chi c'era resta", entrano.map(func(l: Array) -> int: return l.size()))
	_regola(copione.all(func(c: Screenplay.Cue) -> bool: return c.beat == &"reserve" or c in entrano[0]), "Il resto del copione c'è sempre", copione.size())
	_regola(Screenplay.build(Campaign.stage(14)).all(func(c: Screenplay.Cue) -> bool: return c.beat != &"reserve"), "e nei capitoli non cambia niente", 0)


## Scudi e riparazioni: chi è armato bene non deve volare sempre protetto. Dopo uno caduto se ne aspetta un altro, sempre di più salendo.
func _soccorsi() -> void:
	_regola(Pacer.aid(1.0) < Pacer.aid(6.0) and Pacer.aid(6.0) < Pacer.aid(11.0), "Andando avanti scudi e riparazioni si fanno aspettare di più", [Pacer.aid(1.0), Pacer.aid(11.0)])
	var s := Sim.new(Campaign.pilot(&"vega"))
	s.start_sortie(141)
	s.step(DT)
	var cade := func(quale: StringName) -> bool:
		s.lives = 1
		for i in 400:
			if Loot.pick_kind(s, false, Mulberry.new(i * 7919)) == quale:
				return true
		return false
	for quale: StringName in [&"shield", &"med"]:
		_regola(cade.call(quale), "Prima può cadere (%s)" % quale, s.time)
		s.add_pickup(quale, 100.0, 100.0)
		var subito: bool = cade.call(quale)
		s.time += Pacer.aid(s.grade) + 0.1
		_regola(not subito and cade.call(quale), "poi si aspetta, e torna", Pacer.aid(s.grade))
	var capitolo := Sim.new(Campaign.pilot(&"vega"))
	capitolo.start(3)
	capitolo.add_pickup(&"shield", 100.0, 100.0)
	_regola(range(400).any(func(i: int) -> bool: return Loot.pick_kind(capitolo, false, Mulberry.new(i * 7919)) == &"shield"), "Fuori dalla campagna non cambia niente", 0)
	_regola(is_equal_approx(Pacer.rush(1.0), 1.0) and Pacer.rush(11.0) > Pacer.rush(6.0), "I colpi partono con l'andatura di sempre e poi corrono di più", Pacer.rush(11.0))


## La calamita delle monete: un po' più larga del vecchio raggio di 75, ma lontano bisogna andarci.
func _calamita() -> void:
	var presa := func(lontano: float) -> bool:
		var s := Sim.new(Campaign.pilot(&"vega"))
		s.start_sortie(11)
		s.step(DT)
		var c := Coin.new(s.player.x + lontano, s.player.y, 0.0, 0.0, 0.0)
		c.fall = 0.0
		s.coins.append(c)
		for i in 60:
			Combat.step_coins(s, DT)
		return c.taken
	_regola(presa.call(90.0) and not presa.call(110.0), "Le monete vengono all'aereo da un po' più lontano, non da mezzo schermo", Combat.COIN_PULL)


## Volando senza sparare si contano i bersagli che arrivano: devono bastare agli ordini, e nessuno deve arrivare prima della sua presentazione.
## Chi è in difficoltà trova il quadro più facile, mai più duro: sotto il primo grado la pausa fra due colpi spariva e il cielo si riempiva.
func _respiro() -> void:
	var rotti := []
	var fitti := [0]
	for n in range(1, Sorties.COUNT + 1):
		var s := Sim.new(Campaign.pilot(&"vega"))
		s.rng.seed = 5
		s.pace = Pacer.LEAST
		s.start_sortie(Sorties.at(n))
		var guasto := func() -> bool:
			fitti[0] = maxi(fitti[0], s.enemy_shots.size())
			return s.time > 0.0 and not (is_finite(s.fire_pause) and s.fire_pause > 0.2) or s.enemy_shots.size() > 200
		if _fino_a(s, guasto, 30.0) >= 0.0:
			rotti.append(n)
	_regola(rotti.is_empty(), "Col passo più dolce chi spara aspetta sempre fra un colpo e l'altro, e in cielo non sono mai più di 200", [fitti[0], rotti])


func _bersagli() -> void:
	for n in range(1, Sorties.COUNT + 1, int(_opt.passo)):
		var id := Sorties.at(n)
		var s := _sim(id)
		var g := Sorties.goal(id)
		var presentati := s.stage.met + Sorties.debuts(s.stage.screenplay)
		var arrivati := {"nemici": {}, "squadriglie": {}, "monete": {}, "gabbie": 0, "massi": 0, "assi": 0, "altri": [], "senza_volto": []}
		s.enemy_added.connect(func(e: Enemy) -> void:
			arrivati.nemici[e.id] = arrivati.nemici.get(e.id, 0) + 1
			if not Roster.INFO.has(e.id) and e.kind != Enemy.Kind.ROCK and e.id not in TRENO and e.id not in arrivati.senza_volto:
				arrivati.senza_volto.append(e.id)
			arrivati.massi += (3 if e.heavy else 1) if e.kind == Enemy.Kind.ROCK else 0
			if e.form != null:
				arrivati.squadriglie[e.form] = true
			if Roster.INFO.has(e.id) and e.id != &"torpedo" and e.id not in presentati and e.id not in arrivati.altri:
				arrivati.altri.append(e.id))
		s.prisoners_seen.connect(func(_c: Captive) -> void: arrivati.gabbie += 1)
		s.ace_arrived.connect(func(_e: Enemy) -> void: arrivati.assi += 1)
		var t := _fino_a(s, func() -> bool:
			s.gun_cd = INF
			if s.mission != null:
				for a in s.mission.allies:
					a.hp = 9.0
			for c in s.coins:
				arrivati.monete[c] = true
			return s.phase != Sim.Phase.RUN, 260.0)
		_regola(t > 85.0 and t <= 220.0 and arrivati.altri.is_empty(), "Quadro %d: dura da un minuto e mezzo a tre e mezzo, senza nemici non ancora presentati" % id, [snappedf(t, 0.1), arrivati.altri])
		if not arrivati.senza_volto.is_empty():
			_regola(false, "Quadro %d: ogni nemico ha il suo disegno" % id, arrivati.senza_volto)
		for k in g.orders:
			var quanti := k.amount
			match k.kind:
				Sorties.Goal.SQUADS: quanti = arrivati.squadriglie.size()
				Sorties.Goal.COINS: quanti = ceili(arrivati.monete.size() / 0.45)      # le squadriglie abbattute ne lasciano altre: chi non ne abbatte ne trova quasi metà
				Sorties.Goal.PRISONERS: quanti = arrivati.gabbie
				Sorties.Goal.ROCKS: quanti = arrivati.massi
				Sorties.Goal.ACE: quanti = arrivati.assi
				Sorties.Goal.DOWN: quanti = arrivati.nemici.get(k.what, 0)
			if quanti < k.amount:
				_regola(false, "Quadro %d: %s" % [id, k.words()], quanti)


## Finito un quadro la sua partita se ne va dalla memoria.
func _memoria() -> void:
	var rimaste: Array[int] = []
	for id in Sorties.ORDER:
		var s := _sim(id)
		var ricordo: WeakRef = weakref(s)
		s = null
		if ricordo.get_ref() != null:
			rimaste.append(id)
	_regola(rimaste.is_empty(), "Finito un quadro non resta niente in memoria", rimaste.size())


## Un quadro comincia dal suo tratto di mappa, senza contarlo come strada fatta.
func _tratti() -> void:
	var s := _sim(21)
	_regola(s.stage.start > 0.0 and s.scroll == s.stage.start and s.progress() == 0.0, "Si parte dal tratto di mappa del quadro", s.scroll)
	_regola(s.total_distance() == 0, "e la strada saltata non conta", s.total_distance())
	_fino_a(s, func() -> bool: return s.progress() > 0.5)
	_regola(s.scroll > s.stage.start + s.stage_length * 0.5, "Il volo procede da lì", roundi(s.scroll))


## La luce cambia i colori del teatro senza toccare il suo file, e si vede dall'inizio alla fine del volo.
func _luci() -> void:
	var base: SceneryTheme = load("res://resources/environments/coral_sea.tres")
	var prima := base.sun_tint
	_regola(SceneryLight.on(base, &"day") == base, "Di giorno il teatro è quello di sempre", base.sun_tint)
	for luce: StringName in SceneryLight.ALL:
		if luce == &"day":
			continue
		var t := SceneryLight.on(base, luce)
		_regola(t != base and t.sun_tint != prima and t.later != null and t.later.sun_tint != base.later.sun_tint, "%s: un'altra luce, anche alla fine del volo" % luce, [t.sun_tint, t.later.sun_tint])
	_regola(base.sun_tint == prima and SceneryLight.on(base, &"night").sun_tint.get_luminance() < prima.get_luminance() * 0.7, "Di notte è buio, e il teatro di partenza non è cambiato", base.sun_tint)
	_regola(SceneryLight.on(base, &"night").night_lights > 0.5 and SceneryLight.on(base, &"storm").weather == &"storm", "Di notte ci sono le luci, nella tempesta piove", SceneryLight.on(base, &"storm").weather)


# ================= in volo =================

func _abbatti(s: Sim, chi: Callable) -> void:
	for lista: Array[Enemy] in [s.air, s.ground]:
		for e in lista:
			if not e.dead and chi.call(e):
				Combat.kill_enemy(s, e)


## Il primo quadro con questo obiettivo o quest'ordine.
func _primo(kind: Sorties.Goal) -> int:
	for id in Sorties.ORDER:
		if Sorties.goal(id).has(kind):
			return id
	return 0


func _ordine(s: Sim, kind: Sorties.Goal) -> Sorties.Task:
	return s.sortie.goal.orders.filter(func(t: Sorties.Task) -> bool: return t.kind == kind)[0]


## Un ordine finito vale punti e la sua stella; il quadro si vince in fondo alla strada, non prima.
func _vinta() -> void:
	var s := _sim(11)
	var fine: Array[bool] = []
	var ordini := [0]
	s.finished.connect(func(won: bool) -> void: fine.append(won))
	s.order_done.connect(func() -> void: ordini[0] += 1)
	var squadre := _ordine(s, Sorties.Goal.SQUADS)
	_fino_a(s, func() -> bool: return s.air.any(func(e: Enemy) -> bool: return e.form != null))
	var f: Enemy.Formation = s.air.filter(func(e: Enemy) -> bool: return e.form != null)[0].form
	_fino_a(s, func() -> bool:
		_abbatti(s, func(e: Enemy) -> bool: return e.form == f)
		return f.killed == f.count)
	_regola(squadre.done == 1, "Una squadriglia intera vale uno", squadre.done)
	for t in s.sortie.goal.orders:
		t.done = t.amount
	var punti := s.stage_points()
	s.step(DT)
	_regola(s.sortie.state == Sortie.State.FLYING and s.phase == Sim.Phase.RUN, "Finiti gli ordini si continua a volare", snappedf(s.progress(), 0.01))
	_regola(ordini[0] == 1 and s.stage_points() >= punti + Sortie.ORDER_POINTS, "e valgono subito punti", s.stage_points() - punti)
	s.bombs = 2
	s.missile_stock = 3
	_fino_a(s, func() -> bool:
		s.bombs = 2
		s.missile_stock = 3
		s.pickups.clear()
		return s.phase == Sim.Phase.CLEAR, 260.0)
	_regola(s.sortie.state == Sortie.State.WON and s.progress() >= 1.0, "Si vince alla fine della strada", snappedf(s.progress(), 0.01))
	punti = s.stage_points()
	var bombe := [0]
	s.bomb_dropped.connect(func(_at: Vector2) -> void: bombe[0] += 1)
	var t := _fino_a(s, func() -> bool: return not fine.is_empty(), 20.0)
	_regola(bombe[0] == 2 and s.bombs == 0 and s.missile_stock == 0, "Nel gran finale scoppiano da soli bombe e missili rimasti", bombe[0])
	_regola(s.stage_points() >= punti + 2 * Sortie.BOMB_POINTS + 3 * Sortie.MISSILE_POINTS, "e diventano punti", "%d, poi %d" % [punti, s.stage_points()])
	_regola(fine == [true] and t < 10.0, "Poi il volo finisce, senza passare a un altro quadro", [fine, snappedf(t, 0.1)])


func _ordini() -> void:
	# massi
	var s := _sim(_primo(Sorties.Goal.ROCKS))
	_fino_a(s, func() -> bool: return s.air.any(func(e: Enemy) -> bool: return e.kind == Enemy.Kind.ROCK))
	var massi := _ordine(s, Sorties.Goal.ROCKS)
	var prima: int = massi.done
	var uno: Enemy = s.air.filter(func(x: Enemy) -> bool: return x.kind == Enemy.Kind.ROCK)[0]
	_abbatti(s, func(e: Enemy) -> bool: return e == uno)
	_regola(massi.done == prima + 1, "Un masso rotto vale uno", massi.done)
	# serie
	s = _sim(_primo(Sorties.Goal.COMBO))
	var serie := _ordine(s, Sorties.Goal.COMBO)
	s.combo = serie.amount - 1
	s.combo_t = 5.0
	s.step(DT)
	s.combo = 0
	s.step(DT)
	_regola(serie.done == serie.amount - 1, "Della serie resta la più lunga", serie.done)
	# un nemico per nome
	s = _sim(_primo(Sorties.Goal.DOWN))
	var chi := _ordine(s, Sorties.Goal.DOWN)
	_fino_a(s, func() -> bool: return (s.air + s.ground).any(func(e: Enemy) -> bool: return e.id == chi.what), 200.0)
	_abbatti(s, func(e: Enemy) -> bool: return e.id != chi.what)
	prima = chi.done
	_abbatti(s, func(e: Enemy) -> bool: return e.id == chi.what)
	_regola(prima == 0 and chi.done > 0, "Contano solo i nemici chiesti", [chi.words(), chi.done])


## Chi si deve salvare: arrivano in tanti, salvarli vale il quadro, perderne troppi lo chiude.
func _missioni() -> void:
	for kind: Sorties.Goal in [Sorties.Goal.ESCORT, Sorties.Goal.DEFEND]:
		for id in Sorties.ORDER.filter(func(n: int) -> bool: return Sorties.goal(n).main.kind == kind):
			var s := _sim(id)
			_fino_a(s, func() -> bool: return s.mission.state == Mission.State.RUNNING, 200.0)
			var servono: int = s.sortie.goal.main.amount
			_regola(s.mission.allies.size() > servono and s.phase == Sim.Phase.RUN, "Quadro %d: arrivano gli alleati da salvare, e uno si può perdere" % id, "%d di %d" % [servono, s.mission.allies.size()])
			var t := _fino_a(s, func() -> bool:
				for a in s.mission.allies:
					a.hp = 9.0
				return s.phase == Sim.Phase.CLEAR, 200.0)
			_regola(s.sortie.state == Sortie.State.WON and t > 0.0 and s.progress() >= 1.0, "Salvi tutti, è vinto in fondo alla strada", snappedf(t, 0.1))
			s = _sim(id)
			_fino_a(s, func() -> bool: return s.mission.state == Mission.State.RUNNING, 200.0)
			for i in s.mission.allies.size() - servono + 1:
				s.mission.allies[i].dead = true
			s.step(DT)
			_regola(s.sortie.state == Sortie.State.LOST and s.sortie.why_lost() != "SHOT DOWN", "Se ne restano troppo pochi è perso subito", s.sortie.why_lost())


func _con(svolta: StringName) -> Sim:
	for id in Sorties.ORDER:
		if "@" + svolta in Sorties.card(id).screenplay:
			var s := _sim(id)
			_fino_a(s, func() -> bool: return s.twist.kind == svolta, 220.0)
			return s
	return null


## Raffiche uscite in due secondi.
func _raffiche(s: Sim, colpi: Array) -> int:
	var prima: int = colpi[0]
	for i in 120:
		s.lives = s.max_lives
		s.step(DT)
	return colpi[0] - prima


## Le svolte: ognuna cambia davvero il volo, comincia e finisce dove dice il copione.
func _svolte() -> void:
	var s := _con(Twist.RUSH)
	var prima := s.speed
	for i in 180:
		s.lives = s.max_lives
		s.step(DT)
	_regola(s.speed > prima * 1.4, "A tutta velocità la strada corre", [roundi(prima), roundi(s.speed)])
	var t := _fino_a(s, func() -> bool: return s.twist.kind == &"")
	_regola(t > 8.0 and t < 50.0 and s.phase == Sim.Phase.RUN, "poi si torna al passo di prima", snappedf(t, 0.1))
	# Il cannone inceppato va piano ma non tace mai, e le armi raccolte sparano come sempre: un aereo muto sembrava un guasto.
	s = _con(Twist.JAM)
	s.crate_t = INF      # qui si contano le mitragliatrici: una cassa d'armi le sostituirebbe
	Arsenal.drop_weapon(s)
	s.pickups.clear()
	_regola(s.missile_stock >= Twist.JAM_MISSILES, "Con le mitragliatrici inceppate arrivano missili", s.missile_stock)
	var colpi := [0]
	s.player_fired.connect(func(_g: int) -> void: colpi[0] += 1)
	var inceppati := _raffiche(s, colpi)
	var muto := s.time
	var ultimo := 0
	var buco := 0.0
	for i in 240:
		s.lives = s.max_lives
		s.step(DT)
		if colpi[0] != ultimo:
			ultimo = colpi[0]
			muto = s.time
		buco = maxf(buco, s.time - muto)
	_regola(s.twist.kind == Twist.JAM and buco < 0.8, "ma non smettono mai di sparare", snappedf(buco, 0.01))
	Arsenal.take(s, &"rockets")
	var razzi := [0]
	s.rockets_fired.connect(func() -> void: razzi[0] += 1)
	var durata := s.weapon_t
	for i in 120:
		s.lives = s.max_lives
		s.step(DT)
	_regola(razzi[0] >= 3 and s.weapon_t < durata - 1.5, "e un'arma raccolta spara anche allora", [razzi[0], snappedf(durata - s.weapon_t, 0.1)])
	Arsenal.drop_weapon(s)
	_fino_a(s, func() -> bool: return s.twist.kind == &"")
	var liberi := _raffiche(s, colpi)
	_regola(inceppati > 0 and inceppati < liberi * 0.6, "Finché non ripartono vanno a meno di metà", [inceppati, liberi])
	s = _con(Twist.BOLTS)
	_fino_a(s, func() -> bool: return not s.twist.bolts.is_empty())
	var b := s.twist.bolts[0]
	s.enemies_may_fire = false
	t = _fino_a(s, func() -> bool: return b.falling(), 5.0)
	_regola(t > 0.9, "Il fulmine avvisa prima di cadere", snappedf(t, 0.01))
	var presi := []
	for lontano: bool in [true, false]:
		s.twist.bolts.clear()
		s.enemy_shots.clear()
		s.air.clear()
		s.ground.clear()
		b = Twist.Bolt.new()
		b.x = 100.0
		b.t = Twist.WARNING - DT * 0.5
		s.twist.bolts.append(b)
		s.player.x = 260.0 if lontano else 100.0
		s.input_target = Vector2(s.player.x, s.player.y)
		s.inv = 0.0
		s.shield = 0.0
		var avute := s.hits
		s.step(DT)
		presi.append(s.hits - avute)
	_regola(presi == [0, 1], "Brucia chi sta nella colonna di luce e nessun altro", presi)
	s = _con(Twist.DARK)
	_regola(s != null and s.phase == Sim.Phase.RUN, "Il buio arriva", s.twist.kind)
	t = _fino_a(s, func() -> bool: return s.twist.kind == &"")
	_regola(t > 8.0 and t < 60.0, "e se ne va", snappedf(t, 0.1))


## L'asso: uno solo, con un nome. Abbattuto vale l'ordine, lasciato andare no; il quadro continua in tutti e due i casi.
func _asso() -> void:
	for id in Sorties.ORDER.filter(func(n: int) -> bool: return Sorties.goal(n).has(Sorties.Goal.ACE)):
		for abbattuto: bool in [true, false]:
			var s := _sim(id)
			s.crate_t = INF      # l'asso che se ne va non lo deve abbattere un'arma raccolta per caso
			var visti: Array[Enemy] = []
			var uscite: Array[bool] = []
			s.ace_arrived.connect(func(e: Enemy) -> void: visti.append(e))
			s.ace_left.connect(func(_e: Enemy, down: bool) -> void: uscite.append(down))
			_fino_a(s, func() -> bool: return not visti.is_empty(), 200.0)
			var fuori := [0.0]
			var t := _fino_a(s, func() -> bool:
				s.gun_cd = INF
				s.boost = 0      # niente razzi a ricerca: un bonus raccolto per strada non deve decidere la prova
				s.missile_stock = 0
				if visti[0].y > 60.0 and abbattuto:
					Combat.kill_enemy(s, visti[0])
				if visti[0].x < 10.0 or visti[0].x > K.W - 10.0 or visti[0].y > 420.0:
					fuori[0] += DT
				return not uscite.is_empty(), 60.0)
			var ordine := _ordine(s, Sorties.Goal.ACE)
			_regola(visti.size() == 1 and uscite == [abbattuto] and ordine.left() == (0 if abbattuto else 1) and s.sortie.state == Sortie.State.FLYING and fuori[0] == 0.0,
					"%s %s" % [s.sortie.ace_name(), "abbattuto: ordine fatto" if abbattuto else "se ne va: niente ordine, si continua"], [snappedf(t, 0.1), uscite])


func _abbattuto() -> void:
	var s := _sim(21)
	var fine: Array[bool] = []
	s.finished.connect(func(won: bool) -> void: fine.append(won))
	s.lose()
	for i in 240:
		s.step(DT)
	_regola(fine == [false] and s.sortie.state != Sortie.State.WON and s.sortie.stars(s) == 0, "Chi cade perde il quadro, una volta sola e senza stelle", fine)


func _boss() -> void:
	var s := _sim(12)
	var fine: Array[bool] = []
	s.finished.connect(func(won: bool) -> void: fine.append(won))
	var t := _fino_a(s, func() -> bool: return s.boss != null, 260.0)
	_regola(t > 60.0 and s.gun_level() >= 2, "Il boss arriva dopo il viaggio, quando ci si è armati", [snappedf(t, 0.1), s.gun_level()])
	_fino_a(s, func() -> bool: return s.boss.phase == Boss.Phase.FIGHT)
	BossFight.kill(s, s.boss)
	_fino_a(s, func() -> bool: return not fine.is_empty())
	_regola(fine == [true] and s.sortie.goal.main.left() == 0, "Caduto il boss il quadro è vinto", fine)
	for id in Sorties.ORDER:      # il posto con due boss di fila
		if Sorties.card(id).boss_after != &"":
			s = _sim(id)
			_fino_a(s, func() -> bool: return s.boss != null and s.boss.phase == Boss.Phase.FIGHT, 260.0)
			BossFight.kill(s, s.boss)
			_fino_a(s, func() -> bool: return s.boss == null)
			_regola(s.sortie.state == Sortie.State.FLYING and s.second_boss, "Quadro %d: caduto il primo boss arriva il secondo" % id, s.boss_title())
			break


func _stelle() -> void:
	var s := _sim(11)
	var viste := []
	_regola(s.sortie.marks(s) == ([false, false, true] as Array[bool]), "Al decollo la stella dei colpi è ancora intera", s.sortie.marks(s))
	s.sortie.state = Sortie.State.WON
	for prova: Array in [[false, 9], [true, 9], [false, 0], [true, s.sortie.goal.hits], [true, s.sortie.goal.hits + 1]]:
		for t in s.sortie.goal.orders:
			t.done = t.amount if prova[0] else 0
		s.hits = prova[1]
		viste.append(s.sortie.stars(s))
	_regola(viste == [1, 2, 2, 3, 2], "Una stella per arrivare, una per gli ordini, una per i pochi colpi presi", viste)
	s = _sim(11)
	s.inv = 0.0
	s.shield = 0.0
	Combat.hurt_player(s)
	_regola(s.hits == 1, "Un colpo preso si conta", s.hits)


# ================= salvataggi =================

func _profilo() -> void:
	var p := root.get_node("Profile")
	var a := Sorties.at(1)
	var b := Sorties.at(2)
	_pulisci()
	p.load_from(SAVE)
	_regola(p.sortie_open(a) and not p.sortie_open(b) and p.next_sortie() == a, "All'inizio è aperto solo il primo", p.next_sortie())
	p.record_sortie(a, 0, 900)
	_regola(not p.sortie_open(b), "Un quadro perso non apre il secondo", p.sortie_stars)
	p.learn_pace(1, true, 1.0)
	p.record_sortie(a, 3, 5000)
	p.record_sortie(a, 1, 200)
	_regola(p.sortie_stars.get(a, 0) == 3 and p.sortie_best.get(a, 0) == 5000, "Le stelle non si perdono", [p.sortie_stars, p.sortie_best])
	_regola(p.sortie_open(b) and p.next_sortie() == b, "Con una stella si apre il secondo", p.next_sortie())
	var passo: float = p.pace_offset()
	p.load_from(SAVE)
	_regola(p.sortie_stars.get(a, 0) == 3 and p.sortie_total() == 3, "Le stelle si ritrovano al prossimo avvio", p.sortie_stars)
	_regola(passo > 0.0 and is_equal_approx(p.pace_offset(), passo), "e anche il passo", p.pace)
	p.select_difficulty(&"ace")
	_regola(p.pace_offset() == 0.0, "Ogni difficoltà ha il suo passo", p.pace_offset())
	p.select_difficulty(&"normal")
	_regola(p.missions_cleared() == 1, "Un quadro vinto più volte conta una volta sola", p.missions_cleared())
	_regola(p.stage_reached == 1 and p.stage_best.is_empty() and p.checkpoint.is_empty(), "I capitoli non si sono mossi", p.stage_reached)
	_scrivi('{"version": 4, "stage_reached": 3, "sortie_stars": {"11": 3}, "pace": {"normal": {"offset": 4.5, "flights": 30}}}')
	p.load_from(SAVE)
	_regola(p.sortie_stars.get(11) == 3 and p.pace_offset() == 0.0, "Il passo imparato con la difficoltà di prima della versione 5 riparte da zero, le stelle no", p.pace)
	_scrivi('{"version": 5, "stage_reached": 3, "sortie_stars": {"11": 9, "12": "x", "999": 3, "21": -2, "1": 2}, "sortie_best": 7, "pace": {"normal": {"offset": 99, "lost": "x"}, "ace": 4}}')
	p.load_from(SAVE)
	_regola(p.sortie_stars == ({11: 3} as Dictionary[int, int]) and p.sortie_best.is_empty() and p.stage_reached == 3 and p.pace_offset() == Pacer.MOST, "Un salvataggio rovinato si aggiusta", [p.sortie_stars, p.pace])
	for id in Sorties.ORDER:
		p.record_sortie(id, 1, 10)
	_regola(p.next_sortie() == Sorties.last(), "Finiti tutti, si resta sull'ultimo", p.next_sortie())
	_regola(Garage.FLEET_AT[-1] <= Sorties.COUNT and Campaign.PILOT_IDS.all(func(id: StringName) -> bool: return p.can_fly(id) or Garage.SPECIAL.has(id)), "e tutti gli aerei che si vincono sono in squadra", Garage.FLEET_AT[-1])


func _scrivi(testo: String) -> void:
	var f := FileAccess.open(SAVE, FileAccess.WRITE)
	f.store_string(testo)
	f.close()


## Chi ha vinto i voli brevi di prima non ricomincia da capo: ne ritrova altrettanti, in proporzione, con una stella.
func _vecchi_salvataggi() -> void:
	var p := root.get_node("Profile")
	var stelle := {}
	for n in range(1, 21):
		stelle[str(n)] = 2      # tutti e venti i voli dei primi due posti
	stelle["201"] = 3           # uno su dieci al castello
	_pulisci()
	_scrivi(JSON.stringify({"version": 2, "stage_reached": 1, "tutorial_done": true, "sortie_stars": stelle, "sortie_best": {"1": 4000, "201": 1000}}))
	p.load_from(SAVE)
	var attesi: Array = Sorties.of_place(1) + Sorties.of_place(2) + [261]
	_regola(p.sortie_stars.keys() == attesi and p.sortie_stars.values().all(func(n: int) -> bool: return n == 1), "I voli vinti prima diventano quadri vinti", p.sortie_stars)
	_regola(p.career == 5000 and p.sortie_best.is_empty(), "I punti restano nella carriera", p.career)
	p.save()
	p.load_from(SAVE)
	_regola(p.sortie_stars.keys() == attesi, "e la conversione si fa una volta sola", p.sortie_stars)


## Finché il gioco è in prova è tutto aperto, senza accendere niente, e si salva come sempre; spento, tornano i lucchetti.
## Se si spegne si cambiano insieme project.godot e la prima riga qui sotto.
func _prova() -> void:
	var p := root.get_node("Profile")
	_regola(bool(ProjectSettings.get_setting("game/everything_open", false)), "Il gioco parte con tutto aperto", ProjectSettings.get_setting("game/everything_open"))
	_pulisci()
	p.load_from(SAVE)
	p.everything_open = true
	_regola(range(1, Sorties.COUNT + 1).all(func(n: int) -> bool: return p.sortie_open(Sorties.at(n))), "Ogni missione si può volare", Sorties.COUNT)
	_regola(Campaign.ORDER.all(func(n: int) -> bool: return p.is_open(n)), "Ogni quadro e ogni bonus si può scegliere", Campaign.ORDER.size())
	_regola(Campaign.PILOT_IDS.all(func(id: StringName) -> bool: return p.can_fly(id)), "Ogni aereo si può prendere", Campaign.PILOT_IDS.size())
	_regola(Garage.SLOTS.keys().all(func(slot: StringName) -> bool: return Garage.SLOTS[slot].all(func(e: Array) -> bool: return p.allows(e[2])))
			and Garage.TUNING.all(func(t: Array) -> bool: return p.allows(t[1])), "In officina si monta tutto", p.grade())
	p.add_coins(50)                     # le monete restano in mano fino al prossimo salvataggio
	p.record_sortie(31, 3, 5000)
	p.load_from(SAVE)
	_regola(p.sortie_stars.get(31, 0) == 3 and p.total_coins == 50, "I progressi si salvano lo stesso", [p.sortie_stars, p.total_coins])
	p.everything_open = false
	_regola(not p.sortie_open(Sorties.last()) and not p.is_open(Campaign.STAGE_COUNT), "Spento, tornano i lucchetti", p.next_sortie())
	_pulisci()


func _partita() -> void:
	var p := root.get_node("Profile")
	var g := root.get_node("Game")
	_pulisci()
	p.load_from(SAVE)
	p.tutorial_done = true
	var esiti: Array[Dictionary] = []
	g.run_ended.connect(func(r: Dictionary) -> void: esiti.append(r))
	p.pace[&"normal"] = {"offset": 0.5, "flights": 3}
	g.start_sortie(22)
	await process_frame
	var s: Sim = g.sim
	_regola(s.stage.number == 2 and s.sortie.id == 22 and s.mission == null and s.pace == 0.5, "Il quadro 22 si fa a Port Moresby, al passo di chi gioca", [s.stage.place(), s.pace])
	s.coin_count = 12
	s.points = 4000
	s.sortie.win(s)
	_fino_a(s, func() -> bool: return not esiti.is_empty(), 20.0)
	var r: Dictionary = esiti[0]
	_regola(r.won and r.sortie == 22 and r.stars == 2 and r.marks == [true, false, true] and r.orders.size() == 2 and r.short == "" and not r.close, "Il risultato dice quadro, stelle e com'è andato ogni ordine", r)
	_regola(p.sortie_stars.get(22, 0) == r.stars and r.new_stars == r.stars, "Le stelle sono salvate", p.sortie_stars)
	_regola(p.pace[&"normal"].flights == 4, "e il gioco ha imparato da questo volo", p.pace)
	_regola(p.total_coins == s.coin_count, "Le monete vanno nel borsellino", p.total_coins)
	_regola(p.stage_reached == 1 and p.stage_best.is_empty() and p.checkpoint.is_empty() and not p.campaign_won,
			"Capitoli e punto di ripresa restano com'erano", [p.stage_reached, p.stage_best, p.checkpoint])
	_regola(p.runs_played == 1 and p.best_score == r.stage_points and p.top_runs.size() == 1 and p.top_runs[0].sortie == 22 and p.top_runs[0].score == r.stage_points,
			"La missione conta nei voli, nel primato e nel registro", [p.runs_played, p.best_score, p.top_runs])
	var written: Array = p.top_runs.duplicate(true)
	p.load_from(SAVE)
	_regola(p.top_runs == written, "e la riga si rilegge uguale", [written, p.top_runs])
	g.retry_stage()
	await process_frame
	_regola(g.sim != s and g.sim.sortie != null and g.sim.sortie.id == 22 and g.sim.coin_count == 0, "«Rifai» ricomincia lo stesso quadro", g.sim.sortie.id)
	g.start_sortie(12)
	await process_frame
	_fino_a(g.sim, func() -> bool: return g.sim.phase == Sim.Phase.BOSS, 260.0)
	_regola(p.stage_reached == 1 and p.checkpoint.is_empty(), "Il boss di un quadro non sposta i capitoli", p.checkpoint)
	g.start(1)
	await process_frame
	_regola(g.sim.sortie == null and g.sim.pace == 0.0, "Dopo, i capitoli sono quelli di sempre", g.sim.stage.heading())
	_pulisci()


func _pulisci() -> void:
	for f: String in ["", ".bak", ".tmp"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE + f))
