class_name SortieBook
extends RefCounted
## I quadri della campagna, posto per posto. Come se ne scrive uno: docs/SORTITE.md.
##
## Il numero di un quadro è posto × 10 + la sua posizione nella lista (Port Moresby: 21, 22, 23) ed è la chiave dei salvataggi: un quadro nuovo
## si aggiunge in coda al suo posto. Quante cose chiede ogni ordine non sta qui: lo conta il gioco sul copione (`Sorties._amount_of`).
##
## `orders`: `squads`, `coins`, `rocks`, `combo`, `cages`, `ace`, `down:nemico`. Uno o due.
## `main`, se il quadro non è «arriva in fondo»: `boss` (con quello del posto), `escort`, `defend`.
## `script`: le azioni di `Screenplay`, con le svolte (`Twist`) dove cominciano: `@rush`, `@dark`, `@jam`, `@bolts`, chiuse da `@clear`;
## `@ace` fa arrivare l'asso.

const PLACES: Dictionary[int, Array] = {
	# ================= capitolo 1, Pacific: i predoni, fino all'ammiraglia =================
	1: [      # Coral Sea
		{"name": "FIRST LIGHT", "type": &"patrol", "orders": "squads coins", "light": &"day",
			"brief": "Raiders over the reef before breakfast. Fly the whole patrol and send them home.",
			"calls": ["start nova Good morning, squadron! Raiders over the reef. Show them the way out.", "46 nova Twin engines now. Do not chase them, let them come."],
			"script": "debut:hornet coins:line air:snake air:zig coins:arc debut:raptor air:split jets coins:wave air:swoop jets air:zig"},
		{"name": "THE IRON WHALE", "type": &"showdown", "main": "boss", "orders": "down:gunboat squads", "light": &"dusk",
			"brief": "All those raiders come from one airship. Follow their boats, find it and bring it down.",
			"calls": ["start nova Gunboats below. They will lead us to whoever sent them.", "boss nova That airship is huge. Take out its engines first!"],
			"script": "air:zig debut:gunboat jets naval air:split foe:gunboat:5 coins:wave jets air:swoop naval"},
	],
	2: [      # Port Moresby
		{"name": "THE JUNGLE ROAD", "type": &"strike", "orders": "down:truck squads", "light": &"day",
			"brief": "The Black Tide moves its supplies by truck. No trucks, no invasion.",
			"calls": ["start nova Trucks on the jungle road! Stop them and take what they carry.", "50 nova Tanks behind them. Keep moving while you shoot."],
			"script": "debut:truck air:snake convoy coins:arc jets convoy air:zig debut:tank column jets convoy air:split"},
		{"name": "OUR PEOPLE", "type": &"rescue", "orders": "cages down:tank", "light": &"dawn",
			"brief": "They keep the captured crews in cages by the road. Stay close to a cage and it opens.",
			"calls": ["start nova Some of ours never came back from this road. Today they do.", "cage nova Our people are in that cage! Stay close until the ring is full.",
				"freed nova They are free! Our boats will pick them up. Well done!"],
			"script": "air:snake foe:tank:3 jets column air:split convoy debut:flak foe:tank:3 coins:line air:zig ground jets"},
		{"name": "JUGGERNAUT", "type": &"showdown", "main": "boss", "orders": "down:flak", "light": &"dusk",
			"brief": "The freed crews talk of a tank as big as a ship. It is waiting at the end of the road.",
			"calls": ["start nova Flak on both sides of the road. Somebody is protecting something.", "boss nova A tank as big as a ship? Break the turrets, then the middle."],
			"script": "convoy foe:flak:3 air:split column jets foe:flak:3 coins:wall ground air:zig foe:flak:2"},
	],
	21: [      # Emerald Island
		{"name": "TOO QUIET", "type": &"dark", "orders": "down:gunship", "light": &"night",
			"brief": "A hidden base with the lights off. Twice you will see only what is close to you.",
			"calls": ["start nova A quiet green island. Too quiet. Look for the big ones with two rotors.", "dark nova They cut the lights! Watch for their tracers.",
				"clear nova Lights are back. Good flying."],
			"script": "air:snake jets debut:gunship air:zig @dark jets air:split foe:gunship:2 @clear coins:wave naval foe:gunship:3 @dark air:swoop jets @clear foe:gunship:2"},
		{"name": "CAPTAIN ROOK", "type": &"ace", "orders": "ace squads", "light": &"dawn", "ace": "CAPTAIN ROOK",
			"brief": "The hidden base belongs to their best pilot. He shows himself once. Do not let him go home.",
			"calls": ["start nova That base has a name on it: Captain Rook, the best they have.", "ace nova There he is! Stay on him, he will not wait for you.",
				"aced nova Rook is down! Now they have to send someone bigger.", "away nova He got away. He will remember you."],
			"script": "air:zig jets naval air:split coins:arc jets @ace jets air:snake foe:gunship:2 air:zig naval air:swoop jets"},
	],
	26: [      # Sakura Castle
		{"name": "BLOSSOM AND SMOKE", "type": &"strike", "orders": "down:flak down:tank", "light": &"day",
			"brief": "The Black Tide is camped around an old castle. Clear the camp and leave the roofs alone.",
			"calls": ["start nova Look at that castle! The Black Tide is camped all around it. Careful with the roofs."],
			"script": "air:swoop foe:flak:3 column coins:arc jets foe:tank:3 air:split foe:flak:3 ground coins:wave air:zig jets column"},
		{"name": "THE STOLEN TREASURE", "type": &"treasure", "orders": "coins combo", "light": &"dawn",
			"brief": "They are flying the castle treasure out at dawn. Take back every coin you can.",
			"calls": ["start nova That is four hundred years of treasure up there. Bring it home!"],
			"script": "coins:line air:snake coins:wave jets coins:wall air:zig coins:arc convoy coins:wave air:split coins:wall jets coins:line air:swoop"},
		{"name": "THE SIEGE ENGINE", "type": &"showdown", "main": "boss", "orders": "squads down:tank", "light": &"dusk",
			"brief": "They want the treasure back, and they are bringing the biggest crawler ever built to the gate.",
			"calls": ["start nova They are coming back for the castle. Hold the gate!", "boss nova That crawler is knocking at the castle gate. Stop it!",
				"rage nova It is coming apart. Keep hitting!"],
			"script": "column jets air:split foe:tank:3 coins:arc ground air:zig column jets foe:tank:3"},
	],
	12: [      # Ring of Fire
		{"name": "FALLING FIRE", "type": &"rocks", "orders": "rocks coins", "light": &"day",
			"brief": "The short way to Midway goes over a volcano. It is awake.",
			"calls": ["start nova The mountain is throwing rocks at us. Throw something back!"],
			"script": "rocks coins:line rocks air:snake rocks:big coins:arc jets rocks rocks:big coins:wave air:zig rocks:big"},
		{"name": "THE LAVA RUN", "type": &"rush", "orders": "coins rocks", "light": &"dusk",
			"brief": "The crater is about to blow. Two sprints at full throttle, and do not touch the rocks.",
			"calls": ["start nova It is going to blow! When I say go, we go.", "rush nova Now! Full throttle!", "clear nova Breathe. It is not over yet."],
			"script": "air:zig jets rocks @rush rocks coins:line rocks:big coins:wave @clear foe:gunship:2 ground @rush rocks:big coins:arc rocks coins:line @clear rocks:big air:split"},
	],
	3: [      # Midway
		{"name": "THE BLOCKADE", "type": &"escort", "main": "escort", "orders": "down:torpedo_boat", "light": &"dawn",
			"brief": "Three supply ships must cross the blockade, or the whole squadron runs dry.",
			"calls": ["start nova The whole Black Tide is here. Our ships have to get through it.", "mission nova Three ships behind you. Keep the torpedo planes away from them!"],
			"script": "debut:wasp jets debut:torpedo_boat flotilla air:loop coins:wave mission air:fan foe:torpedo_boat:4 jets air:loop"},
		{"name": "THE STORM WALL", "type": &"bolts", "orders": "squads combo", "light": &"storm",
			"brief": "They hide the flagship behind a storm. The light on the water tells you where the bolt falls.",
			"calls": ["start nova Nobody flies through that. So nobody will expect us.", "bolts nova Lightning! See the glow, then move away from it.", "clear nova A gap in the clouds. Use it."],
			"script": "air:fan jets @bolts air:loop naval jets coins:arc @clear flotilla air:split mix @bolts jets air:fan air:zig @clear flotilla"},
		{"name": "THE BLACK TIDE", "type": &"showdown", "main": "boss", "orders": "down:gunship", "light": &"dusk",
			"brief": "The flagship, at last. Something in its hold is worth more to them than the war.",
			"calls": ["start nova The whole fleet is guarding one ship. What is in that hold?", "boss shadow Careful with my ship, little plane. It carries something precious."],
			"script": "naval air:fan jets foe:gunship:2 flotilla coins:wall air:loop foe:gunship:2 jets flotilla"},
	],
	# ================= capitolo 2, Mutation: che cosa cresce sotto la nube =================
	4: [      # Toxic Bay
		{"name": "AFTER THE FLASH", "type": &"patrol", "orders": "down:spore coins", "light": &"day",
			"brief": "First flight under the cloud. See what is alive down there, and come back to tell us.",
			"calls": ["start doc The water glows and the birds have engines. Marvellous! Do be careful.", "50 doc Those had a pilot, once. Now the plane is the pilot."],
			"script": "debut:spore air:split coins:arc air:loop debut:stinger jets coins:wave air:zig foe:stinger:4 naval air:split jets"},
		{"name": "MAGNATOLL", "type": &"showdown", "main": "boss", "orders": "down:serpent", "light": &"night",
			"brief": "There is an island in the bay that was not on any map yesterday.",
			"calls": ["start doc One, two, three islands. Yesterday there were two.", "boss doc That is not an island. It is getting up!"],
			"script": "naval debut:serpent air:split jets foe:serpent:4 coins:wall fighters air:loop foe:serpent:3 jets"},
	],
	5: [      # Mutant Jungle
		{"name": "THE LAST SHIPS", "type": &"escort", "main": "escort", "orders": "down:manta", "light": &"day",
			"brief": "Survivors have waited six months on the river. Three ships, and the jungle is hungry.",
			"calls": ["start doc This jungle hunts back. Those wings are new. I shall name them later!", "mission nova Three ships, all survivors. Keep those torpedo planes away!"],
			"script": "debut:manta darts air:twin jets coins:line darts mission air:swoop debut:crawler darts foe:manta:3 ground"},
		{"name": "THE WASP QUEEN", "type": &"showdown", "main": "boss", "orders": "down:bloom", "light": &"storm",
			"brief": "Everything with wings flies out of one nest. The doctor would like a photograph. You bring guns.",
			"calls": ["start doc Do not fly over the flowers. They bite upwards.", "rage doc Clip her wings and she slows down. Basic zoology!"],
			"script": "darts debut:bloom air:twin ground foe:bloom:3 coins:wave fighters foe:bloom:3 air:swoop darts"},
	],
	13: [      # Glacier
		{"name": "WHITE SILENCE", "type": &"treasure", "orders": "coins rocks", "light": &"day",
			"brief": "No spores up here: the cold keeps them out. An old gold convoy froze in this ice.",
			"calls": ["start doc Falling ice! Cold, slippery, and full of coins."],
			"script": "coins:wave rocks coins:line rocks:big coins:arc jets rocks coins:wall air:twin rocks:big coins:wave rocks coins:wall"},
		{"name": "FROZEN GUNS", "type": &"jam", "orders": "down:maw combo", "light": &"dusk",
			"brief": "It is so cold that your guns will freeze twice. Keep your missiles for then.",
			"calls": ["start doc Forty below zero. I would not trust those guns.", "jam doc There, frozen solid! Missiles, please. And do dodge.", "clear doc Warm again! Fire at will."],
			"script": "jets rocks debut:maw @jam darts rocks jets @clear foe:maw:1 rocks:big fighters @jam rocks darts @clear foe:maw:2 rocks:big coins:arc"},
	],
	22: [      # Wreck Strait
		{"name": "THE GRAVEYARD", "type": &"dark", "orders": "squads down:submarine", "light": &"night",
			"brief": "A strait full of sunken ships. At night somebody goes down there with tools.",
			"calls": ["start doc So many old ships down there. Some of them are not staying down.", "dark doc I can see nothing at all. How exciting!", "clear doc Ah, moonlight."],
			"script": "debut:hornet_mk2 air:split naval @dark air:loop jets air:zig @clear coins:line debut:submarine foe:submarine:3 @dark air:fan jets @clear foe:submarine:3 air:split"},
		{"name": "NOT STAYING DOWN", "type": &"strike", "orders": "down:destroyer", "light": &"storm",
			"brief": "The wrecks are sailing again, with nobody on the bridge. Send them back to the bottom.",
			"calls": ["start doc That destroyer sank two years ago. I was there. I waved.", "60 nova No crew on deck. No one at all."],
			"script": "debut:destroyer fleet jets foe:destroyer:2 air:loop coins:wave darts fleet subs foe:destroyer:2 air:fan fighters naval"},
	],
	27: [      # Black Sail Reef
		{"name": "BLACK SAILS", "type": &"strike", "orders": "down:sloop coins", "light": &"day",
			"brief": "Pirates have been robbing the survivors. They are still human, at least. Take it all back.",
			"calls": ["start nova Black sails ahead! Those are people, and they should know better.", "55 nova A galleon! Stay away from its sides."],
			"script": "debut:sloop air:snake foe:sloop:3 coins:wave corsairs air:zig jets debut:galleon foe:sloop:3 coins:wall air:split corsairs"},
		{"name": "BUBBLES", "type": &"rescue", "orders": "cages down:tentacle", "light": &"dusk",
			"brief": "The pirates left their prisoners on the reef and ran. From what, we are about to see.",
			"calls": ["start nova They left the cages behind and ran. Why?", "20 doc Bubbles! Bubbles mean a tentacle. Move!", "freed nova Free! And please do not swim home."],
			"script": "air:loop debut:tentacle jets corsairs foe:tentacle:3 air:split coins:arc tentacles air:twin foe:tentacle:3 jets corsairs tentacles:pair"},
		{"name": "THE KRAKEN", "type": &"showdown", "main": "boss", "orders": "down:sloop", "light": &"storm",
			"brief": "Eight arms, one beak and no manners. Even the pirates are asking for help.",
			"calls": ["start nova The pirates are shooting at the water now. That is new.", "boss doc Eight arms, one beak and no manners. The Kraken is awake!",
				"rage nova It is furious! Cut its arms and aim for the beak!"],
			"script": "corsairs tentacles air:split foe:galleon:1 jets tentacles coins:wave foe:sloop:4 corsairs tentacles:pair"},
	],
	6: [      # Dead Fleet
		{"name": "NO PILOT", "type": &"ace", "orders": "ace down:raptor_mk2", "light": &"dawn", "ace": "THE HOLLOW ACE",
			"brief": "One of the rebuilt planes flies exactly like Captain Rook. There is nobody inside it.",
			"calls": ["start doc Look at those planes: steel arms, glass eyes, no pilot. Who rebuilt them?", "ace nova I know that turn. That is Rook! But the seat is empty.",
				"aced doc Splendid! Now I can open it and look inside.", "away doc It left in the middle of a fight. How rude."],
			"script": "debut:raptor_mk2 jets air:twin fleet air:fan jets @ace fighters subs coins:arc foe:raptor_mk2:4 darts air:split fleet"},
		{"name": "THE DROWNED KING", "type": &"showdown", "main": "boss", "orders": "down:destroyer down:serpent", "light": &"storm",
			"brief": "The dead fleet has an admiral. He is made of ships, and he is coming up through the storm.",
			"calls": ["start nova The whole dead fleet is turning towards us.", "bolts nova Lightning again! Watch the glow on the water.", "boss doc He is wearing three battleships. I count three!"],
			"script": "fleet foe:serpent:3 air:loop fighters @bolts jets subs @clear foe:destroyer:2 coins:wall foe:serpent:3 air:twin"},
	],
	# ================= capitolo 3, Machines: chi dà gli ordini =================
	7: [      # Scrap Desert
		{"name": "THE NIGHT TRAIN", "type": &"strike", "orders": "squads down:truck", "light": &"dusk",
			"brief": "Scrap metal goes in, new machines come out. Cut the railway that feeds the factory.",
			"calls": ["start bolt Beep! Drones ahead. They used to be my cousins.", "18 bolt That train is full of parts. Bolt knows. Bolt was parts."],
			"script": "debut:drone air:loop debut:train column air:dloop coins:wave convoy jets train ground air:zig convoy train"},
		{"name": "HOLD THE AIRFIELD", "type": &"defend", "main": "defend", "orders": "down:gyro", "light": &"day",
			"brief": "Now the machines know where we live. Our airfield has no wheels: it cannot run.",
			"calls": ["start bolt They are coming to our house! Beep! Rude!", "mission nova Bombers! Protect the buildings with the blue bars."],
			"script": "debut:gyro jets air:loop foe:gyro:2 ground coins:arc mission air:spiral foe:gyro:3 darts jets"},
	],
	23: [      # Frozen Isles
		{"name": "COLD STEEL", "type": &"rush", "orders": "down:razor coins", "light": &"day",
			"brief": "Their jet drones are faster than you. For two short sprints, they will not be.",
			"calls": ["start bolt Cold metal is slow metal. Unless it is a jet. Oh no.", "rush bolt Engines to maximum! Beeeeep!", "clear bolt Engines very hot now. Nice and warm."],
			"script": "debut:razor jets air:split @rush jets coins:line darts coins:wave @clear naval fighters air:dloop @rush darts coins:wall jets @clear fleet foe:razor:4"},
		{"name": "HAMMERHEAD", "type": &"showdown", "main": "boss", "orders": "down:serpent", "light": &"storm",
			"brief": "The old monsters are here too, and now they wear collars. Something big holds the leash.",
			"calls": ["start bolt Fish with radio collars. Somebody is giving them orders.", "boss bolt Beep! Hammerhead turns slowly. Go round it!"],
			"script": "fleet jets air:spiral foe:serpent:4 heli coins:arc darts flotilla air:dloop foe:serpent:4"},
	],
	8: [      # Ruined City
		{"name": "NO SIGNAL", "type": &"dark", "orders": "down:walker squads", "light": &"night",
			"brief": "The orders come from this city. No people, no lamps, and something walking.",
			"calls": ["start bolt Bolt hears a voice on the radio. It says: lights off.", "dark shadow You again. My machines are learning how you fly.", "clear bolt Lights on! Bolt was not scared."],
			"script": "debut:walker ground air:dloop @dark foe:walker:2 jets air:spiral @clear heli coins:wall foe:walker:3 air:twin @dark jets ground @clear fighters"},
		{"name": "THE VOICE", "type": &"jam", "orders": "down:pylon combo", "light": &"dusk",
			"brief": "The voice speaks through these towers, and it can switch your guns off. Break the towers.",
			"calls": ["start nova They say a voice gives the orders here. No face, just a voice.", "jam shadow Your guns listen to me now. Click.", "clear bolt Bolt changed the password! Guns are ours again."],
			"script": "debut:pylon jets foe:pylon:3 air:split @jam jets darts air:dloop @clear foe:pylon:4 coins:wave fighters @jam ground air:twin @clear heli foe:pylon:3"},
		{"name": "ARACHNE", "type": &"showdown", "main": "boss", "orders": "down:walker", "light": &"storm",
			"brief": "Without its towers the voice has to send somebody in person. She has eight legs.",
			"calls": ["start shadow You broke my towers. I will send someone who enjoys her work.", "boss bolt When she plants her legs, a beam comes next. Move!"],
			"script": "flak air:dloop heli foe:walker:3 jets coins:line ground fighters air:spiral foe:walker:3"},
	],
	14: [      # The Moon
		{"name": "SEA OF DUST", "type": &"rocks", "orders": "rocks coins", "light": &"day",
			"brief": "The signal bounces off the Moon. So that is where we go. Mind the rocks.",
			"calls": ["start bolt The Moon! No air, big rocks, many coins. Beep!"],
			"script": "rocks rocks:big coins:arc jets rocks air:spiral rocks:big coins:wave rocks heli rocks:big coins:wall rocks rocks:big"},
		{"name": "MIRROR", "type": &"ace", "orders": "ace squads", "light": &"dusk", "ace": "MIRROR",
			"brief": "It has studied every flight you ever made. Tonight it wants to show you what it learned.",
			"calls": ["start shadow I have watched all your flights. I built something from them.", "ace bolt It flies like you! Do something you never do!",
				"aced shadow Interesting. You still have a surprise or two.", "away shadow See? Even you cannot catch you."],
			"script": "debut:gyro_heavy air:dloop jets fighters @ace jets air:twin foe:gyro_heavy:2 coins:line ground darts foe:gyro_heavy:2 air:spiral heli"},
	],
	9: [      # Machine Core
		{"name": "THE FACTORY FLOOR", "type": &"strike", "orders": "down:foundry down:skimmer", "light": &"night",
			"brief": "The factory builds its machines in the air. Close the flying foundries, one by one.",
			"calls": ["start bolt This is the factory. I was born here. Please break it.", "40 bolt That one is a foundry. It makes drones while it flies!"],
			"script": "debut:skimmer flotilla air:dloop debut:foundry jets foe:skimmer:4 air:spiral coins:wave foe:foundry:1 heli flotilla foe:foundry:2 darts air:twin"},
		{"name": "THE OVERSEER", "type": &"showdown", "main": "boss", "orders": "cages down:pylon", "light": &"storm",
			"brief": "People are locked in the core. The one who guards them never blinks.",
			"calls": ["start nova There are people in there. Get them out before it falls.", "freed bolt Humans saved! Bolt is happy. Beep!", "rage shadow That one is my favourite toy. Do not scratch it."],
			"script": "heli foe:pylon:3 fighters air:twin flotilla coins:arc foe:pylon:4 darts air:dloop fleet"},
	],
	# ================= capitolo 4, Invasion: Octopus e l'alveare =================
	10: [      # Alien Shore
		{"name": "FIRST CONTACT", "type": &"defend", "main": "defend", "orders": "squads", "light": &"dusk",
			"brief": "Lights over the coast, very beautiful. They are flying straight to our base.",
			"calls": ["start nova New colours on the coast. Nobody on Earth paints like that.", "mission nova Every bomber is heading for our base. Hold on!"],
			"script": "debut:wisp jets air:dloop debut:strider ground coins:wave mission air:spiral foe:strider:3 fighters air:split darts"},
		{"name": "THE HARVESTER", "type": &"showdown", "main": "boss", "orders": "down:obelisk", "light": &"storm",
			"brief": "They planted stones along the shore. The stones are calling something down.",
			"calls": ["start nova Do not wake the stones until you are ready to shoot them.", "boss nova It is pulling up the beach! Get out from under it!"],
			"script": "debut:saucer jets debut:obelisk air:twin foe:obelisk:3 ground coins:wall fighters foe:obelisk:3 air:dloop"},
	],
	24: [      # Burning Reef
		{"name": "THE LAST BOATS", "type": &"escort", "main": "escort", "orders": "down:orbiter", "light": &"day",
			"brief": "The islands are emptying. These are the last boats, and there will be no others.",
			"calls": ["start nova The reef is on fire and they came for the boats. Not today.", "mission nova Everyone who is left is on those boats."],
			"script": "debut:orbiter fleet jets air:spiral foe:orbiter:2 coins:line mission flotilla foe:orbiter:3 air:dloop fighters subs"},
		{"name": "SKY ON FIRE", "type": &"bolts", "orders": "down:saucer down:submarine", "light": &"storm",
			"brief": "They have learned to throw the weather at us. Let the lightning hit them instead.",
			"calls": ["start octopus Do you like my storm? I made it myself.", "bolts nova Lead them under the bolts. It burns them too!", "clear nova Quiet for a moment. Reload."],
			"script": "jets foe:submarine:3 @bolts air:twin foe:saucer:4 @clear coins:wave foe:submarine:3 jets coins:arc @bolts foe:saucer:3 air:spiral @clear foe:submarine:3 heli"},
	],
	25: [      # Night Cape
		{"name": "LIGHTS OUT", "type": &"dark", "orders": "down:lance squads", "light": &"night",
			"brief": "The whole coast went dark at once. If it glows, it is not one of ours.",
			"calls": ["start nova No lights tonight. If it glows, it is not one of ours.", "dark octopus I prefer you in the dark.", "clear nova Dawn is close. Keep going."],
			"script": "debut:lance darts @dark air:spiral jets foe:lance:3 @clear naval coins:wave ground @dark darts air:twin foe:lance:4 @clear heli fighters"},
		{"name": "THE EIGHTH HAND", "type": &"ace", "orders": "ace squads", "light": &"dusk", "ace": "THE EIGHTH HAND",
			"brief": "Octopus has seven pilots nobody ever met, because nobody ever came back. This is the eighth.",
			"calls": ["start octopus Meet my best hand. The other seven are busy.", "ace nova That is their ace. Bring it down and the way to the hive is open!",
				"aced octopus No matter. I have others.", "away octopus It was bored with you."],
			"script": "foe:strider:3 air:dloop jets foe:obelisk:3 coins:wall darts @ace fighters air:twin foe:obelisk:4 flotilla heli ground air:spiral"},
	],
	15: [      # Deep Space
		{"name": "NO DOWN THERE", "type": &"rush", "orders": "rocks coins", "light": &"day",
			"brief": "The way to the hive goes through the belt. At this speed the rocks do not move. You do.",
			"calls": ["start nova No sea down there. No down there. Keep the big rocks off your wings.", "rush nova Everything you have, now!", "clear nova Still in one piece? Good."],
			"script": "rocks coins:wave rocks:big @rush rocks coins:line rocks:big coins:wave @clear jets air:twin rocks:big @rush rocks:big coins:arc rocks coins:wall @clear rocks:big"},
		{"name": "THE REAVERS", "type": &"jam", "orders": "down:reaver combo", "light": &"dusk",
			"brief": "Their cruisers can silence every gun near them. Missiles do not listen.",
			"calls": ["start nova Cruisers ahead. The last line before the hive.", "jam octopus Hush now, little guns.", "clear nova Guns are back! Make it count."],
			"script": "debut:reaver jets air:spiral fighters @jam darts jets air:fan @clear foe:reaver:2 heli coins:arc @jam darts air:twin @clear foe:reaver:2 fighters"},
	],
	11: [      # Hive World
		{"name": "THE CROSSING", "type": &"escort", "main": "escort", "orders": "down:reaver", "light": &"dusk",
			"brief": "One convoy carries the only bomb that can open the hive. It has to cross their sea.",
			"calls": ["start nova This is it, everyone. Nobody turns back tonight.", "mission nova The ships have to cross. Every one counts!"],
			"script": "fleet jets air:twin bomber coins:wave fighters mission darts heli foe:reaver:2 air:spiral subs"},
		{"name": "THE GAUNTLET", "type": &"gauntlet", "orders": "squads down:orbiter", "light": &"storm",
			"brief": "Speed, lightning, darkness. Everything they ever tried on you, one last time, all together.",
			"calls": ["start octopus Let us see what you remember.", "rush nova Go! Go! Go!", "bolts nova Lightning! Move!", "dark nova Lights out. Stay calm."],
			"script": "fighters air:twin @rush darts coins:line jets @clear foe:orbiter:3 fleet @bolts air:spiral jets fighters @clear subs bomber @dark air:dloop foe:orbiter:3 @clear heli"},
		{"name": "LAST STAND", "type": &"showdown", "main": "boss", "orders": "squads", "light": &"night",
			"brief": "The hive, and the one who lives in it. After this there is only the way home.",
			"calls": ["start nova Whatever happens, it was an honour. Now let us go and win.", "boss octopus Fifteen little planes against the sky itself. Adorable.",
				"octopus octopus Enough! I will do this with my own eight arms."],
			"script": "fighters fleet air:twin heli coins:wall darts bomber air:spiral fighters"},
	],
}

