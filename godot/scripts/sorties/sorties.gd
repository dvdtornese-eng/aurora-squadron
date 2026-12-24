class_name Sorties
extends RefCounted
## La campagna: pochi quadri per ogni posto, ognuno di due o tre minuti, di un tipo diverso e con il suo pezzo di storia (docs/SORTITE.md).
## I quadri sono scritti in `SortieBook`; le quantità degli ordini si contano qui sul loro copione, la difficoltà la dà `Pacer`.
## Un quadro si fa sulla scheda del suo posto (scenario, nemici, boss) con copione, luce e durata suoi.
## Il numero (posto × 10 + posizione) è la chiave dei salvataggi: chi legge vede `number(id)`, l'ordine della mappa.

enum Goal { SQUADS, COINS, DOWN, PRISONERS, BOSS, ROCKS, COMBO, ESCORT, DEFEND, END, ACE, DUET }

## Secondi di volo per ogni azione del copione.
const BEAT_SECONDS := 11.5
## Quanta parte di quello che arriva chiede un ordine: all'inizio e alla fine della campagna.
const SHARE: Dictionary[Goal, Vector2] = {
	Goal.SQUADS: Vector2(0.34, 0.46), Goal.COINS: Vector2(0.55, 0.75), Goal.DOWN: Vector2(0.55, 0.70), Goal.ROCKS: Vector2(0.45, 0.60),
}
## La serie più lunga da fare, all'inizio e alla fine.
const COMBO := Vector2(12.0, 26.0)
## Monete di una fila, e quelle che lasciano in media nemici e massi abbattuti, per ogni comparsa.
const COINS_IN: Dictionary[StringName, int] = {&"line": 9, &"wave": 16, &"arc": 13, &"wall": 10}
const LOOSE_COINS := 0.6
## Mezzi e navi aspettano il terreno giusto, e qualcuno non lo trova; i sommergibili stanno sotto per metà del tempo.
const FINDS_PLACE: Dictionary[StringName, float] = {&"tank": 0.8, &"flak": 0.8, &"gunboat": 0.8, &"torpedo_boat": 0.8, &"destroyer": 0.65, &"submarine": 0.4}

## I posti in ordine di volo, dai capitoli, e i loro quadri uno dopo l'altro.
static var PLACES: Array[int] = _all_places()
static var ORDER: Array[int] = _all_flights()
static var COUNT: int = ORDER.size()

static var _amounts: Dictionary[int, Array] = {}


## Una cosa da fare: l'obiettivo di un quadro o uno dei suoi ordini.
class Task extends RefCounted:
	var kind: Goal
	## Quale nemico, se se ne chiede uno preciso (il suo nome in `Roster`).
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

	## «SINK 8 GUNBOATS».
	func words() -> String:
		match kind:
			Goal.BOSS, Goal.ACE: return "%s %s" % [verb, one]
			Goal.END: return "REACH THE END"
			Goal.COMBO: return "HIT %d IN A ROW" % amount
		return "%s %d %s" % [verb, amount, noun(amount)]

	## Com'è andata: «7 OF 12 GUNBOATS».
	func result() -> String:
		match kind:
			Goal.BOSS, Goal.ACE: return "%s %s" % [one, "DOWN" if left() == 0 else "GOT AWAY"]
			Goal.COMBO: return "BEST RUN %d OF %d" % [done, amount]
		return "%d OF %d %s" % [done, amount, noun(amount)]


## Che cosa c'è da fare in un quadro.
class Plan extends RefCounted:
	var name: String
	var brief: String
	var type: StringName
	## Arrivare in fondo, abbattere il boss o salvare qualcuno: vale la prima stella.
	var main: Task
	## Gli ordini: tutti fatti, vale la seconda.
	var orders: Array[Task] = []
	## Per la terza si possono prendere al massimo tanti colpi.
	var hits: int

	func has(kind: Goal) -> bool:
		return main.kind == kind or orders.any(func(t: Task) -> bool: return t.kind == kind)

	func orders_done() -> bool:
		return orders.all(func(t: Task) -> bool: return t.left() == 0)

	func orders_text() -> String:
		return " · ".join(orders.map(func(t: Task) -> String: return t.words()))

	func hits_text() -> String:
		return "TAKE %d %s AT MOST" % [hits, "HIT" if hits == 1 else "HITS"]

	func type_name() -> String:
		return SortieBook.TYPES[type][0]

	func type_note() -> String:
		return SortieBook.TYPES[type][1]


static func _all_places() -> Array[int]:
	var out: Array[int] = []
	for c in range(1, Campaign.CHAPTER_COUNT + 1):
		out.append_array(Campaign.chapter(c).places)
	return out


static func _all_flights() -> Array[int]:
	var out: Array[int] = []
	for place in PLACES:
		out.append_array(of_place(place))
	return out


static func has(id: int) -> bool:
	return id in ORDER or DuoBook.has(id)


static func row(id: int) -> Dictionary:
	if DuoBook.has(id):
		return DuoBook.row(id)
	return SortieBook.PLACES[place_of(id)][id % 10 - 1]


static func goal(id: int) -> Plan:
	if DuoBook.has(id):
		return DuoBook.goal(id)
	var r := row(id)
	var p := Plan.new()
	p.name = r.name
	p.brief = r.brief
	p.type = r.type
	p.main = SortieBook.task(r.get("main", "end"), r, place_of(id))
	p.hits = 2 if p.main.kind == Goal.BOSS or p.main.kind == Goal.ESCORT or p.main.kind == Goal.DEFEND else 1
	if not _amounts.has(id):
		_amounts[id] = _count_orders(id)
	for word: String in (r.orders as String).split(" ", false):
		var t := SortieBook.task(word, r, place_of(id))
		t.amount = _amounts[id][p.orders.size()]
		p.orders.append(t)
	return p


