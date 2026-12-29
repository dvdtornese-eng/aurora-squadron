extends SceneTree
## Bersagli dello scenario (LivingTargets): in ogni posto nascono complessi, i colpi del giocatore li distruggono e pagano punti,
## il premio di gruppo arriva, la partita non cambia (stesso `sim.rng`, colpi non consumati) e il costo resta piccolo.
## godot --headless --path godot --script res://tests/collaudo/prova_vivi_bersagli.gd   (`-- dettagli` per la tabella)

const NUMBERS: Array[int] = [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 20, 21, 22, 23, 24, 25, 26, 27]
const SCENERY := "res://scenes/environments/world_scenery.tscn"
const STEP := 1.0 / 30.0

var _errors: PackedStringArray = []


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, text: String) -> void:
	if not ok:
		_errors.append(text)


func _run() -> void:
	var detail := "dettagli" in OS.get_cmdline_user_args()
	var scenery: Node = load(SCENERY).instantiate()
	root.add_child(scenery)
	var layer: Node = load("res://scripts/environments/living/living_targets.gd").new()
	layer.name = "LivingTargets"
	root.add_child(layer)
	if not layer.has_method("_key"):
		printerr("ERRORE il livello dei bersagli è vuoto")
		quit(1)
		return
	var catalog: GDScript = load("res://scripts/environments/living/living_targets_catalog.gd")
	var campaign: GDScript = load("res://scripts/campaign/campaign.gd")
	var sim_script: GDScript = load("res://scripts/gameplay/sim.gd")
	var shot_script: GDScript = load("res://scripts/gameplay/shot.gd")
	var pilot: Resource = load("res://data/pilots/%s.tres" % campaign.PILOT_IDS[0])

	var total_spawned := 0
	for n in NUMBERS:
		var stage: Resource = campaign.stage(n)
		scenery.setup(stage.scenery_id(), Vector2(360, 640), 1, stage.light)
		var sim: RefCounted = sim_script.new(pilot)
		sim.start(n)
		sim.phase = 1      # RUN
		sim.speed = 60.0
		layer.begin(sim, scenery)
		var place: StringName = layer.place
		_check(catalog.PLACES.has(place), "%d: il posto %s non ha complessi suoi" % [n, place])
		# ogni immagine delle ricette esiste nell'atlante del tema
		for recipe: Dictionary in catalog.groups(place):
			for spec: Array in recipe.get("base", []) + recipe.parts:
				if spec[0] != "@plane":
					_check(layer._key(spec[0]) != "", "%d %s: manca l'immagine %s" % [n, place, spec[0]])
		var dice: int = sim.rng.state
		var points: int = sim.points
		var worst := 0
		var spent := 0
		var frames := 0
		var seen_groups := {}
		var fired := 0
		var kept := 0
		# 90 secondi di volo, sparando a ventaglio su tutta la larghezza
		while frames < int(90.0 / STEP):
			sim.scroll += sim.speed * STEP
			scenery.set_scroll(sim.scroll, 0.0, STEP)
			if frames % 4 == 0:
				var x := 12.0 + fmod(frames * 6.5, 336.0)
				var shot: RefCounted = shot_script.new(x, sim.field_h - 60.0, 0.0, -600.0, 3.0)
				shot.damage = 3.0
				shot.from_y = shot.y
				sim.player_shots.append(shot)
				fired += 1
			for s: RefCounted in sim.player_shots:
				s.y += s.vy * STEP
			sim.player_shots = sim.player_shots.filter(func(s: RefCounted) -> bool: return s.y > -20.0)
			kept = sim.player_shots.size()
			var before := Time.get_ticks_usec()
			layer.update(STEP)
			var took := Time.get_ticks_usec() - before
			spent += took
			worst = maxi(worst, took)
			_check(sim.player_shots.size() == kept, "%d: un colpo del giocatore è stato consumato" % n)
			for g: RefCounted in layer.groups:
				seen_groups[g.get_instance_id()] = g.title
			frames += 1
		var titles := {}
		for t: String in seen_groups.values():
			titles[t] = true
		total_spawned += layer.spawned
		var mean := spent / float(frames) / 1000.0
		if detail:
			print("%2d %-18s complessi %2d (%d tipi: %s) distrutti %3d, completi %d, punti %d, medio %.3f ms, peggiore %.2f ms" % [n, place,
				layer.spawned, titles.size(), ", ".join(titles.keys()), layer.destroyed, layer.cleared, sim.points - points, mean, worst / 1000.0])
		_check(layer.spawned >= 5, "%d %s: solo %d complessi in 90 secondi" % [n, place, layer.spawned])
		_check(titles.size() >= 2, "%d %s: un solo tipo di complesso" % [n, place])
		_check(layer.destroyed >= 6, "%d %s: solo %d bersagli distrutti" % [n, place, layer.destroyed])
		_check(layer.cleared >= 1, "%d %s: nessun complesso completato" % [n, place])
		_check(sim.points > points and sim.points - points == sim.scenery_points, "%d: punti fuori da scenery_points" % n)
		_check(sim.rng.state == dice, "%d: il livello ha usato il caso della partita" % n)
		_check(sim.coins.is_empty() and sim.kills == 0 and sim.combo == 0, "%d: monete, abbattimenti o combo" % n)
		_check(mean < 0.6, "%d: %.3f ms a fotogramma" % [n, mean])

		# la bomba spazza tutto ciò che si vede
		var visible_alive := 0
		for g: RefCounted in layer.groups:
			for p: RefCounted in g.parts:
				if not p.dead and p.at.y > 10.0 and p.at.y < sim.field_h - 10.0:
					visible_alive += 1
		var was: int = layer.destroyed
		sim.bomb_dropped.emit(Vector2(180, 500))
		for i in 40:
			layer.update(STEP)
		_check(layer.destroyed - was >= visible_alive, "%d: la bomba ha lasciato bersagli in piedi" % n)

		# contro il boss e in addestramento non nasce niente
		sim.phase = 3
		var count: int = layer.spawned
		for i in 300:
			sim.scroll += sim.speed * STEP
			layer.update(STEP)
		_check(layer.spawned == count, "%d: complessi nati durante il boss" % n)
		layer.end()
		_check(not sim.bomb_dropped.get_connections().size() > 0, "%d: segnale della bomba rimasto agganciato" % n)
	print("complessi in tutto: ", total_spawned)
	layer.queue_free()
	scenery.queue_free()
	if _errors.is_empty():
		print("BERSAGLI OK")
	for e in _errors:
		printerr("ERRORE ", e)
	await process_frame
	quit(0 if _errors.is_empty() else 1)