## I tipi di quadro: come si chiamano e che cosa ha di diverso ognuno, detto a chi sta per decollare.
const TYPES: Dictionary[StringName, Array] = {
	&"patrol": ["PATROL", "Fly the whole route."],
	&"strike": ["STRIKE", "Targets on the ground and at sea."],
	&"rescue": ["RESCUE", "Stay close to a cage to open it."],
	&"treasure": ["TREASURE RUN", "Coins everywhere. So are they."],
	&"escort": ["ESCORT", "Bring at least two ships home."],
	&"defend": ["DEFENSE", "Keep at least two buildings standing."],
	&"rocks": ["ROCK STORM", "Shoot the big ones before they reach you."],
	&"rush": ["FULL THROTTLE", "Two sprints at almost double speed."],
	&"dark": ["NIGHT RAID", "Twice, you only see what is near you."],
	&"jam": ["DEAD GUNS", "Twice, your guns fall silent. Use missiles."],
	&"bolts": ["THUNDERSTORM", "See the glow, leave before the bolt."],
	&"ace": ["ACE HUNT", "One famous pilot. You get one chance."],
	&"gauntlet": ["THE GAUNTLET", "Every trick, one after the other."],
	&"showdown": ["SHOWDOWN", "Something huge at the end of the road."],
}

