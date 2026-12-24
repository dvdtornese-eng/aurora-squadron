extends SceneTree
## Il fuoco vario dei nemici (`FoeFire`): aspetti diversi per chi spara, colpi che svaniscono senza ferire, mine che si spaccano,
## raggi che si annunciano, mirano una volta sola e si spengono con chi li spara. Pochi secondi.
## godot --headless --path . --script res://tests/collaudo/prova_fuoco.gd

var _difetti := 0
var _regole := 0


func _initialize() -> void:
	_prova.call_deferred()


func _regola(vero: bool, testo: String) -> void:
	_regole += 1
	if not vero:
		_difetti += 1
	print("%s  %s" % ["ok " if vero else "NO ", testo])


func _nuova(quadro := 113) -> Sim:
	var game := root.get_node("Game")
	var profilo := root.get_node("Profile")
	profilo.load_from("user://fuoco_%d.json" % OS.get_process_id())
	profilo.tutorial_done = true
	game.start_sortie(quadro)
	var s: Sim = game.sim
	s.air.clear()
	s.ground.clear()
	s.inv = 0.0
	s.player.x = 180.0
	s.player.y = 500.0
	return s


## Quanta parte dei colpi di un quadro sono puntini rossi (x) e quante altre forme ci si incontra (y), facendo sparare chi ci si trova.
func _puntini(id: int) -> Vector2:
	var s := _nuova(id)
	var visti := {}
	var tutti := 0.0
	var rossi := 0.0
	for chi in Roster.on_stage(s.stage):
		if not FoeFire.GUNS.has(chi):
			continue
		var e := _nemico(s, chi)
		s.shooter = e
		for i in 24:
			s.time += 0.1
			s.add_enemy_shot(e.x, e.y, 0.0, 100.0)
			var look := s.enemy_shots[-1].look
			tutti += 1.0
			rossi += 1.0 if look == FoeFire.Look.ORB else 0.0
			visti[look] = true
	s.shooter = null
	visti.erase(FoeFire.Look.ORB)
	return Vector2(rossi / maxf(1.0, tutti), visti.size())


func _nemico(s: Sim, id: StringName, x := 180.0, y := 120.0) -> Enemy:
	var e := Spawner.new_enemy(Enemy.Kind.FIGHTER, id, 50.0, 16.0, 10)
	e.x = x
	e.y = y
	s.add_air(e)
	return e


