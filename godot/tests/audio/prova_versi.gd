extends SceneTree
## Ogni famiglia di nemici ha la sua voce: si fanno succedere le cose in una partita vera (scripts/gameplay/sim.gd) e si guarda quale suono parte.
## E sul web ogni suono arriva con un pacco già aperto quando serve.
## godot --headless --audio-driver Dummy --path . --script res://tests/audio/prova_versi.gd

const Autoload := preload("res://scripts/audio/audio.gd")
const AT := Vector2(180.0, 300.0)
## Un nemico per famiglia: come spara, come muore, che rumore fa quando lo si colpisce.
const KIN := {
	&"raptor": [&"nemico_mitragliatrice", &"esplosione_media", &"impatto_metallo"],
	&"tank": [&"nemico_cannone", &"esplosione_media", &"impatto_corazza"],
	&"stinger": [&"sparo_mutante", &"morte_mutante", &"impatto_carne"],
	&"crawler": [&"sparo_mutante", &"morte_mutante", &"impatto_carne"],
	&"razor": [&"sparo_macchina", &"morte_macchina", &"impatto_metallo"],
	&"saucer": [&"sparo_alieno", &"morte_alieno", &"impatto_scudo"],
	&"husk": [&"sparo_zombie", &"morte_zombie", &"impatto_carne"],
}
## Quadro: verso del boss, ronzio degli sciami, rumore del posto. Vuoto = silenzio.
const STAGES := {
	1: [&"", &"motore_nemici_ciclo", &"mare_ciclo"],
	2: [&"", &"motore_nemici_ciclo", &"giungla_ciclo"],
	3: [&"", &"motore_nemici_ciclo", &"mare_ciclo"],
	12: [&"", &"motore_nemici_ciclo", &"lava_ciclo"],
	4: [&"verso_mutante", &"sciame_mutante_ciclo", &"palude_ciclo"],
	5: [&"verso_mutante", &"sciame_mutante_ciclo", &"palude_ciclo"],
	6: [&"verso_mutante", &"sciame_mutante_ciclo", &"relitti_ciclo"],
	13: [&"", &"sciame_mutante_ciclo", &"vento_ciclo"],
	7: [&"verso_macchina", &"sciame_macchina_ciclo", &"vento_ciclo"],
	8: [&"verso_macchina", &"sciame_macchina_ciclo", &"vento_ciclo"],
	9: [&"verso_macchina", &"sciame_macchina_ciclo", &"fabbrica_ciclo"],
	14: [&"", &"sciame_macchina_ciclo", &"vuoto_ciclo"],
	10: [&"verso_alieno", &"sciame_alieno_ciclo", &"pianeta_ciclo"],
	11: [&"verso_alieno", &"sciame_alieno_ciclo", &"pianeta_ciclo"],
	15: [&"", &"sciame_alieno_ciclo", &"vuoto_ciclo"],
	20: [&"verso_zombie", &"sciame_zombie_ciclo", &"cimitero_ciclo"],
}
## Suoni di un capitolo, e il primo quadro dove si sentono.
const FAMILY_STAGE := {"mutante": 4, "macchina": 7, "alieno": 10, "zombie": 20}

var audio: Autoload
## `GameAudio` ed `ExtraPack` usano gli autoload, che qui si leggono solo a gioco avviato.
var ear: Node
var downloads: Node
var _rules := 0
var _errors := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame
	audio = root.get_node("Audio")
	audio.sospendi_senza_focus = false
	downloads = root.get_node("ExtraPack")
	ear = (load("res://scripts/view/game_audio.gd") as GDScript).new()
	root.add_child(ear)
	for id: StringName in KIN:
		_kin(id)
	_arrivals()
	_rocks()
	for n: int in STAGES:
		_stage(n)
	_boss_attacks()
	_pilots()
	_arsenal()
	_pulses()
	_moves()
	_voices()
	_songs()
	_packs()
	print("%s: %d difetti su %d regole" % ["ERRORI" if _errors else "TUTTO BENE", _errors, _rules])
	quit(1 if _errors else 0)


func _check(ok: bool, what: String, seen: Variant = "") -> void:
	_rules += 1
	if not ok:
		_errors += 1
		print("DIFETTO  %s  [%s]" % [what, seen])


## Una partita sul quadro chiesto, con l'orecchio già attaccato.
func _game(stage: int, pilot := &"vega") -> Sim:
	var s := Sim.new(Campaign.pilot(pilot))
	ear.bind(s)
	if stage == Survival.STAGE:
		s.start_survival()
	else:
		s.start(stage)
	# I rumori continui partono quando il mondo si muove: un fotogramma di volo.
	s.time += 0.016
	ear._process(0.016)
	return s


