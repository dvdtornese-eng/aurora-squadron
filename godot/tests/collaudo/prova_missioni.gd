extends SceneTree
## Missioni di scorta e difesa: una riga «BENE» o «DIFETTO» per regola, uscita 1 se ne resta almeno una.
## godot --headless --path . --script res://tests/collaudo/prova_missioni.gd [-- misura=5]
##   misura=<quadro> stampa soltanto quanti alleati salva lì ogni giocatore simulato, per regolare le ondate

const Umano := preload("res://tests/collaudo/pilota_umano.gd")
const FILE := "user://collaudo_missioni.json"
const DT := 1.0 / 60.0
const QUADRI: Array[int] = [5, 7, 10, 11]
## Secondi di missione: abbastanza per viverla, non tanto da stancare.
const DURATA := Vector2(28.0, 60.0)

var _difetti := 0
var _prove := 0


func _initialize() -> void:
	_vai.call_deferred()


func _vai() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("misura="):
			_misura(int(a.trim_prefix("misura=")))
			quit()
			return
	_copioni()
	for n in QUADRI:
		_percorso(n)
		_senza_difesa(n)
		_con_difesa(n)
	_siluro_abbattuto()
	_bomba_del_giocatore()
	_alleato_perso()
	_premio()
	_rifornimento()
	_salto()
	_ripetibile()
	_profilo()
	_regola(_prove > 70, "La prova è arrivata in fondo", "%d regole" % _prove)
	print("%s: %d difetti su %d regole" % ["ERRORI" if _difetti else "TUTTO BENE", _difetti, _prove])
	quit(1 if _difetti else 0)


func _regola(vera: bool, testo: String, visto: Variant) -> void:
	_prove += 1
	_difetti += 0 if vera else 1
	print("%s  %s  [%s]" % ["BENE   " if vera else "DIFETTO", testo, visto])


func _sim(quadro: int, seme := 5, alto := K.H) -> Sim:
	var s := Sim.new(Campaign.pilot(&"vega"))
	s.rng.seed = seme
	s.field_h = alto
	s.terrain_factory = SceneryTerrain.for_stage
	s.start(quadro)
	return s


## Porta la partita a un passo dall'inizio della missione, saltando ciò che viene prima.
func _alla_missione(s: Sim) -> void:
	s.scroll = s.mission.data.start - 1.0
	while s.next_cue < s.script_cues.size() and s.script_cues[s.next_cue].at < s.progress():
		s.next_cue += 1
	while s.mission.state == Mission.State.WAITING:
		s.step(DT)


## Vola la missione fino all'esito. `guida` muove l'aereo; il giocatore non muore mai.
func _vola(s: Sim, guida: Callable, spara := true) -> float:
	_alla_missione(s)
	var t := 0.0
	while s.mission.state == Mission.State.RUNNING and t < 200.0:
		if not spara:
			s.gun_cd = 9.0
			s.auto_missile_cd = 9.0
		s.lives = s.max_lives
		guida.call(s)
		s.step(DT)
		t += DT
	return t


## Un giocatore simulato gioca dal decollo fino all'esito della missione: ci arriva con l'arma che si è guadagnato.
func _gioca(n: int, livello: StringName, seme: int) -> Sim:
	var s := _sim(n, seme)
	var u := Umano.new(livello, seme)
	while s.mission.state != Mission.State.OVER and s.time < 400.0:
		s.lives = s.max_lives
		u.muovi(s, DT)
		s.step(DT)
	return s


func _fermo(s: Sim) -> void:
	s.input_target = Vector2(8.0, s.field_h - 40.0)
	s.inv = 1.0


# ================= copione =================

