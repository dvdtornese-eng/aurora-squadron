class_name GameAudio
extends Node
## Traduce ciò che succede nella partita in suoni e musica. I nomi degli eventi sono in scripts/audio/catalogo.gd.

const BOSS_MUSIC := {&"zeppelin": &"boss_portaerei", &"land_cruiser": &"boss_corazzata", &"flagship": &"boss_portaerei",
	&"magnatoll": &"boss_corazzata", &"octopus": &"boss_octopus", &"queen": &"boss_caccia", &"drowned_king": &"boss_corazzata",
	&"hammerhead": &"boss_caccia", &"arachne": &"boss_corazzata", &"overseer": &"boss_bombardieri",
	&"harvester": &"boss_bombardieri", &"hive_mind": &"boss_corazzata",
	&"hive": &"boss_bombardieri", &"carrion": &"boss_caccia"}
const HEAVY := [Enemy.Kind.TANK, Enemy.Kind.TURRET, Enemy.Kind.SHIP, Enemy.Kind.RAIL, Enemy.Kind.BOMBER]

## Rumore di fondo per ogni tempo dello scenario (`SceneryTheme.weather`): cicli e volume.
const WEATHER := {
	&"rain": {&"pioggia_ciclo": 0.7},
	&"storm": {&"pioggia_ciclo": 1.0, &"vento_ciclo": 0.8},
	&"dust": {&"vento_ciclo": 0.6},
	&"ash": {&"fuoco_ciclo": 0.5},
	&"embers": {&"fuoco_ciclo": 0.8},
}
## Il rumore del posto: nel vuoto non c'è.
const PLACE_SOUND := {
	StageData.World.ISLANDS: &"mare_ciclo", StageData.World.OCEAN: &"mare_ciclo", StageData.World.LAND: &"vento_ciclo",
	StageData.World.JUNGLE: &"giungla_ciclo", StageData.World.RIVER: &"giungla_ciclo",
}
const LOOPS: Array[StringName] = [&"motore", &"ambiente", &"nemici", &"pioggia_ciclo", &"vento_ciclo", &"fuoco_ciclo"]
## Il boss entra in scena per 3 secondi: la sua musica attacca sulla prima battuta dopo questo momento dell'entrata.
const BOSS_MUSIC_AT := 2.0
## Minaccia (`Director.threat`) con cui la musica arriva alla battaglia piena, e quanto aiuta l'avanzare del quadro.
const FULL_BATTLE := 9.0
const PROGRESS_SHARE := 0.2

var sim: Sim
var _pass_t := 0.0
var _boss_music := false
var _weather: StringName


