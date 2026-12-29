class_name Sim
extends RefCounted
## La partita, senza grafica né suoni: si avanza con step(dt) e si guarda da fuori.
## Tiene lo stato e l'ordine dei sistemi; le regole stanno in scripts/combat, scripts/ai e scripts/campaign.
## Chi disegna legge i campi e ascolta i segnali; nessuno da fuori modifica lo stato, se non con i comandi in fondo.
## Coordinate: campo largo 360, y verso il basso, 640 di altezza di riferimento (field_h quella visibile).

# ---- svolgimento ----
signal stage_started(number: int)
signal stage_cleared(number: int)
signal phase_changed(phase: Phase)
signal tutorial_changed(step: StringName)
## Fine partita, un istante dopo l'abbattimento o alla fine della dissolvenza dell'ultimo quadro.
signal finished(won: bool)
# ---- nemici ----
signal enemy_added(e: Enemy)
signal enemy_removed(e: Enemy)
signal enemy_destroyed(e: Enemy)
signal enemy_fired(at: Vector2, angle: float, e: Enemy)
signal new_threat(id: StringName)
## Squadriglia intera o treno intero.
signal group_destroyed(last: Enemy)
signal boss_arrived(b: Boss)
signal boss_enraged(b: Boss)
signal boss_part_destroyed(b: Boss, p: Boss.Part)
signal boss_dying(b: Boss)
signal boss_destroyed(b: Boss)
## Il boss passa a una nuova fase (1 corazza saltata, 2 furia), lancia il suo attacco speciale, una sua bomba scoppia.
signal boss_phase(b: Boss, stage: int)
signal boss_special(b: Boss, title: String)
signal boss_blast(at: Vector2, radius: float)
# ---- missioni ----
signal mission_started(m: Mission)
signal mission_ended(m: Mission)
signal ally_hit(a: Ally, at: Vector2)
signal ally_lost(a: Ally)
signal bomb_released(at: Vector2)
signal bomb_landed(at: Vector2, a: Ally)
# ---- prigionieri ----
## La gabbia entra nello schermo, si apre, o esce dal basso ancora chiusa.
signal prisoners_seen(c: Captive)
signal prisoners_freed(c: Captive)
signal prisoners_lost(c: Captive)
## La gabbia (aperta o no) non c'è più.
signal prisoners_removed(c: Captive)
# ---- svolte di un quadro (`Twist`) ----
## Comincia una svolta; vuota quando finisce.
signal twist_changed(kind: StringName)
## Un ordine del quadro è finito.
signal order_done
## Dove sta per cadere un fulmine, e quando cade.
signal lightning_warned(x: float)
signal lightning_fell(x: float)
## L'asso entra in campo, e se ne va: abbattuto o no.
signal ace_arrived(e: Enemy)
signal ace_left(e: Enemy, down: bool)
# ---- giocatore ----
signal player_fired(gun: int)
signal player_hurt
signal player_destroyed
signal shield_broken
## È entrata in azione l'abilità del pilota (vedi `Perks`).
signal perk_used
signal boost_ended
signal combo_raised(multiplier: float)
signal pickup_taken(it: Pickup)
signal coin_picked(at: Vector2)
signal bomb_dropped(at: Vector2)
signal missiles_launched
## Bomba o missili chiesti quando sono finiti.
signal weapon_empty
# ---- secondo giocatore (vedi Wingman) ----
signal mate_fired
signal mate_hurt(at: Vector2)
signal mate_downed(at: Vector2)
# ---- armi raccolte e mosse speciali (vedi Arsenal e Specials) ----
signal weapon_taken(id: StringName)
signal weapon_ended(id: StringName)
## Una raffica di razzi pesanti è partita; i gregari hanno sparato.
signal rockets_fired
signal wings_fired
## Un razzo pesante è scoppiato.
signal rocket_burst(at: Vector2, radius: float)
## Un fulmine: la prima è la sua origine, le altre i punti che tocca in fila.
signal zap(path: PackedVector2Array)
signal special_ready
signal special_used(kind: StringName, title: String)
signal special_ended(kind: StringName)
## Un colpo della mossa in corso: un taglio da un punto all'altro, un razzo che cade, un'onda che parte.
signal special_beat(at: Vector2, to: Vector2)
# ---- effetti ----
## Un colpo del giocatore a segno su un nemico, o sul boss se `e` è nullo.
signal impact(at: Vector2, e: Enemy)
signal explosion(at: Vector2, size: float, kind: Blast)

enum Phase { TUTORIAL, RUN, WARN, BOSS, CLEAR }
enum Blast { MISSILE, BOSS_CHAIN, TOXIC }