func _copioni() -> void:
	var con: Array[int] = []
	for n in range(1, Campaign.STAGE_COUNT + 1):
		var st := Campaign.stage(n)
		if st.mission == null:
			_regola(not "mission" in st.screenplay.split(" "), "Quadro %d: niente missione, niente parola «mission» nel copione" % n, st.screenplay.left(20))
			continue
		con.append(n)
		var m := st.mission
		var da := m.start / Campaign.stage_length(n)
		var a := (m.start + m.length) / Campaign.stage_length(n)
		var cues := Screenplay.build(st)
		var estranee := cues.filter(func(c: Screenplay.Cue) -> bool: return c.at > da and c.at < a and c.beat != &"mission")
		var assalti := cues.filter(func(c: Screenplay.Cue) -> bool: return c.action == &"raid")
		_regola(da > Screenplay.START and a < 0.9, "Quadro %d: la missione sta tra l'inizio e il boss" % n, "%.2f-%.2f" % [da, a])
		_regola(estranee.is_empty(), "Quadro %d: durante la missione arriva solo ciò che le serve" % n, "%d comparse estranee" % estranee.size())
		_regola(assalti.size() >= 4 and assalti.all(func(c: Screenplay.Cue) -> bool: return c.at > da and c.at < a),
				"Quadro %d: gli assalti cadono dentro la missione" % n, "%d assalti" % assalti.size())
	_regola(con == QUADRI, "I primi quattro quadri restano senza missioni; poi scorta, difesa, difesa e scorta", con)


# ================= volo =================

## Le navi stanno sempre in acqua e in vista; gli edifici sempre all'asciutto e dentro il campo.
func _percorso(n: int) -> void:
	for alto: float in [K.H, K.MAX_FIELD_H]:
		var s := _sim(n, 5, alto)
		var scorta := s.stage.mission.kind == MissionData.Kind.ESCORT
		var fuori := [0]
		var vicini := [INF]
		var in_vista := [0, 0]
		var guida := func(_s: Sim) -> void:
			_fermo(s)
			for e in s.air:
				e.payload = 0      # nessuno perde pezzi: si guarda solo la rotta
			for i in s.mission.allies.size():
				var a := s.mission.allies[i]
				if a.y > 0.0 and a.y < s.field_h:
					in_vista[0] += 1
					for o: float in ([-40.0, 0.0, 40.0] if scorta else [0.0]):
						var p := Vector2(a.x, a.wy) + Vector2(cos(a.dir), -sin(a.dir)) * o
						if s.terrain.is_water(p.x, p.y) != scorta or a.x < 16.0 or a.x > K.W - 16.0:
							fuori[0] += 1
				in_vista[1] += 1
				for j in i:
					var b := s.mission.allies[j]
					vicini[0] = minf(vicini[0], Vector2(a.x, a.y).distance_to(Vector2(b.x, b.y)))
		var t := _vola(s, guida, false)
		_regola(fuori[0] == 0, "Quadro %d, campo alto %d: %s" % [n, alto, "le navi restano in acqua" if scorta else "gli edifici stanno a terra"], "%d volte fuori posto" % fuori[0])
		_regola(vicini[0] > (95.0 if scorta else 40.0), "Quadro %d, campo alto %d: gli alleati non si toccano" % [n, alto], "%.0f unità" % vicini[0])
		_regola(in_vista[0] > in_vista[1] * 0.5, "Quadro %d, campo alto %d: gli alleati sono quasi sempre in vista" % [n, alto], "%d%%" % (100 * in_vista[0] / in_vista[1]))
		_regola(t > DURATA.x and t < DURATA.y, "Quadro %d, campo alto %d: la missione dura il giusto" % [n, alto], "%.0f s" % t)


