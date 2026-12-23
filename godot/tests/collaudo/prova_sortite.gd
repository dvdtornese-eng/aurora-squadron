extends SceneTree
## Le sortite: una riga «BENE» o «DIFETTO» per regola, uscita 1 se ne resta almeno una.
## godot --headless --path . --script res://tests/collaudo/prova_sortite.gd
##   -- misura=20 livello=medio [solo=4,5]   fa volare a un giocatore simulato ogni sortita tante volte: quante ne vince, quanto durano,
##   quante stelle prende e quanto gli manca quando perde. Serve per regolare obiettivi e soglie.

const Umano := preload("res://tests/collaudo/pilota_umano.gd")
const DT := 1.0 / 60.0
const SAVE := "user://prova_sortite.json"

var _difetti := 0
## I pezzi del treno corazzato hanno il loro disegno, ma nell'elenco dei nemici il treno è uno solo.
const TRENO: Array[StringName] = [&"loco", &"wagon", &"flak_car"]

var _opt := {"misura": "0", "livello": "medio", "solo": "", "passo": "7"}


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		_opt[a.get_slice("=", 0)] = a.get_slice("=", 1)
	_vai.call_deferred()


func _vai() -> void:
	if int(_opt.misura) > 0:
		_misura()
		quit()
		return
	root.get_node("Profile").everything_open = false      # qui si provano i lucchetti: il gioco in prova li tiene aperti (vedi Profile.everything_open)
	_schede()
	_bersagli()
	_vinta()
	_memoria()
	_tratti()
	_luci()
	_obiettivi()
	_speciali()
	_strada_finita()
	_abbattuto()
	_boss()
	_stelle()
	_profilo()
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
	_regola(Sorties.PLACES.size() == Sorties.NUMBERING.size() and per_posto.all(func(n: int) -> bool: return n == 10) and Sorties.COUNT == 10 * Sorties.PLACES.size(), "Ogni posto ha i suoi dieci voli", [Sorties.PLACES.size(), Sorties.COUNT])
	# I numeri sono la chiave dei salvataggi: i primi duecento restano ai loro posti, qualunque cosa si aggiunga sulla mappa.
	_regola(Sorties.place_of(31) == 12 and Sorties.place_of(200) == 11 and Sorties.place_of(201) == 26, "I voli tengono il loro numero", [Sorties.place_of(31), Sorties.place_of(200), Sorties.place_of(201)])
	_regola(Sorties.after(30) == 201 and Sorties.before(31) == 210 and Sorties.number(201) == 31 and Sorties.at(41) == 31 and Sorties.last() == 200, "Il castello sta sulla mappa dopo l'isola di smeraldo", [Sorties.after(30), Sorties.before(31), Sorties.number(201), Sorties.last()])
	for c in range(1, Campaign.CHAPTER_COUNT + 1):
		var suoi := Campaign.chapter(c).places
		_regola(suoi.size() >= 5 and Array(suoi).all(func(p: int) -> bool: return Campaign.chapter_of(p) == c), "Capitolo %d: almeno cinque posti, e il gioco sa che sono suoi" % c, suoi)
	var visti: Dictionary[StringName, int] = {}
	var combinazioni: Dictionary[String, bool] = {}
	var prima := Sorties.Tier.EASY
	for posizione in range(1, Sorties.COUNT + 1):      # nell'ordine della mappa: i nemici si presentano lì
		var id := Sorties.at(posizione)
		var c := Sorties.card(id)
		var g := Sorties.goal(id)
		var problemi: Array[String] = []
		var nuovi := Sorties.debuts(c.screenplay)
		if nuovi.size() > 1:
			problemi.append("più di un nemico nuovo")
		for n in nuovi:
			if visti.has(n):
				problemi.append("%s si presenta due volte" % n)
			visti[n] = id
		if g.has(Sorties.Goal.BOSS) != c.has_boss():
			problemi.append("il boss non è l'obiettivo")
		if g.stars.size() != 2 or g.stars[0] >= g.stars[1] or g.stars[0] <= 0:
			problemi.append("soglie %s" % [g.stars])
		if g.tasks.is_empty() or g.tasks.any(func(t: Sorties.Task) -> bool: return t.amount < 1):
			problemi.append("obiettivo vuoto")
		if g.title.length() > 46:
			problemi.append("titolo lungo: " + g.title)
		if prima == Sorties.Tier.HARD and g.tier == Sorties.Tier.HARD:
			problemi.append("due difficili di fila")
		if (id - 1) % Sorties.PER_PLACE == 0 and g.tier != Sorties.Tier.EASY:
			problemi.append("il primo volo di un posto deve essere facile")
		if c.light not in SceneryLight.ALL:
			problemi.append("luce %s" % c.light)
		if c.is_space() and c.light == &"storm":
			problemi.append("tempesta nel vuoto")
		var chiave := "%d %s %d %s" % [c.number, c.light, c.start, g.title]
		if combinazioni.has(chiave):
			problemi.append("uguale a un altro")
		combinazioni[chiave] = true
		prima = g.tier
		if not problemi.is_empty():
			_regola(false, "Volo %d" % id, problemi)
	_regola(combinazioni.size() == Sorties.COUNT, "Le schede dei voli sono tutte diverse", combinazioni.size())
	for posto: int in Sorties.PLACES:
		var tratti: Dictionary[float, bool] = {}
		var luci: Dictionary[StringName, bool] = {}
		var tipi: Dictionary[Sorties.Goal, bool] = {}
		for id: int in Sorties.of_place(posto):
			tratti[Sorties.card(id).start] = true
			luci[Sorties.card(id).light] = true
			tipi[Sorties.goal(id).tasks[0].kind] = true
		_regola(tratti.size() == 10 and luci.size() >= 3 and tipi.size() >= 6, "Posto %d: tratti di mappa tutti diversi, almeno tre luci e sei obiettivi" % posto, [tratti.size(), luci.size(), tipi.size()])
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
	var campagna := Campaign.stage(1)
	_regola(campagna.sortie == 0 and campagna.has_boss() and campagna.seconds == 0.0 and campagna.start == 0.0, "Le schede della campagna restano quelle di prima", campagna.boss_type)


