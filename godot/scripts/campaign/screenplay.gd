class_name Screenplay
extends RefCounted
## Copione di un quadro: una sequenza scritta di azioni («beat») che dividono la durata in parti uguali.
## Ogni comparsa ha un seme fisso: gli stessi nemici arrivano nello stesso punto a ogni partita,
## così chi riprova può imparare il quadro.
##
## La campagna cresce in tre modi: ogni azione porta più nemici di quadro in quadro (`_many`), tra un'azione e l'altra aumenta
## la pattuglia, e ogni nemico nuovo si presenta da solo, con la sua azione `debut:<nome>`, prima di mescolarsi agli altri.
## Un'azione che chiede un nemico non ancora presentato ne fa arrivare uno più semplice.
##
## Il copione chiede delle parti (`raptor`, `flak`…): chi le fa cambia di capitolo in capitolo, con il debutto di ogni attore
## (`Roster`). Ogni comparsa porta con sé il cast del suo momento.
##
## Le parole con la chiocciola non sono azioni e non prendono tempo: `@rush`, `@dark`, `@jam`, `@bolts` cambiano le regole da lì fino a `@clear`
## (`Twist`), `@ace` fa arrivare l'asso.

const START := 0.02
const END := 0.965
const PATROL: Array[StringName] = [&"mini", &"jet", &"pair", &"light", &"mini", &"jet", &"guard", &"pair"]
const MINI_PATHS: Array[StringName] = [&"snake", &"zig", &"split", &"swoop"]
## Chi arriva al posto di un nemico non ancora presentato, dal più simile al più semplice.
const INSTEAD := {
	&"viper": &"raptor", &"lancer": &"raptor", &"gunship": &"raptor", &"titan": &"gunship", &"raptor": &"hornet",
	&"destroyer": &"torpedo_boat", &"submarine": &"torpedo_boat", &"torpedo_boat": &"gunboat", &"gunboat": &"raptor",
	&"flak": &"tank", &"tank": &"truck", &"truck": &"raptor",
}
const SHIPS := {
	&"gunboat": Enemy.Ship.GUNBOAT, &"torpedo_boat": Enemy.Ship.TORPEDO,
	&"destroyer": Enemy.Ship.DESTROYER, &"submarine": Enemy.Ship.SUBMARINE,
}
## In corsa si passa sulla strada quasi al doppio dell'andatura: le azioni ne prendono di più, così durano come le altre.
const RUSH_ROAD := 1.7
## In mare aperto ogni mezzo diventa la nave corrispondente, e nel vuoto mezzi e navi diventano aerei.
const AT_SEA := {&"tank": &"torpedo_boat", &"flak": &"destroyer", &"truck": &"gunboat"}
const IN_SPACE := {
	&"tank": &"viper", &"flak": &"gunship", &"truck": &"raptor",
	&"gunboat": &"raptor", &"torpedo_boat": &"viper", &"destroyer": &"titan", &"submarine": &"lancer",
}


## Una comparsa: quando (0..1 del quadro), con quale seme, che cosa.
class Cue extends RefCounted:
	var at: float
	var order: int
	var rng_seed: int
	var beat: StringName
	var action: StringName
	var arg: Variant
	var arg2: int
	## Fin dove può arrivare la variante: tipo di squadriglia, oppure 1 se carri e idrovolanti possono essere pesanti.
	var tier: int
	## Vero: arriva di sicuro la variante più forte (serve a presentarla).
	var top: bool
	## Chi fa ogni parte in questo momento: { parte: attore }.
	var cast: Dictionary[StringName, StringName]


	## Quanti nemici con quel nome porta, più o meno: serve a contare gli ordini di un quadro (`Sorties._amount_of`).
	func brings(who: StringName, stage: StageData) -> float:
		var n := 0.0
		match action:
			&"formation":
				var size := float(arg2) if arg2 > 0 else 5.0 + 6.0 * Campaign.difficulty_max(stage.level())
				return size * (2.0 if arg in [&"cross", &"twin"] else 1.0) if _plays(&"hornet") == who else 0.0
			&"jet": n = 1.0 if _plays(&"raptor") == who else 0.0
			&"pair": n = 2.0 if _plays(&"raptor") == who else 0.0
			&"dart": n = 1.0 if _plays(&"lancer") == who else 0.0
			&"fighter": n = 1.0 if _plays(&"viper") == who else 0.0
			&"bomber": n = 1.0 if _plays(&"titan") == who else 0.0
			&"heli": n = 1.0 if who in [_plays(&"gunship"), _plays(&"hammer")] else 0.0
			&"ground":
				n = 1.0 if _plays({&"turret": &"flak"}.get(arg, arg)) == who else 0.0
				if arg == &"truck":
					n *= 2.5
			&"column": n = (arg if who == _plays(&"truck") else 0) + (arg2 if who == _plays(&"tank") else 0)
			&"ship": n = 1.0 if _plays(SHIPS.find_key(arg)) == who else 0.0
			&"pirate": n = 1.0 if arg == who else 0.0
			&"tentacle": n = 1.0 if action == who else 0.0
		return n


	func _plays(role: StringName) -> StringName:
		return cast.get(role, role)


