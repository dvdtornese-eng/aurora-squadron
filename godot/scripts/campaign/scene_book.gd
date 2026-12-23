class_name SceneBook
extends RefCounted
## Le scene brevi fra un luogo e l'altro della campagna: chi parla, sopra quale terra e che cosa si vede. Le mostra `SceneScreen`.
## Come se ne scrive una: docs/CAMPAGNA.md, «Le scene».
##
## Una riga è un'azione, la prima parola dice quale:
## `over luogo luce`  la terra che passa sotto (il numero di un quadro) e l'ora, una di `SceneryLight.ALL`; dopo la prima è uno stacco
## `see nome`         che cosa succede intorno, fino allo stacco dopo: uno di `Crossing.SIGHTS`
## `card parole`      una scritta sola sul nero: il tempo che passa. Dopo ci vuole uno stacco
## `chi parole`       una battuta: un personaggio di `Speaker.CAST`, un pilota, oppure `me`, il pilota scelto, che risponde a modo suo
##                    secondo il momento: `me go` parte, `me joke` scherza, `me wonder` resta a bocca aperta, `me vow` promette

const END := &"end"

## Per luogo: la scena che si vede prima del suo primo quadro. Le chiavi sono i numeri dei posti (`Sorties.PLACES`).
const PLACES: Dictionary[int, Array] = {
	# ================= capitolo 1, Pacific =================
	1: [      # Coral Sea
		"card THE INDO-PACIFIC, 1944",
		"over 21 dawn",
		"nova Good morning, everyone! Fifteen pilots from everywhere, one very small island.",
		"nova The Black Tide takes a new island every week. This week it is our turn.",
		"over 1 day", "see smoke",
		"zyx I know every reef out here. Follow me and nobody gets wet.",
		"me go",
	],
	2: [      # Port Moresby
		"over 1 dusk", "see smoke",
		"nova The Iron Whale had a map on board: one road, all jungle, trucks day and night.",
		"over 2 day",
		"kofi A road is a long, straight line. I like long, straight lines.",
		"me joke",
	],
	21: [      # Emerald Island
		"over 2 dusk",
		"nova The crews we freed drew us an island. It is not on any chart.",
		"over 21 night",
		"aiko Then somebody rubbed it out. Islands do not hide by themselves.",
		"me go",
	],
	26: [      # Sakura Castle
		"over 21 dawn",
		"nova Rook left his orders on the runway. They want the old castle in the hills.",
		"over 26 day", "see petals",
		"sora I learned to fly above that valley. They will not have it.",
		"me vow",
	],
	12: [      # Ring of Fire
		"over 26 dusk", "see petals",
		"nova Their whole fleet is at Midway. Two days by sea, or one hour over the volcano.",
		"over 12 dusk", "see embers",
		"marco I grew up under one of those. You must be polite, and very fast.",
		"me joke",
	],
	3: [      # Midway
		"over 3 dawn", "see guns",
		"nova That is all of them. Every raider we ever chased, around one ship.",
		"vega Stay close, watch your spacing, and nobody gets left behind.",
		"me vow",
	],
	# ================= capitolo 2, Mutation =================
	4: [      # Toxic Bay
		"over 3 dusk", "see flash",
		"doc The flagship carried a bomb nobody had ever tested. The whole sea turned white.",
		"nova Who gives a thing like that to pirates?",
		"card SIX MONTHS LATER",
		"over 4 storm", "see spores",
		"marsh My submarine was right under it. I came back up. Not quite the same.",
		"doc The cloud has not moved, and things grow under it. Some of them have wings!",
		"me wonder",
	],
	5: [      # Mutant Jungle
		"over 4 dusk", "see spores",
		"nova A voice on the old river frequency! Three ships, waiting for six months.",
		"over 5 day", "see spores",
		"arjan Eleven monsoons with the mail, and never one letter late. We will be there.",
		"doc Do bring me a leaf! A small one. One that does not bite.",
	],
	13: [      # Glacier
		"over 5 storm",
		"doc They grow everywhere except in the cold. If I learn why, I can stop them.",
		"over 13 day", "see snow",
		"mei Ice on both sides, rock underneath. Finally, somewhere like home.",
		"me joke",
	],
	22: [      # Wreck Strait
		"over 13 dusk", "see snow",
		"nova Fishermen saw lights under the water. Somebody is down there, with tools.",
		"over 22 night",
		"misha I sing on the radio, so the ghosts know we are friends. Nova, please let me sing.",
		"me go",
	],
	27: [      # Black Sail Reef
		"over 22 dawn", "see smoke",
		"nova Someone is robbing our survivors. Not monsters this time. Pirates, with real sails.",
		"over 27 dusk",
		"rafael Wooden ships? Then we go in low and steady, just above the waves.",
		"me joke",
	],
	6: [      # Dead Fleet
		"over 27 storm", "see storm",
		"doc Every ship the flash sank has come back up. I did my sums twice.",
		"over 6 dawn", "see smoke",
		"archie I have retired twice, my dear. I refuse to be haunted as well.",
		"me vow",
	],
	# ================= capitolo 3, Machines =================
	7: [      # Scrap Desert
		"over 6 storm", "see storm",
		"nova We pulled that plane out of the water. Steel arms, glass eyes, no seat for a pilot.",
		"card THREE WEEKS LATER",
		"over 7 dusk", "see smoke",
		"bolt Beep! I am Bolt. I was made in the same factory, and I ran away.",
		"bolt Every machine there obeys one voice in the dark. It never says its name.",
		"me go",
	],
	23: [      # Frozen Isles
		"over 7 day",
		"bolt Bolt asked the train, politely. Their fast jets sleep in the north, on ice.",
		"over 23 day", "see snow",
		"greta Those jets are copies of my rockets. Bad copies. I am offended.",
		"me joke",
	],
	8: [      # Ruined City
		"over 23 night", "see snow",
		"nova Nobody has answered from the city for a week. The lamps went out one by one.",
		"over 8 night", "see eyes",
		"colette I flew under every bridge in that town. Tonight I fly under what is left.",
		"shadow Come in, come in. I left the door open for you.",
	],
	14: [      # The Moon
		"over 8 storm", "see storm",
		"bolt The voice goes up to the Moon, and comes back down. Like a ball! Beep!",
		"greta Rockets for the mail, I told them, and everybody laughed. Now hold on tight.",
		"over 14 day", "see stars",
		"me wonder",
	],
	9: [      # Machine Core
		"over 9 night", "see embers",
		"bolt That is where I was born. I was number four hundred and eleven.",
		"nova There are people locked in there, Bolt. We are bringing everyone out.",
		"bolt Everyone? Also the small machines?",
		"nova The small ones too.",
	],
	# ================= capitolo 4, Invasion =================
	10: [      # Alien Shore
		"over 9 storm", "see eyes",
		"octopus So you broke my toys. The Black Tide was mine. The bomb was mine.",
		"octopus Now look up, little pilots. I have called some friends.",
		"over 10 dusk", "see lights",
		"ooma Those are my people. He told them nobody lived here.",
		"nova Whatever you fly, wherever you come from, we are one squadron now.",
		"me vow",
	],
	24: [      # Burning Reef
		"over 24 dusk", "see guns",
		"nova Every island that can float a boat is leaving tonight. They asked for us by name.",
		"aiko My mother is on one of those boats. Let me fly in front.",
		"me go",
	],
	25: [      # Night Cape
		"over 25 night", "see lights",
		"nova Switch off everything that shines. They hunt by light.",
		"archie I can still pour my tea in the dark. One has standards.",
		"see eyes",
		"octopus I can hear you whispering.",
	],
	15: [      # Deep Space
		"over 25 dawn",
		"ooma The hive sleeps behind a belt of stones. I know the way. I drew the map.",
		"over 15 day", "see stars",
		"bolt Bolt packed sandwiches. For humans. Bolt does not eat.",
		"me wonder",
	],
	11: [      # Hive World
		"over 11 night", "see squadron",
		"nova Count off, everyone.",
		"vega All fifteen. Nobody left behind.",
		"ooma I told my people the truth on every channel. Some of them are listening.",
		"me vow",
		"nova Then let us finish this, and go home.",
	],
}