## Volando senza sparare si contano i bersagli che arrivano: devono bastare, e nessuno deve arrivare prima della sua presentazione.
## Un volo su `_opt.passo`: tutti e duecento ci mettono troppo per girare a ogni modifica.
func _bersagli() -> void:
	for id in range(1, Sorties.COUNT + 1, int(_opt.passo)):
		var s := _sim(id)
		var g := Sorties.goal(id)
		var presentati := s.stage.met + Sorties.debuts(s.stage.screenplay)
		var arrivati := {"nemici": {}, "squadriglie": {}, "monete": {}, "gabbie": 0, "massi": 0, "tutti": 0, "altri": [], "senza_volto": []}
		s.enemy_added.connect(func(e: Enemy) -> void:
			arrivati.nemici[e.id] = arrivati.nemici.get(e.id, 0) + 1
			arrivati.tutti += 1
			if not Roster.INFO.has(e.id) and e.kind != Enemy.Kind.ROCK and e.id not in TRENO and e.id not in arrivati.senza_volto:
				arrivati.senza_volto.append(e.id)
			arrivati.massi += (3 if e.heavy else 1) if e.kind == Enemy.Kind.ROCK else 0
			if e.form != null:
				arrivati.squadriglie[e.form] = true
			if Roster.INFO.has(e.id) and e.id != &"torpedo" and e.id not in presentati and e.id not in arrivati.altri:
				arrivati.altri.append(e.id))
		s.prisoners_seen.connect(func(_c: Captive) -> void: arrivati.gabbie += 1)
		if s.mission == null:      # chi gli va addosso è abbattuto lo stesso: il volo non deve finire prima
			for k in s.sortie.goal.tasks:
				k.amount = 100000
		var t := _fino_a(s, func() -> bool:
			s.gun_cd = INF
			for c in s.coins:
				arrivati.monete[c] = true
			return s.phase != Sim.Phase.RUN)
		_regola(t > 12.0 and t <= 80.0 and arrivati.altri.is_empty(), "Volo %d: dura circa un minuto, senza nemici non ancora presentati" % id, [snappedf(t, 0.1), arrivati.altri])
		if not arrivati.senza_volto.is_empty():
			_regola(false, "Volo %d: ogni nemico ha il suo disegno" % id, arrivati.senza_volto)
		for k in g.tasks:
			var quanti := k.amount
			match k.kind:
				Sorties.Goal.SQUADS: quanti = arrivati.squadriglie.size()
				Sorties.Goal.COINS: quanti = ceili(arrivati.monete.size() / 0.45)      # le squadriglie abbattute ne lasciano altre: chi non ne abbatte ne trova quasi metà
				Sorties.Goal.PRISONERS: quanti = arrivati.gabbie
				Sorties.Goal.ROCKS: quanti = arrivati.massi
				Sorties.Goal.ANY: quanti = arrivati.tutti
				Sorties.Goal.DOWN: quanti = arrivati.nemici.get(k.what, 0)
			if quanti < k.amount:
				_regola(false, "Volo %d: %s" % [id, g.title], quanti)


