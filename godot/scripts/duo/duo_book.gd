class_name DuoBook
extends RefCounted
## Le dieci partite per due: brevi, ognuna con un gioco che da soli non si può fare (docs/DUO.md). Le regole stanno in `scripts/duo/rules/`.
##
## `place` è il posto dove si vola; `like` il quadro della campagna di cui si prendono nemici già conosciuti e forme dei colpi (dello stesso
## posto: sul web le immagini arrivano per capitolo). `grade` è quanto è dura, da 1 a 11. `order` sono quantità e parole dell'ordine,
## `falls` quante volte si può cadere, in due, per la terza stella. `how` si legge prima di decollare: due righe, che cosa fare insieme.

const FIRST := 901
const TYPE := &"duo"

const MATCHES: Array[Dictionary] = [
	{"name": "LIVE WIRE", "rule": &"wire", "place": 1, "like": 12, "light": &"day", "grade": 2.0, "order": [40, "ZAP", "RAIDER", "RAIDERS"], "falls": 0,
		"how": ["Fly close and a live wire joins your planes.", "Drag it through the raiders."],
		"brief": "Doc Fizz bolted a battery on each plane. Do not ask. Fly close and see what happens.",
		"calls": ["start nova Two planes, one plan. Welcome to Operation Duet!", "14 doc My wire works best when you fly side by side. Try it!", "62 nova Beautiful. You two should do this for a living."],
		"script": "air:snake jets coins:line air:zig air:split coins:arc air:swoop jets"},
	{"name": "TWO KEYS", "rule": &"keys", "place": 2, "like": 22, "light": &"dawn", "grade": 3.0, "order": [6, "OPEN", "LOCK", "LOCKS"], "falls": 1, "crates": true,
		"how": ["Blue ring, orange ring: one each.", "Hold them together and the lock blows open."],
		"brief": "The Black Tide locks its supplies with two keys, so no thief can work alone. You are not alone.",
		"calls": ["start nova Their locks need two keys at the same moment. Good thing there are two of you.", "50 bolt Swap sides without bumping noses, please."],
		"script": "air:snake convoy jets air:split coins:line column air:zig jets"},
	{"name": "TREASURE RACE", "rule": &"race", "place": 12, "like": 122, "light": &"dusk", "grade": 4.0, "order": [170, "COLLECT", "COIN TOGETHER", "COINS TOGETHER"], "falls": 1,
		"how": ["Grab more coins than your friend.", "Whoever is behind earns double."],
		"brief": "Friends share everything. Except this treasure. The one behind counts double, so it is never over.",
		"calls": ["start bolt Friendly race! The crown goes to the richest pilot.", "50 bolt Halfway. Look at who is wearing the crown!", "85 nova Last coins! Play nice."],
		"script": "coins:wave air:snake coins:wall air:zig coins:arc jets coins:wave air:split coins:wall"},
	{"name": "HOT POTATO", "rule": &"potato", "place": 21, "like": 212, "light": &"day", "grade": 5.0, "order": [9, "MAKE", "PASS", "PASSES"], "falls": 1,
		"how": ["One plane carries a live bomb, and double guns.", "Touch your friend to pass it before it blows."],
		"brief": "Captain Rook left you a present, and it is ticking. Pass it on. Then pass it back.",
		"calls": ["start nova Rook left a bomb on your wing. Do not keep it.", "55 bolt Four passes and I can launch it at THEM. Keep going!"],
		"script": "jets air:snake air:zig foe:gunship:2 air:split jets air:swoop foe:gunship:2"},
	{"name": "SWORD AND SHIELD", "rule": &"shield", "place": 26, "like": 261, "light": &"dawn", "grade": 6.0, "order": [45, "SEND BACK", "SHOT", "SHOTS"], "falls": 1,
		"how": ["One plane shoots for two, the other blocks for two.", "Shots that hit the shield fly back. Then you swap."],
		"brief": "The old castle taught it to its best knights: one attacks, one protects, and nobody keeps the same job for long.",
		"calls": ["start nova One of you is the sword, the other is the shield. Stay together!", "50 nova Swap! The shield goes in front."],
		"script": "air:swoop foe:flak:3 jets air:zig foe:tank:3 air:split foe:flak:3 jets"},
	{"name": "YOUR COLOR, MY COLOR", "rule": &"colors", "place": 13, "like": 131, "light": &"day", "grade": 6.8, "order": [22, "DOWN", "EACH", "EACH"], "falls": 1,
		"how": ["Blue targets fall to the blue plane, orange to orange.", "On the wrong color your guns only tickle."],
		"brief": "Every raider here wears a colored shield that only one of you can crack. No stealing.",
		"calls": ["start doc Color shields! Shoot your own color, leave the rest to your friend.", "60 nova Call them out loud. It helps."],
		"script": "air:snake air:zig jets air:split air:cross jets air:twin air:swoop"},
	{"name": "THE NET", "rule": &"net", "place": 22, "like": 221, "light": &"dusk", "grade": 7.6, "order": [9, "CATCH", "SAILOR", "SAILORS"], "falls": 2,
		"how": ["A net hangs between your planes.", "Catch the falling sailors before the sea does."],
		"brief": "A transport is breaking up above the strait. Its crew is jumping. Stretch the net and catch them all.",
		"calls": ["start nova Our people are jumping! Fly apart and stretch that net.", "20 bolt Not too wide or it folds. Not too close or it sags.", "70 nova Keep going, there are more up there!"],
		"script": "air:snake jets air:zig naval air:split jets air:swoop naval"},
	{"name": "ONE LANTERN", "rule": &"lantern", "place": 8, "like": 81, "light": &"night", "grade": 8.4, "order": [30, "DOWN", "FOE IN THE LIGHT", "FOES IN THE LIGHT"], "falls": 2,
		"how": ["One plane carries the light, the other shoots.", "Only lit targets fall. Touch to pass the lantern."],
		"brief": "The city went dark and there is one lantern left. One of you lights the way, the other one aims.",
		"calls": ["start nova One lantern, two planes. Who carries it cannot shoot.", "40 nova It is burning low! Pass it on and it wakes up again."],
		"script": "air:snake jets air:zig jets air:split air:swoop jets air:cross"},
	{"name": "THE TWINS", "rule": &"twins", "main": &"twins", "place": 25, "like": 251, "light": &"dusk", "grade": 9.2, "order": [35, "DOWN", "WINGMAN", "WINGMEN"], "falls": 2,
		"how": ["Castor and Pollux never let each other fall.", "Bring both down within seven seconds."],
		"brief": "They have watched you all along: a brother and a sister who never lost a duel. Because there are always two of them.",
		"calls": ["start shadow Two of you. How cute. There are two of us as well.", "20 nova Castor and Pollux! If one falls, the other picks them up. Hit both!"],
		"script": "air:zig jets air:split air:snake jets air:swoop"},
	{"name": "TOGETHER", "rule": &"together", "main": &"boss", "place": 27, "like": 273, "light": &"storm", "grade": 9.6, "order": [3, "LAND", "DUET STRIKE", "DUET STRIKES"], "falls": 2, "crates": true,
		"how": ["Alone you only scratch the Kraken.", "Hold both rings, light the wire and strike as one."],
		"brief": "Everything you learned, one last time: two rings, one wire, one very big squid.",
		"calls": ["start nova Last one, you two. Something big is waiting under those sails.", "boss nova The Kraken! Take the rings together, then give it everything!", "rage nova It feels that! Once more, together!"],
		"script": "foe:sloop:3 jets air:zig"},
]


