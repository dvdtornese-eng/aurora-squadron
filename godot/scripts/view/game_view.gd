class_name GameView
extends Node2D
## Disegna la partita: tiene uno sprite per ogni attore della simulazione e trasforma i segnali in effetti.
## Il mondo usa le unità logiche (360 di larghezza); la Camera2D le ingrandisce per riempire lo schermo.
## Non contiene regole di gioco: toglierlo non cambia una partita.

const SCENERY := preload("res://scenes/environments/world_scenery.tscn")
## Passo massimo della simulazione: un fotogramma lento si divide in più passi.
const MAX_STEP := 1.0 / 30.0
const WARM_FRAMES := 3
## Passi di ShaderWarmup prima di sapere quanti sono davvero: solo per la barra dell'attesa.
const SAMPLES := 9
## La vista segue l'aereo di lato fino a K.SIDE_VIEW unità. Poco al centro, sempre di più verso il bordo (SWAY_EDGE: la parte che cresce
## col quadrato). Parte e arriva piano, come una molla senza rimbalzo (SWAY_RATE: più alto, più svelta).
const SWAY_EDGE := 0.55
const SWAY_RATE := 5.0
## Sugli schermi larghi il campo è una striscia al centro e lo stesso spostamento si nota meno: lì vale fino a tanto così.
const SWAY_WIDE := 1.5
## Punti di resistenza da cui un abbattimento si fa sentire, e da cui pesa.
const MEDIUM_HP := 5.0
const HEAVY_HP := 16.0

@onready var camera: Camera2D = $Camera
@onready var ground: Node2D = $Ground
@onready var wrecks: WrecksLayer = $Ground/Wrecks
@onready var ground_actors: Node2D = $Ground/Actors
@onready var shadows: Node2D = $Shadows
@onready var air: Node2D = $Air
@onready var air_actors: Node2D = $Air/Actors
## Bende, corde e acqua che ribolle degli zombie, sotto gli aerei.
var rags := RagsLayer.new()
## La vita dello scenario (docs/SCENARI.md, «I quadri vivi»): bersagli sul terreno, eventi sopra le nuvole basse.
var living: Array[LivingLayer] = [LivingTargets.new(), LivingEvents.new()]
## Buio, fulmini e corsa dei quadri che cambiano regola a metà.
var twists := TwistLayer.new()
## Le mosse speciali e le armi raccolte, sopra i nemici e sotto l'aereo.
var specials := SpecialsView.new()
var wonders := WondersView.new()
var arsenal := ArsenalView.new()
## Il gioco delle partite per due.
var duet := DuoLayer.new()
@onready var falling: FallingLayer = $Air/Falling
@onready var items: ItemsLayer = $Air/Items
@onready var bars: BarsLayer = $Air/Bars
@onready var side_shade: Node2D = $SideShade
@onready var black: ColorRect = $Fade/Black
@onready var input: PlayerInput = $Input
@onready var sound: GameAudio = $Sound
@onready var auto_quality: AutoQuality = $AutoQuality