const MAX_STEP := 0.033
## Quando il polso del volo è in cima: di quanto cresce la cadenza dei nemici, e di quanti gradi si allarga la porta alle riserve.
const EDGE_FIRE := 0.4
const EDGE_CROWD := 2.5
const OVER_DELAY := 1.1
## Parte del quadro in cui la tensione sale; nell'ultimo tratto resta al massimo.
const CLIMB := 0.92
## Una comparsa senza posto ci riprova ogni tante unità di strada, e per quante al massimo.
const RETRY_EVERY := 24.0
const RETRY_FOR := 400.0
## Chi riparte dal boss ha almeno quest'arma e la corazza al massimo: senza, il boss sarebbe un muro.
const BOSS_RETRY_GUN := 4
## Secondi tra l'allarme e il boss in posizione: l'arma potenziata comincia a scadere solo dopo.
const BOSS_ENTRY := 6.4
## Punti per la fine di un quadro senza boss, per grado di difficoltà.
const END_BONUS := 1500

# ---- impostazione ----
var pilot: PilotData
var gun: Gun
var stage: StageData
var mode := Difficulty.of(&"normal")
## La difficoltà più bassa con cui si è volata questa campagna.
var flown_on := &"normal"
var terrain := TerrainMap.new()
## Chi crea la mappa del terreno per un quadro: (StageData) -> TerrainMap. Senza, è mare aperto.
var terrain_factory := Callable()
var field_h := K.H
var rng := RandomNumberGenerator.new()

# ---- comandi del giocatore, aggiornati da chi legge tastiera, dito o controller ----
var input_axis := Vector2.ZERO
## Si vola con levetta o tasti: i colpi che passerebbero di poco accanto a un nemico lo prendono (`Combat.bend_shots`).
var aim_help := false
var input_target := Vector2.INF

# ---- quadro ----
## Quanto è duro, da 1 a 11: lo usano vite, punti e boss. Quale quadro sia lo dice `stage.number`.
var level := 1
## Lo stesso, con la virgola: da qui andatura e fuoco dei nemici. Nella campagna ci si aggiunge il passo di chi gioca.
var grade := 1.0
## Quanto più fitto si spara lungo la strada: lo decide `Pacer`, e fuori dalla campagna è 1.
var heat := 1.0
## Quanto più a lungo regge ogni nemico, allo stesso modo.
var hide := 1.0
## Il passo di chi gioca (`Pacer`): si dà prima di decollare, e solo nella campagna.
var pace := 0.0
## Di quanti gradi il boss è più duro o più tenero di com'è disegnato.
var boss_grade := 0.0
var phase := Phase.RUN
var phase_t := 0.0
var playing := false
var time := 0.0
var scroll := 0.0
var speed := 48.0
var stage_length := 1.0
var stage_origin := 0.0
## Quanto il quadro è avanzato verso il boss, come tensione da 0 a 1.
var intensity := 0.0
var difficulty := 0.0
var enemies_may_fire := false
var shot_speed := 95.0
var fire_pause := 1.4
var script_cues: Array[Screenplay.Cue] = []
var next_cue := 0
## Chi fa ogni parte del copione in questo momento (vedi Roster): lo aggiorna ogni comparsa.
var cast: Dictionary[StringName, StringName] = {}
## Comparse che aspettano un posto adatto: mare libero per una nave, binario per un treno.
var waiting_cues: Array[Screenplay.Cue] = []
var _retry_at := 0.0
var tutorial: Tutorial
## Scorta o difesa di questo quadro; nulla se non ne ha.
var mission: Mission
## Le gabbie dei prigionieri; nulle nei quadri che non ne hanno.
var rescue: Rescue
## La modalità a ondate; nulla nella campagna.
var survival: Survival
## Il quadro della campagna che si sta volando; nullo nei capitoli e nelle ondate.
var sortie: Sortie
## Lo stesso quadro, se è una partita per due; altrimenti nullo.
var duo: Duo
## La regola che è cambiata in questo tratto.
var twist := Twist.new(0)
## Tiene vivo il cielo quando il copione tace. Solo nella campagna.
var filler := Filler.new(0)
## Nero dello schermo tra un quadro e l'altro: 1 tutto nero.
var fade := 1.0
var fade_dir := -1
## Come si era all'inizio del quadro e, da quando suona l'allarme, sotto «boss», come si era lì.
var checkpoint: Dictionary = {}
## Vero se in questo quadro si è ripartiti dal boss.
var from_boss := false

# ---- in campo ----
var player := Player.new()
## A chi mira il nemico che sta pensando: il giocatore, e nelle partite per due a volte l'altro.
var prey := player
var air: Array[Enemy] = []
var ground: Array[Enemy] = []
var trains: Array[Enemy.Train] = []
var player_shots: Array[Shot] = []
var enemy_shots: Array[Shot] = []
## Aspetto, modi di fare e raggi del fuoco nemico.
var foe := FoeFire.new()
## Il nemico che sta pensando in questo momento: i colpi che nascono sono suoi.
var shooter: Enemy
var missiles: Array[Missile] = []
var pickups: Array[Pickup] = []
var coins: Array[Coin] = []
var boss: Boss
var boss_brain: BossBrain
## Vero da quando, caduto il primo boss, tocca al secondo (`StageData.boss_after`).
var second_boss := false
var director := Director.new()

