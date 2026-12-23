class_name SortieBook
extends RefCounted
## I duecento voli, posto per posto. Come si scrive un volo: docs/SORTITE.md.
##
## Ogni riga: obiettivi, impegno, luce, regola speciale, copione.
## Obiettivi: `squads`, `coins`, `any`, `rocks`, `combo`, `cages`, `escort`, `defend`, `end`, `down:nemico`, `boss` (quello del posto), `boss:tipo`
## (uno che ritorna), `duel` (i due del posto). Le quantità non sono qui: le misura la taratura.
## In ogni posto: 1 presenta il luogo, 2 ricchezza, 3 caccia, 4 ci si sente fortissimi, 5 un boss che ritorna, 6 respiro, 7 salvataggio,
## 8 due obiettivi insieme, 9 assedio, 10 il boss o la grande fuga.

const E := Sorties.Tier.EASY
const M := Sorties.Tier.MEDIUM
const H := Sorties.Tier.HARD

const PLACES: Dictionary[int, Dictionary] = {
	# ================= capitolo 1, Pacific =================
	1: {"start": "nova Fifteen planes, one sky. Watch the top of the screen for your goal!", "flights": [      # Coral Sea
		["squads", E, &"day", &"", "debut:hornet air:snake air:zig air:split"],
		["coins", E, &"day", &"", "coins:line air:snake coins:wave air:zig coins:arc coins:wall air:swoop coins:wave"],
		["down:raptor", M, &"dawn", &"", "debut:raptor jets air:zig jets jets"],
		["any", E, &"day", &"guns", "air:snake jets air:swoop jets air:split air:zig"],
		["combo", E, &"dusk", &"", "air:zig jets air:split air:snake jets air:swoop"],
		["down:gunboat", M, &"day", &"", "debut:gunboat foe:gunboat:6 air:swoop foe:gunboat:7 jets"],
		["cages", M, &"dawn", &"", "air:snake jets naval air:zig jets"],
		["squads down:raptor", M, &"storm", &"", "air:split jets air:zig jets air:swoop jets"],
		["any", H, &"dusk", &"", "air:zig jets naval air:split jets air:swoop finale"],
		["boss", M, &"day", &"", "air:zig jets"],
	]},
	2: {"start": "nova Trucks on the jungle road! Stop them and take what they carry.", "flights": [      # Port Moresby
		["down:truck", E, &"day", &"", "debut:truck convoy air:snake convoy foe:truck:3"],
		["coins", E, &"dawn", &"", "coins:line convoy coins:arc air:zig coins:wave coins:wall jets coins:line"],
		["down:tank", M, &"day", &"", "debut:tank foe:tank:3 column air:zig foe:tank:3 column"],
		["any", E, &"dusk", &"bombs", "column ground air:split column ground mix"],
		["boss:zeppelin", M, &"storm", &"", "jets air:zig"],
		["squads", E, &"dawn", &"", "air:swoop jets air:snake air:split air:zig"],
		["cages", M, &"dusk", &"", "air:snake jets convoy air:zig jets"],
		["down:truck squads", M, &"day", &"", "convoy air:zig convoy air:split convoy air:swoop"],
		["down:flak", H, &"dawn", &"", "debut:flak foe:flak:4 air:split foe:flak:5 ground"],
		["boss", M, &"dusk", &"", "convoy jets"],
	]},
	21: {"start": "nova A quiet green island. Too quiet. Look for the big ones with two rotors.", "flights": [      # Emerald Island
		["down:gunship", E, &"day", &"", "debut:gunship air:snake foe:gunship:3 jets foe:gunship:3"],
		["combo", E, &"dusk", &"", "air:zig air:snake jets air:split air:swoop jets"],
		["down:gunboat", M, &"dawn", &"", "foe:gunboat:6 air:zig foe:gunboat:6 jets"],
		["any", E, &"day", &"missiles", "naval air:split jets ground air:zig naval"],
		["boss:land_cruiser", M, &"night", &"", "air:zig column"],
		["coins", E, &"dawn", &"", "coins:arc jets coins:wave air:snake coins:wall coins:line air:zig coins:arc"],
		["defend", M, &"day", &"", "jets mission"],
		["down:tank squads", M, &"storm", &"", "ground air:split foe:tank:4 air:zig column air:swoop"],
		["any", H, &"dusk", &"", "air:split heli naval jets air:zig ground finale"],
		["duel", M, &"night", &"", "air:split jets"],
	]},
	12: {"start": "nova The mountain is throwing rocks at us. Throw something back!", "flights": [      # Ring of Fire
		["rocks", E, &"day", &"", "rocks coins:line rocks rocks:big coins:arc rocks"],
		["coins", E, &"dusk", &"", "coins:line rocks coins:wave coins:wall air:snake coins:arc coins:wave rocks"],
		["down:gunship", M, &"dawn", &"", "foe:gunship:3 air:zig foe:gunship:3 jets foe:gunship:3"],
		["rocks", E, &"night", &"guns", "rocks:big rocks rocks:big coins:wave rocks:big rocks"],
		["boss:zeppelin", M, &"dusk", &"", "air:split jets"],
		["squads", E, &"day", &"", "air:snake air:split jets air:zig air:swoop"],
		["cages", M, &"dawn", &"", "air:zig column jets air:snake ground"],
		["rocks squads", M, &"storm", &"", "rocks air:zig rocks air:split rocks air:snake"],
		["any", H, &"night", &"", "ground air:split jets column heli air:zig finale"],
		["end", M, &"dusk", &"", "rocks:big coins:line rocks:big rocks rocks:big coins:wall rocks:big rocks:big"],
	]},
	3: {"start": "nova The whole Black Tide is here. Go through them one flight at a time.", "flights": [      # Midway
		["squads", E, &"day", &"", "debut:wasp air:loop jets air:fan air:zig"],
		["coins", E, &"dusk", &"", "coins:wave air:loop coins:line coins:arc jets coins:wall naval coins:wave"],
		["down:torpedo_boat", M, &"day", &"", "debut:torpedo_boat flotilla air:loop flotilla foe:torpedo_boat:3"],
		["any", E, &"dawn", &"guns", "air:fan naval air:loop jets flotilla air:split"],
		["end", M, &"storm", &"", "air:fan jets flotilla air:loop naval mix"],
		["combo", E, &"day", &"", "air:loop air:zig air:fan jets air:split air:snake"],
		["escort", M, &"dawn", &"", "air:zig mission"],
		["down:gunship squads", M, &"dusk", &"", "foe:gunship:2 air:fan foe:gunship:2 air:loop foe:gunship:2 air:zig"],
		["any", H, &"night", &"", "air:fan jets flotilla air:loop mix naval finale"],
		["boss", M, &"storm", &"", "naval air:fan"],
	]},
	# ================= capitolo 2, Mutation =================
	4: {"start": "doc The water glows and the birds have engines. Marvellous! Do be careful.", "flights": [      # Toxic Bay
		["down:spore", E, &"day", &"", "debut:spore air:split air:loop air:zig air:snake"],
		["coins", E, &"dusk", &"", "coins:arc air:loop coins:wave coins:line air:split coins:wall jets coins:arc"],
		["down:stinger", M, &"dawn", &"", "debut:stinger jets air:loop jets fighters"],
		["any", E, &"night", &"missiles", "naval air:split jets ground air:loop fighters"],
		["boss:land_cruiser", M, &"storm", &"", "ground jets"],
		["combo", E, &"day", &"", "air:loop air:split jets air:fan air:zig air:snake"],
		["cages", M, &"dusk", &"", "air:split jets naval air:loop fighters"],
		["down:serpent squads", M, &"dawn", &"", "debut:serpent air:zig foe:serpent:4 air:split foe:serpent:4 air:loop"],
		["any", H, &"storm", &"", "air:split fighters naval heli air:loop jets finale"],
		["boss", M, &"night", &"", "naval air:split"],
	]},
	5: {"start": "doc This jungle hunts back. Those wings are new. I shall name them later!", "flights": [      # Mutant Jungle
		["down:manta", E, &"day", &"", "debut:manta darts air:twin darts"],
		["squads", E, &"dawn", &"", "air:swoop air:twin jets air:split air:loop"],
		["down:crawler", M, &"day", &"", "debut:crawler foe:crawler:4 air:zig ground foe:crawler:4"],
		["any", E, &"dusk", &"guns", "air:twin darts jets ground air:swoop fighters"],
		["boss:magnatoll", M, &"night", &"", "naval air:swoop"],
		["coins", E, &"dawn", &"", "coins:wave darts coins:wall coins:line air:twin coins:arc jets coins:wave"],
		["escort", M, &"day", &"", "air:swoop mission"],
		["down:bloom down:manta", M, &"storm", &"", "debut:bloom darts foe:bloom:4 darts foe:bloom:4 foe:manta:3"],
		["any", H, &"dusk", &"", "air:twin darts ground fighters heli air:swoop finale"],
		["boss", M, &"storm", &"", "darts air:twin"],
	]},
	13: {"start": "doc Falling ice! Cold, slippery, and full of coins.", "flights": [      # Glacier
		["rocks", E, &"day", &"", "rocks coins:wave rocks:big rocks coins:arc rocks"],
		["coins", E, &"dawn", &"", "coins:wall rocks coins:line coins:arc jets coins:wave coins:wall rocks"],
		["down:stinger", M, &"dusk", &"", "jets fighters air:split jets foe:stinger:5"],
		["any", E, &"day", &"bombs", "ground flak air:twin column ground air:split"],
		["boss:queen", M, &"storm", &"", "jets darts"],
		["combo", E, &"dawn", &"", "air:split jets air:twin air:zig jets air:loop"],
		["down:maw", M, &"day", &"", "debut:maw foe:maw:2 air:split foe:maw:2 foe:maw:2"],
		["rocks down:manta", M, &"night", &"", "rocks darts rocks foe:manta:4 rocks:big darts"],
		["any", H, &"dusk", &"", "darts ground bomber air:twin fighters flak finale"],
		["end", M, &"storm", &"", "rocks:big rocks:big coins:line rocks:big rocks:big coins:wave rocks:big rocks:big"],
	]},
	22: {"start": "doc So many old ships down there. Some of them are not staying down.", "flights": [      # Wreck Strait
		["down:hornet_mk2", E, &"day", &"", "debut:hornet_mk2 air:split air:loop air:zig air:fan"],
		["coins", E, &"dusk", &"", "coins:line coins:wave naval coins:arc air:loop coins:wall jets coins:line"],
		["down:destroyer", M, &"dawn", &"", "debut:destroyer foe:destroyer:3 air:loop foe:destroyer:3 foe:destroyer:3"],
		["any", E, &"day", &"missiles", "fleet flotilla air:split naval heli air:fan"],
		["boss:flagship", M, &"night", &"", "naval fighters"],
		["squads", E, &"dawn", &"", "air:fan air:loop jets air:split air:snake"],
		["escort", M, &"dusk", &"", "jets mission"],
		["down:submarine squads", M, &"day", &"", "debut:submarine air:split foe:submarine:4 air:zig foe:submarine:4 air:loop"],
		["any", H, &"storm", &"", "fleet darts subs air:twin fighters flotilla finale"],
		["duel", M, &"storm", &"", "darts flotilla"],
	]},
	6: {"start": "doc Look at those planes: steel arms, glass eyes, no pilot. Who rebuilt them?", "flights": [      # Dead Fleet
		["down:raptor_mk2", E, &"dawn", &"", "debut:raptor_mk2 jets air:split jets fighters"],
		["combo", E, &"day", &"", "air:twin air:loop jets air:fan air:split air:zig"],
		["down:destroyer down:serpent", M, &"dusk", &"", "foe:destroyer:3 foe:serpent:4 air:loop foe:destroyer:3 foe:serpent:4"],
		["any", E, &"day", &"guns", "fleet air:twin fighters subs air:fan darts"],
		["boss:magnatoll", M, &"storm", &"", "subs air:split"],
		["coins", E, &"dusk", &"", "coins:arc air:twin coins:wall coins:wave subs coins:line coins:arc jets"],
		["cages", M, &"night", &"", "fighters naval air:split subs jets"],
		["down:submarine squads", M, &"dawn", &"", "foe:submarine:4 air:fan subs air:twin foe:submarine:4 air:split"],
		["any", H, &"night", &"", "fleet darts bomber air:twin subs fighters finale"],
		["boss", M, &"storm", &"", "fleet fighters"],
	]},
	# ================= capitolo 3, Machines =================
	7: {"start": "bolt Beep! Drones ahead. They used to be my cousins.", "flights": [      # Scrap Desert
		["down:drone", E, &"day", &"", "debut:drone air:loop air:dloop air:zig air:split"],
		["coins", E, &"dusk", &"", "coins:line jets coins:wave column coins:wall coins:arc air:loop coins:line"],
		["down:gyro", M, &"dawn", &"", "debut:gyro foe:gyro:3 air:loop foe:gyro:3 foe:gyro:3"],
		["any", E, &"day", &"bombs", "debut:train column ground air:dloop convoy train"],
		["boss:queen", M, &"dusk", &"", "darts air:loop"],
		["squads", E, &"dawn", &"", "air:dloop jets air:spiral air:loop air:split"],
		["defend", M, &"day", &"", "jets mission"],
		["down:truck down:gyro", M, &"dusk", &"", "convoy foe:gyro:2 foe:truck:4 foe:gyro:3 convoy foe:gyro:2"],
		["any", H, &"storm", &"", "column darts air:spiral heli ground bomber finale"],
		["boss", M, &"day", &"", "fighters column"],
	]},
	23: {"start": "bolt Cold metal is slow metal. Unless it is a jet. Oh no.", "flights": [      # Frozen Isles
		["down:razor", E, &"day", &"", "debut:razor jets air:split jets fighters"],
		["coins", E, &"dawn", &"", "coins:wall jets coins:arc coins:line naval coins:wave air:dloop coins:wall"],
		["down:serpent", M, &"dusk", &"", "foe:serpent:4 air:loop foe:serpent:5 naval foe:serpent:4"],
		["any", E, &"night", &"missiles", "fleet air:spiral jets heli flotilla air:dloop"],
		["boss:drowned_king", M, &"storm", &"", "fleet jets"],
		["combo", E, &"day", &"", "air:dloop air:split jets air:spiral air:loop air:zig"],
		["escort", M, &"dawn", &"", "fighters mission"],
		["down:gyro squads", M, &"dusk", &"", "foe:gyro:3 air:spiral foe:gyro:3 air:loop foe:gyro:3 air:split"],
		["any", H, &"storm", &"", "fleet fighters subs air:dloop bomber darts finale"],
		["duel", M, &"night", &"", "jets fleet"],
	]},
	8: {"start": "shadow You again. My machines are learning how you fly.", "flights": [      # Ruined City
		["down:walker", E, &"day", &"", "debut:walker ground foe:walker:3 air:loop ground"],
		["squads", E, &"dusk", &"", "air:spiral air:dloop jets air:twin air:zig"],
		["down:pylon", M, &"dawn", &"", "debut:pylon foe:pylon:4 air:split foe:pylon:4 flak"],
		["any", E, &"day", &"guns", "ground air:dloop fighters heli air:spiral column"],
		["boss:hammerhead", M, &"night", &"", "ground jets"],
		["coins", E, &"dawn", &"", "coins:wave coins:line ground coins:arc air:spiral coins:wall jets coins:wave"],
		["cages", M, &"dusk", &"", "jets ground air:dloop heli flak"],
		["down:walker down:razor", M, &"day", &"", "foe:walker:3 jets foe:walker:3 foe:razor:4 foe:walker:3 jets"],
		["any", H, &"storm", &"", "ground heli air:twin flak fighters bomber finale"],
		["boss", M, &"storm", &"", "flak air:dloop"],
	]},
	14: {"start": "bolt The Moon! No air, big rocks, many coins. Beep!", "flights": [      # The Moon
		["rocks", E, &"day", &"", "rocks rocks:big coins:arc rocks rocks:big coins:wave"],
		["coins", E, &"dawn", &"", "coins:line coins:wave rocks coins:wall coins:arc jets coins:line coins:wave"],
		["down:gyro_heavy", M, &"dusk", &"", "debut:gyro_heavy foe:gyro_heavy:2 air:dloop foe:gyro_heavy:2 foe:gyro_heavy:2"],
		["any", E, &"day", &"bombs", "ground flak column air:spiral ground flak"],
		["boss:arachne", M, &"night", &"", "ground air:loop"],
		["combo", E, &"dawn", &"", "air:spiral air:dloop jets air:twin air:split air:loop"],
		["defend", M, &"day", &"", "air:dloop mission"],
		["rocks down:razor", M, &"dusk", &"", "rocks jets rocks:big jets rocks foe:razor:5"],
		["any", H, &"night", &"", "heli ground darts air:twin fighters flak finale"],
		["end", M, &"dusk", &"", "rocks:big rocks:big rocks:big coins:wall rocks:big rocks:big rocks:big coins:line"],
	]},
	9: {"start": "bolt This is the factory. I was born here. Please break it.", "flights": [      # Machine Core
		["down:skimmer", E, &"day", &"", "debut:skimmer flotilla air:dloop flotilla naval"],
		["combo", E, &"dusk", &"", "air:spiral air:twin jets air:dloop air:fan air:loop"],
		["down:foundry", M, &"day", &"", "debut:foundry foe:foundry:2 air:loop foe:foundry:2 foe:foundry:2"],
		["any", E, &"night", &"missiles", "fleet heli air:spiral fighters flotilla ground"],
		["boss:drowned_king", M, &"storm", &"", "flotilla heli"],
		["squads", E, &"dawn", &"", "air:dloop air:spiral jets air:twin air:split"],
		["escort", M, &"dusk", &"", "jets mission"],
		["down:pylon squads", M, &"day", &"", "foe:pylon:4 air:spiral foe:pylon:4 air:dloop foe:pylon:4 air:loop"],
		["any", H, &"night", &"", "fleet bomber darts heli air:twin subs finale"],
		["boss", M, &"storm", &"", "heli fighters"],
	]},
	# ================= capitolo 4, Invasion =================
	10: {"start": "nova New colours on the coast. Nobody on Earth paints like that.", "flights": [      # Alien Shore
		["down:wisp", E, &"day", &"", "debut:wisp air:dloop air:spiral air:zig air:split"],
		["coins", E, &"dusk", &"", "coins:arc coins:wall ground coins:wave air:spiral coins:line jets coins:arc"],
		["down:saucer", M, &"dawn", &"", "debut:saucer jets air:dloop fighters jets"],
		["any", E, &"day", &"guns", "ground air:spiral fighters column air:twin flak"],
		["boss:overseer", M, &"night", &"", "jets ground"],
		["combo", E, &"dawn", &"", "debut:strider air:spiral ground air:dloop jets air:zig air:fan"],
		["defend", M, &"dusk", &"", "fighters mission"],
		["down:obelisk squads", M, &"storm", &"", "debut:obelisk air:twin foe:obelisk:4 air:dloop foe:obelisk:4 air:spiral"],
		["any", H, &"night", &"", "ground fighters air:twin heli flak bomber finale"],
		["boss", M, &"storm", &"", "ground fighters"],
	]},
	24: {"start": "nova The reef is on fire and they came for the boats. Not today.", "flights": [      # Burning Reef
		["down:orbiter", E, &"day", &"", "debut:orbiter foe:orbiter:2 air:spiral foe:orbiter:2 heli"],
		["coins", E, &"dawn", &"", "coins:wave naval coins:arc coins:line air:dloop coins:wall fighters coins:wave"],
		["squads", M, &"dusk", &"", "air:twin fleet air:fan air:split jets air:spiral air:zig fleet air:dloop"],
		["any", E, &"day", &"missiles", "fleet air:spiral flotilla heli fighters air:dloop"],
		["boss:drowned_king", M, &"night", &"", "subs fighters"],
		["combo", E, &"dusk", &"", "air:dloop air:spiral jets air:twin air:fan air:split"],
		["escort", M, &"day", &"", "jets mission"],
		["down:saucer down:submarine", M, &"dawn", &"", "foe:submarine:4 jets foe:submarine:4 fighters foe:submarine:4 jets"],
		["any", H, &"storm", &"", "fleet darts bomber air:twin subs heli finale"],
		["duel", M, &"storm", &"", "fighters fleet"],
	]},
	25: {"start": "nova No lights tonight. If it glows, it is not one of ours.", "flights": [      # Night Cape
		["down:lance", E, &"day", &"", "debut:lance darts air:spiral darts foe:lance:4"],
		["squads", E, &"dawn", &"", "air:twin jets air:dloop air:spiral air:fan"],
		["down:strider", M, &"dusk", &"", "foe:strider:4 air:dloop foe:strider:4 ground foe:strider:3"],
		["any", E, &"day", &"bombs", "ground flotilla flak air:twin column ground"],
		["boss:arachne", M, &"storm", &"", "ground darts"],
		["coins", E, &"dusk", &"", "coins:wall coins:arc jets coins:line air:spiral coins:wave naval coins:wall"],
		["cages", M, &"day", &"", "darts naval fighters air:dloop ground"],
		["down:obelisk down:lance", M, &"dawn", &"", "foe:obelisk:4 darts foe:obelisk:4 foe:lance:4 foe:obelisk:4 darts"],
		["any", H, &"storm", &"", "ground darts heli air:twin fighters flotilla finale"],
		["duel", M, &"dusk", &"", "darts ground"],
	]},
	15: {"start": "nova No sea down there. No down there. Keep the big rocks off your wings.", "flights": [      # Deep Space
		["rocks", E, &"day", &"", "rocks:big coins:wave rocks rocks:big coins:arc rocks"],
		["coins", E, &"dawn", &"", "coins:wall coins:line rocks coins:wave coins:arc jets coins:wall coins:line"],
		["down:reaver", M, &"day", &"", "debut:reaver foe:reaver:2 air:spiral foe:reaver:2 foe:reaver:2"],
		["any", E, &"dusk", &"guns", "air:twin fighters darts air:spiral heli jets"],
		["boss:harvester", M, &"night", &"", "jets air:twin"],
		["combo", E, &"dawn", &"", "air:spiral air:twin jets air:dloop air:fan air:zig"],
		["end", M, &"day", &"", "darts fighters air:twin heli bomber air:fan jets"],
		["rocks down:saucer", M, &"night", &"", "rocks jets rocks:big fighters rocks jets"],
		["any", H, &"dusk", &"", "bomber darts air:twin heli fighters air:spiral finale"],
		["end", M, &"night", &"", "rocks:big rocks:big rocks:big rocks:big coins:wave rocks:big rocks:big rocks:big"],
	]},
	11: {"start": "nova This is it, everyone. Nobody turns back tonight.", "flights": [      # Hive World
		["squads", E, &"day", &"", "air:dloop air:twin jets air:spiral air:fan"],
		["coins", E, &"dusk", &"", "coins:arc coins:line fleet coins:wall coins:wave air:twin coins:arc jets"],
		["down:reaver", M, &"dawn", &"", "foe:reaver:2 fighters foe:reaver:3 air:spiral foe:reaver:3"],
		["any", E, &"day", &"missiles", "fleet air:twin subs fighters heli air:spiral"],
		["boss:overseer", M, &"storm", &"", "heli fighters"],
		["combo", E, &"dawn", &"", "air:twin air:spiral air:fan jets air:dloop air:split"],
		["escort", M, &"dusk", &"", "fighters mission"],
		["down:orbiter squads", M, &"night", &"", "foe:orbiter:3 air:twin foe:orbiter:3 air:spiral foe:orbiter:3 air:dloop"],
		["any", H, &"night", &"", "fleet bomber darts air:twin heli subs finale"],
		["boss", M, &"storm", &"", "fighters fleet"],
	]},
	# ================= posti aggiunti: in coda, così i numeri di prima non cambiano (in mappa stanno dove dice il capitolo) =================
	26: {"start": "nova Look at that castle! The Black Tide is camped all around it. Careful with the roofs.", "flights": [      # Sakura Castle
		["squads", E, &"day", &"", "air:snake air:zig jets air:split air:swoop"],
		["coins", E, &"dawn", &"", "coins:line air:snake coins:arc column coins:wave coins:wall air:zig coins:arc coins:line"],
		["down:flak", M, &"day", &"", "foe:flak:4 air:split foe:flak:4 jets foe:flak:3"],
		["any", E, &"dusk", &"guns", "air:swoop jets air:snake column air:zig jets"],
		["boss:zeppelin", M, &"storm", &"", "jets air:split"],
		["combo", E, &"day", &"", "air:zig jets air:snake air:split jets air:swoop"],
		["cages", M, &"dawn", &"", "air:snake column jets air:zig ground"],
		["down:tank squads", M, &"dusk", &"", "foe:tank:3 air:zig column air:split foe:tank:3 air:snake"],
		["any", H, &"night", &"", "ground air:split jets column air:zig convoy air:swoop column air:snake jets finale"],
		["boss", M, &"dusk", &"", "column jets"],
	]},
	27: {"start": "nova Black sails ahead! And watch the water: bubbles mean a tentacle.", "flights": [      # Black Sail Reef
		["down:sloop", E, &"day", &"", "debut:sloop air:snake foe:sloop:3 air:zig foe:sloop:3"],
		["coins", E, &"dawn", &"", "coins:line corsairs coins:wave coins:arc air:zig coins:wall coins:line"],
		["down:tentacle", M, &"dusk", &"", "debut:tentacle foe:tentacle:3 air:split foe:tentacle:3 jets foe:tentacle:3"],
		["any", E, &"day", &"missiles", "naval corsairs air:split tentacles air:swoop"],
		["boss:flagship", M, &"storm", &"", "corsairs air:split"],
		["combo", E, &"dawn", &"", "air:split jets air:twin air:zig air:snake"],
		["cages", M, &"dusk", &"", "air:snake corsairs air:zig tentacles air:split"],
		["down:galleon down:sloop", M, &"day", &"", "debut:galleon foe:galleon:1 air:loop foe:sloop:3 foe:galleon:1 tentacles foe:sloop:3"],
		["any", H, &"night", &"", "fleet corsairs tentacles:pair air:twin foe:galleon:2 tentacles finale"],
		["boss", M, &"storm", &"", "tentacles corsairs"],
	]},
}

