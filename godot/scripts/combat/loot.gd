class_name Loot
extends RefCounted
## Che cosa lasciano i nemici abbattuti e che cosa paracadutano gli alleati.

const CHANCE := {
	Enemy.Kind.JET: 0.07, Enemy.Kind.DART: 0.12, Enemy.Kind.FIGHTER: 0.32, Enemy.Kind.BOMBER: 1.0, Enemy.Kind.HELI: 0.35,
	Enemy.Kind.TANK: 0.14, Enemy.Kind.TRUCK: 0.2, Enemy.Kind.TURRET: 0.18, Enemy.Kind.SHIP: 0.22,
}
## Fino a questo quadro il boss arriva con un POWER UP anche per chi è ferito: nei primi quadri si raccoglie poco.
const EARLY_STAGES := 4


static func enemy_chance(e: Enemy) -> float:
	match e.kind:
		Enemy.Kind.HELI:
			return 0.9 if e.heavy else 0.35
		Enemy.Kind.TANK:
			return 0.5 if e.heavy else 0.14
		Enemy.Kind.SHIP:
			return 1.0 if e.ship == Enemy.Ship.DESTROYER else 0.6 if e.ship == Enemy.Ship.SUBMARINE else 0.22
		Enemy.Kind.RAIL:
			return 0.4 if e.id == &"loco" else 0.5 if e.id == &"wagon" else 0.2
	return CHANCE.get(e.kind, 0.0)


static func carries_cargo(e: Enemy) -> bool:
	return e.kind == Enemy.Kind.TRUCK or e.kind == Enemy.Kind.SHIP or e.id == &"wagon"


## `luck` è il numero fisso del nemico: a parità di situazione lascia sempre la stessa cosa.
static func drop(s: Sim, x: float, y: float, chance: float, cargo: bool, luck: float) -> void:
	var rng := Mulberry.new(int(luck * 4294967295.0) if luck >= 0.0 else s.rng.randi())
	if rng.randf() > chance * s.director.drop or s.tutorial != null:      # nell'addestramento cade solo quello che serve
		return
	var kind := pick_kind(s, cargo, rng)
	if kind != &"":
		s.add_pickup(kind, x, y)


## Fra uno scudo e l'altro passa almeno il doppio di quanto dura: con quello più lungo non si vola sempre coperti.
const SHIELD_REST := 2.0


## Che cosa cade. Nella campagna scudi, riparazioni, bombe e missili si fanno aspettare (`Pacer`). Se escono una bomba o dei missili prima
## del tempo non cade niente, così gli altri regali non diventano più frequenti.
static func pick_kind(s: Sim, cargo: bool, rng: Mulberry) -> StringName:
	var gun := s.gun_level()
	var need := s.director.need
	var w: Dictionary[StringName, float] = {
		&"pow": 2.0 if cargo else 4.2, &"shield": 1.8, &"med": 1.8 if cargo else 1.0,
		&"msl": 2.4 if cargo else 1.6, &"bomb": 1.8 if cargo else 1.4,
	}
	if need > 0.0 and gun <= 2:
		w[&"pow"] *= 2.5
	if s.director.dominance > 0.25 or gun >= K.MAX_GUN:
		w[&"pow"] *= 0.25
	if s.lives >= s.max_lives:
		w[&"med"] = 0.0
	elif need > 0.3:
		w[&"med"] *= 2.5
	if s.enemy_shots.size() > 12:
		w[&"shield"] *= 2.0
	if need > 0.8:
		w[&"bomb"] *= 2.0
	if s.bombs >= s.pilot.max_bombs:
		w[&"bomb"] = 0.0
	if s.missile_stock >= s.pilot.max_missiles and s.sortie != null:
		w[&"msl"] = 0.0
	var early: Array[StringName] = []
	if s.sortie != null:
		var rest: Dictionary[StringName, float] = {&"shield": maxf(Pacer.aid(s.grade), s.shield_time * SHIELD_REST), &"med": Pacer.aid(s.grade),
			&"bomb": Pacer.bombs(s.grade) / s.mode.supplies, &"msl": Pacer.racks(s.grade) / s.mode.supplies}
		for kind in rest:
			if s.time >= s.last_aid.get(kind, -INF) + rest[kind]:
				continue
			if kind == &"bomb" or kind == &"msl":
				early.append(kind)
			else:
				w[kind] = 0.0
	var total := 0.0
	for k in w:
		total += w[k]
	var r := rng.randf() * total
	for k in w:
		r -= w[k]
		if r <= 0.0 and w[k] > 0.0:
			return &"" if k in early else k
	return &"pow"


## Ogni tanto, se lo schermo è pieno e il giocatore è in difficoltà, arriva un aiuto col paracadute.
static func support_check(s: Sim) -> void:
	if not s.playing or (s.phase != Sim.Phase.RUN and s.phase != Sim.Phase.BOSS) or s.supply_cd > 0.0:
		return
	var pressure := s.enemy_shots.size() / 10.0
	for e in s.air:
		if not e.dead and e.y > 0.0 and e.y < s.field_h:
			pressure += 2.0 if e.kind == Enemy.Kind.BOMBER or e.kind == Enemy.Kind.HELI else 1.0
	for e in s.ground:
		if e.y > 0.0 and e.y < s.field_h:
			pressure += 0.7
	var fighting_boss := s.phase == Sim.Phase.BOSS
	if not fighting_boss and pressure < 9.0 + s.difficulty * 4.0:
		return
	var kind := &""
	if s.lives <= 1 and s.medic_cd <= 0.0 and s.director.need > 0.4:
		kind = &"med"
		s.medic_cd = 60.0
	elif fighting_boss and s.boost < 2:      # contro un boss un'arma decente non deve dipendere dalla fortuna
		kind = &"pow"
	elif s.boost == 0 and s.director.need > 0.6 and s.rng.randf() < 0.4:
		kind = &"pow"
	if kind == &"":
		s.supply_cd = 6.0
		return
	_supply(s, kind, 50.0 + s.rng.randf() * (K.W - 100.0))
	s.supply_cd = 25.0 if fighting_boss else 40.0


static func boss_supply(s: Sim) -> void:
	if s.lives >= s.max_lives and s.boost > 1:
		s.supply_cd = 20.0
		return
	var hurt := s.lives < s.max_lives
	if hurt:
		_supply(s, &"med", K.W / 2.0)
	if not hurt or (s.level <= EARLY_STAGES and s.boost < 2):
		_supply(s, &"pow", K.W / 2.0 + (60.0 if hurt else 0.0))
	s.supply_cd = 25.0


static func _supply(s: Sim, kind: StringName, x: float) -> void:
	s.add_pickup(kind, x, -24.0, true)
	s.pop(K.W / 2.0, 128.0, "SUPPLY DROP", Color("7fdcff"), 13, 1.0)
