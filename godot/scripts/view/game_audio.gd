class_name GameAudio
extends Node
## Traduce ciò che succede nella partita in suoni e musica. I nomi degli eventi sono in scripts/audio/catalogo.gd.

const BOSS_MUSIC := {&"carrier": &"boss_portaerei", &"reapers": &"boss_caccia", &"nightwing": &"boss_bombardieri", &"dread": &"boss_corazzata"}
const HEAVY := [Enemy.Kind.TANK, Enemy.Kind.TURRET, Enemy.Kind.SHIP, Enemy.Kind.RAIL, Enemy.Kind.BOMBER]

var sim: Sim
var _pass_t := 0.0


func bind(s: Sim) -> void:
	sim = s
	s.stage_started.connect(_on_stage)
	s.phase_changed.connect(_on_phase)
	s.player_fired.connect(func(gun: int) -> void: Audio.suona(&"arma_pesante" if gun >= 5 else &"arma_mitragliatrice", _me()))
	s.enemy_fired.connect(_on_enemy_fire)
	s.impact.connect(_on_impact)
	s.enemy_destroyed.connect(_on_destroyed)
	s.explosion.connect(func(at: Vector2, size: float, _k: Sim.Blast) -> void: Audio.suona(&"esplosione_media" if size > 0.75 else &"esplosione_piccola", at))
	s.boss_part_destroyed.connect(func(_b: Boss, p: Boss.Part) -> void: Audio.suona(&"esplosione_grande", Vector2(p.x, p.y)))
	s.boss_destroyed.connect(func(b: Boss) -> void: Audio.suona(&"esplosione_boss", Vector2(b.x, b.y)))
	s.boss_enraged.connect(func(_b: Boss) -> void: Audio.suona(&"sirena_allarme"))
	s.player_hurt.connect(func() -> void: Audio.suona(&"giocatore_colpito"))
	s.player_destroyed.connect(_on_lost)
	s.shield_broken.connect(func() -> void: Audio.suona(&"scudo_fine"))
	s.boost_ended.connect(func() -> void: Audio.suona(&"potenza_fine"))
	s.combo_raised.connect(func(_m: float) -> void: Audio.suona(&"combo"))
	s.group_destroyed.connect(func(_e: Enemy) -> void: Audio.suona(&"squadriglia"))
	s.pickup_taken.connect(func(it: Pickup) -> void: Audio.suona(&"scudo_attivo" if it.kind == &"shield" else &"raccolta_potenziamento"))
	s.coin_picked.connect(func(_at: Vector2) -> void: Audio.suona(&"raccolta_moneta"))
	s.bomb_dropped.connect(func(_at: Vector2) -> void: Audio.suona(&"bomba_giocatore"))
	s.missiles_launched.connect(func() -> void: Audio.suona(&"arma_missili", _me()))
	s.enemy_added.connect(_on_enemy_added)


func menu() -> void:
	sim = null
	_stop_loops()
	Audio.pericolo(false)
	Audio.tensione(0.0)
	Audio.musica(&"menu", &"sfuma")


func update(_delta: float) -> void:
	if sim == null:
		return
	var lean := absf(sim.player.bank)
	Audio.regola_ciclo(&"motore", 1.0, 0.96 + 0.1 * lean + 0.06 * sim.intensity)
	Audio.pericolo(sim.playing and sim.lives <= 1)
	Audio.tensione(1.0 if sim.phase == Sim.Phase.BOSS else clampf(sim.director.threat / 14.0, 0.0, 1.0))


func _me() -> Vector2:
	return Vector2(sim.player.x, sim.player.y)


func _stop_loops() -> void:
	for id: StringName in [&"motore", &"ambiente", &"pioggia"]:
		Audio.ferma_ciclo(id, 0.6)


func _on_stage(n: int) -> void:
	_stop_loops()
	var world := sim.stage.world
	Audio.avvia_ciclo(&"motore_bimotore_ciclo" if sim.pilot.sprite == &"lightning" else &"motore_giocatore_ciclo", &"motore")
	Audio.avvia_ciclo(&"giungla_ciclo" if world == StageData.World.JUNGLE or world == StageData.World.RIVER else &"mare_ciclo", &"ambiente")
	Audio.musica(_track(StringName("teatro_%02d" % n), &"teatro_01"), &"sfuma")
	# Si preparano adesso, a schermo nero: sul web la decodifica ferma il gioco per un attimo.
	Audio.prepara_musica(&"allarme")
	Audio.prepara_musica(_boss_track())


func _boss_track() -> StringName:
	return _track(BOSS_MUSIC[sim.stage.boss_type], &"boss_portaerei")


## Il brano, oppure quello di riserva se il suo file non c'è: meglio una musica ripetuta che il silenzio.
func _track(id: StringName, spare: StringName) -> StringName:
	return id if ResourceLoader.exists("res://assets/audio/musica/%s_base.ogg" % id) else spare


func _on_phase(p: Sim.Phase) -> void:
	match p:
		Sim.Phase.WARN:
			Audio.suona(&"sirena_allarme")
			Audio.musica(&"allarme")
		Sim.Phase.BOSS:
			Audio.musica(_boss_track())
		Sim.Phase.CLEAR:
			Audio.musica(_track(&"finale", &"vittoria") if sim.level == Campaign.STAGE_COUNT else &"vittoria", &"subito")


func _on_lost() -> void:
	_stop_loops()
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


func _on_impact(at: Vector2, e: Enemy) -> void:
	Audio.suona(&"impatto_corazza" if e == null or e.kind in HEAVY else &"impatto_metallo", at)


func _on_destroyed(e: Enemy) -> void:
	var id := &"esplosione_media"
	if e.kind == Enemy.Kind.PROP:
		id = &"esplosione_piccola"
	elif e.kind == Enemy.Kind.BOMBER or e.id == &"destroyer" or e.id == &"loco" or e.heavy:
		id = &"esplosione_grande"
	Audio.suona(id, Vector2(e.x, e.y))
	if e.is_ship():
		Audio.suona(&"esplosione_acqua", Vector2(e.x, e.y))


func _on_enemy_added(e: Enemy) -> void:
	if e.kind == Enemy.Kind.DART or e.kind == Enemy.Kind.FIGHTER:
		Audio.suona(&"picchiata_nemico", Vector2(e.x, 40.0))
	elif e.kind == Enemy.Kind.JET and sim.time - _pass_t > 1.5:
		_pass_t = sim.time
		Audio.suona(&"passaggio_aereo", Vector2(e.x, 40.0))
