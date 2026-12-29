class_name LivingEvents
extends LivingLayer
## Gli eventi a sorpresa (docs/SCENARI.md, «Gli eventi a sorpresa»): uno o due per volo, legati al posto, in un momento che cambia
## da un volo all'altro. La balena che salta, l'eruzione, il Kraken che trascina giù un veliero…
## Sono solo da vedere: stanno sul terreno sotto aerei e colpi, non usano `sim.rng`, non leggono né toccano il punteggio.
##
## Qui ci sono il calendario e le cose comuni; ogni evento è un nodo di `living_events_*.gd` che vive quanto dura e poi sparisce.
## Fumo, spruzzi, fuoco e polvere sono i campi di particelle del gioco (`VfxStage`) in una pila tutta loro: non rubano posto alle
## esplosioni della battaglia. Nelle prove: `force_at = 2.0` (e `force_kind`) fa partire subito un evento.

const Kit := preload("living_events_kit.gd")
const Sea := preload("living_events_sea.gd")
const Air := preload("living_events_sky.gd")
const Land := preload("living_events_land.gd")
const Strange := preload("living_events_strange.gd")

## Che cosa può succedere in ogni posto. Il calendario ne sceglie uno o due.
const PLACES: Dictionary[StringName, Array] = {
	&"coral_sea": [&"whale", &"submarine"],
	&"port_moresby": [&"storm", &"birds"],
	&"midway": [&"birds", &"whale"],
	&"toxic_bay": [&"geysers", &"wreck"],
	&"mutant_jungle": [&"birds", &"storm"],
	&"dead_fleet": [&"wreck", &"storm"],
	&"scrap_desert": [&"twister", &"collapse"],
	&"ruined_city": [&"collapse", &"birds"],
	&"machine_core": [&"arcs", &"collapse"],
	&"alien_shore": [&"portal", &"geysers"],
	&"hive_world": [&"geysers", &"portal"],
	&"volcano": [&"eruption", &"geysers"],
	&"glacier": [&"avalanche", &"birds"],
	&"moon": [&"meteors", &"lander"],
	&"deep_space": [&"station", &"meteors"],
	&"rotten_skies": [&"birds", &"searchlights"],
	&"guadalcanal": [&"birds", &"storm"],
	&"ironbottom_sound": [&"searchlights", &"wreck"],
	&"aleutians": [&"whale", &"avalanche"],
	&"santa_cruz": [&"twister", &"whale"],
	&"cape_esperance": [&"searchlights", &"submarine"],
	&"castle": [&"fireworks", &"birds"],
	&"eastern_solomons": [&"kraken", &"twister"],
}
## Il primo evento arriva fra questi secondi di volo; il secondo dopo un intervallo, più lungo nei quadri lunghi.
const FIRST := Vector2(8.0, 25.0)
const GAP_SHORT := Vector2(18.0, 27.0)
const GAP_LONG := Vector2(35.0, 70.0)
const SECOND_CHANCE := 0.75
## Se nel momento scelto il posto adatto non c'è (niente mare sotto la balena) si riprova fra poco, poi si rinuncia.
const RETRY := 1.0
const RETRIES := 14

## Per le prove: secondi dall'inizio del quadro a cui far partire subito un evento, e quale (vuoto: il primo del posto).
var force_at := -1.0
var force_kind := &""
## Che cosa è in programma ({at, kind, tries}), che cosa è in corso e che cosa è già partito.
var plan: Array[Dictionary] = []
var live: Array[Node2D] = []
var played: Array[StringName] = []
## Le particelle degli eventi; `front` è il nodo dove stanno gli eventi, sotto il fumo.
var stage: VfxStage
var back: Node2D

var _t := 0.0
var _last_now := 0.0
## I campioni di immagini e shader: si disegnano per qualche fotogramma e poi restano nascosti fino a fine volo.
var _warm: Array[Node2D] = []
var _warm_frames := 0


func _begin() -> void:
	_t = 0.0
	_last_now = 0.0
	plan.clear()
	live.clear()
	played.clear()
	var kinds: Array = PLACES.get(place, [])
	# dove il copione fa cadere fulmini veri (`Twist.BOLTS`) non se ne mettono di finti: si confonderebbero
	if sim.stage.screenplay.contains(Twist.WORD % Twist.BOLTS):
		kinds = kinds.filter(func(k: StringName) -> bool: return k != &"storm")
	if kinds.is_empty():
		return
	back = Node2D.new()
	add_child(back)
	stage = VfxStage.new()
	stage.name = "Puffs"
	add_child(stage)
	# qui il caso cambia da un volo all'altro anche sullo stesso quadro: sono solo da vedere, e la sorpresa deve restare tale
	rng.seed = hash([rng.seed, Time.get_ticks_usec()])
	var order := kinds.duplicate()
	if order.size() > 1 and rng.randf() < 0.45:
		order.reverse()
	var at := rng.randf_range(FIRST.x, FIRST.y)
	plan.append({at = at, kind = order[0], tries = 0})
	if rng.randf() < SECOND_CHANCE:
		var gap := GAP_SHORT if sim.stage.sortie > 0 else GAP_LONG
		plan.append({at = at + rng.randf_range(gap.x, gap.y), kind = order[order.size() - 1], tries = 0})
	# immagini e shader si preparano adesso, a schermo nero: in volo sarebbero uno scatto
	var seen: Array[StringName] = []
	for p in plan:
		if p.kind not in seen:
			seen.append(p.kind)
	_prepare(seen)