var _rng: Mulberry
var _cues: Array[Cue] = []
var _beat: StringName
var _stage: StageData
## Nemici già presentati, in questo quadro o in uno prima.
var _known: Dictionary[StringName, bool] = {}
## Non si modifica mai: a ogni cambio se ne fa uno nuovo, perché le comparse già scritte tengono il loro.
var _cast: Dictionary[StringName, StringName] = {}


static func build(stage: StageData) -> Array[Cue]:
	return Screenplay.new()._build(stage)


func _add(at: float, action: StringName, arg: Variant = null, arg2 := 0, tier := 0) -> Cue:
	var c := Cue.new()
	c.at = at
	c.order = _cues.size()
	c.rng_seed = int(_rng.randf() * 4294967295.0)
	c.beat = _beat
	c.action = action
	c.arg = arg
	c.arg2 = arg2
	c.tier = tier
	c.cast = _cast
	_cues.append(c)
	return c


func _build(stage: StageData) -> Array[Cue]:
	_stage = stage
	_rng = Mulberry.new(stage.number * 7919 + stage.sortie * 104729 + 17)
	_cast = Roster.cast_at(stage)
	for id: StringName in Roster.INFO:
		if Roster.met(id, stage):
			_learn(id)
	var beats := stage.screenplay.split(" ", false)
	var cut := beats.find("mission")
	if cut < 0:
		_write_beats(beats, 0, beats.size(), START, END)
	else:
		# La missione ha il suo tratto di strada: le azioni scritte prima e dopo si dividono quello che resta.
		var length := stage.length()
		var from := (stage.mission.start - stage.start) / length
		var to := (stage.mission.start - stage.start + stage.mission.length) / length
		_write_beats(beats, 0, cut, START, from)
		_write_mission(from, to, length)
		_write_beats(beats, cut + 1, beats.size(), to, END)
	_cues.sort_custom(func(p: Cue, q: Cue) -> bool: return p.at < q.at or (p.at == q.at and p.order < q.order))
	return _cues


## Chi conosce un attore ha imparato anche la parte che fa.
func _learn(id: StringName) -> void:
	_known[id] = true
	for role: StringName in Roster.roles(id):
		_known[role] = true


## Quanta strada in più vuole un copione per le sue corse, rispetto a uno senza: 1 se non ne ha.
static func stretch(screenplay: String) -> float:
	var beats := screenplay.split(" ", false)
	var roads := _roads(beats, 0, beats.size())
	return roads.reduce(func(sum: float, r: float) -> float: return sum + r, 0.0) / maxi(1, roads.size() - roads.count(0.0))


## La strada che prende ogni parola, in azioni: niente per le svolte.
static func _roads(beats: PackedStringArray, first: int, last: int) -> Array[float]:
	var out: Array[float] = []
	var pace := 1.0
	for bi in range(first, last):
		if beats[bi] in [Twist.WORD % Twist.RUSH, Twist.WORD % Twist.CLEAR]:
			pace = RUSH_ROAD if beats[bi] == Twist.WORD % Twist.RUSH else 1.0
		out.append(0.0 if beats[bi].begins_with("@") else pace)
	return out


