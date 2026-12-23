extends SceneTree
## Battaglie sullo sfondo (LivingBattle): in ogni posto le immagini esistono, ogni scena della sua scheda nasce e si vede, la
## guerra va avanti da sola (a terra o in mare, e in aria), la partita non cambia (né `sim.rng` né punti né colpi), niente
## errori di script e il costo resta piccolo.
## godot --headless --path godot --script res://tests/collaudo/prova_vivi_battaglie.gd   (`-- dettagli` per la tabella)

const NUMBERS: Array[int] = [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 20, 21, 22, 23, 24, 25, 26, 27]
const SCENERY := "res://scenes/environments/world_scenery.tscn"
const STEP := 1.0 / 30.0
const PACKS := "res://platforms/web/pacchi.json"


## Conta gli errori di script: da soli non fermano la prova.
class Errors extends Logger:
	var seen: PackedStringArray = []

	func _log_error(_function: String, file: String, line: int, code: String, rationale: String, _editor_notify: bool,
			_error_type: int, _backtraces: Array[ScriptBacktrace]) -> void:
		if file.contains("living_battle") and seen.size() < 20:
			seen.append("%s:%d %s %s" % [file.get_file(), line, code, rationale])


var _errors: PackedStringArray = []


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, text: String) -> void:
	if not ok:
		_errors.append(text)


## Il pacco di un file secondo `platforms/web/pacchi.json`: il primo che lo nomina, se no «flight».
func _pack_of(path: String, packs: Dictionary) -> String:
	var file := path.trim_prefix("res://")
	for pack: String in packs:
		for pattern: String in packs[pack]:
			if file.match(pattern.trim_prefix("~")):
				return pack
	return "flight"