## Finito un volo la sua partita se ne va dalla memoria: in duecento voli resterebbero duecento partite.
func _memoria() -> void:
	var rimaste: Array[int] = []
	for id in range(1, Sorties.COUNT + 1):
		var s := _sim(id)
		var ricordo: WeakRef = weakref(s)
		s = null
		if ricordo.get_ref() != null:
			rimaste.append(id)
	_regola(rimaste.is_empty(), "Finito un volo non resta niente in memoria", rimaste.size())


## Un volo comincia dal suo tratto di mappa, senza contarlo come strada fatta.
func _tratti() -> void:
	var s := _sim(2)
	_regola(s.stage.start > 0.0 and s.scroll == s.stage.start and s.progress() == 0.0, "Si parte dal tratto di mappa del volo", s.scroll)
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

func _vinta() -> void:
	var s := _sim(1)
	var fine: Array[bool] = []
	s.finished.connect(func(won: bool) -> void: fine.append(won))
	_regola(s.sortie.goal.tasks[0].done == 0 and s.sortie.left() == Sorties.goal(1).left(), "Il contatore parte da zero", s.sortie.goal.tasks[0].done)
	var prima: int = s.sortie.goal.tasks[0].done
	_fino_a(s, func() -> bool: return s.air.any(func(e: Enemy) -> bool: return e.form != null))
	var f: Enemy.Formation = s.air.filter(func(e: Enemy) -> bool: return e.form != null)[0].form
	_fino_a(s, func() -> bool:
		_abbatti(s, func(e: Enemy) -> bool: return e.form == f)
		return f.killed == f.count)
	_regola(s.sortie.goal.tasks[0].done == prima + 1, "Una squadriglia intera vale uno", s.sortie.goal.tasks[0].done)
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
	s.sortie.goal.tasks[0].amount = 12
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
	_regola(s.sortie.left() == 12 - fatti[0] and s.sortie.left() > 0, "e si sa quanto mancava", s.sortie.left())
	_regola(s.sortie.stars(s) == 0, "Persa, niente stelle", s.sortie.stars(s))
	_regola(s.lives > 0 and not s.player.dead, "L'aereo torna a casa intero", s.lives)


## Il primo volo con un obiettivo di quel tipo, tra tutti o tra quelli con uno solo.
func _primo(kind: Sorties.Goal, solo := true) -> int:
	for id in range(1, Sorties.COUNT + 1):
		var g := Sorties.goal(id)
		if g.has(kind) and (not solo or g.tasks.size() == 1):
			return id
	return 0


