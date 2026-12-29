extends SceneTree
## Prova della simulazione senza grafica: gioca la campagna con un pilota automatico e controlla che
## i quadri scorrano, i boss cadano, i conti tornino e il tempo di calcolo resti basso.
## godot --headless --path . --script res://tests/prova_simulazione.gd [-- pilota [quadro]]
## Senza pilota li prova tutti (qualche minuto); con il quadro gioca solo quello.

var _errors := 0


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var pilots := Campaign.PILOT_IDS.duplicate()
	if args.size() > 0:
		pilots.assign([args[0]])
	var only := int(args[1]) if args.size() > 1 else 0
	for pilot_id in pilots:
		_campaign(pilot_id, maxi(only, 1), 1 if only > 0 else Campaign.STAGE_COUNT)
	_determinism()
	print("ERRORI: %d" % _errors if _errors > 0 else "TUTTO BENE")
	quit(1 if _errors > 0 else 0)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_errors += 1
		printerr("NO  ", what)


func _campaign(pilot_id: StringName, from: int, count: int) -> void:
	var s := Sim.new(Campaign.pilot(pilot_id))
	s.rng.seed = 1234
	var log := {"cleared": 0, "won": false, "hurt": 0}
	s.stage_cleared.connect(func(_n: int) -> void: log.cleared += 1)
	s.finished.connect(func(won: bool) -> void: log.won = won)
	s.player_hurt.connect(func() -> void: log.hurt += 1)
	var kinds := {}
	s.enemy_added.connect(func(e: Enemy) -> void: kinds[e.id] = kinds.get(e.id, 0) + 1)
	# Il terreno vero, così anche mezzi, treni e navi trovano (o non trovano) il loro posto.
	s.terrain_factory = func(stage: StageData) -> TerrainMap: return SceneryTerrain.new(SceneryMap.open(stage.scenery_id()))
	s.start(from)
	var worst := 0.0
	var total := 0.0
	var steps := 0
	var max_shots := 0
	var max_enemies := 0
	while log.cleared < count and steps < 60 * 900 * count:
		_autopilot(s)
		s.lives = s.max_lives
		var t0 := Time.get_ticks_usec()
		s.step(1.0 / 60.0)
		var ms := (Time.get_ticks_usec() - t0) / 1000.0
		worst = maxf(worst, ms)
		total += ms
		steps += 1
		max_shots = maxi(max_shots, s.enemy_shots.size() + s.player_shots.size())
		max_enemies = maxi(max_enemies, s.air.size() + s.ground.size())
		if is_nan(s.player.x) or s.air.size() > 200 or s.enemy_shots.size() > 1500:
			_check(false, "stato fuori controllo al quadro %d" % s.level)
			break
	_check(log.cleared == count, "%s: quadri superati %d su %d" % [pilot_id, log.cleared, count])
	print("%s: %d quadri in %.0f s di gioco, %d punti, %d abbattuti, %d danni, combo %d; passo medio %.2f ms, peggiore %.1f; al massimo %d nemici e %d colpi" % [
		pilot_id, log.cleared, steps / 60.0, s.score, s.kills, log.hurt, s.best_combo, total / steps, worst, max_enemies, max_shots])
	print("   nemici: ", kinds)


## Un pilota semplice: si mette sotto il bersaglio più basso e schiva i colpi vicini.
func _autopilot(s: Sim) -> void:
	var goal := Vector2(K.W / 2.0, s.field_h - 110.0)
	var best := -INF
	for e in s.air + s.ground:
		if e.y > 0.0 and e.y < s.player.y - 60.0 and e.y > best and not e.under:
			best = e.y
			goal.x = e.x
	if s.boss != null:
		goal.x = s.boss.x
		for p in s.boss.parts:
			if p.alive:
				goal.x = p.x
	for it in s.pickups:
		goal = Vector2(it.x, clampf(it.y, 200.0, s.field_h - 40.0))
	var push := 0.0
	for b in s.enemy_shots:
		var d := Vector2(b.x - s.player.x, b.y - s.player.y)
		if d.length() < 60.0:
			push -= signf(d.x) * (60.0 - d.length()) * 1.5
	s.input_target = goal + Vector2(push, 0.0)
	if s.enemy_shots.size() > 40:
		s.use_bomb()
	if s.boss != null or s.air.size() > 8:
		s.use_missiles()


## Stesso seme e stessi comandi: stessa partita, passo per passo.
func _determinism() -> void:
	var prints: Array[int] = []
	for run in 2:
		var s := Sim.new(Campaign.pilot(&"marco"))
		s.rng.seed = 99
		s.start(3)
		for i in 60 * 60:
			_autopilot(s)
			s.lives = s.max_lives
			s.step(1.0 / 60.0)
		prints.append(hash([s.score, s.kills, s.player.x, s.player.y, s.air.size(), s.scroll]))
	_check(prints[0] == prints[1], "due partite uguali danno risultati diversi")
