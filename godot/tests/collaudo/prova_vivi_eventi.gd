extends SceneTree
## Eventi a sorpresa (LivingEvents): in ogni posto il primo arriva fra 8 e 25 secondi (o poco dopo, se deve aspettare il terreno
## adatto), ognuno dei suoi eventi parte, dura, disegna e se ne va; la partita non cambia (stesso `sim.rng`, punteggio, colpi,
## nemici); anche in qualità bassa con movimento e lampi ridotti.
## godot --headless --path godot --script res://tests/collaudo/prova_vivi_eventi.gd   (`-- dettagli` per la tabella e i tempi)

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
	var settings: Node = root.get_node("Settings")
	var motion: bool = settings.reduced_motion
	var flashes: bool = settings.reduced_flashes
	# la libreria degli effetti in gioco è già aperta: qui si apre a mano
	root.get_node("Vfx").has_effect(&"splash_large")
	var scenery: Node = load(SCENERY).instantiate()
	root.add_child(scenery)
	var layer: Node = load("res://scripts/environments/living/living_events.gd").new()
	layer.name = "LivingEvents"
	root.add_child(layer)
	var places: Dictionary = load("res://scripts/environments/living/living_events.gd").PLACES
	var campaign: GDScript = load("res://scripts/campaign/campaign.gd")
	var sim_script: GDScript = load("res://scripts/gameplay/sim.gd")
	var pilot: Resource = load("res://data/pilots/%s.tres" % campaign.PILOT_IDS[0])

	for n in NUMBERS:
		var stage: Resource = campaign.stage(n)
		var low := n % 2 == 0
		settings.reduced_motion = low
		settings.reduced_flashes = low
		# qualità 0 = bassa: i quadri pari si provano così
		scenery.setup(stage.scenery_id(), Vector2(360, 640), 0 if low else 2, stage.light)
		var sim: RefCounted = sim_script.new(pilot)
		sim.start(n)
		sim.phase = 1      # RUN
		sim.speed = campaign.speed_min(n)
		var dice: int = sim.rng.state
		var points: int = sim.points
		layer.begin(sim, scenery)
		var place: StringName = layer.place
		_check(places.has(place) and (places.get(place, []) as Array).size() >= 2, "%d: il posto %s non ha eventi suoi" % [n, place])
		_check(not layer.plan.is_empty(), "%d %s: niente in programma" % [n, place])
		if layer.plan.is_empty():
			layer.end()
			continue
		var due: float = layer.plan[0].at
		_check(due >= 8.0 and due <= 25.0, "%d %s: il primo evento è previsto a %.1f s" % [n, place, due])

		# il volo vero: il primo evento deve arrivare da sé
		var clock := 0.0
		while layer.played.is_empty() and clock < 45.0:
			_scroll(sim, scenery, STEP)
			layer.update(STEP)
			clock += STEP
		_check(not layer.played.is_empty(), "%d %s: in 45 secondi non è successo niente" % [n, place])
		var first := "%.1f s" % clock

		# tutti gli eventi del posto, uno per volta, dall'inizio alla fine
		var report := PackedStringArray()
		for kind: StringName in places.get(place, []):
			for e: Node in layer.live:
				e.queue_free()
			layer.live.clear()
			layer.plan.clear()
			var tries := 0
			var started: bool = layer.start(kind)
			while not started and tries < 40:
				for i in 20:
					_scroll(sim, scenery, STEP)
				layer.plan.clear()
				started = layer.start(kind)
				tries += 1
			_check(started, "%d %s: %s non trova posto" % [n, place, kind])
			if not started:
				continue
			# costo: tempo di un fotogramma con l'evento e senza
			var t := 0.0
			var frames := 0
			var spent := 0
			while not layer.live.is_empty() and t < 30.0:
				layer.plan.clear()
				_scroll(sim, scenery, STEP * 2.0)
				var before := Time.get_ticks_usec()
				layer.update(STEP * 2.0)
				spent += Time.get_ticks_usec() - before
				await process_frame
				t += STEP * 2.0
				frames += 1
			_check(layer.live.is_empty(), "%d %s: %s non finisce mai" % [n, place, kind])
			var mean := spent / float(maxi(frames, 1)) / 1000.0
			_check(mean < 1.0, "%d %s: %s costa %.3f ms a fotogramma" % [n, place, kind, mean])
			report.append("%s %.0f s %.3f ms (tentativi %d)" % [kind, t, mean, tries])

		_check(sim.rng.state == dice, "%d %s: ha usato il caso della partita" % [n, place])
		_check(sim.points == points and sim.coins.is_empty() and sim.kills == 0, "%d %s: ha toccato il punteggio" % [n, place])
		_check(sim.air.is_empty() and sim.ground.is_empty() and sim.player_shots.is_empty() and sim.enemy_shots.is_empty(), "%d %s: ha aggiunto roba alla battaglia" % [n, place])
		if detail:
			print("%2d %-18s primo a %s | %s" % [n, place, first, " | ".join(report)])
		layer.end()
		await process_frame
		_check(layer.live.is_empty() and layer.get_child_count() == 0, "%d: è rimasto qualcosa dopo la fine" % n)

	settings.reduced_motion = motion
	settings.reduced_flashes = flashes
	layer.queue_free()
	scenery.queue_free()
	if _errors.is_empty():
		print("EVENTI OK")
	for e in _errors:
		printerr("ERRORE ", e)
	await process_frame
	quit(0 if _errors.is_empty() else 1)


func _scroll(sim: RefCounted, scenery: Node, delta: float) -> void:
	sim.scroll += sim.speed * delta
	scenery.set_scroll(sim.scroll, 0.0, delta)