func bind(s: Sim) -> void:
	sim = s
	Audio.scarta_sospesi()
	s.stage_started.connect(_on_stage)
	s.phase_changed.connect(_on_phase)
	s.player_fired.connect(func(gun: int) -> void: Audio.suona(&"arma_pesante" if gun >= 5 or s.gun.pierce > 0 else &"arma_mitragliatrice", _me()))
	s.enemy_fired.connect(_on_enemy_fire)
	s.impact.connect(_on_impact)
	s.enemy_destroyed.connect(_on_destroyed)
	s.explosion.connect(_on_explosion)
	s.boss_part_destroyed.connect(func(_b: Boss, p: Boss.Part) -> void: Audio.suona(&"esplosione_grande", Vector2(p.x, p.y)))
	# Dura quanto l'agonia: il colpo finale cade quando il boss sparisce e parte la fanfara.
	s.boss_dying.connect(func(b: Boss) -> void: Audio.suona(&"esplosione_boss", Vector2(b.x, b.y)))
	s.boss_enraged.connect(func(_b: Boss) -> void: Audio.suona(&"sirena_allarme"))
	s.player_hurt.connect(func() -> void: Audio.suona(&"giocatore_colpito"))
	s.player_destroyed.connect(_on_lost)
	s.shield_broken.connect(func() -> void: Audio.suona(&"scudo_fine"))
	s.perk_used.connect(func() -> void: Audio.suona(&"scudo_attivo"))
	s.boost_ended.connect(func() -> void: Audio.suona(&"potenza_fine"))
	s.combo_raised.connect(func(_m: float) -> void: Audio.suona(&"combo"))
	s.group_destroyed.connect(func(_e: Enemy) -> void: Audio.suona(&"squadriglia"))
	s.pickup_taken.connect(func(it: Pickup) -> void: Audio.suona(&"scudo_attivo" if it.kind == &"shield" else &"raccolta_potenziamento"))
	s.coin_picked.connect(func(_at: Vector2) -> void: Audio.suona(&"raccolta_moneta"))
	s.bomb_dropped.connect(func(_at: Vector2) -> void: Audio.suona(&"bomba_giocatore"))
	s.missiles_launched.connect(func() -> void: Audio.suona(&"arma_missili", _me()))
	s.weapon_empty.connect(func() -> void: Audio.suona(&"ui_errore"))
	s.finished.connect(func(_won: bool) -> void: _stop_engines(3.0))
	s.enemy_added.connect(_on_enemy_added)
	s.mission_started.connect(func(_m: Mission) -> void: Audio.suona(&"ui_radio_apri"))
	s.mission_ended.connect(func(m: Mission) -> void: Audio.suona(&"squadriglia" if m.saved() > 0 else &"ui_radio_chiudi"))
	s.bomb_released.connect(func(at: Vector2) -> void: Audio.suona(&"bomba_sgancio", at))
	s.ally_hit.connect(func(_a: Ally, at: Vector2) -> void: Audio.suona(&"esplosione_media", at))
	s.ally_lost.connect(_on_ally_lost)
	s.prisoners_freed.connect(func(_c: Captive) -> void: Audio.suona(&"squadriglia"))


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
	Audio.regola_ciclo(&"motore", 1.0, 0.96 + 0.1 * lean + 0.06 * sim.intensity)
	Audio.regola_ciclo(&"nemici", _enemy_engines(), 0.94 + 0.1 * sim.intensity)
	Audio.pericolo(sim.playing and sim.lives <= 1)
	if sim.boss != null and not _boss_music and sim.boss.t >= BOSS_MUSIC_AT:
		_boss_music = true
		Audio.musica(_boss_song(), &"battuta", &"boss_corazzata" if sim.second_boss else &"boss_portaerei")
	Audio.tensione(1.0 if sim.phase == Sim.Phase.BOSS
			else clampf(sim.director.threat / FULL_BATTLE + PROGRESS_SHARE * sim.intensity, 0.0, 1.0))


func _boss_song() -> StringName:
	return BOSS_MUSIC.get(sim.boss_type(), &"boss_portaerei")


## Il ronzio delle squadriglie: cresce con gli aerei in vista, e c'è sempre se il boss vola.
func _enemy_engines() -> float:
	if sim.boss != null and not sim.stage.has_naval_boss():
		return 1.0
	return clampf(sim.air.size() / 8.0, 0.0, 1.0)


## Il rumore di fondo segue il tempo dello scenario. Si può chiamare a ogni fotogramma.
func weather(kind: StringName) -> void:
	if kind == _weather:
		return
	_weather = kind
	var wanted: Dictionary = WEATHER.get(kind, {})
	for id: StringName in [&"pioggia_ciclo", &"vento_ciclo", &"fuoco_ciclo"]:
		if wanted.has(id):
			Audio.avvia_ciclo(id)
			Audio.regola_ciclo(id, wanted[id], 1.0)
		else:
			Audio.ferma_ciclo(id, 2.0)


func _me() -> Vector2:
	return Vector2(sim.player.x, sim.player.y)


func _stop_loops() -> void:
	_weather = &""
	for id in LOOPS:
		Audio.ferma_ciclo(id, 0.6)