## I suoni partiti mentre succedeva `what`.
func _heard(what: Callable) -> Array:
	for e: RefCounted in audio.catalogo.eventi.values():
		e.ultimo_us = -1000000000
	what.call()
	var out := []
	for id: StringName in audio.catalogo.eventi:
		if audio.catalogo.eventi[id].ultimo_us > 0:
			out.append(id)
	return out


func _enemy(id: StringName) -> Enemy:
	var role: StringName = id if Roster.roles(id).is_empty() else Roster.roles(id)[0]
	var kinds := {&"raptor": Enemy.Kind.JET, &"tank": Enemy.Kind.TANK, &"husk": Enemy.Kind.ZOMBIE}
	var e := Enemy.new()
	e.kind = kinds[role]
	e.id = id
	e.role = role
	e.x = AT.x
	e.y = AT.y
	return e


func _kin(id: StringName) -> void:
	var s := _game(Roster.first_stage(id))
	var e := _enemy(id)
	var fire := _heard(func() -> void: s.enemy_fired.emit(AT, 0.0, e))
	_check(fire == [KIN[id][0]], "%s: spara con la sua voce" % id, fire)
	var fall := _heard(func() -> void: s.enemy_destroyed.emit(e))
	_check(KIN[id][1] in fall, "%s: muore con la sua voce" % id, fall)
	_check((&"impatto_abbattuto" in fall) == (e.kind == Enemy.Kind.TANK), "%s: il tonfo dell'abbattimento c'è solo se è pesante" % id, fall)
	var hit := _heard(func() -> void: s.impact.emit(AT, e))
	_check(hit == ([KIN[id][2], &"impatto_tonfo"] if e.kind == Enemy.Kind.TANK else [KIN[id][2]]), "%s: colpirlo ha il suo rumore" % id, hit)


func _arrivals() -> void:
	for turn: Array in [[&"stinger", &"passaggio_mutante"], [&"razor", &"passaggio_macchina"], [&"saucer", &"passaggio_alieno"],
			[&"raptor", &"passaggio_aereo"]]:
		var s := _game(Roster.first_stage(turn[0]))
		s.time = 10.0
		var seen := _heard(func() -> void: s.enemy_added.emit(_enemy(turn[0])))
		_check(seen == [turn[1]], "%s: si sente passare" % turn[0], seen)
	var s := _game(Survival.STAGE)
	var shrieker := _enemy(&"husk")
	shrieker.id = &"shrieker"
	var cry := _heard(func() -> void: s.enemy_added.emit(shrieker))
	_check(cry == [&"urlo_zombie"], "shrieker: urla quando arriva", cry)


func _rocks() -> void:
	var s := _game(15)
	var rock := Enemy.new()
	rock.kind = Enemy.Kind.ROCK
	rock.x = AT.x
	rock.y = AT.y
	var hit := _heard(func() -> void: s.impact.emit(AT, rock))
	_check(hit == [&"impatto_roccia"], "asteroide: suona di pietra", hit)
	var fall := _heard(func() -> void: s.enemy_destroyed.emit(rock))
	_check(fall == [&"roccia"], "asteroide: si sbriciola, non esplode", fall)


func _boss() -> Boss:
	var b := Boss.new()
	b.x = AT.x
	b.y = AT.y
	return b


func _stage(n: int) -> void:
	var s := _game(n)
	var want: Array = STAGES[n]
	_check(audio.cicli._per_chiave.has(&"nemici") and audio.cicli._per_chiave[&"nemici"].evento == want[1], "quadro %d: il ronzio è della sua gente" % n)
	_check(audio.cicli._per_chiave.has(&"ambiente") and audio.cicli._per_chiave[&"ambiente"].evento == want[2], "quadro %d: il posto ha il suo rumore" % n)
	if not s.stage.has_boss():
		return
	var b := _boss()
	var arrival := _heard(func() -> void: s.boss_arrived.emit(b))
	_check(arrival == ([want[0]] if want[0] != &"" else []), "quadro %d: il boss si presenta" % n, arrival)
	var rage := _heard(func() -> void: s.boss_enraged.emit(b))
	_check(rage == [want[0] if want[0] != &"" else &"sirena_allarme"], "quadro %d: il boss si infuria" % n, rage)