var sim: Sim
var scenery: WorldScenery
var player: PlayerView
## L'aereo del secondo giocatore e il collegamento col suo telefono (in prova).
var mate: AircraftView
var pad := RemotePad.new()
var boss: BossView
## Arrivo, pericoli e fine dei boss.
var boss_show := BossShow.new()
var _views: Dictionary[int, ActorView] = {}
var _allies: Dictionary[Ally, AllyView] = {}
var _cages: Dictionary[Captive, CaptiveView] = {}
var _style := {}
## Colpi e raggi dei nemici.
var foes := FoeView.new()
var _weather: StringName
var _hit_t := 0.0
var _sway := 0.0
var _sway_v := 0.0
var _light := Color(0, 0, 0, 0)
## Fotogrammi a schermo nero in cui si disegnano tutti gli effetti una prima volta: la scheda grafica prepara lì i suoi programmi.
var _warm_up := WARM_FRAMES
## A che punto è `prepare`: quadro con lo scenario già pronto e passo dell'assaggio.
var _prepared := ""
var _warm_step := 0
## Legge le immagini del prossimo quadro.
var _loader: StageLoader
## Campioni degli shader di scenario e attori ancora da disegnare, e qualità dello scenario per cui si sono fatti.
var _samples: ShaderWarmup
var _warm_weather: Array[StringName] = []      ## i tipi di tempo già preparati
var _new_weather: Array[StringName] = []       ## quelli del quadro da preparare
var _warm_quality := -1


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	scenery = SCENERY.instantiate()
	add_child(scenery)
	move_child(scenery, 0)
	for layer in living:
		layer.name = StringName(layer.get_script().get_global_name())
		ground.add_child(layer)
	# i bersagli sotto relitti e mezzi, gli eventi sopra
	ground.move_child(living[0], 0)
	air_actors.add_sibling(rags)
	rags.get_parent().move_child(rags, air_actors.get_index())
	rags.z_index = falling.z_index
	boss_show.setup(shadows, air, air_actors)
	twists.view = func() -> Rect2: return Rect2(camera.position - visible_field() / 2.0, visible_field()).grow(8.0)
	air_actors.add_sibling(twists)
	twists.add_sibling(specials)
	specials.add_sibling(wonders)
	wonders.add_sibling(arsenal)
	arsenal.add_sibling(duet)
	Vfx.bind(ground, air, camera)
	for id: StringName in [&"player", &"player_heavy", &"enemy", &"enemy_fast", &"boss", &"toxic", &"ally"]:
		_style[id] = Vfx.tracers.style(id)
	foes.z_index = 2
	Vfx.tracers.add_sibling(foes)
	input.to_field = screen_to_field
	add_child(pad)
	pad.pause_pressed.connect(_on_mate_pause)
	get_viewport().size_changed.connect(_fit)
	Settings.changed.connect(_on_setting)
	auto_quality.level_changed.connect(_apply_settings)
	Game.run_started.connect(_on_run_started)
	Game.state_changed.connect(_on_state)
	_apply_settings()
	scenery.lightning_struck.connect(func(force: float) -> void: Audio.suona(&"tuono", Vector2.INF, force))
	show_menu()


# ================= schermo e impostazioni =================

## Quanto mondo si vede, in unità logiche.
func visible_field() -> Vector2:
	return get_viewport().get_visible_rect().size / camera.zoom.x


func _fit() -> void:
	var size := get_viewport().get_visible_rect().size
	# In verticale comanda la larghezza (360 unità), in orizzontale l'altezza (640).
	var zoom := minf(size.x / K.W, size.y / K.H)
	camera.zoom = Vector2.ONE * zoom
	camera.position = Vector2(K.W / 2.0 + _sway, maxf(K.H, Game.field_h) / 2.0)
	var view := visible_field()
	# Lo scenario si centra su metà del campo di riferimento: se la camera è più in basso gli si chiede di più.
	var extra := (camera.position.y - K.H / 2.0) * 2.0
	if scenery.map != null:
		scenery.set_view(view + Vector2(0.0, extra))
	side_shade.visible = view.x > K.W + 8.0
	side_shade.queue_redraw()


func _scenery_view() -> Vector2:
	return visible_field() + Vector2(0.0, (camera.position.y - K.H / 2.0) * 2.0)


## Punto dello schermo in coordinate del campo. Non risente delle scosse della camera.
func screen_to_field(at: Vector2) -> Vector2:
	return (at - get_viewport().get_visible_rect().size / 2.0) / camera.zoom.x + camera.position


func _on_setting(key: StringName) -> void:
	if key == &"quality":
		auto_quality.level = Settings.auto_level
		auto_quality.apply()
	_apply_settings()


func _apply_settings() -> void:
	Vfx.set_quality(auto_quality.effects())
	Vfx.set_reduced_motion(Settings.reduced_motion)
	Vfx.set_comfort(Settings.screen_shake, Settings.reduced_flashes)
	scenery.reduced_flashes = Settings.reduced_flashes


# ================= partita =================

func show_menu() -> void:
	_clear_actors()
	sim = null
	input.sim = null
	items.sim = null
	bars.sim = null
	specials.sim = null
	wonders.sim = null
	arsenal.sim = null
	rags.sim = null
	twists.sim = null
	duet.bind(null)
	rags.queue_redraw()
	_blacken(0.0)
	sound.menu()


func _on_state(state: Game.State) -> void:
	if state == Game.State.MENU:
		show_menu()
	Audio.pausa(state == Game.State.PAUSE)      # per ultima: ciò che il menu ha spento non deve riprendere