## Come si chiamano gli ordini: verbo, uno, molti.
const NOUNS: Dictionary[StringName, Array] = {
	&"squads": ["DOWN", "SQUADRON", "SQUADRONS"],
	&"coins": ["COLLECT", "COIN", "COINS"],
	&"rocks": ["BREAK", "ROCK", "ROCKS"],
	&"combo": ["HIT", "IN A ROW", "IN A ROW"],
	&"cages": ["FREE", "PRISONER CAGE", "PRISONER CAGES"],
	&"escort": ["SAVE", "SHIP", "SHIPS"],
	&"defend": ["SAVE", "BUILDING", "BUILDINGS"],
	&"end": ["REACH", "THE END", "THE END"],
	&"gunboat": ["SINK", "GUNBOAT", "GUNBOATS"],
	&"truck": ["DESTROY", "TRUCK", "TRUCKS"],
	&"tank": ["DESTROY", "TANK", "TANKS"],
	&"flak": ["SILENCE", "FLAK NEST", "FLAK NESTS"],
	&"gunship": ["DOWN", "GUNSHIP", "GUNSHIPS"],
	&"torpedo_boat": ["SINK", "TORPEDO BOAT", "TORPEDO BOATS"],
	&"destroyer": ["SINK", "DESTROYER", "DESTROYERS"],
	&"submarine": ["SINK", "SUBMARINE", "SUBMARINES"],
	&"spore": ["POP", "SPORE", "SPORES"],
	&"serpent": ["BEAT", "SEA SERPENT", "SEA SERPENTS"],
	&"sloop": ["SINK", "CORSAIR", "CORSAIRS"],
	&"tentacle": ["CUT", "KRAKEN ARM", "KRAKEN ARMS"],
	&"manta": ["DOWN", "MANTA", "MANTAS"],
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
	&"obelisk": ["BREAK", "OBELISK", "OBELISKS"],
	&"orbiter": ["DOWN", "ORBITER", "ORBITERS"],
	&"lance": ["DOWN", "LANCE", "LANCES"],
	&"reaver": ["DOWN", "REAVER", "REAVERS"],
}
const KINDS: Dictionary[String, Sorties.Goal] = {
	"squads": Sorties.Goal.SQUADS, "coins": Sorties.Goal.COINS, "rocks": Sorties.Goal.ROCKS, "combo": Sorties.Goal.COMBO, "cages": Sorties.Goal.PRISONERS,
	"escort": Sorties.Goal.ESCORT, "defend": Sorties.Goal.DEFEND, "end": Sorties.Goal.END, "down": Sorties.Goal.DOWN, "boss": Sorties.Goal.BOSS, "ace": Sorties.Goal.ACE,
}