# ---- secondo giocatore: nullo quando si vola da soli ----
var mate: Player
## Vero se in questo volo c'è stato un secondo giocatore: il volo non va in classifica.
var had_mate := false
## Dove il dito del secondo giocatore sta portando il suo aereo; INF se non l'ha ancora mosso.
var mate_goal := Vector2.INF
var mate_shield := 0.0
## Vero se l'arma raccolta, la mossa speciale o la salva di missili in corso sono del secondo aereo.
var weapon_by_mate := false
var special_by_mate := false
var salvo_by_mate := false
var mate_lives := 0
## Secondi di invulnerabilità rimasti, e fra quanto rientra chi è caduto.
var mate_inv := 0.0
var mate_back_t := 0.0
var mate_gun_cd := 0.0

# ---- giocatore ----
var lives := 3
var max_lives := 5
## Colpi presi in questo volo.
var hits := 0
## Secondi di invulnerabilità rimasti.
var inv := 2.0
var shield := 0.0
var shield_time := K.SHIELD_TIME
var boost := 0
var boost_t := 0.0
var boost_time := K.BOOST_TIME
var bombs := 2
var missile_stock := 3
var gun_cd := 0.0
var auto_missile_cd := 0.0
var salvo_left := 0
var salvo_t := 0.0
var bomb_t := 0.0
## Ondate della bomba ancora in arrivo, e fra quanto.
var echo_left := 0
var echo_t := 0.0
## Carica dell'abilità del pilota, in secondi.
var perk_t := 0.0
## Arma raccolta (vuoto: le mitragliatrici dell'aereo), quanto le resta e quanto durava.
var weapon: StringName = &""
var weapon_t := 0.0
var weapon_time := 1.0
var weapon_cd := 0.0
## Fin dove arriva il raggio, dall'alto.
var beam_end := -20.0
## Secondi alla prossima cassa d'armi, e l'ultima arrivata.
var crate_t := Arsenal.FIRST_CRATE
var last_crate: StringName = &""
## Le armi che possono arrivare in questo quadro (`Ladder`).
var arsenal: Array[StringName] = []
## Il caso delle armi è a parte: non sposta quello dei nemici e dei bonus.
var arsenal_rng := RandomNumberGenerator.new()
## Carica della mossa speciale, da 0 a 1; secondi rimasti e durata di quella in corso.
var charge := Specials.START
var special_t := 0.0
var special_time := 1.0
var special_cd := 0.0
var special_at := Vector2.ZERO
## Chi la mossa in corso ha già colpito.
var special_hit: Dictionary = {}
## I pezzi della mossa in corso, secondo quale (vedi `Wonders`): bersagli segnati, trombe d'aria, tagli. E quanti ne ha già fatti.
var special_marks: Array[Wonders.Mark] = []
var special_count := 0

# ---- punteggio ----
var score := 0
## Quanti dei punti di questo quadro vengono dai bersagli dello scenario.
var scenery_points := 0
var points := 0
var kills := 0
var coin_count := 0
var combo := 0
var combo_t := 0.0
var combo_time := K.COMBO_TIME
var best_combo := 0
var multiplier := 1.0
var recent_kills: Array[float] = []
var _distance_before := 0.0
var _stage_points := 0

# ---- testi e lampi per l'interfaccia ----
var pops: Array[Pop] = []
var _purse: Pop
var _purse_sum := 0
var banner := ""
var banner_sub := ""
var banner_t := 0.0
var message := ""
var message_t := 0.0
var multiplier_flash := 0.0
var flash_t := 0.0
var hurt_t := 0.0

var supply_cd := 10.0
## Quanto del grado viene dal corredo (`Pacer.lead`): la strada non ne tiene conto, così un quadro dura uguale per tutti.
var _pace_kit := 0.0
## Quando è comparso l'ultimo oggetto di ogni tipo (`Loot.pick_kind`).
var last_aid: Dictionary[StringName, float] = {}
var medic_cd := 0.0
var _supply_check := 1.0
var _over_t := 0.0
var _over := false
## Caduto in un quadro bonus: la partita non finisce, si passa al quadro dopo con quello che si aveva entrando.
var _swept := false
var _seen: Dictionary[StringName, bool] = {}
var _next_uid := 1


## Scritta che sale dal punto in cui è successo qualcosa («+120», «COMBO x2»).
class Pop extends RefCounted:
	var x: float
	var y: float
	var text: String
	var color: Color
	var size: int
	var life: float
	var t := 0.0