func _on_run_started() -> void:
	_clear_actors()
	sim = Game.sim
	sim.terrain_factory = _load_scenery
	input.sim = sim
	input.release()
	items.sim = sim
	bars.sim = sim
	rags.sim = sim
	twists.sim = sim
	arsenal.bind(sim, shadows)
	specials.bind(sim, shadows)
	wonders.bind(sim, shadows)
	foes.sim = sim
	sim.stage_started.connect(_on_stage_started)
	sim.enemy_added.connect(_on_enemy_added)
	sim.enemy_removed.connect(_on_enemy_removed)
	sim.enemy_destroyed.connect(_on_enemy_destroyed)
	sim.enemy_fired.connect(_on_enemy_fired)
	sim.impact.connect(_on_impact)
	sim.explosion.connect(_on_explosion)
	sim.mission_started.connect(_on_mission_started)
	sim.ally_hit.connect(_on_ally_hit)
	sim.ally_lost.connect(_on_ally_lost)
	sim.bomb_landed.connect(_on_bomb_landed)
	sim.prisoners_seen.connect(_on_prisoners_seen)
	sim.prisoners_freed.connect(func(c: Captive) -> void: Vfx.play(&"pickup", Vector2(c.x, c.y), 2.4))
	sim.prisoners_removed.connect(_on_prisoners_removed)
	sim.boss_arrived.connect(_on_boss_arrived)
	sim.boss_enraged.connect(func(_b: Boss) -> void: boss.enrage(); Vfx.shake(0.5))
	sim.boss_part_destroyed.connect(_on_part_destroyed)
	sim.boss_dying.connect(_on_boss_dying)
	sim.boss_destroyed.connect(_on_boss_destroyed)
	boss_show.bind(sim)
	sim.player_fired.connect(func(gun: int) -> void: player.muzzle_flash(gun))
	sim.player_hurt.connect(_on_player_hurt)
	sim.player_destroyed.connect(func() -> void: falling.add(player.plane, Vector2(0.0, -30.0), true); player.destroy())
	sim.shield_broken.connect(func() -> void: Vfx.play(&"impact_shield", player.plane.position, 2.2))
	sim.perk_used.connect(func() -> void: Vfx.play(&"impact_shield" if sim.pilot.phase_shift > 0.0 else &"pickup", player.plane.position, 1.8))
	sim.lightning_fell.connect(_on_lightning)
	sim.pickup_taken.connect(func(it: Pickup) -> void: Vfx.play(&"pickup", Vector2(it.x, it.y)))
	sim.bomb_dropped.connect(func(at: Vector2) -> void: Vfx.play(&"explosion_bomb", at + Vector2(0.0, -80.0)))
	sim.tutorial_changed.connect(func(step: StringName) -> void: if step == &"": _open_sea())
	sim.mate_fired.connect(_on_mate_fired)
	sim.mate_hurt.connect(func(at: Vector2) -> void: Vfx.play(&"explosion_small", at, 1.0))
	sim.mate_downed.connect(func(at: Vector2) -> void: Vfx.play(&"explosion_player", at))
	sound.bind(sim)


## Prepara un quadro mentre la schermata d'attesa copre il mondo, un pezzo per fotogramma: prima lo scenario, poi, la prima volta, un
## assaggio di tutto quello che la scheda grafica dovrà disegnare. Falso quando ha finito.
func prepare(stage: StageData, pilot: PilotData) -> bool:
	if _prepared != stage.look():
		_load_scenery(stage)
		_prepared = stage.look()
		if _warm_up == WARM_FRAMES:
			air_actors.add_child(AircraftView.new().setup(pilot.sprite, shadows))
		return true
	# Il mondo si è già disegnato una volta, con tutte le sue immagini: rifarlo a ogni passo sarebbe attesa in più. Con le luci serve.
	scenery.visible = Vfx.has_lights()
	if _warm_step < Vfx.warm_steps() and _warm_up == WARM_FRAMES:
		Vfx.warm(_warm_step, camera.position)
		_warm_step += 1
		return true
	if _warm_samples():
		return true
	scenery.show()
	if _warm_up < WARM_FRAMES:
		return false
	forget_prepared()
	_prepared = stage.look()
	_warm_up -= 1
	return true


## Da 0 a 1.
func prepared() -> float:
	if _warm_up < WARM_FRAMES:
		return 1.0
	return (_warm_step + (_samples.done if _samples != null else 0)) / float(Vfx.warm_steps() + (_samples.steps if _samples != null else SAMPLES))


## Un passo dell'assaggio di scenario e attori. Si rifà quando cambia la qualità dello scenario, che ha shader diversi; se arriva un tempo
## mai visto (pioggia, cenere, braci) si prepara solo quello. Falso quando ha finito.
func _warm_samples() -> bool:
	if _warm_quality != scenery.quality or not _new_weather.is_empty():
		var everything := _warm_quality != scenery.quality or _samples != null      # un giro interrotto si rifà da capo
		if everything:
			_warm_weather.clear()
			_find_new_weather()
		_warm_quality = scenery.quality
		if _samples != null:
			_samples.queue_free()
		_samples = ShaderWarmup.new().setup(scenery, _new_weather, not everything)
		_warm_weather.append_array(_new_weather)
		_new_weather = []
		_samples.position = camera.position
		air_actors.add_child(_samples)
	if _samples == null:
		return false
	if _samples.step():
		return true
	_samples.queue_free()
	_samples = null
	Vfx.clear()
	return false


