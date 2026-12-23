extends SceneTree
## La taratura dei voli della campagna lunga. La lancia `tools/tara_voli.py`, che raccoglie le righe e scrive `sortie_tuning.gd`.
## godot --headless --path . --script res://tests/collaudo/tara_voli.gd -- fase=tratti|conta|prova partite=12 voli=1,2,3
##   tratti   per ogni posto assegna a ogni volo il pezzo di mappa che gli serve: strade per i camion, mare per le navi
##   conta    fa volare i voli senza limite e dice quanto si riesce a fare: da lì vengono le quantità
##   prova    fa volare i voli come sono: quanti ne vince un principiante e un giocatore medio, quanto durano, quanti punti

const Umano := preload("res://tests/collaudo/pilota_umano.gd")
const DT := 1.0 / 60.0
const PASSO := 32.0
const SENZA_FINE := 100000
const MAI := [Sorties.Goal.BOSS, Sorties.Goal.END, Sorties.Goal.ESCORT, Sorties.Goal.DEFEND, Sorties.Goal.PRISONERS]
const NAVI: Array[StringName] = [&"gunboat", &"torpedo_boat", &"destroyer", &"submarine"]
const AZIONI_MARE: Array[String] = ["naval", "flotilla", "fleet", "subs"]
const AZIONI_TERRA: Array[String] = ["ground", "flak", "column", "convoy", "train", "mix"]

var _opt := {"fase": "prova", "partite": "8", "voli": ""}


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		_opt[a.get_slice("=", 0)] = a.get_slice("=", 1)
	_vai.call_deferred()


func _vai() -> void:
	var voli: Array = Array(_opt.voli.split(",", false)).map(func(v: String) -> int: return int(v))
	if voli.is_empty():
		voli = range(1, Sorties.COUNT + 1)
	if _opt.fase == "tratti":
		for posto: int in Sorties.PLACES:
			if Sorties.of_place(posto)[0] in voli:
				_tratti(posto)
	else:
		for id: int in voli:
			for livello: StringName in [&"novizio", &"medio"]:
				_vola(id, livello)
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
	for t in Sorties.goal(id).tasks:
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

func _vola(id: int, livello: StringName) -> void:
	var conta: bool = _opt.fase == "conta"
	var voci := {"id": id, "livello": livello, "vinti": 0, "caduti": 0, "secondi": [], "punti": [], "fatti": [], "chiesti": []}
	for i in int(_opt.partite):
		var s := Sim.new(Campaign.pilot(&"vega"))
		s.terrain_factory = SceneryTerrain.for_stage
		s.start_sortie(id)
		s.rng.seed = 100 + i
		if i == 0:
			voci.chiesti = s.sortie.goal.tasks.map(func(t: Sorties.Task) -> int: return t.amount)
		if conta:
			for t in s.sortie.goal.tasks:
				if t.kind not in MAI:
					t.amount = SENZA_FINE
		var u := Umano.new(livello, 100 + i)
		var fine := {"stop": false}
		s.finished.connect(func(_w: bool) -> void: fine.stop = true)
		var t := 0.0
		var in_volo := 0.0
		var salvi := 0
		while not fine.stop and t < 300.0:
			if s.playing:
				u.muovi(s, DT)
			if s.mission != null and s.mission.state != Mission.State.WAITING:
				salvi = s.mission.saved()
			s.step(DT)
			t += DT
			if s.phase != Sim.Phase.CLEAR:
				in_volo = t
			elif conta:
				break
		voci.fatti.append(s.sortie.goal.tasks.map(func(k: Sorties.Task) -> int: return salvi if s.mission != null else k.done))
		voci.caduti += 1 if s.player.dead else 0
		if s.sortie.state == Sortie.State.WON:
			voci.vinti += 1
			voci.secondi.append(snappedf(in_volo, 0.1))
			voci.punti.append(roundi(s.sortie.worth(s)))
	print("TARA ", JSON.stringify(voci))