func _init(pilot_data: PilotData) -> void:
	pilot = pilot_data
	gun = Gun.of(pilot.gun)
	lives = pilot.armor
	max_lives = pilot.armor + 2
	bombs = pilot.start_bombs
	missile_stock = pilot.start_missiles
	shield_time = K.SHIELD_TIME * pilot.shield_mult
	boost_time = K.BOOST_TIME * pilot.boost_mult
	combo_time = K.COMBO_TIME * pilot.combo_mult
	perk_t = pilot.phase_shift      # si decolla con l'abilità pronta
	arsenal_rng.seed = 7


## Da chiamare prima di `start`: in volo la difficoltà non cambia.
func set_mode(m: Difficulty) -> void:
	mode = m
	flown_on = m.id
	lives = pilot.armor + m.armor
	max_lives = lives + 2


# ================= inizio e quadri =================

## `from` è un punto di ripresa. Se contiene «boss» si salta il quadro e si riparte dal suo allarme.
func start(number: int, from: Dictionary = {}, with_tutorial := false) -> void:
	playing = true
	if not from.is_empty():
		_distance_before = float(from.get("distance", 0.0))
		flown_on = Difficulty.easier(mode.id, StringName(str(from.get("mode", mode.id))))
		_equip(from)
	_enter_stage(number)
	if from.has("boss"):
		_skip_to_boss(from.boss)
	elif with_tutorial and number == 1:
		_begin_tutorial()


func _begin_tutorial() -> void:
	tutorial = Tutorial.new()
	banner_t = 0.0
	set_phase(Phase.TUTORIAL)
	tutorial_changed.emit(tutorial.current())


## La modalità a ondate al posto della campagna: un quadro solo, senza fine, senza punti di ripresa.
func start_survival() -> void:
	playing = true
	survival = Survival.new()
	_enter_stage(Survival.STAGE)


## Un quadro della campagna. Finisce lì, senza punti di ripresa. L'addestramento può aprire il primo.
func start_sortie(id: int, with_tutorial := false) -> void:
	playing = true
	duo = Duo.new(id) if DuoBook.has(id) else null
	sortie = duo if duo != null else Sortie.new(id)
	_enter_stage(Sorties.place_of(id))
	sortie.watch(self)
	if with_tutorial:
		_begin_tutorial()


func _equip(from: Dictionary) -> void:
	points = int(from.get("points", 0))
	bombs = clampi(int(from.get("bombs", 0)), bombs, pilot.max_bombs)
	missile_stock = maxi(missile_stock, int(from.get("missiles", 0)))
	coin_count = int(from.get("coins", 0))
	best_combo = int(from.get("combo", 0))


func _skip_to_boss(from: Dictionary) -> void:
	from_boss = true
	_equip(from)
	boost = maxi(int(from.get("gun", 1)), BOSS_RETRY_GUN) - 1
	boost_t = boost_time + BOSS_ENTRY
	lives = max_lives
	second_boss = int(from.get("second", 0)) == 1
	scroll = stage_length
	next_cue = script_cues.size()
	speed = Campaign.speed_max(grade)
	intensity = 1.0
	difficulty = Campaign.difficulty_max(grade)
	_meet_boss()


## Suona l'allarme: da qui in poi chi cade può ripartire dal boss.
func _meet_boss() -> void:
	checkpoint.boss = _equipment()
	checkpoint.boss.gun = gun_level()
	if second_boss:
		checkpoint.boss.second = 1
	set_phase(Phase.WARN)
	show_banner("WARNING", "GIANT ENEMY INBOUND", 3.2)
	if mission != null:
		mission.resupply(self)


## Caduto il primo, suona di nuovo l'allarme per il secondo. Un attimo di respiro, con un aiuto a chi ne ha bisogno.
func next_boss() -> void:
	second_boss = true
	enemy_shots.clear()
	foe.clear()
	if lives < max_lives:
		add_pickup(&"med", K.W / 2.0 - 30.0, -10.0)
	add_pickup(&"bomb", K.W / 2.0 + 30.0, -30.0)
	add_pickup(&"shield", K.W / 2.0, -50.0)
	_meet_boss()


## Il nome e il tipo del boss che sta per arrivare, o che è in campo.
func boss_type() -> StringName:
	return stage.boss_after if second_boss else stage.boss_type


func boss_title() -> String:
	return stage.boss_after_name if second_boss else stage.boss_name


## Un quadro senza boss finisce con la strada.
func _reach_end() -> void:
	if sortie != null:
		sortie.reach_end(self)
		return
	enemy_shots.clear()
	foe.clear()
	set_phase(Phase.CLEAR)
	show_banner("%s CLEAR" % stage.place(), "+%s POINTS" % K.fmt_int(add_points(END_BONUS * level)), 4.2)
	stage_cleared.emit(stage.number)


func skip_tutorial() -> void:
	if tutorial != null:
		_end_tutorial()


