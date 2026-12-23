class_name GameAudio
extends Node
## Traduce ciò che succede nella partita in suoni e musica. I nomi degli eventi sono in scripts/audio/catalogo.gd.

const HEAVY := [Enemy.Kind.TANK, Enemy.Kind.TURRET, Enemy.Kind.SHIP, Enemy.Kind.RAIL, Enemy.Kind.BOMBER]
## La famiglia che ogni capitolo mette in campo: dà il nome ai suoi suoni («sparo_mutante», «morte_mutante»…). I predoni non ne hanno
## bisogno: per loro ci sono le armi e i motori di sempre.
const KIN: Array[StringName] = [&"", &"", &"mutante", &"macchina", &"alieno"]
const ZOMBIE := &"zombie"
const BOSS_MUSIC := {&"": &"boss_predoni", &"mutante": &"boss_mutanti", &"macchina": &"boss_macchine", &"alieno": &"boss_alieni"}
## L'ultimo, dopo l'Hive Mind, ha la sua.
const OCTOPUS_MUSIC := &"boss_octopus"

## Rumore di fondo per ogni tempo dello scenario (`SceneryTheme.weather`): cicli e volume.
const WEATHER := {
	&"rain": {&"pioggia_ciclo": 0.7},
	&"storm": {&"pioggia_ciclo": 1.0, &"vento_ciclo": 0.8},
	&"dust": {&"vento_ciclo": 0.6},
	&"ash": {&"fuoco_ciclo": 0.5},
	&"embers": {&"fuoco_ciclo": 0.8},
}
## Il rumore del posto: quello dello scenario, se ne ha uno suo, se no quello del suo mondo.
const PLACE_SOUND := {
	&"volcano": &"lava_ciclo", &"toxic_bay": &"palude_ciclo", &"mutant_jungle": &"palude_ciclo", &"dead_fleet": &"relitti_ciclo",
	&"glacier": &"vento_ciclo", &"scrap_desert": &"vento_ciclo", &"ruined_city": &"vento_ciclo", &"machine_core": &"fabbrica_ciclo",
	&"alien_shore": &"pianeta_ciclo", &"hive_world": &"pianeta_ciclo", &"moon": &"vuoto_ciclo", &"deep_space": &"vuoto_ciclo",
	&"rotten_skies": &"cimitero_ciclo",
}
const WORLD_SOUND := {
	StageData.World.ISLANDS: &"mare_ciclo", StageData.World.OCEAN: &"mare_ciclo", StageData.World.LAND: &"vento_ciclo",
	StageData.World.JUNGLE: &"giungla_ciclo", StageData.World.RIVER: &"giungla_ciclo", StageData.World.SPACE: &"vuoto_ciclo",
}
const ENGINES := {&"lightning": &"motore_bimotore_ciclo", &"crescent": &"motore_alieno_ciclo"}
const WEATHER_LOOPS: Array[StringName] = [&"pioggia_ciclo", &"vento_ciclo", &"fuoco_ciclo"]
const LOOPS: Array[StringName] = [&"motore", &"ambiente", &"nemici", &"pioggia_ciclo", &"vento_ciclo", &"fuoco_ciclo"]
## Se il mondo non avanza per più di così non si sta volando (storia, caricamento, qualunque attesa): i rumori continui si spengono.
const STILL := 0.35
## Il boss entra in scena per 3 secondi: la sua musica attacca sulla prima battuta dopo questo momento dell'entrata.
const BOSS_MUSIC_AT := 2.0
## Minaccia (`Director.threat`) con cui la musica arriva alla battaglia piena, e quanto aiuta l'avanzare del quadro.
const FULL_BATTLE := 9.0
const PROGRESS_SHARE := 0.2
## Più stretto di così un raggio è un mirino: non brucia e non si sente.
const BEAM_WIDTH := 4.0
## Un colpo più giovane di così è partito in questo fotogramma (o in quello prima, se il gioco arranca).
const NEWBORN := 0.03
## Raggio e fiammata non hanno un ciclo, che diventerebbe un ronzio: un colpo breve ogni tanto. Suono, secondi prima del prossimo e quanto caso in più.
const PULSES := {&"laser": [&"arma_laser", 0.3, 0.16], &"flame": [&"arma_fiamma", 0.5, 0.35]}
## L'arma appena raccolta aspetta che si senta la cassa.
const FIRST_PULSE := 0.3
## Dove bruciano si sente sfrigolare, e un nemico pesante risponde con un tonfo: mai a passo regolare. Secondi, e quanto caso in più.
const SIZZLE := Vector2(0.13, 0.2)
const THUD := Vector2(0.2, 0.18)
## Mezzo lato da cui un nemico è «medio»: colpi e abbattimenti hanno il loro tonfo. Da `LARGE` in su, pieno.
const MEDIUM := 16.0
const LARGE := 23.0
## Un'arma o una mossa a cui restava più di così non è finita: l'ha tolta il quadro nuovo, e non si annuncia.
const CUT_SHORT := 0.2

