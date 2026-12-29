extends SceneTree
## Le misure della campagna. Le lancia `tools/tara_voli.py`, che raccoglie le righe.
## godot --headless --path . --script res://tests/collaudo/tara_voli.gd -- fase=tratti|misura|campagna partite=8 voli=11,12 livelli=novizio,medio,esperto
##   tratti     per ogni posto assegna a ogni quadro il pezzo di mappa che gli serve: strade per i camion, mare per le navi
##   misura     fa volare ogni quadro com'è disegnato, senza il passo di chi gioca: quanti se ne vincono, colpi presi, ordini finiti
##   nudo=1     senza potenziamenti e poteri comprati; pieno=1 con tutto al massimo
##   modo=ace   su un'altra difficoltà; aereo=marco con un altro aereo
##   campagna   fa volare la campagna intera, uno dopo l'altro, con `Pacer` che impara. Qui `partite` sono campagne

const Umano := preload("res://tests/collaudo/pilota_umano.gd")
const DT := 1.0 / 60.0
const PASSO := 32.0
const PROVE := 6      ## in una campagna, dopo tante sconfitte di fila si passa oltre
const NAVI: Array[StringName] = [&"gunboat", &"torpedo_boat", &"destroyer", &"submarine"]
const AZIONI_MARE: Array[String] = ["naval", "flotilla", "fleet", "subs"]
const AZIONI_TERRA: Array[String] = ["ground", "flak", "column", "convoy", "train", "mix"]

var _opt := {"fase": "misura", "partite": "8", "voli": "", "livelli": "novizio,medio,esperto", "seme": "100", "passo": "0", "nudo": "", "modo": "normal", "pieno": "", "aereo": "vega"}


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		_opt[a.get_slice("=", 0)] = a.get_slice("=", 1)
	_vai.call_deferred()


func _vai() -> void:
	var voli: Array = Array(_opt.voli.split(",", false)).map(func(v: String) -> int: return int(v))
	if voli.is_empty():
		voli = Sorties.ORDER
	if _opt.has("prova"):      # per scegliere le costanti di `Pacer`: HEAT, HIDE, CROWD, AID, RUSH e STAR, dal primo grado all'undicesimo
		var v: PackedFloat64Array = _opt.prova.split_floats(",")
		Pacer.HEAT = Vector2(v[0], v[1])
		Pacer.HIDE = Vector2(v[2], v[3])
		Pacer.CROWD = Vector2(v[4], v[5])
		Pacer.AID = Vector2(v[6], v[7])
		Pacer.RUSH = Vector2(v[8], v[9])
		Pacer.STAR = Vector2(v[10], v[11])
	match _opt.fase:
		"tratti":
			for posto: int in Sorties.PLACES:
				if Sorties.of_place(posto)[0] in voli:
					_tratti(posto)
		"misura":
			for id: int in voli:
				for livello: String in _opt.livelli.split(","):
					for i in int(_opt.partite):
						_racconta(id, StringName(livello), _vola(id, StringName(livello), int(_opt.seme) + i, float(_opt.passo)), {})
		"campagna":
			for livello: String in _opt.livelli.split(","):
				for i in int(_opt.partite):
					_campagna(StringName(livello), int(_opt.seme) + i)
	quit()


# ================= tratti di mappa =================