func _find_new_weather() -> void:
	_new_weather = []
	for kind in scenery.weathers():
		var shaders := VfxAmbient.shaders_of(kind)
		if shaders not in _warm_weather and shaders not in _new_weather:
			_new_weather.append(shaders)


## Il giocatore è tornato indietro, oppure la preparazione è finita.
func forget_prepared() -> void:
	_prepared = ""
	scenery.show()
	Vfx.clear()
	for v in air_actors.get_children():
		if v is ActorView:
			v.remove()


func _load_scenery(stage: StageData) -> TerrainMap:
	_fit()
	if _prepared != stage.look():
		scenery.setup(stage.scenery_id(), _scenery_view(), auto_quality.scenery(), stage.light)
		_find_new_weather()
	_prepared = ""
	_open_sea()
	return SceneryTerrain.new(scenery.map)


## Una nave come boss vuole mare aperto dove arriva. Dopo l'addestramento il quadro riparte da più avanti.
func _open_sea() -> void:
	if sim != null and sim.stage.has_naval_boss():
		scenery.set_open_sea_from(sim.stage_origin + sim.stage_length + 500.0)


func _on_stage_started(_n: int) -> void:
	_clear_actors()
	SpriteLibrary.prepare(stage_sprites(sim.stage, sim.pilot))
	boss_show.prepare(sim.stage)
	duet.bind(sim)
	_paint_guns()
	_loader = null
	for layer in living:
		layer.begin(sim, scenery)
	player = PlayerView.new().setup(sim, shadows)
	player.z_index = _planes_z()      # il giocatore si vede sempre, anche dentro al fumo
	air_actors.add_child(player)
	_weather = &""
	auto_quality.restart()


## Gli aerei dei giocatori stanno sopra al fumo; quando la lanterna è una sola, anche sopra al buio.
func _planes_z() -> int:
	return (2 if sim.duo != null and sim.duo.rule is LanternRule else 1) - air_actors.z_index


## Ogni pilota ha i suoi traccianti; in due ognuno spara del suo colore.
func _paint_guns() -> void:
	var bolt := sim.pilot.bolt_color
	if sim.duo != null:
		bolt = Duo.TINTS[Duo.ONE]
		Vfx.tracers.paint(_style[&"ally"], Duo.TINTS[Duo.TWO])
	Vfx.tracers.paint(_style[&"player"], bolt)
	Vfx.tracers.paint(_style[&"player_heavy"], Color.from_hsv(bolt.h, minf(1.0, bolt.s * 1.2), bolt.v))


## Gli aerei nemici e gli attori dei capitoli sono fogli grandi: si tengono solo quelli in scena in questo quadro. Il resto pesa poco.
static func stage_sprites(stage: StageData, pilot: PilotData) -> Array[StringName]:
	var ids: Array[StringName] = [pilot.sprite, &"prop_us"]
	for folder: String in ["res://assets/enemies/ground/", "res://assets/enemies/sea/", "res://assets/effects/"]:
		ids.append_array(SpriteLibrary.ids_in(folder))
	ids.append_array(ItemsLayer.sprites())
	ids.append_array(WondersView.sprites(pilot))
	if Rescue.of(stage) != null:
		ids.append_array(CaptiveView.SPRITES)
	if DuoBook.has(stage.sortie):
		ids.append_array(DuoLayer.SPRITES)
	if stage.number == Survival.STAGE:
		ids.append_array([&"rag", &"rope"] as Array[StringName])      # quello che sventola dietro agli zombie
	for id in Roster.on_stage(stage):
		for part in SpriteLibrary.set_of(id):
			if part not in ids:
				ids.append(part)
	if stage.mission != null and stage.mission.kind == MissionData.Kind.ESCORT:
		ids.append_array([&"transport", &"transport_dead"] as Array[StringName])
	if stage.rocks != &"":
		ids.append(stage.rocks)
	if stage.number == Survival.STAGE:
		ids.append_array(Survival.TYPES.keys())
		ids.append_array(ItemsLayer.WAVE_ICONS.values())
	elif stage.has_boss():
		ids.append_array(BossView.sprites(stage.boss_type, stage.boss_look))
		if stage.boss_after != &"":
			ids.append_array(BossView.sprites(stage.boss_after, &""))
	return ids