## Le azioni da `first` a `last` (escluso) si dividono il tratto da `from` a `to`, in parti uguali se non ci sono corse.
func _write_beats(beats: PackedStringArray, first: int, last: int, from: float, to: float) -> void:
	var roads := _roads(beats, first, last)
	var unit: float = (to - from) / maxf(1.0, roads.reduce(func(sum: float, r: float) -> float: return sum + r, 0.0))
	var done := 0.0
	for bi in range(first, last):
		var a := from + done * unit
		var span := roads[bi - first] * unit
		done += roads[bi - first]
		if beats[bi].begins_with("@"):
			_beat = &"twist"
			_add(a, &"twist", StringName(beats[bi].trim_prefix("@")))
			continue
		var word := beats[bi].split(":")
		var arg := StringName(word[1] if word.size() > 1 else "")
		_beat = StringName(word[0])
		if _beat == &"debut":
			_write_debut(a, span, arg)
			continue
		if _beat == &"foe":
			_write_foe(a, span, arg, int(word[2]) if word.size() > 2 else _many(2, 4))
			continue
		_write_beat(a, span, arg)
		if _beat != &"lull":
			_write_patrol(bi, bi / maxf(1.0, beats.size() - 1.0), a, span)
		if _stage.sortie > 0 and bi > 0:
			_write_reserves(bi, a, span)


## Le ondate della missione, a intervalli uguali tra l'arrivo degli alleati e gli ultimi secondi.
func _write_mission(from: float, to: float, length: float) -> void:
	_beat = &"mission"
	var m := _stage.mission
	var a := from + Mission.LEAD * m.speed / length
	var b := to - Mission.TAIL * m.speed / length
	var waves := m.raids.split(" ", false)
	for i in waves.size():
		var at := lerpf(a, b, i / maxf(1.0, waves.size() - 1.0))
		var word := waves[i].split(":")
		var count := int(word[1]) if word.size() > 1 else 1
		match word[0]:
			"torpedo", "bomb", "heavy":
				_add(at, &"raid", StringName(word[0]), count)
			"mini":
				_mini(at, MINI_PATHS[i % 4])
			"jets":
				_add(at, &"pair")
			"fighters":
				_one(at, &"viper")


## Quanti: `few` nel primo quadro, `lots` nell'ultimo.
func _many(few: int, lots: int) -> int:
	return roundi(lerpf(few, lots, Campaign.ramp(_stage.level())))


# ================= comparse =================

func _formation(at: float, path: StringName, count := 0) -> void:
	var tier := 0
	for i in Spawner.SQUAD_IDS.size():
		if _known.has(Spawner.SQUAD_IDS[i]):
			tier = i
	_add(at, &"formation", path, count, tier)


## Squadriglia piccola, quella che tiene vivo lo schermo.
func _mini(at: float, path: StringName) -> void:
	_formation(at, path, _many(4, 5))


## La parte adatta al terreno del quadro.
func _suited(id: StringName) -> StringName:
	if _stage.is_sea():
		return AT_SEA.get(id, id)
	if _stage.is_space():
		return IN_SPACE.get(id, id)
	return &"tank" if not _stage.has_water() and SHIPS.has(id) else id


## Un nemico per nome, o quello più semplice che ne prende il posto.
func _one(at: float, id: StringName) -> void:
	id = _suited(id)
	while not _known.has(id):
		id = _suited(INSTEAD[id])
	match id:
		&"hornet": _mini(at, &"snake")
		&"raptor": _add(at, &"jet")
		&"lancer": _add(at, &"dart")
		&"viper": _add(at, &"fighter")
		&"titan": _add(at, &"bomber")
		&"gunship": _add(at, &"heli", null, 0, 1 if _known.has(&"hammer") else 0)
		&"flak": _add(at, &"ground", &"turret")
		&"tank": _add(at, &"ground", &"tank", 0, 1 if _known.has(&"tank_heavy") else 0)
		&"truck": _add(at, &"ground", &"truck")
		&"tentacle": _add(at, &"tentacle")
		&"sloop", &"galleon": _add(at, &"pirate", id)
		_: _add(at, &"ship", SHIPS[id])