## Dopo l'ultima vittoria, prima del telegramma del comando.
const ENDING: Array = [
	"over 11 dawn", "see lights",
	"ooma They are leaving. They say sorry. They also say they like the music.",
	"over 1 dawn", "see squadron",
	"doc The cloud is lifting! The fish are down to two eyes again. Most of them.",
	"bolt The voice is gone. Where does Bolt go now?",
	"nova Home, Bolt. With us. Fifteen planes and one robot, coming in to land.",
]

## Come risponde ogni pilota quando è lui a volare (`me`).
const REPLIES: Dictionary[StringName, Dictionary] = {
	&"vega": {"go": "Section ready. Stay on my wing.", "joke": "I have landed on worse. At night. In the rain.",
			"wonder": "Nobody put this in the manual.", "vow": "I bring my people home. That is the whole job."},
	&"marco": {"go": "Diavolo is ready. Somebody take a photograph!", "joke": "Relax. I have crashed in better places.",
			"wonder": "Mamma mia. Even I would not paint a sky like that.", "vow": "For this one I fly without tricks. Almost."},
	&"kofi": {"go": "Steady hands. Say when.", "joke": "I am perfectly calm. I scream when I land.",
			"wonder": "My grandmother told stories like this. I should have listened.", "vow": "One dive at a time, until it is done."},
	&"zyx": {"go": "Tide is right, wind is right. Let's go.", "joke": "I have had worse fishing trips.",
			"wonder": "Nothing like this ever washed up on my beach.", "vow": "These are my islands. I am not leaving."},
	&"aiko": {"go": "I see the gap. Follow me.", "joke": "Sharks have better manners.",
			"wonder": "The sea never showed me anything like this.", "vow": "I do not come up until it is finished."},
	&"rafael": {"go": "Low and steady. Here we go.", "joke": "Too high up here. I can see my house.",
			"wonder": "Meu Deus. Is anybody else seeing this?", "vow": "I hold my course. They can move."},
	&"archie": {"go": "Tally-ho, then. Mind the tea.", "joke": "I came out of retirement for this, you know.",
			"wonder": "Well. That was not here in my day.", "vow": "I shall retire when they do."},
	&"sora": {"go": "One pass is enough.", "joke": "They want their plane back. They may try.",
			"wonder": "Even the wind is holding its breath.", "vow": "I chose this side. I would choose it again."},
	&"mei": {"go": "Teeth out. Let's bite.", "joke": "If it growls, I growl back.",
			"wonder": "My mountains never looked like that.", "vow": "I do not turn around. Ask the mountains."},
	&"marsh": {"go": "Water or air, it is all the same to me.", "joke": "I have seen stranger things in the mirror.",
			"wonder": "Can you hear it? It is singing.", "vow": "Somebody did this to us. I would like to meet them."},
	&"ooma": {"go": "I like this song. Turn it up and follow me.", "joke": "Your planet is very loud. I approve.",
			"wonder": "I crossed nine suns and never saw this.", "vow": "I changed sides once. Once was enough."},
	&"greta": {"go": "Rockets warm, numbers good. Go.", "joke": "It has not exploded yet. That is good engineering.",
			"wonder": "This breaks four laws of physics. I counted.", "vow": "They took my laboratory. I kept the rockets."},
	&"misha": {"go": "Slow is smooth. Smooth is Misha.", "joke": "If you are nervous, I can sing.",
			"wonder": "And they told me nothing is bigger than my aunt.", "vow": "The big plane goes first. You stay behind me."},
	&"arjan": {"go": "The mail goes out, and so do we.", "joke": "Bullets, hail, same thing. Take an umbrella.",
			"wonder": "Eleven monsoons, and never a sky like this.", "vow": "I have never failed a delivery."},
	&"colette": {"go": "How low? Lower. Perfect.", "joke": "If I can see under it, I can fly under it.",
			"wonder": "It is almost too beautiful to shoot at. Almost.", "vow": "You never leave before the end of the show."},
}