var sim: Sim
var _pass_t := 0.0
var _boss_music := false
var _weather: StringName
## La famiglia di ogni nemico già visto, e quella di chi comanda il quadro.
var _kin_of: Dictionary[StringName, StringName] = {}
var _kin: StringName
## Raggi, raggi che bruciano e sferzate del boss al fotogramma di prima: quando crescono, si sente.
var _beams := 0
## Raggi dei nemici comuni, in avviso e accesi, al fotogramma prima.
var _foe_rays := Vector2i.ZERO
var _burning := 0
var _lashes := 0
## I cicli di questo quadro, per chiave.
var _loops: Dictionary[StringName, StringName] = {}
## Il tempo della partita al fotogramma prima, e da quanti secondi non avanza.
var _seen := 0.0
var _still := STILL
## Istanti della partita da cui si può suonare il prossimo colpo del raggio, il prossimo sfrigolio e il prossimo tonfo.
var _pulse_at := 0.0
var _sizzle_at := 0.0
var _thud_at := 0.0
## Quanto restava all'arma e alla mossa al fotogramma prima, e da che parte spara il prossimo gregario.
var _weapon_left := 0.0
var _special_left := 0.0
var _wing := 0


func bind(s: Sim) -> void:
	sim = s
	_loops.clear()
	_seen = s.time
	_still = STILL      # zitti finché il mondo non si muove
	_pass_t = 0.0      # il tempo riparte a ogni partita
	_pulse_at = 0.0
	_sizzle_at = 0.0
	_thud_at = 0.0
	_weapon_left = 0.0
	_special_left = 0.0
	Audio.scarta_sospesi()
	s.stage_started.connect(_on_stage)
	s.phase_changed.connect(_on_phase)
	s.player_fired.connect(func(gun: int) -> void: Audio.suona(_my_gun(gun), _me()))
	s.enemy_fired.connect(_on_enemy_fire)
	s.impact.connect(_on_impact)
	s.enemy_destroyed.connect(_on_destroyed)
	s.explosion.connect(_on_explosion)
	s.boss_part_destroyed.connect(_on_boss_part)
	# Dura quanto l'agonia: il colpo finale cade quando il boss sparisce e parte la fanfara.
	s.boss_dying.connect(func(b: Boss) -> void: Audio.suona(&"esplosione_boss", Vector2(b.x, b.y)))
	s.boss_arrived.connect(_on_boss_arrived)
	# corazza che salta, carica dell'attacco speciale e le sue bombe: suoni già in catalogo, niente da scaricare in più
	s.boss_phase.connect(func(b: Boss, _stage: int) -> void:
		Audio.suona(&"esplosione_grande", Vector2(b.x, b.y))
		Audio.suona(&"sirena_allarme", Vector2(b.x, b.y), 0.7))
	s.boss_special.connect(func(b: Boss, _title: String) -> void: Audio.suona(&"picchiata_nemico", Vector2(b.x, b.y)))
	s.boss_blast.connect(func(at: Vector2, _radius: float) -> void: Audio.suona(&"esplosione_media", at, 0.6))
	s.boss_enraged.connect(func(b: Boss) -> void: Audio.suona(_of(&"verso", _kin) if _kin else &"sirena_allarme", Vector2(b.x, b.y)))
	s.player_hurt.connect(func() -> void: Audio.suona(&"giocatore_colpito"))
	s.player_destroyed.connect(_on_lost)
	s.shield_broken.connect(func() -> void: Audio.suona(&"scudo_fine"))
	s.perk_used.connect(func() -> void: Audio.suona(&"scudo_attivo"))
	s.boost_ended.connect(func() -> void: Audio.suona(&"potenza_fine"))
	s.combo_raised.connect(func(_m: float) -> void: Audio.suona(&"combo"))
	s.group_destroyed.connect(func(_e: Enemy) -> void: Audio.suona(&"squadriglia"))
	s.pickup_taken.connect(_on_pickup)
	s.coin_picked.connect(func(_at: Vector2) -> void: Audio.suona(&"raccolta_moneta"))
	s.bomb_dropped.connect(func(_at: Vector2) -> void: Audio.suona(&"bomba_giocatore"))
	s.missiles_launched.connect(_on_missiles)
	s.weapon_taken.connect(_on_weapon_taken)
	s.weapon_ended.connect(_on_weapon_ended)
	s.rockets_fired.connect(func() -> void: Audio.suona(&"arma_razzo", _me()))
	s.rocket_burst.connect(func(at: Vector2, _radius: float) -> void: Audio.suona(&"esplosione_razzo", at))
	s.wings_fired.connect(_on_wings_fired)
	s.zap.connect(_on_zap)
	s.special_ready.connect(func() -> void: Audio.suona(&"arma_carica_pronta"))
	s.special_used.connect(func(kind: StringName, _title: String) -> void: Audio.suona(StringName("arma_mossa_%s" % kind)))
	s.special_ended.connect(_on_special_ended)
	s.weapon_empty.connect(func() -> void: Audio.suona(&"ui_errore"))
	s.twist_changed.connect(_on_twist)
	s.lightning_fell.connect(func(x: float) -> void: Audio.suona(&"tuono", Vector2(x, 200.0)))
	s.order_done.connect(func() -> void: Audio.suona(&"squadriglia"))
	s.ace_arrived.connect(func(_e: Enemy) -> void: Audio.suona(&"sirena_allarme"))
	s.finished.connect(func(_won: bool) -> void: _stop_engines(1.5))
	s.enemy_added.connect(_on_enemy_added)
	s.mission_started.connect(func(_m: Mission) -> void: Audio.suona(&"ui_radio_apri"))
	s.mission_ended.connect(func(m: Mission) -> void: Audio.suona(&"squadriglia" if m.saved() > 0 else &"ui_radio_chiudi"))
	s.bomb_released.connect(func(at: Vector2) -> void: Audio.suona(&"bomba_sgancio", at))
	s.ally_hit.connect(func(_a: Ally, at: Vector2) -> void: Audio.suona(&"esplosione_media", at))
	s.ally_lost.connect(_on_ally_lost)
	s.prisoners_freed.connect(func(_c: Captive) -> void: Audio.suona(&"prigioniero_libero"))