## `count` comparse distribuite su tutta l'azione, prendendo i nomi a turno.
func _series(a: float, s: float, count: int, ids: Array[StringName]) -> void:
	for i in count:
		_one(a + s * (0.06 + i * 0.88 / count), ids[i % ids.size()])


func _column(at: float, trucks: int, tanks: int) -> void:
	if _stage.has_land_war() and _known.has(&"tank"):
		_add(at, &"column", trucks, tanks, 1 if _known.has(&"tank_heavy") else 0)
	else:
		for i in 2:
			_one(at + i * 0.004, &"torpedo_boat")


# ================= azioni =================

## Un nemico nuovo: prima uno solo, con lo schermo libero per guardarlo, poi un secondo incontro.
## Un attore prende da qui in poi le sue parti; se non è ancora pronto si presenta chi le fa adesso.
func _write_debut(a: float, s: float, id: StringName) -> void:
	var roles := Roster.roles(id)
	if Roster.ready(id):
		_learn(id)
		_give(id, roles)
	if not roles.is_empty():
		id = roles[0]
	var first := _cues.size()
	var again := a + s * 0.52
	match id:
		&"hornet", &"wasp", &"ghost", &"reaper":
			_mini(a + s * 0.05, &"snake")
			_mini(again, &"zig")
		&"raptor":
			_one(a + s * 0.05, id)
			_add(again, &"pair")
		&"hammer":
			_one(a + s * 0.05, &"gunship")
		&"tank_heavy":
			_one(a + s * 0.05, &"tank")
			_one(again, &"tank")
		&"train":
			_add(a + s * 0.05, &"train")
		&"titan":
			_one(a + s * 0.05, id)
		_:
			_one(a + s * 0.05, id)
			_one(again, id)
	for i in range(first, _cues.size()):
		_cues[i].top = true


func _give(id: StringName, roles: Array) -> void:
	_cast = _cast.duplicate()
	for role: StringName in roles:
		_cast[role] = id


## `count` nemici di un tipo preciso, anche se in questo quadro la sua parte la fa un altro.
func _write_foe(a: float, s: float, id: StringName, count: int) -> void:
	var roles := Roster.roles(id)
	var role: StringName = id if roles.is_empty() else roles[0]
	var before := _cast
	if Roster.ready(id):
		_give(id, [role])
	# I due mezzi pesanti non hanno una comparsa loro: sono la versione grossa di quella normale, che esce così da quando si conoscono.
	var sent: Array[StringName] = [{&"hammer": &"gunship", &"tank_heavy": &"tank"}.get(role, role)]
	_series(a, s, count, sent)
	_cast = before