## Un'azione già letta.
class Beat extends RefCounted:
	## `over`, `see`, `card` oppure `say`.
	var kind: StringName
	## Il luogo, solo per `over`.
	var place := 0
	## La luce per `over`, che cosa si vede per `see`, chi parla per `say`.
	var id: StringName
	var words: String


## La scena che si vede prima di un quadro della campagna: il nome con cui il profilo la ricorda. Vuoto se il quadro non apre un luogo.
static func before(sortie: int) -> StringName:
	var place := Sorties.place_of(sortie)
	return StringName(str(place)) if Sorties.of_place(place)[0] == sortie and PLACES.has(place) else &""


## Il luogo a cui la scena porta: le sue immagini devono essere arrivate.
static func place_of(scene: StringName) -> int:
	return Sorties.place_of(Sorties.last()) if scene == END else int(String(scene))


static func all() -> Array[StringName]:
	var out: Array[StringName] = []
	for place in Sorties.PLACES:
		out.append(StringName(str(place)))
	out.append(END)
	return out


static func beats(scene: StringName, pilot: StringName) -> Array[Beat]:
	var out: Array[Beat] = []
	for line: String in ENDING if scene == END else PLACES[place_of(scene)]:
		var b := Beat.new()
		var first := line.get_slice(" ", 0)
		var rest := line.substr(first.length() + 1)
		match first:
			"over":
				b.kind = &"over"
				b.place = int(rest.get_slice(" ", 0))
				b.id = StringName(rest.get_slice(" ", 1))
			"see":
				b.kind = &"see"
				b.id = StringName(rest)
			"card":
				b.kind = &"card"
				b.words = rest
			_:
				b.kind = &"say"
				b.id = pilot if first == "me" else StringName(first)
				b.words = REPLIES[pilot][rest] if first == "me" else rest
		out.append(b)
	return out


## I piloti che parlano nella scena, oltre a quello scelto: i loro aerei volano accanto.
static func guests(scene: StringName, pilot: StringName) -> Array[StringName]:
	var out: Array[StringName] = []
	for b in beats(scene, pilot):
		if b.kind == &"say" and b.id in Campaign.PILOT_IDS and b.id != pilot and b.id not in out:
			out.append(b.id)
	return out