func _run() -> void:
	var detail := "dettagli" in OS.get_cmdline_user_args()
	var log := Errors.new()
	OS.add_logger(log)
	var scenery: Node = load(SCENERY).instantiate()
	root.add_child(scenery)
	var layer: Node = load("res://scripts/environments/living/living_battle.gd").new()
	root.add_child(layer)
	var places: GDScript = load("res://scripts/environments/living/living_battle_places.gd")
	var campaign: GDScript = load("res://scripts/campaign/campaign.gd")
	var sim_script: GDScript = load("res://scripts/gameplay/sim.gd")
	var pilot: Resource = load("res://data/pilots/%s.tres" % campaign.PILOT_IDS[0])
	var worst_mean := 0.0
	var packs: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(PACKS))

	for n in NUMBERS:
		var stage: Resource = campaign.stage(n)
		scenery.setup(stage.scenery_id(), Vector2(360, 640), 2, stage.light)
		var sim: RefCounted = sim_script.new(pilot)
		sim.start(n)
		sim.phase = 1      # RUN
		sim.speed = 60.0
		var dice: int = sim.rng.state
		var points: int = sim.points
		layer.begin(sim, scenery)
		var place: StringName = layer.place
		var cfg: Dictionary = places.of(place)
		_check(not cfg.get("surface", []).is_empty() and not cfg.get("air", []).is_empty(), "%d %s: senza scene sue" % [n, place])
		for id: StringName in cfg.get("art", []) + cfg.get("air_art", []):
			_check(layer.has_art(id), "%d %s: manca l'immagine %s" % [n, place, id])
		# nel browser il quadro ha solo il pacco del volo e quelli dei capitoli fin lì: niente immagini di capitoli dopo
		for id: StringName in layer._art:
			var path: String = layer._art[id].tex.resource_path
			var pack := _pack_of(path, packs)
			var allowed: bool = pack == "flight" or (n == 20 and pack == "zombies") \
					or (n != 20 and n > 1 and pack.begins_with("chapter_") and pack.to_int() <= campaign.chapter_of(n))
			_check(allowed, "%d %s: %s sta nel pacco %s" % [n, place, path.trim_prefix("res://"), pack])

		# un minuto e mezzo di volo
		var spent := 0
		var worst := 0
		var frames := 0
		var alive := 0
		var seen := {}
		var most := 0
		while frames < int(90.0 / STEP):
			sim.scroll += sim.speed * STEP
			scenery.set_scroll(sim.scroll, 0.0, STEP)
			var before := Time.get_ticks_usec()
			layer.update(STEP)
			var took := Time.get_ticks_usec() - before
			spent += took
			worst = maxi(worst, took)
			frames += 1
			if frames % 15 == 0:
				var stats: Dictionary = layer.stats()
				most = maxi(most, stats.sprites)
				if stats.sprites > 0 or stats.particles > 0:
					alive += 1
				for s: RefCounted in layer._scenes:
					seen[s.get_instance_id()] = s.airborne
		var born: int = layer.stats().born
		var air := seen.values().count(true)
		var share := alive / (frames / 15.0)
		var mean := spent / float(frames) / 1000.0
		worst_mean = maxf(worst_mean, mean)
		_check(born >= 10, "%d %s: solo %d scene in 90 secondi" % [n, place, born])
		_check(air >= 3 and seen.size() - air >= 3, "%d %s: %d scene in aria, %d a terra o in mare" % [n, place, air, seen.size() - air])
		_check(share > 0.85, "%d %s: sotto c'è qualcosa solo il %d%% del tempo" % [n, place, roundi(share * 100.0)])
		_check(most <= 190, "%d %s: %d sagome insieme" % [n, place, most])

		# ogni scena della scheda, una per volta, nasce e fa qualcosa
		for list: String in ["surface", "air"]:
			for recipe: Dictionary in cfg.get(list, []):
				layer.begin(sim, scenery)
				layer._scenes.clear()
				layer.calm = false
				layer._air_t = 1000.0
				layer._next_wy = layer.world_y(-100000.0)
				layer.force(recipe, 100.0, layer.world_y(260.0), list == "air")
				var drawn := 0
				var busy := 0
				for i in int(5.0 / STEP):
					layer._next_wy = layer.world_y(-170.0 - 1.0)
					layer._air_t = 1000.0
					layer.update(STEP)
					drawn = maxi(drawn, layer.stats().sprites)
					busy = maxi(busy, layer.stats().particles + layer.stats().shots)
				_check(drawn > 0 or busy > 0, "%d %s: la scena %s non si vede" % [n, place, recipe.kind])

		_check(sim.rng.state == dice, "%d: il livello ha usato il caso della partita" % n)
		_check(sim.points == points and sim.coins.is_empty() and sim.enemy_shots.is_empty() and sim.air.is_empty(), "%d: il livello ha toccato la partita" % n)

		# con il boss o quando si sta quieti non nasce niente di nuovo
		layer.begin(sim, scenery)
		sim.boss = load("res://scripts/gameplay/boss.gd").new()
		var before_boss: int = layer.stats().born
		for i in 600:
			sim.scroll += sim.speed * STEP
			layer.update(STEP)
		_check(layer.stats().born == before_boss, "%d: scene nate durante il boss" % n)
		sim.boss = null
		if detail:
			print("%2d %-18s scene %2d (%d in aria), sotto qualcosa %3d%%, sagome al più %3d, medio %.3f ms, peggiore %.2f ms" % [n, place,
					born, air, roundi(share * 100.0), most, mean, worst / 1000.0])
		_check(mean < 0.9, "%d: %.3f ms a fotogramma" % [n, mean])
		layer.end()

	OS.remove_logger(log)
	for e in log.seen:
		_errors.append("script: " + e)
	layer.queue_free()
	scenery.queue_free()
	print("media peggiore: %.3f ms a fotogramma" % worst_mean)
	if _errors.is_empty():
		print("BATTAGLIE OK")
	for e in _errors:
		printerr("ERRORE ", e)
	await process_frame
	quit(0 if _errors.is_empty() else 1)
