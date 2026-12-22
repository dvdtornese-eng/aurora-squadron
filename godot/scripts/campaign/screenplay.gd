class_name Screenplay
extends RefCounted
## Copione di un quadro: una sequenza scritta di azioni («beat») che dividono la durata in parti uguali.
## Ogni comparsa ha un seme fisso: gli stessi nemici arrivano nello stesso punto a ogni partita,
## così chi riprova può imparare il quadro. Aria, terra, acqua e momenti quieti si alternano.

const START := 0.006
const END := 0.965
const PATROL: Array[StringName] = [&"mini", &"jet", &"pair", &"gnd", &"mini", &"jet", &"gnd2", &"pair"]
const MINI_PATHS: Array[StringName] = [&"snake", &"zig", &"split", &"swoop"]


## Una comparsa: quando (0..1 del quadro), con quale seme, che cosa.
class Cue extends RefCounted:
	var at: float
	var order: int
	var rng_seed: int
	var beat: StringName
	var action: StringName
	var arg: Variant
	var arg2: int


var _rng: Mulberry
var _cues: Array[Cue] = []
var _beat: StringName


static func build(stage: StageData) -> Array[Cue]:
	return Screenplay.new()._build(stage)


func _add(at: float, action: StringName, arg: Variant = null, arg2 := 0) -> void:
	var c := Cue.new()
	c.at = at
	c.order = _cues.size()
	c.rng_seed = int(_rng.randf() * 4294967295.0)
	c.beat = _beat
	c.action = action
	c.arg = arg
	c.arg2 = arg2
	_cues.append(c)


func _build(stage: StageData) -> Array[Cue]:
	var n := stage.number
	_rng = Mulberry.new(n * 7919 + 17)
	var sea := stage.is_sea()
	var rail := stage.has_rail() and n >= 2
	var extra := n / 4
	var beats := stage.screenplay.split(" ", false)
	var span := (END - START) / beats.size()
	for bi in beats.size():
		var a := START + bi * span
		var word := beats[bi].split(":")
		_beat = StringName(word[0])
		_write_beat(n, a, span, word[1] if word.size() > 1 else "", sea, rail, extra)
		_write_patrol(n, bi, a, span, sea)
	_cues.sort_custom(func(p: Cue, q: Cue) -> bool: return p.at < q.at or (p.at == q.at and p.order < q.order))
	return _cues


