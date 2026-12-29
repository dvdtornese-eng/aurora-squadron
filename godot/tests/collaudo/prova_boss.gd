extends SceneTree
## Regole che valgono per ogni boss: si può sempre abbattere, il disegno e il cervello parlano degli stessi punti, si muove, resta in
## campo, avvisa prima di colpire e lascia sempre una via d'uscita.
## godot --headless --path . --script res://tests/collaudo/prova_boss.gd

const DT := 1.0 / 60.0
const TYPES: Array[StringName] = [&"zeppelin", &"land_cruiser", &"flagship", &"magnatoll", &"queen", &"drowned_king", &"hammerhead", &"arachne", &"overseer", &"harvester", &"hive_mind", &"octopus", &"kraken"]
## Secondi di avviso prima di un colpo che non è un proiettile.
const WARNING := 0.75

var _rules := 0
var _errors := 0


func _init() -> void:
	for n in range(1, Campaign.STAGE_COUNT + 1):
		_falls(n)
	for type in TYPES:
		_drawing(type)
		_fight(type)
	print("%s: %d difetti su %d regole" % ["ERRORI" if _errors else "TUTTO BENE", _errors, _rules])
	quit(1 if _errors else 0)


func _check(ok: bool, what: String, seen: Variant) -> void:
	_rules += 1
	if not ok:
		_errors += 1
		print("DIFETTO  %s  [%s]" % [what, seen])


func _begin(n: int, pilot: StringName, type := &"") -> Sim:
	var s := Sim.new(Campaign.pilot(pilot))
	s.terrain_factory = SceneryTerrain.for_stage
	s.start(n)
	if type != &"":
		s.stage = s.stage.duplicate()
		s.stage.boss_type = type
		s.stage.boss_look = &""
	s.set_phase(Sim.Phase.BOSS)
	if s.boss == null:
		BossFight.begin(s)
	return s


## Con ogni pilota e ogni arma: distrutte le parti e colpito il punto debole, il boss cade.
func _falls(n: int) -> void:
	var stuck := PackedStringArray()
	for pilot in Campaign.PILOT_IDS:
		for gun in range(1, 7):
			var s := _begin(n, pilot)
			var b := s.boss
			s.boss_brain.move(s, b, DT)
			b.phase = Boss.Phase.FIGHT
			BossFight._place_parts(b)
			s.boost = gun - 1
			for i in 6000:
				if b.phase == Boss.Phase.DYING:
					break
				var at := Vector2(b.x, b.y + b.core_y)
				for p in b.parts:
					if p.alive:
						at = Vector2(p.x, p.y)
						break
				BossFight.hit(s, at.x, at.y, s.pilot.damage)
			if b.phase != Boss.Phase.DYING:
				stuck.append("%s arma %d" % [pilot, gun])
	_check(stuck.is_empty(), "Quadro %d: il boss cade con ogni pilota e ogni arma" % n, ", ".join(stuck))


## Le parti e il punto debole stanno dove il disegno li mostra.
func _drawing(type: StringName) -> void:
	var info := _manifest(type)
	_check(info.has("nucleo"), "%s: ha un disegno a pezzi" % type, info.keys())
	if not info.has("nucleo"):
		return
	var b := Boss.new()
	BossBrain.for_type(type).setup(b)
	_check(absf(b.core_y - info.nucleo[1]) < 4.0 and absf(b.core_r - info.nucleo[2]) < 4.0, "%s: punto debole sul disegno" % type,
			[b.core_y, b.core_r, info.nucleo])
	for p in b.parts:
		if p.free:
			continue
		var near := 99.0
		for q: Array in info.get("parti", []):
			near = minf(near, Vector2(q[0], q[1]).distance_to(Vector2(p.ox, p.oy)))
		for q: Dictionary in info.get("rig", []):      # o un pezzo montato proprio per quella parte
			if int(q.get("parte", -1)) == b.parts.find(p):
				near = minf(near, Vector2(q.x, q.y).distance_to(Vector2(p.ox, p.oy)))
		_check(near < 4.0, "%s: la parte (%d, %d) sta sul disegno" % [type, p.ox, p.oy], near)