## Raggi e sferzate si annunciano: chi ascolta sa quando scansarsi. Un boss che spara si sente.
func _boss_attacks() -> void:
	var s := _game(9)
	s.boss = _boss()
	s.boss.phase = Boss.Phase.FIGHT
	ear.update(0.016)
	s.boss.add_beam(Vector2.ZERO, 0.0, 14.0, 1.0, 1.4)
	var charge := _heard(func() -> void: ear.update(0.016))
	_check(charge == [&"raggio_carica"], "raggio: si sente caricare", charge)
	_check(_heard(func() -> void: ear.update(0.016)).is_empty(), "raggio: la carica suona una volta sola")
	s.boss.beams[0].warn = 0.0
	var burn := _heard(func() -> void: ear.update(0.016))
	_check(burn == [&"raggio_fuoco"], "raggio: si sente bruciare", burn)
	s.boss.beams.clear()
	ear.update(0.016)
	s.boss.add_beam(Vector2.ZERO, 0.0, 3.0, 1.0, 0.1)      # il mirino del Juggernaut: è solo una linea
	_check(_heard(func() -> void: ear.update(0.016)).is_empty(), "mirino: non è un raggio")
	var arm := s.boss.add_part(0.0, 0.0, 12.0, 10.0)
	ear.update(0.016)
	arm.strike = 0.0
	var lash := _heard(func() -> void: ear.update(0.016))
	_check(lash == [&"sferzata"], "sferzata: si annuncia", lash)
	s.add_enemy_shot(AT.x, AT.y, 0.0, 100.0, 5.0, true)
	var volley := _heard(func() -> void: ear.update(0.016))
	_check(volley == [&"sparo_macchina"], "boss: la raffica si sente", volley)
	s.enemy_shots[0].age = 1.0
	_check(_heard(func() -> void: ear.update(0.016)).is_empty(), "boss: un colpo già in volo non suona di nuovo")
	s = _game(1)
	s.boss = _boss()
	s.add_enemy_shot(AT.x, AT.y, 0.0, 100.0, 5.0, true)
	volley = _heard(func() -> void: ear.update(0.016))
	_check(&"nemico_cannone" in volley, "boss dei predoni: spara col cannone", volley)


func _pilots() -> void:
	for turn: Array in [[&"ooma", &"arma_energia", &"motore_alieno_ciclo"], [&"marsh", &"arma_onde", &"motore_giocatore_ciclo"],
			[&"vega", &"arma_mitragliatrice", &"motore_giocatore_ciclo"]]:
		var s := _game(1, turn[0])
		var shot := _heard(func() -> void: s.player_fired.emit(1))
		_check(shot == [turn[1]], "%s: la sua arma" % turn[0], shot)
		_check(audio.cicli._per_chiave[&"motore"].evento == turn[2], "%s: il suo motore" % turn[0], audio.cicli._per_chiave[&"motore"].evento)


## Ogni arma raccolta ha la sua voce, la cassa e la fine anche.
func _arsenal() -> void:
	var s := _game(1)
	var crate := Pickup.new(&"wpn_tesla", AT.x, AT.y, true)
	_check(_heard(func() -> void: s.pickup_taken.emit(crate)).is_empty(), "cassa: non suona come un potenziamento qualunque")
	for id in Arsenal.IDS:
		s = _game(1)
		var got := _heard(func() -> void: Arsenal.take(s, id))
		_check(&"arma_presa" in got, "%s: la cassa si sente" % id, got)
		s.weapon_t = 0.01
		ear.update(0.016)
		var gone := _heard(func() -> void: Arsenal.drop_weapon(s))
		_check(gone == [&"arma_finita"], "%s: si sente finire" % id, gone)
		Arsenal.take(s, id)
		ear.update(0.016)
		gone = _heard(func() -> void: Arsenal.drop_weapon(s))
		_check(gone.is_empty(), "%s: se la toglie il quadro nuovo non si annuncia" % id, gone)
	s = _game(1)
	Arsenal.take(s, &"wings")
	var bolt := PackedVector2Array([Vector2(180, 500), AT])
	var sky := PackedVector2Array([Vector2(180, -20), AT])
	for turn: Array in [[s.rockets_fired.emit, &"arma_razzo"], [s.rocket_burst.emit.bind(AT, 58.0), &"esplosione_razzo"], [s.wings_fired.emit, &"arma_gregari"],
			[s.zap.emit.bind(bolt), &"arma_tesla"], [s.zap.emit.bind(sky), &"arma_saetta"]]:
		var shot := _heard(turn[0])
		_check(shot == [turn[1]], "%s: si sente" % turn[1], shot)