func _on_stage(_n: int) -> void:
	_stop_loops()
	_boss_music = false
	Audio.avvia_ciclo(&"motore_bimotore_ciclo" if sim.pilot.sprite == &"lightning" else &"motore_giocatore_ciclo", &"motore")
	if PLACE_SOUND.has(sim.stage.world):
		Audio.avvia_ciclo(PLACE_SOUND[sim.stage.world], &"ambiente")
	Audio.avvia_ciclo(&"motore_nemici_ciclo", &"nemici")
	Audio.regola_ciclo(&"nemici", 0.0, 1.0)
	# Sul web la musica del quadro può arrivare a volo iniziato: entra da sola, e se tarda si sente quella del primo.
	Audio.musica(sim.stage.song(), &"sfuma", &"teatro_01")
	# Si preparano adesso, a schermo nero: nei browser che non sanno farlo da soli la decodifica ferma il gioco per un attimo.
	Audio.prepara_musica(&"allarme")
	if sim.stage.has_boss():
		Audio.prepara_musica(_boss_song())


func _on_phase(p: Sim.Phase) -> void:
	match p:
		Sim.Phase.RUN when _boss_music:      # a ondate: caduto il boss si ricomincia
			_boss_music = false
			Audio.musica(sim.stage.song(), &"sfuma", &"teatro_01")
		Sim.Phase.WARN:
			_boss_music = false
			Audio.suona(&"sirena_allarme")
			Audio.musica(&"allarme", &"subito")
		Sim.Phase.CLEAR:
			if sim.stage.number == Campaign.STAGE_COUNT:
				Audio.musica(&"finale", &"subito", &"vittoria")
			else:
				Audio.musica(&"vittoria", &"subito")


func _stop_engines(fade: float) -> void:
	for id: StringName in [&"motore", &"nemici"]:
		Audio.ferma_ciclo(id, fade)


func _on_lost() -> void:
	_stop_engines(0.6)
	Audio.suona(&"giocatore_abbattuto")
	Audio.musica(&"sconfitta", &"subito")


func _on_enemy_fire(at: Vector2, _angle: float, e: Enemy) -> void:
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


func _on_impact(at: Vector2, e: Enemy) -> void:
	Audio.suona(&"impatto_corazza" if e == null or e.kind in HEAVY else &"impatto_metallo", at)


func _on_destroyed(e: Enemy) -> void:
	var id := &"esplosione_media"
	if e.kind == Enemy.Kind.PROP or e.kind == Enemy.Kind.ZOMBIE and not e.heavy:
		id = &"esplosione_piccola"
	elif e.kind == Enemy.Kind.BOMBER or e.id == &"destroyer" or e.id == &"loco" or e.heavy:
		id = &"esplosione_grande"
	Audio.suona(id, Vector2(e.x, e.y))
	if e.is_ship():
		Audio.suona(&"esplosione_acqua", Vector2(e.x, e.y))


func _on_ally_lost(a: Ally) -> void:
	Audio.suona(&"esplosione_grande", Vector2(a.x, a.y))
	if a.is_ship():
		Audio.suona(&"esplosione_acqua", Vector2(a.x, a.y))


func _on_enemy_added(e: Enemy) -> void:
	if e.kind == Enemy.Kind.TORPEDO:
		Audio.suona(&"arma_siluro", Vector2(e.x, e.y))
	if e.kind == Enemy.Kind.ZOMBIE and e.under:
		Audio.suona(&"esplosione_acqua", Vector2(e.x, e.y), 0.5)
	elif e.kind == Enemy.Kind.DART or e.kind == Enemy.Kind.FIGHTER or e.id == &"shrieker":
		Audio.suona(&"picchiata_nemico", Vector2(e.x, 40.0))
	elif e.kind == Enemy.Kind.JET and sim.time - _pass_t > 1.5:
		_pass_t = sim.time
		Audio.suona(&"passaggio_aereo", Vector2(e.x, 40.0))
