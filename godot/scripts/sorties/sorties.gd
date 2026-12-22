class_name Sorties
extends RefCounted
## Le sortite: voli di circa un minuto con un obiettivo solo, cinque per ogni posto del capitolo 1 (docs/SORTITE.md).
## Una sortita vola sul quadro del suo posto (scenario, nemici, boss) con un copione, una durata e una difficoltà suoi.
## I numeri da 1 a `COUNT` sono la chiave delle stelle salvate: non si cambiano.

enum Goal { SQUADS, COINS, DOWN, ANY, PRISONERS, BOSS }
## Quanto è impegnativa, per chi sceglie: dopo una difficile ne viene sempre una facile.
enum Tier { EASY, MEDIUM, HARD }

const PLACES: Array[int] = [1, 2, 3]
const PER_PLACE := 5
const COUNT := 15
const TIER_NAMES: Array[String] = ["EASY", "MEDIUM", "HARD"]

## In ordine: obiettivo, nemico, quanti, parola per il contatore (uno, molti), titolo, impegno, secondi di volo, grado di difficoltà,
## punti per la seconda e la terza stella, copione. Le quantità e le soglie vengono da `prova_sortite.gd -- misura=20`.
const INFO: Array[Array] = [
	# ---- Coral Sea ----
	[Goal.SQUADS, &"", 7, "SQUADRON", "SQUADRONS", "DOWN 7 SQUADRONS", Tier.EASY, 60.0, 1, [9800, 12000],
		"debut:hornet air:snake air:zig air:split"],
	[Goal.COINS, &"", 80, "COIN", "COINS", "COLLECT 80 COINS", Tier.EASY, 60.0, 1, [13000, 18800],
		"coins:line air:snake coins:wave air:zig coins:arc coins:wall air:swoop coins:wave"],
	[Goal.DOWN, &"raptor", 12, "FIGHTER", "FIGHTERS", "DOWN 12 FIGHTERS", Tier.MEDIUM, 60.0, 1, [7500, 8950],
		"debut:raptor jets air:zig jets jets"],
	[Goal.DOWN, &"gunboat", 11, "GUNBOAT", "GUNBOATS", "SINK 11 GUNBOATS", Tier.HARD, 60.0, 2, [7500, 8400],
		"debut:gunboat foe:gunboat:6 air:swoop foe:gunboat:7 jets"],
	[Goal.BOSS, &"", 1, "AIRSHIP", "AIRSHIPS", "BRING DOWN THE IRON WHALE", Tier.MEDIUM, 22.0, 1, [10000, 12250],
		"air:zig jets"],
	# ---- Port Moresby ----
	[Goal.DOWN, &"truck", 16, "TRUCK", "TRUCKS", "DESTROY 16 TRUCKS", Tier.EASY, 60.0, 2, [9000, 10900],
		"debut:truck convoy air:snake convoy foe:truck:3"],
	[Goal.PRISONERS, &"", 2, "PRISONER CAGE", "PRISONER CAGES", "FREE 2 PRISONER CAGES", Tier.MEDIUM, 60.0, 2, [13000, 16200],
		"air:snake jets convoy air:zig jets"],
	[Goal.DOWN, &"tank", 9, "TANK", "TANKS", "DESTROY 9 TANKS", Tier.MEDIUM, 60.0, 2, [9500, 11350],
		"debut:tank foe:tank:3 column air:zig foe:tank:3 column"],
	[Goal.DOWN, &"flak", 11, "FLAK NEST", "FLAK NESTS", "SILENCE 11 FLAK NESTS", Tier.HARD, 65.0, 5, [13500, 17200],
		"debut:flak foe:flak:4 air:split foe:flak:5 ground"],
	[Goal.BOSS, &"", 1, "JUGGERNAUT", "JUGGERNAUTS", "STOP THE JUGGERNAUT", Tier.MEDIUM, 22.0, 2, [8800, 10200],
		"convoy jets"],
	# ---- Midway ----
	[Goal.SQUADS, &"", 9, "SQUADRON", "SQUADRONS", "DOWN 9 SQUADRONS", Tier.EASY, 60.0, 2, [12000, 14200],
		"debut:wasp air:loop jets air:fan air:zig"],
	[Goal.DOWN, &"torpedo_boat", 8, "TORPEDO BOAT", "TORPEDO BOATS", "SINK 8 TORPEDO BOATS", Tier.MEDIUM, 60.0, 3, [10300, 12500],
		"debut:torpedo_boat flotilla air:loop flotilla foe:torpedo_boat:2"],
	[Goal.DOWN, &"gunship", 5, "GUNSHIP", "GUNSHIPS", "DOWN 5 GUNSHIPS", Tier.MEDIUM, 60.0, 3, [7300, 8750],
		"debut:gunship air:fan foe:gunship:2 jets foe:gunship:2"],
	[Goal.ANY, &"", 100, "RAIDER", "RAIDERS", "DOWN 100 RAIDERS", Tier.HARD, 65.0, 4, [34000, 42500],
		"air:fan jets flotilla air:loop mix naval finale"],
	[Goal.BOSS, &"", 1, "FLAGSHIP", "FLAGSHIPS", "SINK THE BLACK TIDE", Tier.HARD, 22.0, 3, [14000, 16600],
		"naval air:fan"],
]


