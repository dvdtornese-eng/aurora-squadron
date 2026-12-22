extends SceneTree
## Misura della difficoltà con un giocatore simulato imperfetto (pilota_umano.gd), sul terreno vero e senza schermo.
## godot --headless --path . --script res://tests/collaudo/prova_difficolta.gd -- pilota=vega quadro=3 livello=medio partite=4
##   immortale=1 rimette le vite a ogni ferita: si contano tutte le ferite del quadro e del boss, senza fermarsi alla sconfitta
##   campagna=1  gioca dal quadro 1 all'11 e, quando perde, riprende dal boss se ci era arrivato, altrimenti dal quadro
##   difficolta=easy|normal|ace   dal_boss=1 comincia dall'allarme del boss, come chi ci ritenta
##   potenziamenti=guns:1,shield:2 vola con quello che si compra nell'hangar (vedi Upgrades); senza, è l'aereo di partenza
## Stampa una riga JSON per ogni quadro giocato, preceduta da «DATI ».

const Umano := preload("res://tests/collaudo/pilota_umano.gd")
const MAX_TENTATIVI := 12

var _opt := {"pilota": "vega", "quadro": "1", "livello": "medio", "partite": "3", "campagna": "0", "seme": "1", "campo": "640", "immortale": "0",
	"difficolta": "normal", "dal_boss": "0", "potenziamenti": ""}
var _d := {}


func _init() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=")
		_opt[kv[0]] = kv[1]
	for i in int(_opt.partite):
		var seme := int(_opt.seme) + i
		if _opt.campagna == "1":
			_campagna(seme)
		else:
			_quadro(seme, int(_opt.quadro), {"boss": {}} if _opt.dal_boss == "1" else {}, false)
	quit()


func _campagna(seme: int) -> void:
	var ck := {}
	var n := 1
	var tentativi := 0
	while n <= Campaign.STAGE_COUNT:
		tentativi += 1
		var esito := _quadro(seme * 100 + n * 13 + tentativi, n, ck, true, tentativi)
		if esito.is_empty():
			break
		n = esito.stage
		ck = esito.ck
		if esito.avanti:
			tentativi = 0
		elif tentativi >= MAX_TENTATIVI:
			print("FERMO ", _opt.pilota, " ", _opt.livello, " quadro ", n)
			break
		if esito.vinto:
			print("VINTO ", _opt.pilota, " ", _opt.livello)
			break


## Gioca da un quadro in avanti finché muore (o finisce il solo quadro chiesto).
func _quadro(seme: int, da: int, ck: Dictionary, avanti: bool, tentativo := 1) -> Dictionary:
	var comprati := {}
	for voce: String in _opt.potenziamenti.split(",", false):
		comprati[StringName(voce.get_slice(":", 0))] = int(voce.get_slice(":", 1))
	var s := Sim.new(Upgrades.fitted(Campaign.pilot(StringName(_opt.pilota)), comprati))
	s.set_mode(Difficulty.of(StringName(_opt.difficolta)))
	s.field_h = float(_opt.campo)
	s.rng.seed = seme
	s.terrain_factory = func(stage: StageData) -> TerrainMap: return SceneryTerrain.new(SceneryMap.open(stage.scenery_id()))
	var u := Umano.new(StringName(_opt.livello), seme)
	var fine := {"stop": false, "vinto": false, "morto": false}
	s.player_hurt.connect(func() -> void: _colpo(s))
	s.player_destroyed.connect(func() -> void: _colpo(s); fine.morto = true)
	s.shield_broken.connect(func() -> void: _d.scudi += 1)
	s.boss_arrived.connect(func(_b: Boss) -> void: _d.t_boss = s.time)
	s.boss_dying.connect(func(_b: Boss) -> void: _d.durata_boss = s.time - _d.t_boss)
	s.pickup_taken.connect(func(it: Pickup) -> void: _d.presi[it.kind] = _d.presi.get(it.kind, 0) + 1)
	s.bomb_dropped.connect(func(_a: Vector2) -> void: _d.bombe += 1)
	s.enemy_added.connect(func(_e: Enemy) -> void: _d.comparsi += 1)
	s.enemy_destroyed.connect(func(_e: Enemy) -> void: _d.abbattuti += 1)
	s.finished.connect(func(w: bool) -> void: fine.stop = true; fine.vinto = w)
	var superati := [0]
	s.stage_cleared.connect(func(_n: int) -> void: superati[0] += 1; _d.superato = true)
	_nuovo(s, da, tentativo)
	s.start(da, ck)
	_d.vite0 = s.lives
	var quadro := da
	while not fine.stop:
		if s.level != quadro:
			_stampa(s)
			quadro = s.level
			_nuovo(s, quadro, 1)
			_d.vite0 = s.lives
		if s.playing:
			u.muovi(s, 1.0 / 60.0)
		if _opt.immortale == "1":
			s.lives = s.max_lives
		s.step(1.0 / 60.0)
		_d.t += 1.0 / 60.0
		if s.phase == Sim.Phase.RUN:
			_d.t_corsa += 1.0 / 60.0
		_d.arma += s.gun_level() / 60.0
		_d.colpi_max = maxi(_d.colpi_max, s.enemy_shots.size())
		if not avanti and superati[0] > 0 and s.phase_t > 4.0:
			break
		if _d.t > 1500.0:
			_d.blocco = true
			break
	_stampa(s)
	return {"stage": quadro, "ck": s.checkpoint, "avanti": quadro > da, "vinto": fine.vinto}


func _nuovo(s: Sim, n: int, tentativo: int) -> void:
	_d = {"pilota": _opt.pilota, "livello": _opt.livello, "quadro": n, "tentativo": tentativo, "t": 0.0, "t_corsa": 0.0, "arma": 0.0, "colpi_max": 0,
		"ferite": [], "scudi": 0, "t_boss": -1.0, "durata_boss": -1.0, "presi": {}, "bombe": 0, "comparsi": 0, "abbattuti": 0,
		"superato": false, "blocco": false, "vite0": s.lives, "monete0": s.coin_count}


func _stampa(s: Sim) -> void:
	_d.arma = snappedf(_d.arma / maxf(_d.t, 0.1), 0.01)
	_d.t_corsa = snappedf(_d.t_corsa, 0.1)
	_d.t = snappedf(_d.t, 0.1)
	_d.durata_boss = snappedf(_d.durata_boss, 0.1)
	_d.erase("t_boss")
	_d.punti = s.score
	_d.monete = s.coin_count - _d.monete0
	_d.erase("monete0")
	print("DATI ", JSON.stringify(_d))


## Chi ha colpito: il boss toccandolo, un aereo, oppure un proiettile.
func _colpo(s: Sim) -> void:
	var p := Vector2(s.player.x, s.player.y)
	var causa := "colpo"
	for e in s.air:
		if Vector2(e.x, e.y).distance_to(p) < e.r + s.pilot.hit_radius + 3.5:
			causa = "urto " + e.id
	if s.boss != null:
		causa = "boss " + causa if causa == "colpo" else causa
		for q in s.boss.parts:
			if q.alive and p.distance_to(Vector2(q.x, q.y)) < q.r + 9.0:
				causa = "urto boss"
	_d.ferite.append([snappedf(minf(s.progress(), 9.0), 0.01), causa])