func _tratti(posto: int) -> void:
	var mappa := SceneryMap.open(Campaign.stage(posto).scenery_id())
	var suolo := SceneryTerrain.new(mappa)
	var giro: float = mappa.length * (2.0 if mappa.sewn else SceneryMap.LOOP_SHIFTS.size())
	var righe := int(giro / PASSO)
	var strada := PackedFloat32Array()
	var terra := PackedFloat32Array()
	var mare := PackedFloat32Array()
	var canale := PackedFloat32Array()
	for r in righe:
		var wy := r * PASSO
		var x := suolo.road_x(wy)
		strada.append(1.0 if not is_nan(x) and x > 14.0 and x < K.W - 14.0 and suolo.type_at(x, wy) > TerrainMap.Ground.SHALLOW else 0.0)
		var asciutti := 0
		var bagnati := 0
		for i in 10:
			var px := 30.0 + i * 33.0
			asciutti += 1 if suolo.room_for_vehicle(px, wy) else 0
			bagnati += 1 if suolo.open_water(px, wy, 16.0) else 0
		terra.append(asciutti / 10.0)
		mare.append(bagnati / 10.0)
		canale.append(1.0 if bagnati >= 2 else 0.0)
	# prima chi ha più esigenze
	var voli := Sorties.of_place(posto)
	var pesi := {}
	for id: int in voli:
		pesi[id] = _esigenze(id)
	voli.sort_custom(func(a: int, b: int) -> bool: return pesi[a].forza > pesi[b].forza)
	var presi: Array[float] = []
	var distanza: float = giro / 20.0
	for id: int in voli:
		var lungo := Sorties.card(id).length()
		var meglio := -INF
		var dove := 0.0
		var n := int(giro / 256.0)
		for k in n:
			var da := fposmod((k + id * 7) * 256.0, giro)      # a parità di terreno i voli cominciano in posti sparsi
			if presi.any(func(p: float) -> bool: return minf(absf(p - da), giro - absf(p - da)) < distanza):
				continue
			var voto := 0.0
			var conta := 0
			for r in range(int((da + 560.0) / PASSO), int((da + 640.0 + lungo) / PASSO), 2):
				var i := r % righe
				var e: Dictionary = pesi[id]
				# oltre un quinto di terreno buono i mezzi trovano sempre posto
				voto += e.strada * strada[i] + e.terra * minf(1.0, terra[i] * 4.0) + e.mare * minf(1.0, mare[i] * 3.0) + e.canale * canale[i]
				conta += 1
			voto /= conta
			if pesi[id].difesa:
				var c := Sorties.card(id)
				c.mission.start += da - c.start
				voto += Mission.new(c.mission, suolo).data.sites.size() * 0.4
			if voto > meglio + 0.0001:
				meglio = voto
				dove = da
		presi.append(dove)
		print("TARA ", JSON.stringify({"id": id, "start": dove, "voto": snappedf(meglio / maxf(0.01, pesi[id].forza), 0.01), "forza": pesi[id].forza}))


## Quanto conta ogni tipo di terreno per un volo: molto per l'obiettivo, un po' per quello che c'è nel copione.
func _esigenze(id: int) -> Dictionary:
	var c := Sorties.card(id)
	var e := {"strada": 0.0, "terra": 0.0, "mare": 0.0, "canale": 0.0, "difesa": false, "forza": 0.0}
	for t: Sorties.Task in Sorties.goal(id).orders + [Sorties.goal(id).main]:
		match t.kind:
			Sorties.Goal.ESCORT: e.canale += 4.0
			Sorties.Goal.DEFEND:
				e.terra += 1.0
				e.difesa = true
			Sorties.Goal.PRISONERS: e.terra += 0.5
			Sorties.Goal.DOWN: _chiede(e, t.what, c, 3.0)
	for parola in c.screenplay.split(" ", false):
		var a := parola.get_slice(":", 0)
		if a in AZIONI_MARE:
			e.mare += 0.3
		elif a in AZIONI_TERRA:
			e.terra += 0.2
			e.strada += 0.1
		elif a == "foe" or a == "debut":
			_chiede(e, StringName(parola.get_slice(":", 1)), c, 0.4)
	e.forza = e.strada + e.terra + e.mare + e.canale + (3.0 if e.difesa else 0.0)
	return e


func _chiede(e: Dictionary, chi: StringName, c: StageData, quanto: float) -> void:
	var parti := Roster.roles(chi)
	var parte: StringName = chi if parti.is_empty() else parti[0]
	if parte == &"truck":
		e.strada += quanto
	elif parte in NAVI or c.is_sea() and Screenplay.AT_SEA.has(parte):
		e.mare += quanto
	elif Screenplay.AT_SEA.has(parte):
		e.terra += quanto


# ================= voli =================

var _uso := {}       ## bombe, missili e mosse usate, secondi di stella e di scudo, bonus presi
var _asso := 0.0      ## vita rimasta all'asso quando se n'è andato, da 0 a 1


## Le monete raccolte vincendo i primi `voli` quadri: curva misurata il 26/12/2026 sul giocatore medio (docs/ARCHITETTURA.md, «Monete e potenziamenti»).
static func monete(voli: int) -> int:
	return roundi(290.0 * voli + 7.6 * voli * voli)