func _write_beat(a: float, s: float, arg: StringName) -> void:
	match _beat:
		&"air":
			var waves := _many(2, 4)
			for i in waves:
				_formation(a + s * (0.06 + i * 0.9 / waves), arg)
		&"jets":
			_series(a, s, _many(3, 5), [&"raptor"])
		&"darts":
			_series(a, s, _many(2, 5), [&"lancer"])
		&"ground":
			_series(a, s, _many(2, 5), [&"tank", &"flak", &"tank", &"truck"])
		&"flak":
			_series(a, s, _many(2, 4), [&"flak"])
		&"column":
			_column(a + s * 0.05, _many(2, 4), _many(1, 2))
			_mini(a + s * 0.55, &"snake")
		&"convoy":
			_one(a + s * 0.05, &"truck")
			_one(a + s * 0.25, &"raptor")
			_one(a + s * 0.45, &"truck")
			_one(a + s * 0.65, &"raptor")
		&"train":
			if _stage.has_rail() and _known.has(&"train"):
				_add(a + s * 0.05, &"train")
			else:
				_column(a + s * 0.05, 2, 1)
			_mini(a + s * 0.6, &"zig")
		&"naval":
			_series(a, s, _many(1, 5), [&"gunboat", &"torpedo_boat"])
			_one(a + s * 0.5, &"raptor")
		&"flotilla":
			_series(a, s, _many(2, 6), [&"torpedo_boat"])
			_one(a + s * 0.5, &"raptor")
		&"fleet":
			_one(a + s * 0.05, &"destroyer")
			_series(a + s * 0.2, s * 0.4, _many(1, 3), [&"torpedo_boat"])
			_mini(a + s * 0.6, &"snake")
			_one(a + s * 0.8, &"gunboat")
		&"subs":
			_one(a + s * 0.05, &"submarine")
			_one(a + s * 0.3, &"raptor")
			_one(a + s * 0.45, &"submarine")
			_mini(a + s * 0.7, &"zig")
		&"heli":
			_series(a, s * 0.7, _many(1, 3), [&"gunship"])
			_one(a + s * 0.7, &"tank")
		&"fighters":
			_series(a, s * 0.65, _many(1, 3), [&"viper"])
			_mini(a + s * 0.65, &"swoop")
		&"bomber":
			_one(a + s * 0.05, &"titan")
			_series(a + s * 0.15, s * 0.6, _many(1, 3), [&"raptor"])
		&"mix":
			_formation(a + s * 0.05, &"cross")
			_one(a + s * 0.3, &"flak")
			_one(a + s * 0.5, &"raptor")
			_one(a + s * 0.7, &"truck")
		&"lull":      # respiro: niente pattuglia, poco da colpire
			_mini(a + s * 0.1, &"snake")
			_one(a + s * 0.5, &"truck")
			if _stage.level() >= 5:
				_one(a + s * 0.8, &"raptor")
		&"rocks":      # solo nei quadri bonus: massi piccoli, oppure uno grande ogni tre
			for i in _many(8, 15):
				_add(a + s * i / _many(8, 15), &"rock", null, 0, 1 if arg == &"big" and i % 3 == 0 else 0)
		&"coins":
			_add(a + s * 0.05, &"coins", arg)
		&"tentacles":      # le braccia del Kraken, una alla volta; `tentacles:pair` due insieme
			var n := _many(2, 4)
			for i in n:
				for twin in (2 if arg == &"pair" else 1):
					_one(a + s * (0.06 + i * 0.86 / n) + twin * 0.012, &"tentacle")
		&"corsairs":
			_series(a, s, _many(3, 5), [&"sloop"])
		&"finale":
			_formation(a, &"fan")
			_one(a + s * 0.2, &"viper")
			_formation(a + s * 0.4, &"split")
			_one(a + s * 0.6, &"flak")
			if _stage.level() >= 3:
				_column(a + s * 0.1, 2, 1)
				_one(a + s * 0.75, &"gunship")


## Tra un'azione e l'altra passa qualcosa di leggero: quasi niente nei primi quadri, sempre di più verso il boss e verso la fine.
## `far` è il punto del quadro, da 0 a 1.
func _write_patrol(bi: int, far: float, a: float, s: float) -> void:
	_beat = &"patrol"
	if _stage.bonus or _stage.quiet:
		_add(a + s * 0.6, &"rock")
		return
	var count := roundi(lerpf(2.0, _many(2, 4), far))
	for i in count:
		var at := a + s * (0.14 + i * 0.86 / count)
		match PATROL[(bi * 4 + i) % PATROL.size()]:
			&"mini":
				_mini(at, MINI_PATHS[(bi + i) % 4])
			&"jet":
				_one(at, &"raptor")
			&"pair":
				_add(at, &"pair") if _known.has(&"raptor") else _mini(at, &"zig")
			&"light":
				_one(at, &"truck" if _stage.is_sea() else &"tank")
			&"guard":
				_one(at, &"tank" if _stage.is_sea() or bi % 2 == 0 else &"flak")


## Nella campagna, sopra a tutto questo, le riserve: chi sta in panchina a ogni azione. Quante ne entrano lo decide `Pacer.enters`.
func _write_reserves(bi: int, a: float, s: float) -> void:
	_beat = &"reserve"
	for i in Pacer.BENCH:
		var at := a + s * (0.10 + (i + 0.5) * 0.86 / Pacer.BENCH)
		match (bi * 5 + i) % 6:
			0, 3: _one(at, &"raptor")
			1: _mini(at, MINI_PATHS[(bi + i) % 4])
			2: _one(at, &"lancer")
			4: _one(at, &"viper")
			5: _one(at, &"flak")