## Senza nessuno che spara si perdono alleati, ma il quadro continua fino al boss.
func _senza_difesa(n: int) -> void:
	var s := _sim(n)
	var punti := s.points
	_vola(s, _fermo, false)
	var m := s.mission
	_regola(m.saved() < m.allies.size() / 2.0, "Quadro %d: chi non difende perde più di metà degli alleati" % n, "%d di %d salvi" % [m.saved(), m.allies.size()])
	if m.saved() == 0:
		_regola(s.points == punti, "Quadro %d: a mani vuote niente premio" % n, s.points - punti)
	s.scroll = s.stage_length * 0.995
	for i in 60 * 4:
		_fermo(s)
		s.lives = s.max_lives
		s.step(DT)
	_regola(s.phase == Sim.Phase.WARN or s.phase == Sim.Phase.BOSS, "Quadro %d: persa la missione, il boss arriva lo stesso" % n, "fase %d" % s.phase)


## Un giocatore medio ne salva più di metà: l'attacco si può fermare.
func _con_difesa(n: int) -> void:
	var salvi := 0
	var tutti := 0
	var premio := 0
	for seme in 8:      # con quattro partite sole il caso conta più del copione
		var m := _gioca(n, &"medio", seme + 1).mission
		salvi += m.saved()
		tutti += m.allies.size()
		premio += m.reward
	_regola(salvi > tutti * 0.5, "Quadro %d: un giocatore medio salva più di metà degli alleati" % n, "%d di %d" % [salvi, tutti])
	_regola(premio > 0, "Quadro %d: gli alleati salvati danno punti" % n, premio)


# ================= regole =================

func _con_siluro() -> Sim:
	var s := _sim(5)
	_alla_missione(s)
	for i in 60 * 10:
		_fermo(s)
		s.gun_cd = 9.0
		for e in s.air:
			e.payload = 0
		s.step(DT)
	s.air.clear()
	Mission.launch_torpedo(s, s.mission.allies[0].x, s.mission.allies[0].y - 160.0, s.mission.allies[0])
	return s


func _siluri(s: Sim) -> int:
	return s.ground.filter(func(e: Enemy) -> bool: return e.id == &"torpedo" and not e.dead and not e.gone).size()


func _siluro_abbattuto() -> void:
	var s := _con_siluro()
	var a := s.mission.allies[0]
	var e: Enemy = s.ground.filter(func(x: Enemy) -> bool: return x.id == &"torpedo")[0]
	Combat.hit_enemy(s, e, 1.0)
	for i in 60 * 5:
		_fermo(s)
		s.gun_cd = 9.0
		for r in s.air:
			r.payload = 0
		s.step(DT)
	_regola(a.hp == a.max_hp, "Un siluro colpito non arriva alla nave", "vita %d di %d" % [a.hp, a.max_hp])
	var t := _con_siluro()
	var b := t.mission.allies[0]
	for i in 60 * 5:
		_fermo(t)
		t.gun_cd = 9.0
		for r in t.air:
			r.payload = 0
		t.step(DT)
	_regola(b.hp == b.max_hp - 1.0 and _siluri(t) == 0, "Un siluro lasciato passare toglie un punto alla nave e sparisce", "vita %d di %d" % [b.hp, b.max_hp])


func _bomba_del_giocatore() -> void:
	var s := _con_siluro()
	var a := s.mission.allies[0]
	Mission.drop_bomb(s, a.x, a.y - 60.0, a)
	s.bombs = 1
	s.use_bomb()
	s.step(DT)
	_regola(_siluri(s) == 0 and s.mission.falling.is_empty(), "La bomba del giocatore ferma siluri e bombe in arrivo", "%d siluri, %d bombe" % [_siluri(s), s.mission.falling.size()])


func _alleato_perso() -> void:
	var s := _con_siluro()
	var a := s.mission.allies[0]
	var persi := [0]
	s.ally_lost.connect(func(_a: Ally) -> void: persi[0] += 1)
	for i in 5:
		s.mission.hit(s, a, Vector2(a.x, a.y))
	_regola(a.dead and persi[0] == 1 and s.mission.saved() == s.mission.allies.size() - 1, "Un alleato si perde una volta sola", "avvisi %d" % persi[0])
	for b in s.mission.allies:
		for i in 5:
			s.mission.hit(s, b, Vector2(b.x, b.y))
	s.step(DT)
	_regola(s.mission.state == Mission.State.OVER, "Persi tutti, la missione finisce subito e il quadro riparte", s.mission.state)