## A schermo nero, tra un quadro e l'altro: sul web si aspetta il resto del gioco, poi si leggono le immagini a piccoli passi.
func _next_is_ready() -> bool:
	var next := sim.next_stage()
	if next == 0:
		return true
	if Game.tell_story(sim.stage.number, next):
		_get_ready(next)
		return false
	if ExtraPack.missing_for(next):
		if not ExtraPack.is_waiting():
			Game.save_progress(next, sim.next_checkpoint())      # se intanto la pagina si chiude, si riparte da lì
			ExtraPack.wait_for(next)
		return false
	return _get_ready(next)


## Mentre si legge la storia il lavoro va avanti: arrivano i pacchi, poi si leggono le immagini. Vero quando c'è tutto.
func _get_ready(next: int) -> bool:
	if ExtraPack.missing_for(next):
		for pack in ExtraPack.packs_for(next):
			ExtraPack.hurry(pack)
		return false
	if _loader == null:
		ExtraPack.open_songs(next)
		_loader = StageLoader.new(Campaign.stage(next), sim.pilot)
	return not _loader.step()


## Il capitolo che finisce con un'esplosione si chiude nel bianco, che cresce già prima della dissolvenza.
func _glare() -> float:
	if sim.sortie != null:      # finisce dopo gli scoppi, non a un tempo fisso
		return 0.0
	if sim.phase != Sim.Phase.CLEAR or Settings.reduced_flashes or not Campaign.chapter(Campaign.chapter_of(sim.stage.number)).blast \
			or not sim.stage.has_boss() or Campaign.story(sim.stage.number, Campaign.next_of(sim.stage.number)).is_empty():
		return 0.0
	return maxf(sim.fade, smoothstep(3.4, 4.8, sim.phase_t) * 0.6)


## Vero finché gli effetti si stanno preparando; il gioco intanto aspetta.
func _warming() -> bool:
	if _warm_up <= 0:
		if not _warm_samples():
			return false
		_blacken(1.0)
		return true
	if _warm_up == WARM_FRAMES:
		for id in Vfx.effect_ids():
			Vfx.play(id, camera.position)
	_blacken(1.0)
	_warm_up -= 1
	if _warm_up == 0:
		Vfx.clear()
		_weather = &""
	return true


func _clear_actors() -> void:
	Vfx.clear()
	for layer in living:
		layer.end()
	for uid in _views:
		_views[uid].remove()
	_views.clear()
	for a in _allies:
		_allies[a].remove()
	_allies.clear()
	for c in _cages:
		_cages[c].queue_free()
	_cages.clear()
	if is_instance_valid(boss):
		boss.remove()
	boss = null
	boss_show.clear()
	if is_instance_valid(player):
		player.remove()
		player.queue_free()
	player = null
	_drop_mate()
	wrecks.clear()
	falling.clear()
	items.clear()
	arsenal.clear()
	specials.clear()
	wonders.clear()
	foes.clear()


func _process(delta: float) -> void:
	if sim == null:
		return      # nel menu il mondo non si vede
	if _warming():
		return
	if sim.fade_dir > 0 and sim.fade > 0.95 and not _next_is_ready():
		_blacken(1.0)
		return
	pad.feed(sim)
	var dt := minf(delta, 0.1) * Vfx.time_scale
	var steps := maxi(1, ceili(dt / MAX_STEP))
	for i in steps:
		sim.step(dt / steps)
	if sim.playing:
		auto_quality.measure(delta)
	_hit_t -= dt
	_draw_world(dt)
	sound.update(delta)


## La vista accompagna l'aereo di lato: il campo si muove poco, nuvole, alberi e palazzi di più, e la quota si sente.
func _follow_player(dt: float) -> void:
	var want := 0.0
	if not Settings.reduced_motion:
		var side := clampf((sim.player.x - K.W / 2.0) / (K.W / 2.0 - Player.MARGIN), -1.0, 1.0)
		want = side * lerpf(1.0, absf(side), SWAY_EDGE) * K.SIDE_VIEW * clampf(visible_field().x / K.W, 1.0, SWAY_WIDE)
	var gap := _sway - want
	var pull := (_sway_v + SWAY_RATE * gap) * dt
	var fade := exp(-SWAY_RATE * dt)
	_sway = want + (gap + pull) * fade
	_sway_v = (_sway_v - SWAY_RATE * pull) * fade
	camera.position.x = K.W / 2.0 + _sway