func _obiettivi() -> void:
	# massi
	var s := _sim(_primo(Sorties.Goal.ROCKS))
	_fino_a(s, func() -> bool: return s.air.any(func(e: Enemy) -> bool: return e.kind == Enemy.Kind.ROCK))
	var prima: int = s.sortie.goal.tasks[0].done
	_abbatti(s, func(e: Enemy) -> bool: return e == s.air.filter(func(x: Enemy) -> bool: return x.kind == Enemy.Kind.ROCK)[0])
	_regola(s.sortie.goal.tasks[0].done == prima + 1, "Un masso rotto vale uno", s.sortie.goal.tasks[0].done)
	# serie
	s = _sim(_primo(Sorties.Goal.COMBO))
	var serie: Sorties.Task = s.sortie.goal.tasks[0]
	s.combo = serie.amount - 1
	s.combo_t = 5.0
	s.step(DT)
	s.combo = 0
	s.step(DT)
	_regola(serie.done == serie.amount - 1 and s.sortie.state == Sortie.State.FLYING, "Della serie resta la più lunga", serie.done)
	s.combo = serie.amount
	s.step(DT)
	_regola(s.sortie.state == Sortie.State.WON, "Raggiunta la serie il volo è vinto", s.sortie.state)
	# due insieme
	var doppio := 0
	for id in range(1, Sorties.COUNT + 1):
		if Sorties.goal(id).tasks.size() == 2:
			doppio = id
			break
	s = _sim(doppio)
	s.sortie.goal.tasks[0].done = s.sortie.goal.tasks[0].amount
	s.step(DT)
	_regola(s.sortie.state == Sortie.State.FLYING and s.sortie.left() == s.sortie.goal.tasks[1].amount, "Con due obiettivi servono tutti e due", s.sortie.goal.title)
	s.sortie.goal.tasks[1].done = s.sortie.goal.tasks[1].amount
	s.step(DT)
	_regola(s.sortie.state == Sortie.State.WON, "e poi è vinto", s.sortie.state)
	# in fondo
	s = _sim(_primo(Sorties.Goal.END))
	var fine: Array[bool] = []
	s.finished.connect(func(won: bool) -> void: fine.append(won))
	_fino_a(s, func() -> bool: return s.phase == Sim.Phase.CLEAR)
	_regola(s.sortie.state == Sortie.State.WON and s.progress() >= 1.0, "Chi deve arrivare in fondo vince alla fine della strada", snappedf(s.progress(), 0.01))
	# scorta e difesa
	for kind: Sorties.Goal in [Sorties.Goal.ESCORT, Sorties.Goal.DEFEND]:
		var id := _primo(kind)
		s = _sim(id)
		_fino_a(s, func() -> bool: return s.mission.state == Mission.State.RUNNING)
		_regola(s.mission.allies.size() >= s.sortie.goal.tasks[0].amount and s.phase == Sim.Phase.RUN, "Volo %d: arrivano gli alleati da salvare" % id, s.mission.allies.size())
		var t := _fino_a(s, func() -> bool:
			for a in s.mission.allies:
				a.hp = 9.0
			return s.phase == Sim.Phase.CLEAR)
		_regola(s.sortie.state == Sortie.State.WON and t > 15.0 and t < 70.0, "Salvi tutti, è vinto", snappedf(t, 0.1))
		s = _sim(id)
		_fino_a(s, func() -> bool: return s.mission.state == Mission.State.RUNNING)
		for i in s.mission.allies.size() - s.sortie.goal.tasks[0].amount + 1:
			s.mission.allies[i].dead = true
		s.step(DT)
		_regola(s.sortie.state == Sortie.State.LOST, "Se ne restano troppo pochi è perso subito", s.sortie.missing())
	# il posto con due boss di fila
	for id in range(1, Sorties.COUNT + 1):
		if Sorties.card(id).boss_after != &"":
			s = _sim(id)
			_fino_a(s, func() -> bool: return s.boss != null and s.boss.phase == Boss.Phase.FIGHT)
			BossFight.kill(s, s.boss)
			_fino_a(s, func() -> bool: return s.boss == null)
			_regola(s.sortie.state == Sortie.State.FLYING and s.second_boss, "Volo %d: caduto il primo boss arriva il secondo" % id, s.boss_title())
			break
	# mezzo boss
	for id in range(1, Sorties.COUNT + 1):
		if Sorties.card(id).boss_share < 1.0 and Sorties.card(id).boss_after == &"":
			s = _sim(id)
			_fino_a(s, func() -> bool: return s.boss != null)
			_regola(s.boss.max_hp < s.boss_brain.health * 250.0 * 0.8, "Volo %d: un boss che ritorna ha meno vita" % id, s.boss.max_hp)
			break


## Le regole speciali: ci si sente fortissimi dal decollo.
func _speciali() -> void:
	var viste: Dictionary[StringName, bool] = {}
	for id in range(1, Sorties.COUNT + 1):
		var regola: StringName = Sorties.goal(id).rule
		if regola == &"" or viste.has(regola):
			continue
		viste[regola] = true
		var s := _sim(id)
		match regola:
			&"guns":
				_fino_a(s, func() -> bool: return s.progress() > 0.7)
				_regola(s.gun_level() >= K.MAX_GUN, "Volo %d: cannoni al massimo per tutto il volo" % id, s.gun_level())
			&"bombs":
				_regola(s.bombs == Sortie.LOAD_BOMBS, "Volo %d: carico di bombe" % id, s.bombs)
			&"missiles":
				_regola(s.missile_stock == Sortie.LOAD_MISSILES, "Volo %d: carico di missili" % id, s.missile_stock)
	_regola(viste.size() == 3, "Ci sono tutte e tre le regole speciali", viste.keys())
	var s := _sim(range(1, Sorties.COUNT + 1).filter(func(id: int) -> bool: return Sorties.goal(id).rule == &"bombs")[0])
	s.sortie.win(s)
	var punti := s.stage_points()
	_fino_a(s, func() -> bool: return s.bombs == 0, 20.0)
	_regola(s.stage_points() == punti, "Le bombe regalate non diventano punti: servono per essere usate", s.stage_points() - punti)