## Un ordine o l'obiettivo di un quadro, senza ancora le quantità.
static func task(word: String, row: Dictionary, place: int) -> Sorties.Task:
	var t := Sorties.Task.new()
	t.kind = KINDS[word.get_slice(":", 0)]
	match t.kind:
		Sorties.Goal.BOSS:
			var stage := Campaign.stage(place)
			t.verb = "DEFEAT"
			t.one = stage.boss_name
			if stage.boss_after != &"":
				t.amount = 2
				t.one = "%s AND %s" % [stage.boss_name, stage.boss_after_name]
			t.many = t.one
			return t
		Sorties.Goal.ACE:
			t.verb = "BRING DOWN"
			t.one = row.ace
			t.many = t.one
			return t
		Sorties.Goal.PRISONERS, Sorties.Goal.ESCORT, Sorties.Goal.DEFEND:
			t.amount = 2
		Sorties.Goal.DOWN:
			t.what = StringName(word.get_slice(":", 1))
	var words := NOUNS[t.what if t.what != &"" else StringName(word)]
	t.verb = words[0]
	t.one = words[1]
	t.many = words[2]
	return t


## Gli alleati di un quadro: arrivano a metà strada, dopo le azioni scritte prima di `mission`. Gli assalti crescono con il grado.
## `road` è la strada del copione senza la missione; `before` la parte che viene prima.
static func set_mission(c: StageData, kind: MissionData.Kind, road: float, before: float) -> void:
	var m := MissionData.new()
	var few := 1 + c.level() / 5
	var some := 1 + (c.level() + 3) / 4
	m.kind = kind
	if kind == MissionData.Kind.ESCORT:
		m.title = "ESCORT THE CONVOY"
		m.speed = 30.0
		m.length = m.speed * 42.0
		m.raids = "torpedo:%d mini torpedo:%d bomb:%d torpedo:%d jets torpedo:%d" % [few, few, few, some, some]
	else:
		m.title = "DEFEND THE BASE"
		m.speed = 24.0
		m.length = m.speed * 44.0
		m.raids = "bomb:%d bomb:%d mini %s bomb:%d jets bomb:%d" % [few, some, "heavy:%d" % few if c.level() >= 6 else "bomb:%d" % few, some, some + 1]
	m.start = c.start + road * before
	c.mission = m
	c.road = road + m.length
	c.seconds += m.length / m.speed