func _draw_world(dt: float) -> void:
	scenery.set_progress(clampf(sim.progress(), 0.0, 1.0))
	_follow_player(dt)
	scenery.set_scroll(sim.scroll, _sway, dt)
	if scenery.theme.weather != _weather:
		_weather = scenery.theme.weather
		Vfx.ambient(_weather)
	sound.weather(_weather)
	_set_light(scenery.theme.actor_light)
	Vfx.set_world_motion(Vector2(0.0, sim.speed), Vector2(0.0, sim.speed * 0.4))
	for list: Array[Enemy] in [sim.air, sim.ground]:
		for e in list:
			_update_enemy(e, dt)
	_update_allies()
	for c in _cages:
		_cages[c].update()
	if player != null and player.plane != null and sim.playing:
		player.update(dt)
		scenery.clear_around(player.plane.global_position)
	_update_mate(dt)
	if boss != null and sim.boss != null:
		boss.update(dt)
	boss_show.update(dt, boss if sim.boss != null else null)
	for layer in living:
		layer.update(dt)
	wrecks.update(sim.scroll, sim.field_h, dt)
	falling.update(dt, sim.speed)
	items.update()
	if player != null:
		specials.update(dt, air_actors.modulate)
		wonders.update(dt, air_actors.modulate)
		arsenal.update(dt, air_actors.modulate)
	duet.update(dt)
	rags.update()
	bars.queue_redraw()
	_draw_shots()
	var glare := _glare()
	black.color = Color(Color.WHITE if glare > 0.0 else Color.BLACK, black.color.a)
	_blacken(clampf(maxf(sim.fade, glare), 0.0, 1.0))


## Buio fra un quadro e l'altro. Trasparente costerebbe comunque un giro di tutto lo schermo: allora si nasconde.
func _blacken(amount: float) -> void:
	black.color.a = amount
	black.visible = amount > 0.0


## Luce dello scenario sugli attori e su fumo e polvere. Il fuoco non si tinge: la luce la fa lui.
func _set_light(light: Color) -> void:
	air_actors.modulate = light
	ground_actors.modulate = light
	rags.modulate = light
	for layer in living:
		layer.modulate = light
	wrecks.modulate = light
	if absf(light.r - _light.r) + absf(light.g - _light.g) + absf(light.b - _light.b) > 0.02:
		_light = light
		# più la scena è buia, più la luna segna i bordi di aerei e navi; di giorno resta un filo di sole, che stacca il verde dalla giungla
		var dark := smoothstep(0.96, 0.80, light.get_luminance())
		var rim := Color(1.0, 0.95, 0.84).lerp(Color(0.62, 0.80, 1.0), dark)
		rim.a = maxf(0.32, dark)
		ActorView.fx_material().set_shader_parameter(&"rim", rim)
		Vfx.set_lighting(Color(1.25, 1.15, 1.0) * light, Color(0.32, 0.38, 0.46) * light)


func _update_enemy(e: Enemy, dt: float) -> void:
	var v := _views.get(e.uid) as ActorView
	if v == null:
		return
	if v is TentacleView:
		(v as TentacleView).update(dt)
		return
	if v is AircraftView:
		var angle := (PI / 2.0 if is_nan(e.heading) else e.heading) + PI / 2.0
		(v as AircraftView).place(Vector2(e.x, e.y), angle, rad_to_deg(e.bank) * 1.5, dt)
		(v as AircraftView).surface(e.rise)
	elif v is RockView:
		(v as RockView).update()
	else:
		(v as GroundView).update()
	if e.max_hp >= 4.0 and e.hp < e.max_hp * 0.75:
		v.show_damage(e.hp / e.max_hp, e.r)


func _update_allies() -> void:
	for a: Ally in _allies.keys():
		_allies[a].update()
		if sim.mission.state == Mission.State.OVER and a.y > sim.field_h + 100.0:
			_allies[a].remove()
			_allies.erase(a)


func _draw_shots() -> void:
	var t := Vfx.tracers
	t.begin()
	var mine: int = _style[&"player_heavy"] if sim.gun_level() >= 4 else _style[&"player"]
	for b in sim.player_shots:
		if b.petal:
			continue      # li disegna WondersView
		if sim.duo != null and (b.by == Duo.TWO or b.back):
			t.add(Vector2(b.x, b.y), Vector2(b.drift(), b.vy), _style[&"ally"] if b.by == Duo.TWO else mine, sim.gun.size, absf(b.from_y - b.y))
		else:
			t.add(Vector2(b.x, b.y), Vector2(b.drift(), b.vy), mine, sim.gun.size, sim.player.y - 8.0 - b.y)
	t.commit(sim.time)
	foes.update()


# ================= segnali della simulazione =================