func _prova() -> void:
	var s := _nuova()
	# la scala: si comincia coi puntini rossi, una forma nuova alla volta, e i puntini restano sempre la base
	var forme := {}
	for id: StringName in FoeFire.GUNS:
		forme[FoeFire.GUNS[id]] = true
	for id: StringName in FoeFire.BOSS_GUNS:
		_regola(FoeFire.BOSS_GUNS[id] in Ladder.FIRE.values(), "la forma di %s si impara nella campagna" % id)
	_regola(Ladder.FIRE.values().all(func(l: FoeFire.Look) -> bool: return forme.has(l)) and forme.size() == Ladder.FIRE.size(),
			"tutte le %d forme sono in mano a qualcuno, e nessuna arriva prima della sua lezione" % forme.size())
	var note := 0
	for n in range(1, Sorties.COUNT + 1):
		var id := Sorties.at(n)
		var ora := Ladder.learned(Sorties.card(id)).size() + (1 if n >= Sorties.number(Ladder.RAYS) else 0) + (1 if n >= Sorties.number(Ladder.SWEEPS) else 0)
		if ora - note > 1:
			_regola(false, "MISSION %d porta %d novità insieme" % [n, ora - note])
		note = ora
		var quota := _puntini(id)
		var minimo: float = [0.7, 0.6, 0.6, 0.45][Sorties.chapter_of(id) - 1]
		if Ladder.FIRE.has(id) and Ladder.FIRE[id] not in Ladder.fire(Sorties.card(id)):
			_regola(false, "MISSION %d: la forma nuova non la spara nessuno" % n)
		if quota.x < minimo or quota.y > 4.0 or n <= 2 and quota.x < 1.0:
			_regola(false, "MISSION %d: puntini rossi %.0f%%, altre forme %d" % [n, quota.x * 100.0, quota.y])
	_regola(note == Ladder.FIRE.size() + 2, "%d novità in tutta la campagna, mai due insieme" % note)
	var disegno: Dictionary = (load("res://scripts/view/foe_view.gd") as GDScript).get_script_constant_map()
	_regola(disegno.GLOW.size() == FoeFire.Look.size() and disegno.SIZE.size() == FoeFire.Look.size(), "ogni forma ha alone e misura")

	# svanito non ferisce
	s.enemy_shots.clear()
	var vite := s.lives
	var b := Shot.new(s.player.x, s.player.y, 0.0, 0.0)
	b.phases = true
	b.age = FoeFire.PHASE_SOLID + 0.1
	s.enemy_shots.append(b)
	Combat.resolve_enemy_shots(s)
	_regola(s.lives == vite and s.enemy_shots.size() == 1, "un colpo svanito attraversa senza ferire")
	b.age = 0.0
	Combat.resolve_enemy_shots(s)
	_regola(s.lives == vite, "e tornando pieno addosso non ferisce più")
	s.enemy_shots.clear()
	var c := Shot.new(s.player.x, s.player.y, 0.0, 0.0)
	c.phases = true
	s.enemy_shots.append(c)
	Combat.resolve_enemy_shots(s)
	_regola(s.lives == vite - 1, "quando è pieno ferisce")

	# mina
	s = _nuova()
	var mina := Shot.new(180.0, 150.0, 0.0, 80.0, 5.0)
	mina.split = FoeFire.SPLIT_AT
	mina.age = FoeFire.SPLIT_AT
	s.enemy_shots.append(mina)
	s.foe.step_shots(s, 0.016)
	_regola(s.enemy_shots.size() == 3, "la mina si spacca in tre")
	s.enemy_shots.clear()
	var vicina := Shot.new(s.player.x, s.player.y - 40.0, 0.0, 80.0, 5.0)
	vicina.split = 0.1
	vicina.age = 0.2
	s.enemy_shots.append(vicina)
	s.foe.step_shots(s, 0.016)
	_regola(s.enemy_shots.size() == 1, "non si spacca in faccia al giocatore")

	# raggi
	s = _nuova(32)
	var pilone := _nemico(s, &"raptor")
	var m := s.foe.add_ray(s, pilone)
	var mira := m.angle
	vite = s.lives
	for i in 50:
		s.foe.step_rays(s, 0.02)
	_regola(s.lives == vite and m.warn > 0.0, "durante l'avviso non ferisce")
	s.player.x = 60.0
	for i in 40:
		s.foe.step_rays(s, 0.02)
	_regola(s.lives == vite and is_equal_approx(m.angle, mira), "la mira è ferma: chi si sposta lo schiva")
	for i in 40:
		s.foe.step_rays(s, 0.02)
	_regola(m not in s.foe.rays, "poi si spegne")
	s.player.x = 180.0
	s.inv = 0.0
	var n := s.foe.add_ray(s, pilone)
	for i in 70:
		s.foe.step_rays(s, 0.02)
	_regola(s.lives == vite - 1 and n.warn <= 0.0, "chi ci resta dentro si brucia")
	s.foe.clear()
	n = s.foe.add_ray(s, pilone)
	pilone.dead = true
	s.foe.step_rays(s, 0.02)
	_regola(s.foe.rays.is_empty(), "abbattuto chi lo carica, il raggio non parte")
	s = _nuova(23)
	s.enemies_may_fire = true
	_nemico(s, &"raptor", 180.0, 90.0)
	s.foe._ray_wait = 0.0
	for i in 200:
		s.foe.step_rays(s, 0.02)
	_regola(s.foe.rays.is_empty(), "prima del quadro dei raggi nessun nemico comune ne spara")
	s = _nuova()
	s.enemies_may_fire = true
	var piu := 0
	for i in 6:
		_nemico(s, &"raptor", 50.0 + i * 50.0, 90.0)
	s.foe._ray_wait = 0.0
	for i in 1500:
		s.inv = 1.0
		s.foe.step_rays(s, 0.02)
		piu = maxi(piu, s.foe.rays.size())
	_regola(piu >= 1 and piu <= 2, "mai più di due raggi insieme (%d)" % piu)

	# secondo giocatore: le stesse regole del primo
	s = _nuova()
	Wingman.join(s)
	s.mate_inv = 0.0
	s.mate.x = 60.0
	s.mate.y = 500.0
	var f := Shot.new(s.mate.x, s.mate.y, 0.0, 0.0)
	f.phases = true
	f.age = FoeFire.PHASE_SOLID + 0.1
	s.enemy_shots.append(f)
	Combat.resolve_enemy_shots(s)
	f.age = 0.0
	Combat.resolve_enemy_shots(s)
	_regola(s.mate_lives == Wingman.LIVES, "un colpo svanito non ferisce il secondo giocatore")
	s.enemy_shots.clear()
	var largo := _nemico(s, &"raptor")
	s.player.x = 300.0
	s.mate_lives = Wingman.LIVES
	s.mate_inv = 0.0
	var p2 := s.foe.add_ray(s, largo)
	p2.angle = atan2(s.mate.y - largo.y, s.mate.x - largo.x)
	p2.turn = 0.0
	for i in 80:
		s.foe.step_rays(s, 0.02)
	_regola(s.mate_lives == Wingman.LIVES - 1, "il raggio brucia anche il secondo giocatore")

	print("TUTTO BENE" if _difetti == 0 else "ERRORI", ": %d difetti su %d regole" % [_difetti, _regole])
	quit(1 if _difetti > 0 else 0)