## Raggio e fiammata sono continui da vedere, non da sentire (Davide: niente ronzii): colpi brevi, staccati e mai a passo regolare.
func _pulses() -> void:
	for turn: Array in [[&"laser", &"arma_laser"], [&"flame", &"arma_fiamma"]]:
		var s := _game(1)
		Arsenal.take(s, turn[0])
		var times: Array[float] = []
		var sizzles: Array[float] = []
		var e := _enemy(&"raptor")
		for i in 720:      # dodici secondi
			s.time += 1.0 / 60.0
			var now := _heard(func() -> void:
				ear.update(1.0 / 60.0)
				if i % 6 == 0:
					s.impact.emit(AT, e))
			if turn[1] in now:
				times.append(s.time)
			if &"arma_sfrigolio" in now:
				sizzles.append(s.time)
			_check(not &"impatto_metallo" in now, "%s: non tintinna come un proiettile" % turn[0], now) if i == 0 else null
		for beats: Array[float] in [times, sizzles]:
			var gaps := range(1, beats.size()).map(func(i: int) -> float: return beats[i] - beats[i - 1])
			_check(beats.size() > 10 and gaps.min() > 0.12, "%s: colpi staccati" % turn[0], gaps.min() if gaps else 0)
			_check(gaps.max() - gaps.min() > 0.08, "%s: mai a passo regolare" % turn[0], [gaps.min(), gaps.max()])
		_check(not audio.cicli._per_chiave.keys().any(func(k: StringName) -> bool: return String(k).begins_with("arma")), "%s: nessun ciclo" % turn[0])
		s.twist.kind = Twist.JAM
		s.time += 5.0
		_check(not _heard(func() -> void: ear.update(0.016)).is_empty(), "%s: suona anche col cannone inceppato" % turn[0])


## Ogni mossa ha il suo lancio e la sua fine; il tempo rallentato riparte con un suono suo.
func _moves() -> void:
	var s := _game(1)
	_check(_heard(s.special_ready.emit) == [&"arma_carica_pronta"], "carica pronta: si sente")
	for kind in Specials.KINDS:
		var who := Campaign.PILOT_IDS.filter(func(id: StringName) -> bool: return Campaign.pilot(id).special == kind)
		s = _game(1, who[0])
		s.charge = 1.0
		var launch := _heard(func() -> void: Specials.use(s))
		_check(launch == [StringName("arma_mossa_%s" % kind)], "%s: il lancio ha il suo suono" % kind, launch)
		_check(_heard(s.missiles_launched.emit) == ([] if kind == &"swarm" else [&"arma_missili"]), "%s: i missili non si sommano al lancio" % kind)
		s.special_t = 0.01
		ear.update(0.016)
		var end := _heard(func() -> void: Specials.stop(s))
		_check(end == [&"arma_mossa_ritorno" if kind == &"chrono" else &"arma_mossa_fine"], "%s: si sente finire" % kind, end)


## Chi parla alla radio si riconosce già dal suono che lo annuncia; una gabbia aperta si sente.
func _voices() -> void:
	var used: Array[StringName] = []
	for who: StringName in Speaker.CAST:
		var call_sign := Speaker.sound(who)
		_check(_heard(func() -> void: audio.suona(call_sign)) == [call_sign], "%s: il suo suono alla radio" % who, call_sign)
		_check(who == &"shadow" or call_sign not in used, "%s: è solo suo" % who, call_sign)
		used.append(call_sign)
	_check(Speaker.sound(&"shadow") == Speaker.sound(&"octopus"), "la voce sconosciuta si riconosce: è Octopus")
	var s := _game(2)
	var free := _heard(func() -> void: s.prisoners_freed.emit(Captive.new(AT.x, 0.0)))
	_check(free == [&"prigioniero_libero"], "gabbia: si sente aprire", free)


## Ogni quadro ha un brano tutto suo e ogni famiglia di boss il proprio. Sul web stanno nel pacco delle prime musiche o in quello del capitolo.
func _songs() -> void:
	var known: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/audio/musica_web/musica.json"))
	var plan: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://platforms/web/pacchi.json"))
	var used := {}
	for n: int in STAGES:
		var s := _game(n)
		var songs: Array[StringName] = [s.stage.song()]
		if s.stage.has_boss():
			songs.append(ear._boss_song())
		if s.stage.boss_after != &"":
			s.second_boss = true
			_check(ear._boss_song() not in songs, "quadro %d: il secondo boss ha la sua musica" % n, songs)
			songs.append(ear._boss_song())
		_check(not used.has(songs[0]), "quadro %d: la sua musica è solo sua" % n, songs[0])
		used[songs[0]] = n
		for song in songs:
			_check(known.has(String(song)), "quadro %d: %s esiste" % [n, song])
			var home := _pack_of("assets/audio/musica_web/%s_base.ogg" % song, plan)
			_check(StringName(home) in [downloads.MUSIC, downloads.songs_for(n)], "quadro %d: %s arriva col suo capitolo" % [n, song], home)