func _end_tutorial() -> void:
	tutorial = null
	_clear_field()
	bombs = pilot.start_bombs
	missile_stock = pilot.start_missiles
	boost = 0
	points = 0
	kills = 0
	coin_count = 0
	combo = 0
	best_combo = 0
	multiplier = 1.0
	stage_origin = scroll
	_distance_before = -scroll      # la strada dell'addestramento non fa punti
	inv = 2.5
	_seen.clear()
	set_phase(Phase.RUN)
	_introduce()
	tutorial_changed.emit(&"")


func _enter_stage(number: int) -> void:
	_distance_before += scroll
	if _swept:
		_recover()
	from_boss = false
	stage = Campaign.stage(number) if sortie == null else Sorties.card(sortie.id)
	level = stage.level()
	var kit := 0.0 if sortie == null or duo != null else Pacer.lead(pilot, Sorties.number(sortie.id))
	grade = float(level) if stage.grade == 0.0 else maxf(0.5, stage.grade + pace + kit)
	boss_grade = pace + kit + (0.0 if sortie == null else SortieTuning.TRIM.get(sortie.id, 0.0))
	heat = 1.0 if sortie == null else Pacer.heat(grade) * (Duo.HEAT if duo != null else 1.0)
	hide = 1.0 if sortie == null else Pacer.hide(grade) * (Duo.HIDE if duo != null else 1.0)
	arsenal = Arsenal.IDS if survival != null else Ladder.weapons(stage)
	foe.enter(stage)
	twist = Twist.new(stage.sortie)
	filler = Filler.new(stage.sortie)
	scroll = stage.start
	stage_origin = stage.start
	_distance_before -= stage.start
	stage_length = stage.length()
	intensity = 0.0
	difficulty = Campaign.difficulty_min(grade)
	_pace_kit = kit
	speed = Campaign.speed_min(grade - kit)
	_clear_field()
	if terrain_factory.is_valid():
		terrain = terrain_factory.call(stage)
	mission = Mission.new(stage.mission, terrain) if stage.mission != null else null
	rescue = Rescue.of(stage)
	player.x = K.W / 2.0
	player.y = field_h - 120.0
	player.bank = 0.0
	input_target = Vector2.INF
	Wingman.new_stage(self)
	inv = 2.5
	supply_cd = 8.0
	fade = 1.0
	fade_dir = -1
	script_cues = Screenplay.build(stage)
	next_cue = 0
	cast = Roster.cast_at(stage)
	waiting_cues.clear()
	_retry_at = 0.0
	_stage_points = points
	scenery_points = 0
	checkpoint = _checkpoint_at(number, _distance_before) if survival == null and sortie == null else {}
	set_phase(Phase.RUN)
	if survival == null:
		_introduce()
	else:
		survival.begin(self)
	stage_started.emit(number)


## Dopo una caduta in un bonus: com'era l'aereo quando ci è entrato, tranne i punti e le monete fatti lì dentro.
func _recover() -> void:
	_swept = false
	playing = true
	player.dead = false
	lives = checkpoint.lives
	bombs = checkpoint.bombs
	missile_stock = checkpoint.missiles
	boost = 0
	boost_t = 0.0


func _checkpoint_at(number: int, distance: float) -> Dictionary:
	var ck := _equipment()
	ck.merge({"stage": number, "distance": distance, "mode": String(flown_on)})
	return ck


func _equipment() -> Dictionary:
	return {"points": points, "bombs": bombs, "missiles": missile_stock, "coins": coin_count, "combo": best_combo, "lives": lives}


## Il quadro che si vola dopo questo; 0 se il volo finisce qui.
func next_stage() -> int:
	return Campaign.next_of(stage.number) if sortie == null else 0


## Quello che si avrà all'inizio del prossimo quadro, a quadro finito.
func next_checkpoint() -> Dictionary:
	var ck := _checkpoint_at(Campaign.next_of(stage.number), _distance_before + scroll)
	if _swept:
		for what: String in ["lives", "bombs", "missiles"]:
			ck[what] = checkpoint[what]
	return ck


func _introduce() -> void:
	if sortie != null:
		show_banner(sortie.goal.name, "%s · %s" % [stage.place(), sortie.goal.type_name()], 2.4)
		return
	show_banner(stage.place(), stage.heading(), 2.4)


func _clear_field() -> void:
	for e in air:
		enemy_removed.emit(e)
	for e in ground:
		enemy_removed.emit(e)
	air.clear()
	ground.clear()
	trains.clear()
	player_shots.clear()
	enemy_shots.clear()
	foe.clear()
	missiles.clear()
	pickups.clear()
	coins.clear()
	pops.clear()
	boss = null
	boss_brain = null
	second_boss = false
	if rescue != null:
		for c in rescue.captives:
			prisoners_removed.emit(c)
		rescue.captives.clear()
	salvo_left = 0
	echo_left = 0
	Arsenal.drop_weapon(self)
	Specials.stop(self)
	crate_t = Arsenal.FIRST_CRATE
	last_crate = &""
	recent_kills.clear()