static func place_of(id: int) -> int:
	return id / 10 if not DuoBook.has(id) else DuoBook.row(id).place


static func of_place(place: int) -> Array:
	return range(place * 10 + 1, place * 10 + 1 + SortieBook.PLACES[place].size())


## Il posto che il quadro ha sulla mappa, da 1: è lo «STAGE n» che si legge.
static func number(id: int) -> int:
	return ORDER.find(id) + 1 if not DuoBook.has(id) else DuoBook.number(id)


## Il quadro che sta al posto `n` della mappa (l'inverso di `number`).
static func at(n: int) -> int:
	return ORDER[clampi(n, 1, COUNT) - 1]


## Il quadro dopo sulla mappa; l'ultimo resta sé stesso.
static func after(id: int) -> int:
	return at(number(id) + 1)


## Il quadro prima sulla mappa; 0 per il primo.
static func before(id: int) -> int:
	return 0 if number(id) == 1 else at(number(id) - 1)


## Avanti o indietro di `by` quadri, in tondo: dopo l'ultimo c'è il primo.
static func beside(id: int, by: int) -> int:
	if DuoBook.has(id):
		return DuoBook.beside(id, by)
	return ORDER[posmod(number(id) - 1 + by, COUNT)]


static func first() -> int:
	return ORDER[0]


static func last() -> int:
	return ORDER[-1]


static func chapter_of(id: int) -> int:
	return Campaign.chapter_of(place_of(id))


## A che punto della campagna si è, da 0 a 1.
static func along(id: int) -> float:
	return (number(id) - 1) / float(COUNT - 1)


## La scheda del posto, rifatta per un quadro. Quella dei capitoli non si tocca.
static func card(id: int) -> StageData:
	var c: StageData = Campaign.stage(place_of(id)).duplicate()
	var r := row(id)
	c.sortie = id
	c.grade = r.grade if DuoBook.has(id) else Pacer.authored(number(id))
	c.rank = clampi(roundi(c.grade), 1, Campaign.STAGE_COUNT)
	c.light = r.light
	c.start = SortieTuning.START.get(id, 0.0)
	c.screenplay = r.script
	c.quiet = "rocks" in c.screenplay
	c.bonus = false
	c.brief = r.brief
	c.calls = PackedStringArray(r.calls)
	c.mission = null
	c.met = _met_before(id) if not DuoBook.has(id) else _met_before(r.like) + debuts(row(r.like).script)
	var beats := Array(c.screenplay.split(" ", false)).filter(func(w: String) -> bool: return not w.begins_with("@"))
	var cut := beats.find("mission")
	c.seconds = (beats.size() - (1 if cut >= 0 else 0)) * BEAT_SECONDS
	c.road = Campaign.stage_length(c.rank, c.seconds) * Screenplay.stretch(c.screenplay)
	if String(r.get("main", "")) != "boss":      # col boss il taglio vale per il boss (`Sim.boss_grade`)
		c.grade += SortieTuning.TRIM.get(id, 0.0)
		c.boss_type = &""
		c.boss_after = &""
	if cut >= 0:
		SortieBook.set_mission(c, MissionData.Kind.ESCORT if r.main == "escort" else MissionData.Kind.DEFEND, c.road, cut / float(beats.size() - 1))
	return c


## Chi si è già presentato nei quadri prima.
static func _met_before(id: int) -> Array[StringName]:
	var out: Array[StringName] = []
	for n in range(1, number(id)):
		out.append_array(debuts(row(at(n)).script))
	return out


static func debuts(screenplay: String) -> Array[StringName]:
	var out: Array[StringName] = []
	for word in screenplay.split(" ", false):
		if word.begins_with("debut:"):
			out.append(StringName(word.trim_prefix("debut:")))
	return out


# ================= quantità =================

## Quanto chiede ogni ordine: una parte di quello che il copione fa arrivare davvero, sempre un po' più grande andando avanti.
## Si rifà da solo: chi cambia un copione non deve correggere nessun numero.
static func _count_orders(id: int) -> Array:
	var c := card(id)
	var cues := Screenplay.build(c)
	return Array((row(id).orders as String).split(" ", false)).map(func(word: String) -> int: return _amount_of(word, id, c, cues))


static func _amount_of(word: String, id: int, c: StageData, cues: Array[Screenplay.Cue]) -> int:
	var kind := SortieBook.KINDS[word.get_slice(":", 0)]
	match kind:
		Goal.ACE: return 1
		Goal.PRISONERS: return 2
		Goal.COMBO: return roundi(lerpf(COMBO.x, COMBO.y, along(id)))
	var supply := 0.0
	for cue in cues:
		if cue.beat == &"reserve":      # non è detto che entri
			continue
		var n := 0.0
		match kind:
			Goal.SQUADS: n = (2.0 if cue.arg in [&"cross", &"twin"] else 1.0) if cue.action == &"formation" else 0.0
			Goal.COINS: n = COINS_IN.get(cue.arg, 0) if cue.action == &"coins" else LOOSE_COINS
			Goal.ROCKS: n = (3.0 if cue.tier > 0 else 1.0) if cue.action == &"rock" else 0.0
			Goal.DOWN: n = cue.brings(StringName(word.get_slice(":", 1)), c)
		supply += n
	if kind == Goal.DOWN:
		var who := StringName(word.get_slice(":", 1))
		var parts := Roster.roles(who)
		supply *= FINDS_PLACE.get(who if parts.is_empty() else parts[0], 1.0)
	var amount := supply * lerpf(SHARE[kind].x, SHARE[kind].y, along(id))
	return maxi(1, roundi(amount / 5.0) * 5 if kind == Goal.COINS else roundi(amount))
