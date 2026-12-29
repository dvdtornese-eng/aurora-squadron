extends SceneTree
## Piloti e aerei: schede complete, immagini e pacchi al loro posto, armi e abilità che fanno quello che dicono.
## Una riga per regola, uscita 1 se una è rotta.
## godot --headless --path . --script res://tests/prova_piloti.gd   (pochi secondi)

const DT := 1.0 / 60.0

var _errors := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_cards()
	_bursts()
	_wings()
	_cannon()
	_fangs()
	_combo()
	_waves()
	_seekers()
	_regrowth()
	_phase()
	_rockets()
	_tank()
	_monsoon()
	_daredevil()
	print("TUTTO BENE" if _errors == 0 else "ERRORI: %d" % _errors)
	quit(mini(_errors, 1))


func _check(ok: bool, what: String) -> void:
	_errors += 0 if ok else 1
	print("  ok  " if ok else "  NO  ", what)


## Una partita ferma: niente nemici, si aggiungono a mano.
func _sim(pilot: StringName) -> Sim:
	var s := Sim.new(Campaign.pilot(pilot))
	s.start(1)
	s.script_cues.clear()
	s.fade = 0.0
	s.fade_dir = 0
	return s


func _target(s: Sim, x: float, y: float, hp: float) -> Enemy:
	var e := Enemy.new()
	e.x = x
	e.y = y
	e.hp = hp
	e.max_hp = hp
	s.air.append(e)
	return e


## Un colpo solo, fermo dove si vuole, contro quello che c'è in campo.
func _shot(s: Sim, x: float, y: float, damage := 1.0) -> Shot:
	var b := s.gun.shot(x, y, 0.0, damage)
	s.player_shots.append(b)
	return b


func _cards() -> void:
	print("Schede")
	var packs := root.get_node("ExtraPack")
	var planes := {}
	# I manifest si leggono qui: SpriteLibrary usa gli autoload, che in una prova nascono dopo.
	var looks: Array = ["aircraft", "hangar"].map(func(folder: String) -> Dictionary:
		return JSON.parse_string(FileAccess.get_file_as_string("res://assets/%s/manifest.json" % folder)))
	for id in Campaign.PILOT_IDS:
		var p := Campaign.pilot(id)
		var lacks: Array[String] = []
		if p.id != id:
			lacks.append("il nome giusto")
		for field: String in ["pilot_name", "tag", "bio", "weapon", "perk", "plane_name", "role"]:
			if p.get(field) == "":
				lacks.append(field)
		if not Gun.IDS.has(p.gun):
			lacks.append("un'arma che esiste")
		if not looks.all(func(d: Dictionary) -> bool: return d.has(String(p.sprite))):
			lacks.append("l'aereo")
		for file: String in ["res://assets/ui/art/portraits/%s.webp" % id, "res://assets/ui/art/hangar_faces/%s.webp" % id,
				"res://assets/ui/art/hangar_flags/%s.webp" % p.nation, "res://assets/ui/art/flight/%s.webp" % p.sprite,
				"res://assets/aircraft/%s.webp" % p.sprite, "res://assets/aircraft/%s_roll.webp" % p.sprite, "res://assets/aircraft/%s_debris.webp" % p.sprite]:
			if ResourceLoader.load(file) == null:
				lacks.append(file)
		if p.pack != &"" and not packs.PACKS.has(p.pack) and not packs.ON_DEMAND.has(p.pack):
			lacks.append("un pacco che esiste")
		if planes.has(p.sprite):
			lacks.append("un aereo suo (%s è di %s)" % [p.sprite, planes[p.sprite]])
		planes[p.sprite] = id
		_check(lacks.is_empty(), "%s%s" % [id, "" if lacks.is_empty() else ": manca " + ", ".join(lacks)])


## La raffica intera vale quanto `livello` colpi della scheda: le armi cambiano come si divide, non quanto si può fare in tutto.
func _bursts() -> void:
	print("Raffiche")
	for id in Campaign.PILOT_IDS:
		var s := _sim(id)
		var wrong: Array[String] = []
		for level in range(1, K.MAX_GUN + 1):
			s.boost = level - 1
			s.boost_t = 9.0
			s.player_shots.clear()
			s.gun_cd = 0.0
			Combat.fire_guns(s, DT)
			var sum := 0.0
			var lean := 0.0
			for b in s.player_shots:
				sum += b.damage
				lean += b.vx
			if not is_equal_approx(sum, level * s.pilot.damage) or absf(lean) > 0.01:
				wrong.append("livello %d: danno %s, spinta di lato %s" % [level, sum, lean])
		_check(wrong.is_empty(), "%s: ogni livello ha il suo danno e spara dritto %s" % [id, " ".join(wrong)])