# ================= avanzamento =================

## Quanto più fitto si spara adesso su chi vola senza un graffio (`Director.edge`).
func edge_fire() -> float:
	return 1.0 + EDGE_FIRE * director.edge


func step(dt: float) -> void:
	dt = minf(dt, MAX_STEP)
	time += dt
	_step_phase(dt)
	if _step_fade(dt):
		return
	_step_scroll(dt)
	_step_timers(dt)
	enemies_may_fire = playing and (phase == Phase.RUN or phase == Phase.BOSS)
	var foe_dt := dt * Specials.time_factor(self)
	# Oltre 1 arriva solo il passo di chi vola senza un graffio: i nemici sparano ancora più fitto, il resto si ferma lì.
	shot_speed = (90.0 + 95.0 * minf(1.25, difficulty)) * mode.shot_speed
	fire_pause = lerpf(2.2, 0.75, sqrt(minf(1.25, difficulty))) / mode.fire_rate
	if phase == Phase.RUN:
		fire_pause /= heat * edge_fire()
	if sortie != null:
		shot_speed *= Pacer.rush(grade)
	if playing:
		score = points + int((_distance_before + scroll) / 10.0)
		if duo != null:
			duo.steer(self, dt)
		if duo == null or not duo.down[Duo.ONE]:
			player.move(dt, input_axis, input_target, pilot.speed, field_h)
		Combat.fire_guns(self, dt)
		Wingman.step(self, dt)
		Arsenal.step(self, dt)
		Specials.step(self, dt)
		Perks.step(self, dt)
		director.step(self, dt)
		_run_script()
		twist.step(self, dt)
		filler.step(self, dt)
		if duo != null:
			duo.tick(self, dt)
		if boss != null:
			BossFight.step(self, dt * Specials.boss_time(self))
	if mission != null:
		mission.step(self, dt)
	if rescue != null:
		rescue.step(self, dt)
	Combat.bend_shots(self, dt)
	_step_shots(player_shots, dt)
	_step_shots(enemy_shots, foe_dt)
	foe.step_shots(self, foe_dt)
	AirAI.step(self, foe_dt)
	GroundAI.step(self, foe_dt)
	foe.step_rays(self, foe_dt)
	Combat.resolve_player_shots(self)
	if playing:
		Combat.step_missiles(self, dt)
	Combat.step_coins(self, dt)
	if bomb_t > 0.7:
		enemy_shots.clear()
		foe.clear()
	_sweep()
	Combat.resolve_enemy_shots(self)
	Combat.step_pickups(self, dt)


func _step_phase(dt: float) -> void:
	if _over or _swept:
		_over_t += dt
		if _over_t >= OVER_DELAY:
			if _swept and fade_dir == 0:
				fade_dir = 1
			elif take_defeat():
				finished.emit(false)
	if not playing:
		return
	if sortie != null:
		sortie.step(self)
	match phase:
		Phase.TUTORIAL:
			if not tutorial.step(self, dt):
				_end_tutorial()
		Phase.RUN when survival != null:
			survival.step(self, dt)
		Phase.RUN:
			var p := progress()
			intensity = clampf(p / CLIMB, 0.0, 1.0)
			difficulty = lerpf(Campaign.difficulty_min(grade), Campaign.difficulty_max(grade), intensity)
			if p >= 1.0:
				if stage.has_boss():
					_meet_boss()
				else:
					_reach_end()
		Phase.WARN:
			phase_t += dt
			if phase_t > 3.4:
				BossFight.begin(self)
				set_phase(Phase.BOSS)
		Phase.CLEAR:
			phase_t += dt
			intensity = maxf(0.0, intensity - dt * 0.4)
			if (sortie.finale(self, dt) if sortie != null else phase_t > 4.8) and fade_dir == 0 and fade <= 0.0:
				fade_dir = 1
	supply_cd -= dt
	medic_cd -= dt
	_supply_check -= dt
	if _supply_check <= 0.0:
		_supply_check = 1.0
		Loot.support_check(self)


## Vero se la partita è finita con la dissolvenza dell'ultimo quadro.
func _step_fade(dt: float) -> bool:
	if fade_dir == 0:
		return false
	fade = clampf(fade + fade_dir * dt / 0.9, 0.0, 1.0)
	if fade_dir > 0 and fade >= 1.0:
		var next := next_stage()
		if next == 0:
			fade_dir = 0
			playing = false
			finished.emit(sortie == null or sortie.state == Sortie.State.WON)
			return true
		_enter_stage(next)
	elif fade_dir < 0 and fade <= 0.0:
		fade_dir = 0
	return false


