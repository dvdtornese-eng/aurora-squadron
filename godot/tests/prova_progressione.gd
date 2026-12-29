extends SceneTree
## La campagna deve crescere piano: ogni quadro un po' più intenso del precedente, un nemico nuovo alla volta, un inizio che lascia imparare.
## Vola ogni quadro fino al boss sul terreno vero, con il giocatore simulato del collaudo (pilota_umano.gd) che non muore mai.
## Una riga «NO» per ogni regola rotta, uscita 1. Un quadro solo, più partite o un altro giocatore servono a regolare i copioni:
## godot --headless --path . --script res://tests/prova_progressione.gd [-- livello=novizio partite=6 quadro=3 pilota=vega]

const Umano := preload("res://tests/collaudo/pilota_umano.gd")
const DT := 1.0 / 60.0
## Nemici al minuto: tetto del primo quadro, minimo dell'ultimo, calo ammesso da un quadro al successivo.
const FIRST_MAX := 60.0
const LAST_MIN := 120.0
const DIP := 0.88
## Secondi tra una novità e l'altra, altri nemici in vista quando ne arriva una, secondi di cielo vuoto.
const NEWS_GAP := 12.0
const NEWS_CROWD := 5
const LONGEST_PAUSE := 9.5
## Ferite in volo che un novizio può prendere, in media, nel primo quadro.
const FIRST_HURT := 1.0
const RAIL := [&"loco", &"flak_car", &"wagon"]

var _opt := {"livello": "novizio", "partite": "2", "quadro": "0", "pilota": "vega"}
var _errors := 0


func _init() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=")
		_opt[kv[0]] = kv[1]
	_curves()
	_waiting()
	print("quadro | volo s | andatura | nemici/min | in vista: medi, massimo | cielo vuoto: quanto, pausa più lunga | colpi/min | ferite | arma | bonus | novità (secondo, altri in vista)")
	var before := 0.0
	for n in range(1, Campaign.STAGE_COUNT + 1):
		if int(_opt.quadro) in [0, n]:
			var rate := _fly(n)
			_check(rate >= before * DIP, "quadro %d: %.0f nemici al minuto, meno del precedente (%.0f)" % [n, rate, before])
			_check(n > 1 or rate <= FIRST_MAX, "il primo quadro è già affollato: %.0f nemici al minuto" % rate)
			_check(n < Campaign.STAGE_COUNT or rate >= LAST_MIN, "l'ultimo quadro è troppo vuoto: %.0f nemici al minuto" % rate)
			before = rate
	print("ERRORI: %d" % _errors if _errors > 0 else "TUTTO BENE")
	quit(1 if _errors > 0 else 0)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_errors += 1
		print("NO  ", what)


## Andatura e difficoltà salgono sempre; ogni quadro riparte sotto la fine del precedente, per riprendere fiato.
func _curves() -> void:
	for n in range(2, Campaign.STAGE_COUNT + 1):
		for curve: Array in [["andatura", Campaign.speed_min, Campaign.speed_max], ["difficoltà", Campaign.difficulty_min, Campaign.difficulty_max]]:
			_check(curve[1].call(n) > curve[1].call(n - 1) and curve[2].call(n) > curve[2].call(n - 1), "%s: il quadro %d non sale" % [curve[0], n])
			_check(curve[1].call(n) < curve[2].call(n - 1), "%s: il quadro %d parte più forte della fine del precedente" % [curve[0], n])


## Chi aspetta un posto adatto ci riprova anche nel quadro dopo, dove la strada riparte da zero.
func _waiting() -> void:
	var s := Sim.new(Campaign.pilot(&"vega"))
	s.start(1)
	var jet: Array[Screenplay.Cue] = s.script_cues.filter(func(c: Screenplay.Cue) -> bool: return c.action == &"jet").slice(0, 1)
	s.scroll = s.stage_length * 0.9
	for n: int in [1, 2]:
		s.waiting_cues = jet.duplicate()
		s.step(DT)
		_check(s.waiting_cues.is_empty(), "quadro %d: le comparse in attesa non ripartono" % n)
		s._enter_stage(2)