func menu() -> void:
	sim = null
	Audio.scarta_sospesi()
	_stop_loops()
	Audio.pericolo(false)
	Audio.tensione(0.0)
	Audio.musica(&"menu", &"sfuma")


func update(_delta: float) -> void:
	if sim == null:
		return
	var lean := absf(sim.player.bank)
	Audio.regola_ciclo(&"motore", 1.0, 0.96 + 0.03 * lean + 0.04 * sim.intensity)      # poco: di più è un motore che sgasa
	Audio.regola_ciclo(&"nemici", _enemy_engines(), 0.94 + 0.1 * sim.intensity)
	if sim.boss != null and not _boss_music and sim.boss.t >= BOSS_MUSIC_AT:
		_boss_music = true
		Audio.musica(_boss_song(), &"battuta", BOSS_MUSIC[_kin])
	if sim.boss != null:
		_boss_attacks()
	_foe_beams()
	_weapon_pulse()
	_weapon_left = sim.weapon_t
	_special_left = sim.special_t
	Audio.tensione(1.0 if sim.phase == Sim.Phase.BOSS
			else clampf(sim.director.threat / FULL_BATTLE + PROGRESS_SHARE * sim.intensity, 0.0, 1.0))


## Il prossimo colpo del raggio o della fiammata, se spara davvero.
func _weapon_pulse() -> void:
	if not PULSES.has(sim.weapon) or not sim.playing or sim.phase == Sim.Phase.CLEAR or sim.twist.kind == Twist.JAM or sim.time < _pulse_at:
		return
	var pulse: Array = PULSES[sim.weapon]
	_pulse_at = sim.time + pulse[1] + randf() * pulse[2]
	Audio.suona(pulse[0], _me())


func _on_pickup(it: Pickup) -> void:
	if Arsenal.weapon_of(it.kind) == &"":      # una cassa d'armi ha il suo suono: `weapon_taken`
		Audio.suona(&"scudo_attivo" if it.kind == &"shield" else &"raccolta_potenziamento")


func _on_weapon_taken(id: StringName) -> void:
	_pulse_at = sim.time + FIRST_PULSE
	Audio.suona(&"arma_presa")
	if id == &"wings":      # i gregari arrivano volando
		Audio.suona(&"passaggio_aereo", _me())