func _wings() -> void:
	print("Mitragliatrici alari di Archie")
	var s := _sim(&"archie")
	s.boost = 3
	s.gun_cd = 0.0
	Combat.fire_guns(s, DT)
	_check(s.player_shots.size() == 8, "a piena forza sparano otto mitragliatrici")
	var near := 0.0
	var met := 0.0
	for b in s.player_shots:
		near = maxf(near, absf(b.x - s.player.x))
		met = maxf(met, absf(b.x + b.vx * Gun.MEET / -b.vy - s.player.x))
	_check(near > 12.0 and met < 1.0, "partono larghe (%.0f) e si incontrano davanti (%.1f)" % [near, met])


func _cannon() -> void:
	print("Cannoni di Sora")
	var s := _sim(&"sora")
	var a := _target(s, 100.0, 300.0, 50.0)
	var b := _target(s, 100.0, 295.0, 50.0)
	var shell := _shot(s, 100.0, 300.0, 4.0)
	for i in 4:
		Combat.resolve_player_shots(s)
	_check(a.hp == 46.0 and b.hp == 46.0, "una granata attraversa due aerei e ferisce ognuno una volta sola (%s, %s)" % [a.hp, b.hp])
	_check(s.player_shots.has(shell), "e va avanti")
	for i in s.gun.pierce + 2:
		_target(s, 100.0, 300.0, 50.0)
		Combat.resolve_player_shots(s)
	_check(not s.player_shots.has(shell), "ma non per sempre")
	var plain := _sim(&"vega")
	a = _target(plain, 100.0, 300.0, 50.0)
	b = _target(plain, 100.0, 295.0, 50.0)
	_shot(plain, 100.0, 300.0)
	Combat.resolve_player_shots(plain)
	_check(plain.player_shots.is_empty() and a.hp + b.hp == 99.0, "un colpo normale si ferma al primo")


func _fangs() -> void:
	print("Morso di Mei")
	var s := _sim(&"mei")
	var hits: Array[float] = []
	for gap: float in [40.0, 200.0, 460.0]:
		s.air.clear()
		s.player_shots.clear()
		var e := _target(s, 100.0, 300.0, 50.0)
		_shot(s, 100.0, 300.0 + gap, 1.0).y = 300.0
		Combat.resolve_player_shots(s)
		hits.append(50.0 - e.hp)
	_check(is_equal_approx(hits[0], 1.6), "da vicino morde il 60%% in più (%.2f)" % hits[0])
	_check(hits[0] > hits[1] and hits[1] > hits[2] and hits[2] < 1.0, "e più è lontano meno fa male %s" % [hits])


func _combo() -> void:
	print("Combo di Archie")
	var long := _sim(&"archie")
	var usual := _sim(&"vega")
	for s: Sim in [long, usual]:
		Combat.score(s, 100, 100.0, 100.0)
		for i in int((K.COMBO_TIME + 0.3) / DT):
			s.step(DT)
	_check(usual.combo == 0 and long.combo == 1, "a Vega la combo è già scaduta, ad Archie no")


## Fa volare i colpi per tanti secondi, senza il resto della partita.
func _fly(s: Sim, seconds: float) -> void:
	for i in maxi(1, int(seconds / DT)):
		Combat.bend_shots(s, DT)
		s._step_shots(s.player_shots, DT)


func _waves() -> void:
	print("Dardi di Marsh")
	var s := _sim(&"marsh")
	s.gun_cd = 0.0
	Combat.fire_guns(s, DT)
	var from := s.player.x
	var wide := 0.0
	var top := s.player.y
	for i in 36:
		_fly(s, DT)
		for b in s.player_shots:
			wide = maxf(wide, absf(b.x - from))
			top = minf(top, b.y)
	_check(wide > 12.0 and wide < 20.0, "spazzano una striscia larga %.0f unità per parte" % wide)
	_check(top < s.player.y - 280.0, "e intanto vanno avanti (%.0f)" % (s.player.y - top))


func _seekers() -> void:
	print("Lance di Ooma")
	var bends := {}
	for x: float in [60.0, 180.0, 300.0]:
		var s := _sim(&"ooma")
		var e := _target(s, x, 260.0, 50.0)
		_shot(s, 180.0, 460.0)
		for i in 60:
			_fly(s, DT)
			Combat.resolve_player_shots(s)
		bends[x] = e.hp < 50.0
	_check(bends.values().all(func(hit: bool) -> bool: return hit), "piegano fino al bersaglio, da una parte e dall'altra %s" % bends)
	var s := _sim(&"ooma")
	var behind := _target(s, 180.0, 600.0, 50.0)
	var b := _shot(s, 180.0, 460.0)
	_fly(s, 0.5)
	_check(behind.hp == 50.0 and is_zero_approx(b.vx), "ma non tornano indietro")