func _fly(n: int) -> float:
	var games := int(_opt.partite)
	var tot := {"t": 0.0, "nati": 0, "vista": 0, "max": 0, "vuoto": 0, "pausa": 0.0, "colpi": 0, "ferite": 0, "arma": 0, "bonus": 0, "passi": 0}
	var news := PackedStringArray()
	for game in games:
		var s := Sim.new(Campaign.pilot(StringName(_opt.pilota)))
		s.rng.seed = game + 1
		s.terrain_factory = SceneryTerrain.for_stage
		s.enemy_added.connect(func(_e: Enemy) -> void: tot.nati += 1)
		s.enemy_fired.connect(func(_a: Vector2, _b: float, _e: Enemy) -> void: tot.colpi += 1)
		s.player_hurt.connect(func() -> void: tot.ferite += 1)
		s.shield_broken.connect(func() -> void: tot.ferite += 1)
		s.pickup_taken.connect(func(_p: Pickup) -> void: tot.bonus += 1)
		var human := Umano.new(StringName(_opt.livello), game + 1)
		s.start(n)
		s.crate_t = INF      # si misura il copione: un'arma raccolta a caso cambierebbe quanti restano in cielo
		var seen: Dictionary[StringName, bool] = {}
		var last_news := -NEWS_GAP
		var last_busy := 0.0
		while s.phase == Sim.Phase.RUN:
			human.muovi(s, DT)
			s.lives = s.max_lives
			s.step(DT)
			var fresh: Array[StringName] = []
			var ids: Dictionary[StringName, int] = {}
			var in_sight := 0
			for list: Array[Enemy] in [s.air, s.ground]:
				for e in list:
					if e.dead or e.y <= 0.0 or e.y >= s.field_h or e.x <= 0.0 or e.x >= K.W:
						continue
					var id: StringName = &"train" if e.id in RAIL else e.id
					in_sight += 1
					ids[id] = ids.get(id, 0) + 1
					if not seen.has(id):
						seen[id] = true
						fresh.append(id)
			for id in fresh:
				_check(Roster.available(id, s.stage), "quadro %d: %s arriva prima del suo debutto" % [n, id])
				if Roster.first_stage(id) == n:
					var others: int = in_sight - ids[id]
					_check(others <= NEWS_CROWD, "quadro %d: %s debutta in mezzo ad altri %d nemici" % [n, id, others])
					_check(s.time - last_news >= NEWS_GAP, "quadro %d: %s debutta %.0f s dopo un'altra novità" % [n, id, s.time - last_news])
					last_news = s.time
					if game == 0:
						news.append("%s %.0f s (%d)" % [id, s.time, others])
			if in_sight > 0:
				last_busy = s.time
			tot.vuoto += 0 if in_sight > 0 else 1
			tot.pausa = maxf(tot.pausa, s.time - last_busy)
			tot.vista += in_sight
			tot.max = maxi(tot.max, in_sight)
			tot.arma += s.gun_level()
			tot.passi += 1
		tot.t += s.time
		for id: StringName in Roster.INFO:
			_check(Roster.first_stage(id) != n or not Roster.ready(id) or seen.has(id), "quadro %d: %s doveva debuttare qui e non si è visto" % [n, id])
	var p := float(tot.passi)
	var rate: float = tot.nati / (tot.t / 60.0)
	print("%2d | %3.0f | %2.0f-%3.0f | %3.0f | %3.1f, %2d | %2.0f%%, %2.0f s | %2.0f | %3.1f | %.1f | %4.1f | %s" % [n, tot.t / games, Campaign.speed_min(n), Campaign.speed_max(n),
		rate, tot.vista / p, tot.max, 100.0 * tot.vuoto / p, tot.pausa, tot.colpi / (tot.t / 60.0), tot.ferite / float(games), tot.arma / p, tot.bonus / float(games), ", ".join(news)])
	_check(tot.pausa <= LONGEST_PAUSE, "quadro %d: %.0f secondi senza nemici" % [n, tot.pausa])
	_check(n > 1 or _opt.livello != "novizio" or tot.ferite <= FIRST_HURT * games, "quadro 1: un novizio prende %d ferite in %d partite" % [tot.ferite, games])
	return rate