func _on_weapon_ended(_id: StringName) -> void:
	if _weapon_left < CUT_SHORT:
		Audio.suona(&"arma_finita")


## Un gregario per volta, da sinistra e da destra.
func _on_wings_fired() -> void:
	var wings := Arsenal.wingmen(sim)
	if wings.is_empty():
		return
	_wing = 1 - _wing
	Audio.suona(&"arma_gregari", wings[_wing])


## Il fulmine del TESLA COIL parte dall'aereo, quello della tempesta dal cielo.
func _on_zap(path: PackedVector2Array) -> void:
	Audio.suona(&"arma_saetta" if path[0].y < 0.0 else &"arma_tesla", path[1])


## Lo sciame ha già le sue sei mandate nel suono del lancio.
func _on_missiles() -> void:
	if not Specials.active(sim, &"swarm"):
		Audio.suona(&"arma_missili", _me())


func _on_special_ended(kind: StringName) -> void:
	if _special_left < CUT_SHORT:
		Audio.suona(&"arma_mossa_ritorno" if kind == &"chrono" else &"arma_mossa_fine")


## I rumori continui si decidono qui e solo qui, a ogni fotogramma: nessuna schermata deve ricordarsi di spegnerli.
## In pausa questo nodo è fermo e ci pensa `Audio.pausa`.
func _process(delta: float) -> void:
	if sim == null:
		return
	_still = 0.0 if sim.time != _seen else _still + delta
	_seen = sim.time
	var flying := sim.playing and _still < STILL
	for key in _loops:
		if flying:
			Audio.avvia_ciclo(_loops[key], key)
		else:
			Audio.ferma_ciclo(key, 0.6)
	var sky: Dictionary = WEATHER.get(_weather, {})
	for id in WEATHER_LOOPS:
		if flying and sky.has(id):
			Audio.avvia_ciclo(id)
			Audio.regola_ciclo(id, sky[id], 1.0)
		else:
			Audio.ferma_ciclo(id, 2.0 if flying else 0.6)
	Audio.pericolo(flying and sim.lives <= 1)


## Anche i raggi dei nemici comuni si sentono: la carica quando compare l'avviso, il colpo quando si accendono. Niente di continuo.
func _foe_beams() -> void:
	var now := Vector2i.ZERO
	var at := Vector2.ZERO
	for m in sim.foe.rays:
		if m.warn > 0.0:
			now.x += 1
		else:
			now.y += 1
		at = m.origin()
	if now.y > _foe_rays.y:
		Audio.suona(&"raggio_fuoco", at, 0.6)
	elif now.x > _foe_rays.x:
		Audio.suona(&"raggio_carica", at, 0.6)
	_foe_rays = now


## Raggi e tentacoli si sentono prima che colpiscano. La raffica si riconosce dal colpo appena nato in fondo alla lista.
func _boss_attacks() -> void:
	var at := Vector2(sim.boss.x, sim.boss.y)
	var beams := 0
	var burning := 0
	for m in sim.boss.beams:
		if m.width > BEAM_WIDTH:
			beams += 1
			burning += int(m.burning())
	var lashes := 0
	for p in sim.boss.parts:
		lashes += int(p.alive and p.strike >= 0.0)
	if burning > _burning:
		Audio.suona(&"raggio_fuoco", at)
	elif beams > _beams:
		Audio.suona(&"raggio_carica", at)
	if lashes > _lashes:
		Audio.suona(&"sferzata", at)
	_beams = beams
	_burning = burning
	_lashes = lashes
	if not sim.enemy_shots.is_empty() and sim.enemy_shots[-1].boss and sim.enemy_shots[-1].age < NEWBORN:
		Audio.suona(_of(&"sparo", _kin) if _kin else &"nemico_cannone", Vector2(sim.enemy_shots[-1].x, sim.enemy_shots[-1].y))


func _boss_song() -> StringName:
	return OCTOPUS_MUSIC if sim.boss_type() == &"octopus" else BOSS_MUSIC[_kin]


## Il ronzio delle squadriglie: cresce con gli aerei in vista, e c'è sempre se il boss vola.
func _enemy_engines() -> float:
	if sim.boss != null and not sim.stage.has_naval_boss():
		return 1.0
	return clampf(sim.air.size() / 8.0, 0.0, 1.0)


## Il rumore di fondo segue il tempo dello scenario. Si può chiamare a ogni fotogramma.
func weather(kind: StringName) -> void:
	_weather = kind