## Un colpo a segno, invulnerabilità finita.
func _hurt(s: Sim) -> void:
	s.inv = 0.0
	Combat.hurt_player(s)


func _wait(s: Sim, seconds: float) -> void:
	for i in int(seconds / DT):
		Perks.step(s, DT)


func _regrowth() -> void:
	print("Ricrescita di Marsh")
	var s := _sim(&"marsh")
	var full := s.lives
	_hurt(s)
	_wait(s, s.pilot.regen - 1.0)
	_check(s.lives == full - 1, "prima del tempo non succede niente")
	_hurt(s)
	_wait(s, 2.0)
	_check(s.lives == full - 2, "un colpo la fa ricominciare da capo")
	_wait(s, s.pilot.regen * 3.0)
	_check(s.lives == full and Perks.charge(s) < 0.0, "poi la corazza torna intera, e si ferma lì (%d di %d)" % [s.lives, full])


func _phase() -> void:
	print("Fase di Ooma")
	var s := _sim(&"ooma")
	var full := s.lives
	_hurt(s)
	_check(s.lives == full and s.inv > 0.0, "il primo colpo le passa attraverso")
	_hurt(s)
	_check(s.lives == full - 1, "il secondo no")
	_wait(s, s.pilot.phase_shift + 0.1)
	_hurt(s)
	_check(s.lives == full - 1, "dopo %d secondi è di nuovo pronta" % s.pilot.phase_shift)


func _rockets() -> void:
	print("Razzi di Greta")
	var s := _sim(&"greta")
	Combat.use_missiles(s)
	for i in 60:
		Combat.step_missiles(s, DT)
	_check(s.salvo_left == 0 and s.missiles.size() == 14, "un lancio porta quattordici razzi (%d)" % s.missiles.size())
	var left := s.missile_stock
	_wait(s, s.pilot.rocket_reload + 0.1)
	_check(s.missile_stock == left + 1, "e dopo %d secondi ne torna uno" % s.pilot.rocket_reload)
	_wait(s, s.pilot.rocket_reload * 3.0)
	_check(s.missile_stock == s.pilot.start_missiles, "ma mai più di quelli del decollo")


func _tank() -> void:
	print("Misha contro i carri")
	var s := _sim(&"misha")
	var tank := _target(s, 100.0, 300.0, 50.0)
	tank.kind = Enemy.Kind.TANK
	tank.wy = 100.0
	var plane := _target(s, 250.0, 300.0, 50.0)
	for x: float in [100.0, 250.0]:
		_shot(s, x, 300.0, 3.0)
	Combat.resolve_player_shots(s)
	_check(tank.is_ground() and tank.hp == 44.0 and plane.hp == 47.0, "a terra il doppio, in aria il giusto (%s, %s)" % [tank.hp, plane.hp])


func _monsoon() -> void:
	print("Bombe di Arjan")
	var s := _sim(&"arjan")
	var e := _target(s, 100.0, 300.0, 100.0)
	Combat.use_bomb(s)
	var first := e.hp
	_wait(s, 3.0)
	_check(first == 75.0 and is_equal_approx(e.hp, 75.0 - 25.0 * Combat.ECHO), "colpiscono due volte (%s, poi %s)" % [first, e.hp])
	var plain := _sim(&"vega")
	e = _target(plain, 100.0, 300.0, 100.0)
	Combat.use_bomb(plain)
	_wait(plain, 3.0)
	_check(e.hp == 75.0, "quelle degli altri una")


func _daredevil() -> void:
	print("Colette")
	var s := _sim(&"colette")
	var pass_by := func(gap: float) -> void:
		s.enemy_shots.append(Shot.new(s.player.x + s.pilot.hit_radius + 4.0 + gap, s.player.y, 0.0, 0.0))
		for i in 5:
			Combat.resolve_enemy_shots(s)
		s.enemy_shots.clear()
	pass_by.call(30.0)
	_check(Perks.tempo(s) == 1.0, "un colpo lontano non scalda")
	pass_by.call(5.0)
	var once := Perks.tempo(s)
	_check(once > 1.0 and once < 1.2, "uno sfiorato sì, e conta una volta sola (%.2f)" % once)
	for i in 12:
		pass_by.call(5.0)
	_check(is_equal_approx(Perks.tempo(s), 1.0 + s.pilot.graze) and s.lives == s.pilot.armor, "fino al 60%% in più (%.2f)" % Perks.tempo(s))
	_wait(s, Perks.COOL + 0.1)
	_check(Perks.tempo(s) == 1.0, "poi si raffredda")