func _on_enemy_added(e: Enemy) -> void:
	var v: ActorView
	if e.is_ground():
		v = GroundView.new().setup(e)
		ground_actors.add_child(v)
	elif e.kind == Enemy.Kind.TENTACLE:
		v = TentacleView.new().setup(e)
		air_actors.add_child(v)
		_views[e.uid] = v
		return
	elif e.kind == Enemy.Kind.ROCK:
		v = RockView.new().setup(e, shadows)
		air_actors.add_child(v)
	else:
		v = AircraftView.new().setup(e.id, shadows, 1.35 if e.kind == Enemy.Kind.BOMBER else 1.0)
		(v as AircraftView).join(air_actors)
	v.position = Vector2(e.x, e.y)
	_views[e.uid] = v
	if e.under and v is AircraftView:      # uno zombie che risale
		Vfx.play(&"splash_large", v.position, 0.6)


func _on_enemy_removed(e: Enemy) -> void:
	var v := _views.get(e.uid) as ActorView
	if v != null:
		v.remove()
		_views.erase(e.uid)


func _on_enemy_destroyed(e: Enemy) -> void:
	var at := Vector2(e.x, e.y)
	var v := Vector2(cos(e.heading), sin(e.heading)) * 60.0 if not e.is_ground() and not is_nan(e.heading) else Vector2.ZERO
	var plane := _views.get(e.uid) as AircraftView
	if plane != null:
		falling.add(plane, v)
	match e.kind:
		Enemy.Kind.PROP, Enemy.Kind.JET, Enemy.Kind.DART, Enemy.Kind.FIGHTER, Enemy.Kind.HELI:
			# Lo scoppio è circa il doppio dell'aereo: un ricognitore e un caccia pesante si distinguono anche quando esplodono.
			Vfx.play(&"explosion_fighter", at, clampf(SpriteLibrary.get_entry(e.id).size.x / 42.0, 0.6, 1.4), 0.0, v)
		Enemy.Kind.BOMBER:
			Vfx.play(&"explosion_bomber", at, 1.0, 0.0, v)
		Enemy.Kind.ZOMBIE:
			Vfx.play(&"burst_zombie", at, clampf(e.r / 13.0, 0.8, 1.8), 0.0, v)
		Enemy.Kind.SHIP:
			Vfx.play(&"explosion_ship", at, clampf(e.r / 24.0, 0.5, 1.2))
			wrecks.add(e)
		Enemy.Kind.TENTACLE:
			Vfx.play(&"burst_toxic", at, 0.9)
			var arm := _views.get(e.uid) as TentacleView
			if arm != null:
				arm.cut()
		Enemy.Kind.TORPEDO:
			Vfx.play(&"splash_large", at, 0.7)
		Enemy.Kind.ROCK:
			Vfx.play(&"explosion_small", at, e.r / 14.0)
			Vfx.play(&"impact_ground", at, e.r / 7.0)
		_:
			Vfx.play(&"explosion_ground" if e.heavy or e.kind == Enemy.Kind.RAIL else &"explosion_ground_small", at)
			wrecks.add(e)
	_kill_punch(e, at, v)


## Abbattere un mezzo medio o grosso si sente: anello, schegge e scossa in proporzione; il fermo immagine solo per i grossi.
func _kill_punch(e: Enemy, at: Vector2, velocity: Vector2) -> void:
	if e.kind == Enemy.Kind.TORPEDO or e.kind == Enemy.Kind.TENTACLE:
		return
	if e.max_hp >= HEAVY_HP or e.kind == Enemy.Kind.BOMBER or e.kind == Enemy.Kind.SHIP:
		Vfx.play(&"kill_heavy", at, clampf(e.r / 22.0, 0.8, 1.5), 0.0, velocity)
	elif e.max_hp >= MEDIUM_HP or e.r >= 17.0:
		Vfx.play(&"kill_medium", at, clampf(e.r / 15.0, 0.8, 1.5), 0.0, velocity)
		Vfx.shake(0.1)


func _on_enemy_fired(at: Vector2, angle: float, e: Enemy) -> void:
	if e.is_ground():
		Vfx.play(&"muzzle_flash", at, 0.9, angle + PI / 2.0)


func _on_impact(at: Vector2, e: Enemy) -> void:
	if e != null:
		var v := _views.get(e.uid) as ActorView
		if v != null:
			v.flash()
		if e.hp > 0.0:
			Vfx.play(&"impact_metal", at, 1.45 if e.max_hp >= MEDIUM_HP else 1.15, PI)
	elif _hit_t <= 0.0:
		_hit_t = 0.03
		Vfx.play(&"impact_metal", at, 1.5, PI)