## Il premio segue la difficoltà come ogni altro punto, e la scritta dice quello vero.
func _premio() -> void:
	var visti: Array[int] = []
	for modo: StringName in Difficulty.IDS:
		var s := Sim.new(Campaign.pilot(&"vega"))
		s.set_mode(Difficulty.of(modo))
		s.terrain_factory = SceneryTerrain.for_stage
		s.start(5)
		_alla_missione(s)
		var prima := s.points
		s.mission._finish(s)
		_regola(s.points - prima == s.mission.reward, "Il premio scritto è quello dato («%s»)" % modo, "%d, %d" % [s.points - prima, s.mission.reward])
		visti.append(s.mission.reward)
	_regola(visti[0] * 2 == visti[1] and visti[2] * 2 == visti[1] * 3, "Il premio segue la difficoltà: metà, intero, una volta e mezza", visti)


## Durante la missione i missili si consumano: chi salva qualcuno ne riceve altri all'allarme del boss, chi perde tutti no.
func _rifornimento() -> void:
	for persi: bool in [false, true]:
		var s := _sim(7)
		_alla_missione(s)
		if persi:
			for a in s.mission.allies:
				a.dead = true
		s.mission._finish(s)
		s.pickups.clear()
		s._meet_boss()
		var casse := s.pickups.filter(func(p: Pickup) -> bool: return p.kind == &"msl").size()
		_regola(casse == (0 if persi else 1), "All'allarme %s" % ("chi ha perso tutti non riceve missili" if persi else "gli alleati salvati mandano missili"), "%d casse" % casse)


## Chi riparte dal boss arriva con la strada già fatta: la missione non deve cominciare in ritardo.
func _salto() -> void:
	var s := _sim(5)
	s.scroll = s.stage_length * 0.99
	s.next_cue = s.script_cues.size()
	for i in 30:
		s.step(DT)
	_regola(s.mission.state == Mission.State.WAITING, "Ripartendo oltre la missione, la missione si salta", s.mission.state)


func _ripetibile() -> void:
	var impronte: Array[int] = []
	for giro in 2:
		var s := _sim(5, 9)
		var u := Umano.new(&"medio", 9)
		_vola(s, func(x: Sim) -> void: u.muovi(x, DT))
		impronte.append(hash([s.score, s.kills, s.scroll, s.mission.saved(), s.player.x]))
	_regola(impronte[0] == impronte[1], "Stesso seme e stessi comandi, stessa missione", impronte)


func _profilo() -> void:
	var p := root.get_node("Profile")
	for fine: String in ["", ".bak", ".tmp"]:
		DirAccess.remove_absolute(FILE + fine)
	p.load_from(FILE)
	p.record_mission(5, 2)
	p.record_mission(5, 1)
	p.load_from(FILE)
	_regola(p.mission_best.get(5, 0) == 2, "Il primato della missione resta salvato e non peggiora", p.mission_best)
	for fine: String in ["", ".bak", ".tmp"]:
		DirAccess.remove_absolute(FILE + fine)


# ================= misura =================

func _misura(n: int) -> void:
	const PARTITE := 8
	for livello: StringName in [&"novizio", &"medio", &"esperto"]:
		var salvi: Array[int] = []
		var tutti := 0
		for seme in PARTITE:
			var m := _gioca(n, livello, seme + 1).mission
			tutti = m.allies.size()
			salvi.append(m.saved())
		var somma: int = salvi.reduce(func(a: int, b: int) -> int: return a + b)
		print("quadro %d | %s | salvi in media %.1f di %d | partita per partita %s" % [n, livello, somma / float(PARTITE), tutti, salvi])