func _step_scroll(dt: float) -> void:
	var target := 60.0
	if phase == Phase.RUN:
		target = lerpf(Campaign.speed_min(grade - _pace_kit), Campaign.speed_max(grade - _pace_kit), intensity)
		if twist.kind == Twist.RUSH:
			target *= Twist.RUSH_SPEED
		if mission != null and mission.state == Mission.State.RUNNING:
			target = mission.data.speed
		if survival != null:
			target = 62.0 + 38.0 * intensity
	elif phase == Phase.CLEAR:
		var next := next_stage()
		target = Campaign.speed_min(Campaign.stage(next).level() if next > 0 else level)
	speed += (target - speed) * minf(1.0, dt * (2.0 if phase == Phase.RUN else 0.8))
	scroll += speed * dt


func _step_timers(dt: float) -> void:
	inv = maxf(0.0, inv - dt)
	shield = maxf(0.0, shield - dt)
	message_t = maxf(0.0, message_t - dt)
	banner_t = maxf(0.0, banner_t - dt)
	hurt_t = maxf(0.0, hurt_t - dt)
	flash_t = maxf(0.0, flash_t - dt)
	multiplier_flash = maxf(0.0, multiplier_flash - dt)
	bomb_t = maxf(0.0, bomb_t - dt)
	if combo_t > 0.0:
		combo_t -= dt
		if combo_t <= 0.0:
			combo = 0
			multiplier = 1.0
	if playing and boost > 0:
		boost_t -= dt
		if boost_t <= 0.0:
			boost = 0
			boost_t = 0.0
			pop(player.x, player.y - 34.0, "POWER DOWN", Color("ff9f6b"), 13, 0.8)
			boost_ended.emit()
	var kept := 0
	for q in pops:
		q.t += dt
		q.y -= 34.0 * dt
		if q.t < q.life:
			pops[kept] = q
			kept += 1
	pops.resize(kept)


func _run_script() -> void:
	if phase != Phase.RUN:
		return
	var p := progress()
	if not waiting_cues.is_empty() and scroll >= _retry_at:
		_retry_at = scroll + RETRY_EVERY
		var still := waiting_cues.filter(func(c: Screenplay.Cue) -> bool: return not Spawner.run_cue(self, c))
		# Chi si presenta per la prima volta aspetta quanto serve; gli altri, passato il loro momento, si saltano.
		waiting_cues = still.filter(func(c: Screenplay.Cue) -> bool: return c.top or (p - c.at) * stage_length < RETRY_FOR)
	while next_cue < script_cues.size() and script_cues[next_cue].at <= p:
		if sortie != null and not Pacer.enters(grade + EDGE_CROWD * director.edge, script_cues[next_cue]):
			next_cue += 1
			continue
		if not Spawner.run_cue(self, script_cues[next_cue]):
			waiting_cues.append(script_cues[next_cue])
		next_cue += 1


func _step_shots(list: Array[Shot], dt: float) -> void:
	var kept := 0
	for b in list:
		b.x += b.drift() * dt
		b.y += b.vy * dt
		b.age += dt
		if b.y > -20.0 and b.y < field_h + 20.0 and b.x > -K.SHOT_OUT and b.x < K.W + K.SHOT_OUT:
			list[kept] = b
			kept += 1
	list.resize(kept)


## Toglie chi è distrutto o uscito dal campo.
func _sweep() -> void:
	for list: Array[Enemy] in [air, ground]:
		var top := -INF if list == air else -260.0
		var kept := 0
		for i in list.size():
			var e := list[i]
			e.flash = maxf(0.0, e.flash - 1.0 / 60.0)
			if e.dead or e.gone or e.y >= field_h + 60.0 or e.y <= top:
				enemy_removed.emit(e)
			else:
				list[kept] = e
				kept += 1
		list.resize(kept)


# ================= per i sistemi =================

func gun_level() -> int:
	return mini(K.MAX_GUN, 1 + boost)


## Avanzamento del quadro verso il boss, da 0 a 1 (oltre 1 durante il boss).
func progress() -> float:
	return (scroll - stage_origin) / stage_length


func total_distance() -> int:
	return roundi(_distance_before + scroll)


## Dà punti al giocatore secondo la difficoltà. Restituisce quelli veri, da scrivere sullo schermo.
func add_points(base: float) -> int:
	var v := roundi(base * mode.score)
	points += v
	return v


## Punti fatti dall'inizio di questo quadro.
## Punti presi dai bersagli dello scenario (LivingTargets). Valgono nel punteggio ma non per le stelle: vedi `Sortie.worth`.
func scenery_bonus(base: float) -> int:
	var v := add_points(base)
	scenery_points += v
	return v


func stage_points() -> int:
	return points - _stage_points


## Riga del terreno, appena sopra lo schermo, su cui compaiono mezzi e navi.
func spawn_line() -> float:
	return scroll + K.H + 40.0


func set_phase(p: Phase) -> void:
	phase = p
	phase_t = 0.0
	phase_changed.emit(p)


func add_air(e: Enemy) -> void:
	_add_enemy(e, air)