## Quello che ha montato chi arriva a un quadro giocando la campagna: i potenziamenti di un aereo solo che le monete raccolte fin lì hanno pagato, dal meno caro,
## e il grado del potere che l'esperienza ha pagato (docs/POTERI.md, «I prezzi»). Chi tarava senza, tarava un gioco che nessuno gioca.
static func attrezzato(n: int, chi: StringName = &"vega") -> PilotData:
	var borsa := monete(n - 1)
	var livelli := {}
	var grado := 1 + Pacer.RANK_AFTER.filter(func(da: int) -> bool: return n > da).size()
	while true:
		var scelta := &""
		for che: StringName in Upgrades.IDS:
			var costa := Upgrades.price(che, livelli.get(che, 0))
			if costa > 0 and livelli.get(che, 0) < grado and (scelta == &"" or costa < Upgrades.price(scelta, livelli.get(scelta, 0))):
				scelta = che
		if scelta == &"" or Upgrades.price(scelta, livelli.get(scelta, 0)) > borsa:
			break
		borsa -= Upgrades.price(scelta, livelli.get(scelta, 0))
		livelli[scelta] = livelli.get(scelta, 0) + 1
	var p := Upgrades.fitted(Campaign.pilot(chi), livelli)
	p.special_rank = grado
	return p


func _vola(id: int, livello: StringName, seme: int, passo: float) -> Sim:
	var chi := StringName(_opt.aereo)
	var s := Sim.new(Campaign.pilot(chi) if _opt.nudo != "" else _al_massimo(chi) if _opt.pieno != "" else attrezzato(Sorties.number(id), chi))
	s.set_mode(Difficulty.of(StringName(_opt.modo)))
	s.terrain_factory = SceneryTerrain.for_stage
	_uso = {"bombe": 0, "missili": 0, "mosse": 0, "stella": 0.0, "scudo": 0.0, "presi": {}}
	s.bomb_dropped.connect(func(_at: Vector2) -> void: _uso.bombe += 1)
	s.missiles_launched.connect(func() -> void: _uso.missili += 1)
	s.special_used.connect(func(_k: StringName, _t: String) -> void: _uso.mosse += 1)
	s.pickup_taken.connect(func(it: Pickup) -> void: _uso.presi[it.kind] = _uso.presi.get(it.kind, 0) + 1)
	s.pace = passo
	s.start_sortie(id)
	s.rng.seed = seme
	var u := Umano.new(livello, seme)
	_asso = 1.0
	s.ace_left.connect(func(e: Enemy, _down: bool) -> void: _asso = snappedf(maxf(0.0, e.hp / e.max_hp), 0.01))
	var fine := {"stop": false}
	s.finished.connect(func(_w: bool) -> void: fine.stop = true)
	var t := 0.0
	while not fine.stop and t < 480.0 and s.phase != Sim.Phase.CLEAR:
		if s.playing:
			u.muovi(s, DT)
		s.step(DT)
		_uso.stella += DT if s.special_t > 0.0 else 0.0
		_uso.scudo += DT if s.shield > 0.0 else 0.0
		t += DT
	return s


func _al_massimo(chi: StringName) -> PilotData:
	var tutti := {}
	for che: StringName in Upgrades.IDS:
		tutti[che] = Upgrades.MAX
	var p := Upgrades.fitted(Campaign.pilot(chi), tutti)
	p.special_rank = Powers.MAX
	return p


func _campagna(livello: StringName, seme: int) -> void:
	var sa := {}
	for n in range(1, Sorties.COUNT + 1):
		for prova in PROVE:
			var s := _vola(Sorties.at(n), livello, seme * 1000 + n * 10 + prova, sa.get("offset", 0.0))
			var vinto := s.sortie.state == Sortie.State.WON
			_racconta(Sorties.at(n), livello, s, {"seme": seme, "passo": snappedf(sa.get("offset", 0.0), 0.01), "prova": prova + 1})
			sa = Pacer.learn(sa, n, vinto, Pacer.read(vinto, s.hits, s.pilot.armor, s.progress()))
			if vinto:
				break


func _racconta(id: int, livello: StringName, s: Sim, altro: Dictionary) -> void:
	var r := {"id": id, "n": Sorties.number(id), "livello": livello, "vinto": s.sortie.state == Sortie.State.WON, "strada": snappedf(s.progress(), 0.01), "colpi": s.hits,
		"secondi": roundi(s.time), "tipo": s.sortie.goal.type, "boss": s.stage.has_boss(), "stelle": s.sortie.stars(s), "asso": _asso,
		"punti": s.score, "monete": s.coin_count, "voto": snappedf(Pacer.read(s.sortie.state == Sortie.State.WON, s.hits, s.pilot.armor, s.progress()), 0.001), "atteso": snappedf(Pacer.target(Sorties.number(id)), 0.001),
		"uso": _uso, "ordini": s.sortie.goal.orders.map(func(t: Sorties.Task) -> Array: return [t.noun(2), t.done, t.amount])}
	r.merge(altro)
	print("TARA ", JSON.stringify(r))