## L'obiettivo di una sortita, già pronto da leggere.
class Plan extends RefCounted:
	var kind: Goal
	## Quale nemico, se l'obiettivo ne chiede uno preciso (il suo nome in `Roster`).
	var what: StringName
	var amount: int
	var title: String
	var tier: Tier
	## Punti per la seconda e la terza stella. La prima è l'obiettivo.
	var stars: Array
	var _one: String
	var _many: String

	func noun(n: int) -> String:
		return _one if n == 1 else _many

	## Quanto mancava: «2 GUNBOATS SHORT». Un boss non si conta.
	func missing(n: int) -> String:
		return "%s STILL FLYING" % _one if kind == Goal.BOSS else "%d %s SHORT" % [n, noun(n)]

	## Che cosa serve per la stella dopo.
	func next_star(have: int) -> String:
		match have:
			0: return "REACH THE GOAL FOR A STAR"
			1: return "SECOND STAR AT %s" % K.fmt_int(stars[0])
			2: return "THIRD STAR AT %s" % K.fmt_int(stars[1])
		return "ALL THREE STARS"


static func goal(id: int) -> Plan:
	var r := INFO[id - 1]
	var p := Plan.new()
	p.kind = r[0]
	p.what = r[1]
	p.amount = r[2]
	p._one = r[3]
	p._many = r[4]
	p.title = r[5]
	p.tier = r[6]
	p.stars = r[9]
	return p


static func place_of(id: int) -> int:
	return PLACES[(id - 1) / PER_PLACE]


static func of_place(place: int) -> Array:
	var first := PLACES.find(place) * PER_PLACE + 1
	return range(first, first + PER_PLACE)


## La scheda del posto, rifatta per una sortita. Quella della campagna non si tocca.
static func card(id: int) -> StageData:
	var place := place_of(id)
	var c: StageData = Campaign.stage(place).duplicate()
	var r := INFO[id - 1]
	c.sortie = id
	c.seconds = r[7]
	c.rank = r[8]
	c.screenplay = r[10]
	c.brief = "One goal, about a minute. Reach it early: the time, armor and bombs you save turn into points."
	c.calls = PackedStringArray()
	c.mission = null
	c.met = _met_before(id)
	if r[0] != Goal.BOSS:
		c.boss_type = &""
	return c


## Chi si è già presentato nelle sortite prima, nello stesso posto. Quelli dei posti prima li conosce già `Roster.met`.
static func _met_before(id: int) -> Array[StringName]:
	var out: Array[StringName] = []
	for other: int in of_place(place_of(id)):
		if other < id:
			out.append_array(debuts(INFO[other - 1][10]))
	return out


static func debuts(screenplay: String) -> Array[StringName]:
	var out: Array[StringName] = []
	for word in screenplay.split(" ", false):
		if word.begins_with("debut:"):
			out.append(StringName(word.trim_prefix("debut:")))
	return out