## Nel browser un suono che sta in un pacco non ancora arrivato non si sente: ogni famiglia sta nel pacco del suo capitolo o prima.
func _packs() -> void:
	var plan: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://platforms/web/pacchi.json"))
	for family: String in FAMILY_STAGE:
		var ready: Array[StringName] = downloads.packs_for(FAMILY_STAGE[family])
		for id: StringName in audio.catalogo.eventi:
			if not String(id).contains("_" + family) or id == &"motore_alieno_ciclo":
				continue
			for pack in _packs_of(id, plan):
				_check(StringName(pack) in ready and pack != "flight", "%s: sul web sta col suo capitolo" % id, pack)
	for turn: Array in [[&"arma_energia", "crescent"], [&"motore_alieno_ciclo", "crescent"], [&"arma_onde", "flyingfish"]]:
		var where := _packs_of(turn[0], plan)
		_check(where == [turn[1]], "%s: sul web sta col suo aereo" % turn[0], where)
	for turn: Array in [[&"roccia", 12], [&"impatto_roccia", 12], [&"sferzata", 4], [&"raggio_carica", 4], [&"raggio_fuoco", 4],
			[&"impatto_scudo", 10], [&"impatto_carne", 4], [&"impatto_carne", Survival.STAGE]]:
		for pack in _packs_of(turn[0], plan):
			_check(StringName(pack) in downloads.packs_for(turn[1]), "quadro %d: %s è già arrivato" % [turn[1], turn[0]], pack)
	# Le casse cadono dal primo volo; e nel primo pacco, che si aspetta prima del menu, un'arma non deve finire mai.
	var presets := ConfigFile.new()
	presets.load("res://export_presets.cfg")
	var outside := PackedStringArray()
	for section in presets.get_sections():
		if presets.get_value(section, "name", "") == "Web":
			outside = String(presets.get_value(section, "exclude_filter")).split(",")
	for id: StringName in audio.catalogo.eventi:
		if not (String(id).begins_with("arma_") or String(id).begins_with("impatto_") or id == &"esplosione_razzo"):
			continue
		for file in _files_of(id):
			_check(Array(outside).any(func(p: String) -> bool: return file.match(p.strip_edges())), "%s: sul web è fuori dal primo pacco" % file)
	# La mossa di un aereo che si scarica a parte arriva con lui, e il volo lo aspetta: le altre ci sono dal primo volo.
	var moves := {}
	for who in Campaign.PILOT_IDS:
		var card := Campaign.pilot(who)
		moves[&"arma_mossa_" + card.special] = String(card.sprite) if card.special in Wonders.KINDS else "flight"
	for id: StringName in audio.catalogo.eventi:
		if id in [&"impatto_tonfo", &"impatto_abbattuto", &"esplosione_razzo"] or String(id).begins_with("arma_mossa_") or \
				id in [&"arma_laser", &"arma_fiamma", &"arma_sfrigolio", &"arma_tesla", &"arma_razzo", &"arma_gregari", &"arma_saetta", &"arma_presa", &"arma_finita", &"arma_carica_pronta"]:
			_check(_packs_of(id, plan) == [moves.get(id, "flight")], "%s: sul web c'è quando serve" % id, _packs_of(id, plan))
	for n: int in STAGES:
		for id: StringName in STAGES[n]:
			for pack in _packs_of(id, plan) if id != &"" else []:
				_check(StringName(pack) in downloads.packs_for(n), "quadro %d: %s è già arrivato" % [n, id], pack)


## I pacchi dove finiscono i file di un suono: vale il primo che lo nomina, e chi non è nominato va nel volo (tools/pacchi_web.gd).
func _packs_of(id: StringName, plan: Dictionary) -> Array:
	var out := []
	for file in _files_of(id):
		var home := _pack_of(file, plan)
		if home not in out:
			out.append(home)
	return out


## I file di un suono che la versione web si porta dietro.
func _files_of(id: StringName) -> Array[String]:
	var out: Array[String] = []
	for folder: String in ["effetti", "effetti_web"]:
		for file in ResourceLoader.list_directory("res://assets/audio/" + folder):
			if file.begins_with(id) and not (folder == "effetti" and file.ends_with(".ogg")):
				out.append("assets/audio/%s/%s" % [folder, file])
	return out


func _pack_of(path: String, plan: Dictionary) -> String:
	for pack: String in plan:
		if plan[pack].any(func(p: String) -> bool: return path.match(p.trim_prefix("~"))):
			return pack
	return "flight"