func _on_explosion(at: Vector2, size: float, kind: Sim.Blast) -> void:
	# Durante la fine del boss gli scoppi li fa già la catena «boss_death».
	if kind == Sim.Blast.MISSILE:
		Vfx.play(&"explosion_small", at, size)
	elif kind == Sim.Blast.TOXIC:
		Vfx.play(&"burst_toxic", at, size)


func _on_mission_started(m: Mission) -> void:
	for a in m.allies:
		_allies[a] = AllyView.new().setup(a, sim.pilot.nation)
		ground_actors.add_child(_allies[a])


func _on_ally_hit(a: Ally, at: Vector2) -> void:
	Vfx.play(&"explosion_ground_small", at)
	if a.is_ship():
		Vfx.play(&"splash_large", at, 0.8)
	_allies[a].hurt()


func _on_ally_lost(a: Ally) -> void:
	var at := Vector2(a.x, a.y)
	Vfx.shake(0.3)
	if not a.is_ship():
		Vfx.play(&"explosion_ground", at, 1.2)
		return
	Vfx.play(&"explosion_ship", at, 1.1)
	wrecks.sink(a.id, SpriteLibrary.get_entry(&"transport_dead"), at, a.dir, a.wy)
	_allies[a].remove()
	_allies.erase(a)


func _on_prisoners_seen(c: Captive) -> void:
	_cages[c] = CaptiveView.new().setup(c)
	ground_actors.add_child(_cages[c])


func _on_prisoners_removed(c: Captive) -> void:
	if _cages.has(c):
		_cages[c].queue_free()
		_cages.erase(c)


## Le bombe che non trovano più niente da colpire scoppiano lo stesso.
func _on_bomb_landed(at: Vector2, a: Ally) -> void:
	if a.dead:
		Vfx.play(&"splash_large" if a.is_ship() else &"explosion_ground_small", at)


func _on_boss_arrived(b: Boss) -> void:
	boss = BossView.make(b).setup(b, shadows)
	(air_actors if b.place == Boss.Place.AIR else ground_actors).add_child(boss)


func _on_part_destroyed(_b: Boss, p: Boss.Part) -> void:
	Vfx.play(&"explosion_bomber", Vector2(p.x, p.y), 0.8)
	boss.break_part(p)


## La catena segue ciò che sta morendo e finisce con l'esplosione grande, poco prima che il boss sia dato per distrutto.
func _on_boss_dying(b: Boss) -> void:
	Vfx.play(&"boss_death", Vector2(b.x, b.y), 1.0, 0.0, Vector2.ZERO, boss.body())


func _on_boss_destroyed(_b: Boss) -> void:
	boss.sink(wrecks, falling)
	boss = null


## Lo stesso aereo del primo giocatore, con un'altra tinta: le immagini ci sono già di sicuro.
## La pausa dal telefono del secondo giocatore ferma e fa ripartire la partita di tutti e due.
func _on_mate_pause() -> void:
	if Game.state == Game.State.PLAY:
		Game.pause()
	elif Game.state == Game.State.PAUSE:
		Game.resume()


func _update_mate(dt: float) -> void:
	if sim.mate == null:
		_drop_mate()
		return
	if mate == null:
		mate = AircraftView.new().setup(sim.pilot.sprite, shadows)
		mate.z_index = _planes_z()
		air_actors.add_child(mate)
	var up := Wingman.flying(sim)
	mate.visible = up or sim.duo != null      # nella bolla si vede ancora
	mate.shadow.visible = mate.visible
	mate.place(Vector2(sim.mate.x, sim.mate.y), sim.mate.bank * 0.12, sim.mate.bank * 36.0, dt)
	var blink := sim.mate_inv > 0.0 and int(sim.mate_inv * 12.0) % 2 == 0
	mate.sprite.self_modulate = Color(1.0, 0.86, 0.58, 0.45 if blink else 1.0)


func _on_mate_fired() -> void:
	if mate != null:
		for tip in mate.entry.points("guns"):
			Vfx.play(&"muzzle_flash", mate.point(tip), 0.8, mate.rotation)


func _drop_mate() -> void:
	if is_instance_valid(mate):
		mate.remove()
	mate = null


func _on_lightning(_x: float) -> void:
	Vfx.flash(Color(0.75, 0.86, 1.0, 0.28))
	Vfx.shake(0.25)


func _on_player_hurt() -> void:
	Vfx.play(&"explosion_small", player.plane.position, 1.3)
	Vfx.shake(0.6)
	Vfx.hit_stop(0.08)
