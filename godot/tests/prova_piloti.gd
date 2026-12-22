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
				"res://assets/ui/art/hangar_flags/%s.webp" % p.nation, "res://assets/ui/art/flight/%s.webp" % p.sprite]:
			if not ResourceLoader.exists(file):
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