## Il nome con cui un boss ritorna.
const BOSSES: Dictionary[StringName, String] = {
	&"zeppelin": "THE IRON WHALE", &"land_cruiser": "JUGGERNAUT", &"flagship": "THE BLACK TIDE", &"magnatoll": "MAGNATOLL", &"queen": "THE WASP QUEEN",
	&"drowned_king": "THE DROWNED KING", &"hammerhead": "HAMMERHEAD", &"arachne": "ARACHNE", &"overseer": "THE OVERSEER", &"harvester": "THE HARVESTER", &"kraken": "THE KRAKEN",
}

## Come si chiamano gli obiettivi: verbo, uno, molti.
const NOUNS: Dictionary[StringName, Array] = {
	&"squads": ["DOWN", "SQUADRON", "SQUADRONS"],
	&"coins": ["COLLECT", "COIN", "COINS"],
	&"any": ["DOWN", "ENEMY", "ENEMIES"],
	&"rocks": ["BREAK", "ROCK", "ROCKS"],
	&"combo": ["HIT", "IN A ROW", "IN A ROW"],
	&"cages": ["FREE", "PRISONER CAGE", "PRISONER CAGES"],
	&"escort": ["SAVE", "SHIP", "SHIPS"],
	&"defend": ["SAVE", "BUILDING", "BUILDINGS"],
	&"end": ["REACH", "THE END", "THE END"],
	&"raptor": ["DOWN", "FIGHTER", "FIGHTERS"],
	&"gunboat": ["SINK", "GUNBOAT", "GUNBOATS"],
	&"truck": ["DESTROY", "TRUCK", "TRUCKS"],
	&"tank": ["DESTROY", "TANK", "TANKS"],
	&"flak": ["SILENCE", "FLAK NEST", "FLAK NESTS"],
	&"gunship": ["DOWN", "GUNSHIP", "GUNSHIPS"],
	&"torpedo_boat": ["SINK", "TORPEDO BOAT", "TORPEDO BOATS"],
	&"destroyer": ["SINK", "DESTROYER", "DESTROYERS"],
	&"submarine": ["SINK", "SUBMARINE", "SUBMARINES"],
	&"spore": ["POP", "SPORE", "SPORES"],
	&"stinger": ["DOWN", "STINGER", "STINGERS"],
	&"serpent": ["BEAT", "SEA SERPENT", "SEA SERPENTS"],
	&"sloop": ["SINK", "CORSAIR", "CORSAIRS"],
	&"galleon": ["SINK", "GALLEON", "GALLEONS"],
	&"tentacle": ["CUT", "KRAKEN ARM", "KRAKEN ARMS"],
	&"manta": ["DOWN", "MANTA", "MANTAS"],
	&"crawler": ["CRACK", "CRAWLER", "CRAWLERS"],
	&"bloom": ["BURN", "ACID BLOOM", "ACID BLOOMS"],
	&"maw": ["DOWN", "MAW", "MAWS"],
	&"hornet_mk2": ["SCRAP", "REBUILT HORNET", "REBUILT HORNETS"],
	&"raptor_mk2": ["SCRAP", "REBUILT RAPTOR", "REBUILT RAPTORS"],
	&"drone": ["SCRAP", "DRONE", "DRONES"],
	&"gyro": ["SCRAP", "GYRO", "GYROS"],
	&"razor": ["SCRAP", "RAZOR", "RAZORS"],
	&"walker": ["SCRAP", "WALKER", "WALKERS"],
	&"pylon": ["SWITCH OFF", "PYLON", "PYLONS"],
	&"gyro_heavy": ["SCRAP", "TWIN GYRO", "TWIN GYROS"],
	&"foundry": ["CLOSE", "FLYING FOUNDRY", "FLYING FOUNDRIES"],
	&"skimmer": ["SCRAP", "SKIMMER", "SKIMMERS"],
	&"wisp": ["CATCH", "WISP", "WISPS"],
	&"saucer": ["DOWN", "SAUCER", "SAUCERS"],
	&"strider": ["TOPPLE", "STRIDER", "STRIDERS"],
	&"obelisk": ["BREAK", "OBELISK", "OBELISKS"],
	&"orbiter": ["DOWN", "ORBITER", "ORBITERS"],
	&"lance": ["DOWN", "LANCE", "LANCES"],
	&"reaver": ["DOWN", "REAVER", "REAVERS"],
}
const KINDS: Dictionary[String, Sorties.Goal] = {
	"squads": Sorties.Goal.SQUADS, "coins": Sorties.Goal.COINS, "any": Sorties.Goal.ANY, "rocks": Sorties.Goal.ROCKS, "combo": Sorties.Goal.COMBO,
	"cages": Sorties.Goal.PRISONERS, "escort": Sorties.Goal.ESCORT, "defend": Sorties.Goal.DEFEND, "end": Sorties.Goal.END, "down": Sorties.Goal.DOWN,
	"boss": Sorties.Goal.BOSS, "duel": Sorties.Goal.BOSS,
}