## La voce del disegno. Si legge a mano: SpriteLibrary vuole il gioco acceso, che qui non c'è.
static func _manifest(id: StringName) -> Dictionary:
	for folder: String in ["raiders", "mutation", "machines", "invasion"]:
		var all: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/enemies/%s/manifest.json" % folder))
		if all.has(String(id)):
			return all[String(id)]
	return {}


## Il quadro di questo boss.
func _home(type: StringName) -> int:
	for n in range(1, Campaign.STAGE_COUNT + 1):
		if Campaign.stage(n).boss_type == type or Campaign.stage(n).boss_after == type:
			return n
	return 8


## Un minuto di scontro contro chi non attacca: come si muove e che cosa manda.
func _fight(type: StringName) -> void:
	var s := _begin(_home(type), &"vega", type)
	var b := s.boss
	var strikes := 0
	var shortest := INF       # avviso più breve tra quelli dati
	var still := 0.0          # secondi di fila senza muoversi
	var stillest := 0.0
	var out := 0.0            # quanto esce dal campo di lato
	var jump := 0.0
	var fired := 0
	var before := Vector2.ZERO
	var specials := [0]
	var stages := [0]
	var hazards := INF        # avviso più breve di bombe e fronti
	s.boss_special.connect(func(_bb: Boss, _n: String) -> void: specials[0] += 1)
	s.boss_phase.connect(func(_bb: Boss, _n: int) -> void: stages[0] += 1)
	var known := {}
	var counted := {}
	for i in 60 * 63:
		s.lives = s.max_lives
		s.inv = 1.0
		s.player.x = K.W / 2.0 + 120.0 * sin(i * DT * 0.8)
		if i == 60 * 20:
			b.hp = b.max_hp * 0.6
		if i == 60 * 35:
			b.hp = b.max_hp * 0.4
		BossFight.step(s, DT)
		for z in b.zones:
			if not known.has(z):
				known[z] = true
				hazards = minf(hazards, z.warn)
		for w in b.waves:
			if not known.has(w):
				known[w] = true
				hazards = minf(hazards, w.warn + (0.2 if w.delay > 0.0 else 0.0))
		for shot in s.enemy_shots:
			if not counted.has(shot):
				counted[shot] = true
				fired += 1
		s.enemy_shots.clear()
		s.air.clear()
		if b.phase != Boss.Phase.FIGHT:
			before = Vector2(b.x, b.y)
			continue
		var at := Vector2(b.x, b.y)
		var moved := at.distance_to(before)
		before = at
		jump = maxf(jump, moved)
		still = still + DT if moved < 0.02 else 0.0
		stillest = maxf(stillest, still)
		out = maxf(out, maxf(30.0 - b.x, b.x - K.W + 30.0))
		for p in b.parts:
			if p.strike == 0.0:
				strikes += 1
		for m in b.beams:
			if not known.has(m):
				known[m] = true
				strikes += 1
				shortest = minf(shortest, m.warn)
	_check(BossBrain.WINDUP >= WARNING and shortest >= WARNING, "%s: raggi e arti si annunciano" % type, shortest)
	_check(stillest < 3.5, "%s: non resta mai fermo a mezz'aria" % type, "%.1f s" % stillest)
	_check(jump < 9.0, "%s: si muove senza salti" % type, "%.1f per fotogramma" % jump)
	_check(out <= 0.0, "%s: resta in campo" % type, "%.0f" % out)
	_check(specials[0] >= 4 and BossBrain.for_type(type).special_name != "", "%s: ha il suo attacco speciale e lo usa" % type, specials[0])
	_check(stages[0] == 2, "%s: cambia fase due volte" % type, stages[0])
	_check(hazards >= WARNING, "%s: bombe e onde si annunciano" % type, hazards)
	var rate := fired / 60.0
	# gli ultimi quattro sono il culmine del crescendo: in partita fanno al più un'ottantina di colpi in campo, quanti ne aveva la campagna di prima
	var most := 11.0 if _home(type) < 8 else 19.0
	_check(rate > 1.5 and rate < most, "%s: quanti colpi manda" % type, "%.1f al secondo" % rate)
	print("%-13s colpi/s %.1f, attacchi speciali %d, fermo al più %.1f s, passo più lungo %.1f" % [type, rate, strikes, stillest, jump])