func _write_beat(n: int, a: float, s: float, arg: String, sea: bool, rail: bool, extra: int) -> void:
	var flak := &"turret" if n >= 2 else &"tank"
	match _beat:
		&"air":
			for i in 3 + (1 if n >= 6 else 0):
				_add(a + s * (0.06 + i * 0.24), &"formation", StringName(arg))
		&"jets":
			for i in 3 + extra:
				_add(a + s * (0.08 + i * 0.2), &"jet")
		&"ground":
			var order: Array[StringName] = [&"tank", flak, &"tank", &"truck"]
			for i in 3 + extra:
				_add(a + s * (0.06 + i * 0.22), &"ground", order[i % 4])
		&"column":
			_add(a + s * 0.05, &"column", 2 + extra, 2)
			_add(a + s * 0.55, &"formation", &"snake")
		&"convoy":
			_add(a + s * 0.05, &"ground", &"truck")
			_add(a + s * 0.25, &"jet")
			_add(a + s * 0.4, &"ground", &"truck")
			_add(a + s * 0.6, &"jet")
		&"flak":
			for i in 3:
				_add(a + s * (0.06 + i * 0.25), &"ground", &"turret" if Roster.available(&"flak", n) else &"tank")
		&"naval":
			if sea:
				for i in 3 + extra:
					_add(a + s * (0.08 + i * 0.24), &"ship", Enemy.Ship.TORPEDO if i % 2 == 1 else Enemy.Ship.GUNBOAT)
				_add(a + s * 0.5, &"jet")
			else:
				_add(a + s * 0.08, &"ground", &"tank")
				_add(a + s * 0.3, &"jet")
				_add(a + s * 0.55, &"ground", &"tank")
				_add(a + s * 0.75, &"jet")
		&"fleet":
			_add(a + s * 0.05, &"ship", Enemy.Ship.DESTROYER)
			_add(a + s * 0.25, &"ship", Enemy.Ship.TORPEDO)
			_add(a + s * 0.4, &"ship", Enemy.Ship.TORPEDO)
			_add(a + s * 0.6, &"formation", &"snake")
			_add(a + s * 0.8, &"ship", Enemy.Ship.GUNBOAT)
		&"subs":
			_add(a + s * 0.05, &"ship", Enemy.Ship.SUBMARINE)
			_add(a + s * 0.3, &"jet")
			_add(a + s * 0.45, &"ship", Enemy.Ship.SUBMARINE)
			_add(a + s * 0.7, &"formation", &"zig")
		&"flotilla":
			for i in 4 + extra:
				_add(a + s * (0.06 + i * 0.16), &"ship", Enemy.Ship.TORPEDO)
			_add(a + s * 0.5, &"jet")
		&"train":
			if rail:
				_add(a + s * 0.05, &"train")
			else:
				_add(a + s * 0.05, &"column", 2, 1)
			_add(a + s * 0.6, &"formation", &"zig")
		&"heli":
			var k := &"heli" if Roster.available(&"gunship", n) else &"jet"
			_add(a + s * 0.05, k)
			_add(a + s * 0.4, k)
			_add(a + s * 0.7, &"ground", &"tank")
		&"fighters":
			var k := &"fighter" if Roster.available(&"viper", n) else &"jet"
			_add(a + s * 0.05, k)
			_add(a + s * 0.35, k)
			_add(a + s * 0.65, &"formation", &"swoop")
		&"darts":
			for i in 3 + extra:
				_add(a + s * (0.06 + i * 0.22), &"dart" if Roster.available(&"lancer", n) else &"jet")
		&"bomber":
			_add(a + s * 0.05, &"bomber" if Roster.available(&"titan", n) else &"heli")
			_add(a + s * 0.15, &"jet")
			_add(a + s * 0.25, &"jet")
		&"mix":
			_add(a + s * 0.05, &"formation", &"cross")
			_add(a + s * 0.3, &"ground", flak)
			_add(a + s * 0.5, &"jet")
			_add(a + s * 0.7, &"ground", &"truck")
		&"lull":
			_add(a + s * 0.1, &"formation", &"snake", 4)
			_add(a + s * 0.45, &"ground", &"truck")
			_add(a + s * 0.7, &"jet")
		&"finale":
			_add(a, &"formation", &"fan")
			_add(a + s * 0.15, &"column", 2, 1)
			_add(a + s * 0.3, &"fighter" if Roster.available(&"viper", n) else &"jet")
			_add(a + s * 0.45, &"formation", &"split")
			_add(a + s * 0.6, &"ground", flak)
			_add(a + s * 0.75, &"heli" if Roster.available(&"gunship", n) else &"jet")


## Tra un'azione e l'altra c'è sempre qualcosa di leggero sullo schermo.
func _write_patrol(n: int, bi: int, a: float, s: float, sea: bool) -> void:
	_beat = &"patrol"
	for i in 4:
		var kind := PATROL[(bi * 4 + i) % PATROL.size()]
		var at := a + s * (0.14 + i * 0.23)
		match kind:
			&"mini":
				_add(at, &"formation", MINI_PATHS[(bi + i) % 4], 4)
			&"jet":
				_add(at, &"jet")
			&"pair":
				_add(at, &"pair")
			&"gnd":
				_add(at, &"ground", &"tank")
			_:
				var flak := n >= 2 and bi % 2 == 1
				_add(at, &"ground", &"truck" if sea else (&"turret" if flak else &"tank"))
