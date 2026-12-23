class_name Sorties
extends RefCounted
## La campagna lunga: voli di circa un minuto, dieci per ogni posto (docs/SORTITE.md).
## I voli sono scritti in `SortieBook`; quantità, soglie delle stelle e tratti di mappa li ha misurati la taratura (`SortieTuning`).
## Un volo si fa sul quadro del suo posto (scenario, nemici, boss) con un copione, una luce, una durata e una difficoltà suoi.
## I numeri da 1 a `COUNT` sono la chiave delle stelle salvate e della taratura: non si cambiano. L'ordine in cui si volano è invece quello
## della mappa (`PLACES`), dove un posto nuovo può stare in mezzo: chi legge vede `number(id)`, chi salva usa `id`.

enum Goal { SQUADS, COINS, DOWN, ANY, PRISONERS, BOSS, ROCKS, COMBO, ESCORT, DEFEND, END }
## Quanto è impegnativo, per chi sceglie: dopo uno difficile non ne viene mai un altro.
enum Tier { EASY, MEDIUM, HARD }

const PER_PLACE := 10
## I posti nell'ordine in cui hanno preso i loro numeri: il primo ha i voli 1-10, il secondo 11-20. Un posto nuovo si aggiunge IN CODA.
const NUMBERING: Array[int] = [1, 2, 21, 12, 3, 4, 5, 13, 22, 6, 7, 23, 8, 14, 9, 10, 24, 25, 15, 11, 26, 27]
## I primi venti sono la campagna di partenza: il grado di difficoltà si misura su di loro, così un posto aggiunto non lo sposta agli altri.
const FIRST_PLACES := 20
const TIER_NAMES: Array[String] = ["EASY", "MEDIUM", "HARD"]
## Le regole speciali, come le legge chi gioca.
const RULES: Dictionary[StringName, String] = {
	&"guns": "FULL GUNS FROM TAKEOFF", &"bombs": "LOADED WITH %d BOMBS" % Sortie.LOAD_BOMBS, &"missiles": "LOADED WITH %d MISSILES" % Sortie.LOAD_MISSILES,
}
## Secondi di volo: di solito, e prima di un boss.
const SECONDS := 60.0
const BOSS_ROAD := 20.0
## Vita di un boss che ritorna a metà di un posto, e di ognuno dei due che arrivano di fila.
const RETURN_SHARE := 0.55
const DUEL_SHARE := 0.45

static var COUNT: int = NUMBERING.size() * PER_PLACE
## I posti in ordine di volo, dai capitoli.
static var PLACES: Array[int] = _all_places()


## Una cosa da fare. Quasi ogni volo ne ha una sola, qualcuno due.
class Task extends RefCounted:
	var kind: Goal
	## Quale nemico, se l'obiettivo ne chiede uno preciso (il suo nome in `Roster`).
	var what: StringName
	var amount := 1
	var done := 0
	var verb: String
	var one: String
	var many: String

	func left() -> int:
		return amount - done

	func noun(n: int) -> String:
		return one if n == 1 else many

	## «SINK 8 GUNBOATS», o senza verbo quando viene dopo un'altra.
	func words(with_verb := true) -> String:
		match kind:
			Goal.BOSS: return "%s %s" % [verb, one]
			Goal.END: return "REACH THE END"
			Goal.COMBO: return "HIT A COMBO OF %d" % amount
		return ("%s %d %s" if with_verb else "%s%d %s") % [verb if with_verb else "", amount, noun(amount)]

	## Quanto mancava: «2 GUNBOATS SHORT». Un boss non si conta.
	func missing() -> String:
		match kind:
			Goal.BOSS: return "%s STILL FLYING" % one
			Goal.END: return "NOT THERE YET"
			Goal.COMBO: return "BEST COMBO %d OF %d" % [done, amount]
			Goal.ESCORT: return "CONVOY LOST"
			Goal.DEFEND: return "BASE LOST"
		return "%d %s SHORT" % [left(), noun(left())]


## L'obiettivo di un volo, già pronto da leggere.
class Plan extends RefCounted:
	var tasks: Array[Task] = []
	var title: String
	var tier: Tier
	## Regola speciale: `guns`, `bombs`, `missiles` o niente.
	var rule: StringName
	## Punti per la seconda e la terza stella. La prima è l'obiettivo.
	var stars: Array

	func has(kind: Goal) -> bool:
		return tasks.any(func(t: Task) -> bool: return t.kind == kind)

	func left() -> int:
		return tasks.reduce(func(n: int, t: Task) -> int: return n + t.left(), 0)

	func missing() -> String:
		return " · ".join(tasks.filter(func(t: Task) -> bool: return t.left() > 0).map(func(t: Task) -> String: return t.missing()))

	## Che cosa serve per la stella dopo.
	func next_star(have: int) -> String:
		match have:
			0: return "REACH THE GOAL FOR A STAR"
			1: return "SECOND STAR AT %s" % K.fmt_int(stars[0])
			2: return "THIRD STAR AT %s" % K.fmt_int(stars[1])
		return "ALL THREE STARS"


static func _all_places() -> Array[int]:
	var out: Array[int] = []
	for c in range(1, Campaign.CHAPTER_COUNT + 1):
		out.append_array(Campaign.chapter(c).places)
	return out