func _me() -> Vector2:
	return Vector2(sim.player.x, sim.player.y)


func _stop_loops() -> void:
	_weather = &""
	for id in LOOPS:
		Audio.ferma_ciclo(id, 0.6)


func _on_stage(_n: int) -> void:
	_stop_loops()
	_boss_music = false
	_kin = ZOMBIE if sim.survival != null else KIN[Campaign.chapter_of(sim.stage.number)]
	_loops = {
		&"motore": ENGINES.get(sim.pilot.sprite, &"motore_giocatore_ciclo"),
		&"ambiente": PLACE_SOUND.get(sim.stage.scenery, WORLD_SOUND[sim.stage.world]),
		&"nemici": StringName("sciame_%s_ciclo" % _kin) if _kin else &"motore_nemici_ciclo",
	}
	# Sul web la musica del quadro può arrivare a volo iniziato: entra da sola, e se tarda si sente quella del primo.
	Audio.musica(sim.stage.song(), &"sfuma", &"teatro_01")
	# Si preparano adesso, a schermo nero: nei browser che non sanno farlo da soli la decodifica ferma il gioco per un attimo.
	Audio.prepara_musica(&"allarme")
	if sim.stage.has_boss():
		Audio.prepara_musica(_boss_song())


func _on_phase(p: Sim.Phase) -> void:
	match p:
		Sim.Phase.WARN:
			_boss_music = false
			Audio.suona(&"sirena_allarme")
			Audio.musica(&"allarme", &"subito")
			if sim.second_boss:
				Audio.prepara_musica(_boss_song())
		Sim.Phase.CLEAR:
			if sim.stage.number == Campaign.STAGE_COUNT:
				Audio.musica(&"finale", &"subito", &"vittoria")
			elif sim.sortie != null and sim.sortie.state == Sortie.State.LOST:
				Audio.musica(&"sconfitta", &"subito")
			else:
				Audio.musica(&"vittoria", &"subito")


## Una regola cambia: i cannoni che si inceppano fanno il rumore di un'arma vuota, le altre svolte quello della radio che si apre.
func _on_twist(kind: StringName) -> void:
	if kind != &"":
		Audio.suona(&"ui_errore" if kind == Twist.JAM else &"ui_radio_apri")


func _stop_engines(fade: float) -> void:
	for id: StringName in [&"motore", &"nemici"]:
		Audio.ferma_ciclo(id, fade)


func _on_lost() -> void:
	_stop_engines(0.6)
	Audio.suona(&"giocatore_abbattuto")
	Audio.musica(&"sconfitta", &"subito")


func _my_gun(level: int) -> StringName:
	match sim.gun.id:
		&"seekers":
			return &"arma_energia"
		&"waves":
			return &"arma_onde"
	return &"arma_pesante" if level >= 5 or sim.gun.pierce > 0 else &"arma_mitragliatrice"


## La famiglia di un nemico: vuota per i predoni, che stanno in tutti i capitoli.
func _kin_for(e: Enemy) -> StringName:
	if e.kind == Enemy.Kind.ZOMBIE:
		return ZOMBIE
	if not _kin_of.has(e.id):
		_kin_of[e.id] = &"" if Roster.roles(e.id).is_empty() else KIN[Campaign.chapter_of(Roster.first_stage(e.id))]
	return _kin_of[e.id]


static func _of(what: StringName, kin: StringName) -> StringName:
	return StringName("%s_%s" % [what, kin])


## Le creature e le macchine si presentano con il loro verso; i predoni hanno già la sirena.
func _on_boss_arrived(b: Boss) -> void:
	_beams = 0
	_burning = 0
	_lashes = 0
	if _kin:
		Audio.suona(_of(&"verso", _kin), Vector2(b.x, 40.0))


func _on_enemy_fire(at: Vector2, _angle: float, e: Enemy) -> void:
	var kin := _kin_for(e)
	if kin:
		Audio.suona(_of(&"sparo", kin), at)
		return
	match e.kind:
		Enemy.Kind.TANK, Enemy.Kind.SHIP:
			Audio.suona(&"nemico_cannone", at)
		Enemy.Kind.TURRET, Enemy.Kind.RAIL:
			Audio.suona(&"nemico_contraerea", at)
		_:
			Audio.suona(&"nemico_mitragliatrice", at)