static func task(word: String, place: int) -> Sorties.Task:
	var t := Sorties.Task.new()
	var name := word.get_slice(":", 0)
	t.kind = KINDS[name]
	if t.kind == Sorties.Goal.BOSS:
		var stage := Campaign.stage(place)
		t.verb = "DEFEAT"
		t.one = BOSSES[StringName(word.get_slice(":", 1))] if ":" in word else stage.boss_name
		if stage.boss_after != &"" and not ":" in word:
			t.amount = 2
			t.one = "%s AND %s" % [stage.boss_name, stage.boss_after_name]
		t.many = t.one
		return t
	t.what = StringName(word.get_slice(":", 1)) if t.kind == Sorties.Goal.DOWN else &""
	var words := NOUNS[t.what if t.what != &"" else StringName(name)]
	t.verb = words[0]
	t.one = words[1]
	t.many = words[2]
	if t.kind == Sorties.Goal.PRISONERS or t.kind == Sorties.Goal.ESCORT or t.kind == Sorties.Goal.DEFEND:
		t.amount = 2
	return t


## Chi parla in volo: al primo volo di un posto chi lo racconta, all'ultimo le battute del boss.
static func calls(id: int) -> PackedStringArray:
	var place := Sorties.place_of(id)
	var step := (id - 1) % Sorties.PER_PLACE
	if step == 0:
		return PackedStringArray(["start " + PLACES[place].start])
	if step < Sorties.PER_PLACE - 1:
		return PackedStringArray()
	return PackedStringArray(Array(Campaign.stage(place).calls).filter(func(c: String) -> bool: return c.get_slice(" ", 0) in ["boss", "rage", "octopus"]))


## La missione di un volo: una decina di secondi per scaldarsi, poi gli alleati, con assalti più fitti man mano che si va avanti.
static func set_mission(c: StageData, kind: MissionData.Kind) -> void:
	var m := MissionData.new()
	var few := 1 + c.rank / 5
	var some := 1 + (c.rank + 3) / 4
	m.kind = kind
	if kind == MissionData.Kind.ESCORT:
		m.title = "ESCORT THE CONVOY"
		m.speed = 30.0
		m.length = m.speed * 36.0
		m.raids = "torpedo:%d mini torpedo:%d bomb:%d torpedo:%d jets torpedo:%d" % [few, few, few, some, some]
	else:
		m.title = "DEFEND THE BASE"
		m.speed = 24.0
		m.length = m.speed * 40.0
		m.raids = "bomb:%d bomb:%d mini %s bomb:%d jets bomb:%d" % [few, some, "heavy:%d" % few if c.rank >= 6 else "bomb:%d" % few, some, some + 1]
	var warm := Campaign.speed_min(c.rank) * 10.0
	m.start = c.start + warm
	c.mission = m
	c.road = warm + m.length + 60.0
	c.seconds = 10.0 + m.length / m.speed