func _prepare(kinds: Array[StringName]) -> void:
	_warm.append(Kit.prepare(self, kinds))
	_warm_frames = 6


func _end() -> void:
	_warm.clear()
	plan.clear()
	live.clear()
	stage = null
	back = null


func _update(delta: float) -> void:
	if stage == null:
		return
	if _warm_frames > 0:
		_warm_frames -= 1
		if _warm_frames == 0:
			for s in _warm:
				s.visible = false
	if sim.phase != Sim.Phase.TUTORIAL:
		_t += delta
	if force_at >= 0.0 and _t >= force_at:
		force_at = -1.0
		plan.clear()
		var kind: StringName = force_kind if force_kind != &"" else (PLACES[place] as Array)[0]
		_prepare([kind] as Array[StringName])
		plan.append({at = _t, kind = kind, tries = 0, forced = true})
	for i in range(plan.size() - 1, -1, -1):
		var p := plan[i]
		# mentre c'è il boss non comincia niente di nuovo: si guarda lui
		if _t < p.at or not live.is_empty() or (sim.phase != Sim.Phase.RUN and not p.has("forced")):
			continue
		if start(p.kind):
			plan.remove_at(i)
		else:
			p.tries += 1
			p.at = _t + RETRY
			if p.tries > RETRIES:
				plan.remove_at(i)
	stage.motion = Vector2(0.0, sim.speed)
	for i in range(live.size() - 1, -1, -1):
		var e := live[i]
		if not e.call(&"tick", delta):
			live.remove_at(i)
			e.queue_free()
	# l'orologio degli effetti a volte riparte da zero: quello che restava si butta
	if Vfx._now < _last_now:
		stage.clear()
	_last_now = Vfx._now
	stage.tick(Vfx._now, delta)


## Fa partire un evento adesso. Falso se qui non c'è posto per lui.
func start(kind: StringName) -> bool:
	var e: Node2D = Kit.make(kind)
	if e == null:
		return false
	e.set(&"env", self)
	back.add_child(e)
	if not e.call(&"start"):
		back.remove_child(e)
		e.queue_free()
		return false
	e.call(&"tick", 0.0)
	live.append(e)
	played.append(kind)
	return true


## Quante particelle, rispetto al pieno.
func amount() -> float:
	return Vfx.density * (0.5 if quality == WorldScenery.Quality.LOW else 1.0)


func low() -> bool:
	return quality == WorldScenery.Quality.LOW


## Un soffio di particelle in un punto del campo.
func puff(layer: VfxLayer, at: Vector2, size := 1.0, angle := 0.0, velocity := Vector2.ZERO) -> void:
	Vfx.emit_layer(layer, stage, stage.to_global(at), size, angle, velocity, amount())


## Dove si vede un punto che sta a `height` unità sopra il terreno: la prospettiva dello scenario, più un filo di tre quarti.
func lift(at: Vector2, height: float) -> Vector2:
	var centre := Vector2(K.W * 0.5, sim.field_h * 0.5)
	return at + (at - centre) * height * WorldScenery.PERSP + Vector2(0.0, -0.45 * height)


func ground_at(at: Vector2) -> SceneryMap.Ground:
	return scenery.map.type_at(at.x, world_y(at.y))


func water(at: Vector2, radius: float) -> bool:
	return scenery.map.is_open_water(at.x, world_y(at.y), radius)


## Mare aperto e fondo tutto attorno: per chi salta, affiora o va a picco (i bassifondi intorno alle isole non bastano).
func deep(at: Vector2, radius: float) -> bool:
	for k in 17:
		var p := at if k == 16 else at + Vector2.from_angle(TAU * k / 8.0) * radius * (1.0 if k < 8 else 0.5)
		if ground_at(p) != SceneryMap.Ground.DEEP_WATER:
			return false
	return true


## Una scossa leggera (spenta da sé con il movimento ridotto) e un suono lontano.
func rumble(strength: float, sound: StringName = &"", volume := 0.4) -> void:
	Vfx.shake(strength)
	if sound != &"":
		Audio.suona(sound, Vector2.INF, volume)