func _abbattuto() -> void:
	var s := _sim(2)
	var fine: Array[bool] = []
	s.finished.connect(func(won: bool) -> void: fine.append(won))
	s.lose()
	for i in 240:
		s.step(DT)
	_regola(fine == [false] and s.sortie.state != Sortie.State.WON, "Chi cade perde la sortita, una volta sola", fine)


func _boss() -> void:
	var s := _sim(10)
	var fine: Array[bool] = []
	s.finished.connect(func(won: bool) -> void: fine.append(won))
	_regola(s.gun_level() >= Sim.BOSS_RETRY_GUN, "Contro il boss si decolla già armati", s.gun_level())
	var t := _fino_a(s, func() -> bool: return s.boss != null)
	_regola(t > 0.0 and t < 40.0, "Il boss arriva presto", snappedf(t, 0.1))
	_fino_a(s, func() -> bool: return s.boss.phase == Boss.Phase.FIGHT)
	BossFight.kill(s, s.boss)
	_fino_a(s, func() -> bool: return not fine.is_empty())
	_regola(fine == [true] and s.sortie.left() == 0, "Caduto il boss la sortita è vinta", fine)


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
	f.store_string('{"version": 2, "stage_reached": 3, "sortie_stars": {"1": 9, "2": "x", "999": 3, "3": -2}, "sortie_best": 7}')
	f.close()
	p.load_from(SAVE)
	_regola(p.sortie_stars.get(1, 0) == 3 and p.sortie_total() == 3 and p.sortie_best.is_empty() and p.stage_reached == 3, "Un salvataggio rovinato si aggiusta", p.sortie_stars)
	for id in range(1, Sorties.COUNT + 1):
		p.record_sortie(id, 1, 10)
	_regola(p.next_sortie() == Sorties.last(), "Finite tutte, si resta sull'ultima", p.next_sortie())


## Finché il gioco è in prova è tutto aperto, senza accendere niente, e si salva come sempre; spento, tornano i lucchetti.
## Il giorno che Davide lo dice pubblicabile si cambiano insieme project.godot e la prima riga qui sotto.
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
	p.record_sortie(5, 3, 5000)
	p.load_from(SAVE)
	_regola(p.sortie_stars.get(5, 0) == 3 and p.total_coins == 50, "I progressi si salvano lo stesso", [p.sortie_stars, p.total_coins])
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
	g.start_sortie(12)
	await process_frame
	var s: Sim = g.sim
	_regola(s.stage.number == 2 and s.sortie.id == 12 and s.mission == null, "Il volo 12 si fa a Port Moresby", s.stage.place())
	s.coin_count = 12
	s.points = 4000
	s.sortie.win(s)
	_fino_a(s, func() -> bool: return not esiti.is_empty(), 20.0)
	var r: Dictionary = esiti[0]
	_regola(r.won and r.sortie == 12 and r.stars >= 1 and r.short != "" and not r.close, "Il risultato dice volo, stelle e quanto mancava", r)
	_regola(p.sortie_stars.get(12, 0) == r.stars and r.new_stars == r.stars, "Le stelle sono salvate", p.sortie_stars)
	_regola(p.total_coins == s.coin_count, "Le monete vanno nel borsellino", p.total_coins)
	_regola(p.stage_reached == 1 and p.stage_best.is_empty() and p.top_runs.is_empty() and p.best_score == 0 and p.checkpoint.is_empty(),
			"Campagna, primati e punto di ripresa restano com'erano", [p.stage_reached, p.stage_best, p.top_runs, p.checkpoint])
	g.retry_stage()
	await process_frame
	_regola(g.sim != s and g.sim.sortie != null and g.sim.sortie.id == 12 and g.sim.coin_count == 0, "«Rifai» ricomincia la stessa sortita", g.sim.sortie.id)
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