static func has(id: int) -> bool:
	return id >= FIRST and id < FIRST + MATCHES.size()


static func row(id: int) -> Dictionary:
	return MATCHES[id - FIRST]


## Il suo posto fra le dieci, da 1.
static func number(id: int) -> int:
	return id - FIRST + 1


static func ids() -> Array[int]:
	var out: Array[int] = []
	out.assign(range(FIRST, FIRST + MATCHES.size()))
	return out


## La partita dopo o prima, in tondo.
static func beside(id: int, by: int) -> int:
	return FIRST + posmod(id - FIRST + by, MATCHES.size())


static func goal(id: int) -> Sorties.Plan:
	var r := row(id)
	var p := Plan.new()
	p.name = r.name
	p.brief = r.brief
	p.type = TYPE
	p.hits = r.falls
	p.main = Sorties.Task.new()
	p.main.kind = Sorties.Goal.BOSS if r.has("main") else Sorties.Goal.END
	p.main.verb = "DEFEAT"
	p.main.one = "CASTOR AND POLLUX" if r.get("main", &"") == &"twins" else Campaign.stage(r.place).boss_name
	p.main.many = p.main.one
	var t := Sorties.Task.new()
	t.kind = Sorties.Goal.DUET
	t.amount = r.order[0]
	t.verb = r.order[1]
	t.one = r.order[2]
	t.many = r.order[3]
	p.orders.append(t)
	return p


## Cade l'aereo, non si contano i graffi: in due ci si salva a vicenda.
class Plan extends Sorties.Plan:
	func hits_text() -> String:
		return "NOBODY FALLS" if hits == 0 else "FALL %s AT MOST" % ("ONCE" if hits == 1 else "TWICE")

	func type_name() -> String:
		return "TWO PLAYERS"

	func type_note() -> String:
		return "Fly it with a friend."