static func _row(id: int) -> Array:
	return SortieBook.PLACES[place_of(id)].flights[(id - 1) % PER_PLACE]


static func goal(id: int) -> Plan:
	var r := _row(id)
	var tuned := SortieTuning.of(id)
	var p := Plan.new()
	for word: String in (r[0] as String).split(" ", false):
		var t := SortieBook.task(word, place_of(id))
		if p.tasks.size() < tuned.amounts.size():
			t.amount = tuned.amounts[p.tasks.size()]
		p.tasks.append(t)
	p.title = p.tasks[0].words() + ("" if p.tasks.size() == 1 else " + " + p.tasks[1].words(false))
	p.tier = r[1]
	p.rule = r[3]
	p.stars = tuned.stars
	return p


static func place_of(id: int) -> int:
	return NUMBERING[(id - 1) / PER_PLACE]


static func of_place(place: int) -> Array:
	var first := NUMBERING.find(place) * PER_PLACE + 1
	return range(first, first + PER_PLACE)


## Il posto che il volo ha sulla mappa, da 1: è il «MISSION n» che si legge.
static func number(id: int) -> int:
	return PLACES.find(place_of(id)) * PER_PLACE + (id - 1) % PER_PLACE + 1


## Il volo che sta al posto `n` della mappa (l'inverso di `number`).
static func at(n: int) -> int:
	var spot := clampi(n, 1, COUNT) - 1
	return NUMBERING.find(PLACES[spot / PER_PLACE]) * PER_PLACE + spot % PER_PLACE + 1


## Il volo dopo sulla mappa; l'ultimo resta sé stesso.
static func after(id: int) -> int:
	return at(number(id) + 1)


## Il volo prima sulla mappa; 0 per il primo.
static func before(id: int) -> int:
	return 0 if number(id) == 1 else at(number(id) - 1)


static func last() -> int:
	return at(COUNT)


static func chapter_of(id: int) -> int:
	return Campaign.chapter_of(place_of(id))


## La storia che si legge prima del primo volo di un capitolo: la fine di quello prima e l'inizio di questo. Vuota per tutti gli altri.
static func story(id: int) -> Array[Dictionary]:
	var c := chapter_of(id)
	var none: Array[Dictionary] = []
	if before(id) == 0 or chapter_of(before(id)) == c:
		return none
	return [{"chapter": c - 1, "ending": true}, {"chapter": c, "ending": false}]


## Grado di difficoltà da 1 a 11, come nella campagna: sale con i posti; i voli facili stanno un gradino sotto e i difficili uno sopra.
static func rank(id: int) -> int:
	# Quanti posti di partenza ci sono fin qui sulla mappa: un posto aggiunto ha il grado di quello che lo precede.
	var originals := PLACES.slice(0, PLACES.find(place_of(id)) + 1).filter(func(p: int) -> bool: return NUMBERING.find(p) < FIRST_PLACES)
	var along := maxi(0, originals.size() - 1) / float(FIRST_PLACES - 1)
	return clampi(roundi(1.0 + 9.4 * along) + int(_row(id)[1]) - 1 + SortieTuning.of(id).rank, 1, 11)


## La scheda del posto, rifatta per un volo. Quella della campagna non si tocca.
static func card(id: int) -> StageData:
	var place := place_of(id)
	var c: StageData = Campaign.stage(place).duplicate()
	var r := _row(id)
	var words := (r[0] as String).split(" ", false)
	c.sortie = id
	c.rank = rank(id)
	c.seconds = SECONDS
	c.light = r[2]
	c.start = SortieTuning.of(id).start
	c.screenplay = r[4]
	c.quiet = "rocks" in c.screenplay
	c.bonus = false
	c.brief = "One goal, about a minute. Reach it early: the time, armor and bombs you save turn into points."
	c.calls = SortieBook.calls(id)
	c.mission = null
	c.met = _met_before(id)
	_set_boss(c, words)
	for word in words:
		if word in ["escort", "defend"]:
			SortieBook.set_mission(c, MissionData.Kind.ESCORT if word == "escort" else MissionData.Kind.DEFEND)
	return c


## `boss` è quello del posto, `boss:nome` uno che ritorna con meno vita, `duel` i due del posto uno dopo l'altro.
static func _set_boss(c: StageData, words: PackedStringArray) -> void:
	for word in words:
		if not word.begins_with("boss") and word != "duel":
			continue
		c.seconds = BOSS_ROAD
		if word == "duel":
			c.boss_share = DUEL_SHARE
		elif word != "boss":
			c.boss_type = StringName(word.get_slice(":", 1))
			c.boss_name = SortieBook.BOSSES[c.boss_type]
			c.boss_after = &""
			c.boss_share = RETURN_SHARE
		c.boss_share *= SortieTuning.of(c.sortie).boss
		return
	c.boss_type = &""
	c.boss_after = &""


## Chi si è già presentato nei voli prima.
static func _met_before(id: int) -> Array[StringName]:
	var out: Array[StringName] = []
	for n in range(1, number(id)):
		out.append_array(debuts(_row(at(n))[4]))
	return out


static func debuts(screenplay: String) -> Array[StringName]:
	var out: Array[StringName] = []
	for word in screenplay.split(" ", false):
		if word.begins_with("debut:"):
			out.append(StringName(word.trim_prefix("debut:")))
	return out