func _on_explosion(at: Vector2, size: float, kind: Sim.Blast) -> void:
	var strength := 0.45 if kind == Sim.Blast.BOSS_CHAIN else 1.0
	Audio.suona(&"esplosione_media" if size > 0.75 else &"esplosione_piccola", at, strength)


## Quanto pesa un nemico, da 0 (piccolo, niente tonfo) a 1. Il boss, che qui è nullo, pesa tutto.
static func _bulk(e: Enemy) -> float:
	if e == null or e.heavy or e.r >= LARGE:
		return 1.0
	return 0.7 if e.r >= MEDIUM or e.kind in HEAVY else 0.0


func _on_impact(at: Vector2, e: Enemy) -> void:
	var bulk := _bulk(e)
	if bulk > 0.0 and sim.time >= _thud_at:
		_thud_at = sim.time + THUD.x + randf() * THUD.y
		Audio.suona(&"impatto_tonfo", at, bulk)
	# Raggio, fiammata e colonna di luce feriscono dieci volte al secondo: col rumore di un proiettile per volta sarebbe un trapano.
	if PULSES.has(sim.weapon) or Specials.active(sim, &"lance"):
		if sim.time >= _sizzle_at:
			_sizzle_at = sim.time + SIZZLE.x + randf() * SIZZLE.y
			Audio.suona(&"arma_sfrigolio", at)
		return
	if e != null and e.kind == Enemy.Kind.ROCK:
		Audio.suona(&"impatto_roccia", at)
		return
	match _kin if e == null else _kin_for(e):
		&"mutante", ZOMBIE:
			Audio.suona(&"impatto_carne", at)
		&"alieno":
			Audio.suona(&"impatto_scudo", at)
		_:
			Audio.suona(&"impatto_corazza" if e == null or e.kind in HEAVY else &"impatto_metallo", at)


func _on_destroyed(e: Enemy) -> void:
	if e.kind == Enemy.Kind.ROCK:
		Audio.suona(&"roccia", Vector2(e.x, e.y))
		return
	var kin := _kin_for(e)
	if kin:
		Audio.suona(_of(&"morte", kin), Vector2(e.x, e.y))
	var id := &"esplosione_media"
	if e.kind == Enemy.Kind.PROP or e.kind == Enemy.Kind.ZOMBIE and not e.heavy:
		id = &"esplosione_piccola"
	elif e.kind == Enemy.Kind.BOMBER or e.id == &"destroyer" or e.id == &"loco" or e.heavy:
		id = &"esplosione_grande"
	var bulk := _bulk(e)
	if bulk > 0.0:
		Audio.suona(&"impatto_abbattuto", Vector2(e.x, e.y), bulk)
	# Sotto la voce di chi muore lo scoppio resta, più lontano.
	Audio.suona(id, Vector2(e.x, e.y), 0.55 if kin else 1.0)
	if e.is_ship():
		Audio.suona(&"esplosione_acqua", Vector2(e.x, e.y))


func _on_boss_part(_b: Boss, p: Boss.Part) -> void:
	Audio.suona(&"esplosione_grande", Vector2(p.x, p.y))
	Audio.suona(&"impatto_abbattuto", Vector2(p.x, p.y))


func _on_ally_lost(a: Ally) -> void:
	Audio.suona(&"esplosione_grande", Vector2(a.x, a.y))
	if a.is_ship():
		Audio.suona(&"esplosione_acqua", Vector2(a.x, a.y))


func _on_enemy_added(e: Enemy) -> void:
	var kin := _kin_for(e)
	var top := Vector2(e.x, 40.0)
	if e.kind == Enemy.Kind.TORPEDO:
		Audio.suona(&"arma_siluro", Vector2(e.x, e.y))
	elif e.kind == Enemy.Kind.ZOMBIE and e.under:
		Audio.suona(&"esplosione_acqua", Vector2(e.x, e.y), 0.5)
	elif e.id == &"shrieker":
		Audio.suona(&"urlo_zombie", top)
	elif e.kind == Enemy.Kind.BOMBER and kin:      # il gigante della famiglia si annuncia, più piano di un boss
		Audio.suona(_of(&"verso", kin), top, 0.6)
	elif e.kind == Enemy.Kind.DART or e.kind == Enemy.Kind.FIGHTER:
		Audio.suona(_of(&"passaggio", kin) if kin else &"picchiata_nemico", top)
	elif e.kind == Enemy.Kind.JET and sim.time - _pass_t > 1.5:
		_pass_t = sim.time
		Audio.suona(_of(&"passaggio", kin) if kin else &"passaggio_aereo", top)