func add_ground(e: Enemy) -> void:
	_add_enemy(e, ground)


func _add_enemy(e: Enemy, list: Array[Enemy]) -> void:
	e.uid = _next_uid
	_next_uid += 1
	e.role = e.id
	e.id = cast.get(e.id, e.id)
	Spawner.dress(self, e)
	list.append(e)
	enemy_added.emit(e)


func add_enemy_shot(x: float, y: float, vx: float, vy: float, r := 4.0, from_boss := false) -> void:
	var b := Shot.new(x, y, vx, vy, r)
	b.boss = from_boss
	foe.dress(self, b, shooter)
	enemy_shots.append(b)


## Sceglie a chi mira un nemico (nullo: il boss).
func look_for_prey(e: Enemy) -> void:
	if duo != null:
		prey = duo.prey(self, e)


## Colpo di un nemico verso il giocatore.
func aimed_shot(e: Enemy, x: float, y: float, v: float, r := 4.0, spread := 0.0) -> void:
	var a := atan2(prey.y - y, prey.x - x) + spread
	add_enemy_shot(x, y, cos(a) * v, sin(a) * v, r)
	enemy_fired.emit(Vector2(x, y), a, e)


func add_pickup(kind: StringName, x: float, y: float, supply := false) -> void:
	last_aid[kind] = time
	pickups.append(Pickup.new(kind, x, y, rng.randf() * 6.0, supply))


## Un nemico si annuncia una volta, nel quadro in cui debutta. `role` è la parte: si annuncia chi la fa.
## La squadriglia che apre la campagna non si annuncia.
func announce(role: StringName) -> void:
	var id: StringName = cast.get(role, role)
	if _seen.has(id) or tutorial != null:
		return
	_seen[id] = true
	if id != Spawner.SQUAD_IDS[0] and Roster.debuts(id, stage):
		new_threat.emit(id)


func pop(x: float, y: float, text: String, color := Color.WHITE, size := 13, life := 0.72) -> void:
	var q := Pop.new()
	q.x = clampf(x, 24.0, K.W - 24.0)
	q.y = y
	q.text = text
	q.color = color
	q.size = size
	q.life = life
	pops.append(q)
	if pops.size() > 28:
		pops.remove_at(0)


## Le monete prese di fila fanno una scritta sola, di fianco all'aereo, che somma: una per moneta si ammucchiavano.
func pop_coins(points: int, p := player) -> void:
	if not pops.has(_purse) or _purse.t > 0.45:
		pop(p.x, p.y, "", Color("ffd84a"), 12, 0.8)
		_purse = pops[-1]
		_purse_sum = 0
	_purse_sum += points
	_purse.text = "+" + K.fmt_int(_purse_sum)
	_purse.x = clampf(p.x + 34.0, 24.0, K.W - 24.0)
	_purse.y = p.y - 6.0
	_purse.t = minf(_purse.t, 0.12)      # ogni moneta la tiene accesa


func say(text: String, seconds: float) -> void:
	message = text
	message_t = seconds


func show_banner(title: String, sub: String, seconds: float) -> void:
	banner = title
	banner_sub = sub
	banner_t = seconds


## Vero, una volta sola, se l'aereo è abbattuto e la fine della partita non è ancora stata annunciata.
func take_defeat() -> bool:
	var pending := _over
	_over = false
	return pending


func lose() -> void:
	if survival != null and survival.revive(self) or duo != null and duo.fall(self, Duo.ONE):
		return
	playing = false
	player.dead = true
	_swept = stage.bonus and Campaign.next_of(stage.number) > 0
	_over = not _swept
	_over_t = 0.0
	player_destroyed.emit()


# ================= di chi è =================

## L'aereo di chi ha lanciato o raccolto: il secondo se vola ancora, altrimenti il primo.
func plane_of(of_mate: bool) -> Player:
	return mate if of_mate and Wingman.flying(self) else player


func weapon_plane() -> Player:
	return plane_of(weapon_by_mate)


func special_plane() -> Player:
	return plane_of(special_by_mate)


## L'aereo in volo più vicino a quel punto: è lui che raccoglie.
func nearest_plane(at: Vector2) -> Player:
	if duo != null and duo.down[Duo.ONE]:
		return mate
	return plane_of(Wingman.flying(self) and at.distance_squared_to(Vector2(mate.x, mate.y)) < at.distance_squared_to(Vector2(player.x, player.y)))


# ================= comandi del giocatore =================

func use_special() -> bool:
	return not _grounded() and Specials.use(self)


func use_bomb() -> bool:
	return not _grounded() and Combat.use_bomb(self)


func use_missiles() -> bool:
	return not _grounded() and Combat.use_missiles(self)


## Vero se il primo giocatore è nella bolla, in una partita per due.
func _grounded() -> bool:
	return duo != null and duo.down[Duo.ONE]
