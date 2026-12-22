class_name Roster
extends RefCounted
## Elenco dei nemici: nome mostrato, tipo e quadro in cui compaiono per la prima volta.
## In quel quadro il copione ha la loro azione «debut:<nome>»: prima di quella non si vedono (tests/prova_progressione.gd).
##
## Dal capitolo 2 arrivano gli attori: prendono la parte di un nemico di prima e ne portano avanti il lavoro con un'altra faccia.
## Il copione continua a chiedere la parte (`raptor`), e chi la fa lo decide il cast del momento (docs/CAMPAGNA.md).

## Nome mostrato, tipo, quadro del debutto e, per gli attori, le parti che prendono.
const INFO := {
	&"hornet": ["E7K ALF", "Recon floatplane", 1],
	&"raptor": ["A6M2 ZERO", "Carrier fighter", 1],
	&"tank": ["TYPE 95 HA-GO", "Light tank", 2],
	&"truck": ["TYPE 94 TRUCK", "Supply truck", 2],
	&"gunboat": ["IJN GUNBOAT", "Patrol craft", 1],
	&"torpedo_boat": ["TORPEDO BOAT", "Fast attack craft", 3],
	&"destroyer": ["FUBUKI CLASS", "Destroyer", 5],
	&"submarine": ["I-CLASS SUBMARINE", "Submarine", 6],
	&"gunship": ["F1M PETE", "Recon floatplane", 3],
	&"flak": ["TYPE 96 AA", "Anti-aircraft battery", 2],
	&"train": ["ARMOURED TRAIN", "Rail convoy", 7],
	&"wasp": ["A6M3 ZERO", "Carrier fighter", 3],
	&"viper": ["KI-43 HAYABUSA", "Army fighter", 4],
	&"lancer": ["B5N KATE", "Torpedo bomber", 4],
	&"titan": ["G4M BETTY", "Medium bomber", 5],
	&"torpedo": ["TYPE 91 TORPEDO", "Shoot it in the water", 5],
	&"ghost": ["H6K MAVIS", "Flying boat", 6],
	&"hammer": ["E13A JAKE", "Recon floatplane", 6],
	&"tank_heavy": ["TYPE 97 CHI-HA", "Medium tank", 7],
	&"reaper": ["A6M5 ZERO", "Late-war fighter", 8],
	# ---- capitolo 2, Mutation ----
	&"spore": ["SPORE", "Drifting seed", 4, [&"hornet", &"wasp", &"ghost"]],
	&"stinger": ["STINGER", "Winged mutant", 4, [&"raptor"]],
	&"serpent": ["SEA SERPENT", "It dives before it strikes", 4, [&"torpedo_boat", &"gunboat"]],
	&"manta": ["SKY MANTA", "Dives on its prey", 5, [&"lancer"]],
	&"crawler": ["CRAWLER", "Armoured crab", 5, [&"tank"]],
	&"bloom": ["ACID BLOOM", "Do not fly over it", 5, [&"flak"]],
	&"maw": ["THE MAW", "Winged beast", 6, [&"titan"]],
	# ---- capitolo 3, Machines ----
	&"drone": ["SWARM DRONE", "Four rotors, one mind", 7, [&"hornet", &"wasp", &"ghost", &"reaper"]],
	&"gyro": ["GYRO", "Robot helicopter", 7, [&"gunship"]],
	&"razor": ["RAZOR", "Jet drone", 8, [&"raptor", &"viper"]],
	&"walker": ["WALKER", "Four-legged gun", 8, [&"tank", &"tank_heavy"]],
	&"pylon": ["PYLON", "Laser tower", 8, [&"flak"]],
	&"gyro_heavy": ["TWIN GYRO", "Heavy robot helicopter", 9, [&"hammer"]],
	&"foundry": ["FOUNDRY", "It builds drones in flight", 9, [&"titan"]],
	&"skimmer": ["SKIMMER", "Fast hovercraft", 9, [&"torpedo_boat", &"gunboat"]],
	# ---- capitolo 4, Invasion ----
	&"wisp": ["WISP", "Living light", 10, [&"hornet", &"wasp", &"ghost", &"reaper"]],
	&"saucer": ["SAUCER", "Alien fighter", 10, [&"raptor", &"viper"]],
	&"strider": ["STRIDER", "Alien tripod", 10, [&"tank", &"tank_heavy"]],
	&"obelisk": ["OBELISK", "It wakes when you are near", 10, [&"flak"]],
	&"orbiter": ["ORBITER", "Ringed sentry", 11, [&"gunship", &"hammer"]],
	&"reaver": ["REAVER", "Alien cruiser", 11, [&"titan"]],
	# ---- modalità a ondate (scripts/survival), fuori dalla campagna ----
	&"husk": ["HUSK", "It died in 1942. It still flies", 20],
	&"shrieker": ["SHRIEKER", "It screams, then it dives", 20],
	&"bloater": ["BLOATER", "Pops, and takes its friends along", 20],
	&"spitter": ["SPITTER", "Keep moving: it aims for you", 20],
	&"wraith": ["WRAITH", "Shot down once already", 20],
}
## Attori annunciati ma non ancora disegnati: il copione li salta e la parte resta a chi c'era. Chi li consegna li toglie da qui.
static var drafts: Array[StringName] = [
	&"spore", &"stinger", &"serpent", &"manta", &"crawler", &"maw", &"bloom",
	&"drone", &"gyro", &"razor", &"walker", &"pylon", &"gyro_heavy", &"foundry", &"skimmer",
	&"wisp", &"saucer", &"strider", &"orbiter", &"obelisk", &"reaver",
]


static func display_name(id: StringName) -> String:
	return INFO[id][0] if INFO.has(id) else ""


static func kind(id: StringName) -> String:
	return INFO[id][1] if INFO.has(id) else ""


static func first_stage(id: StringName) -> int:
	return INFO[id][2] if INFO.has(id) else 1


static func ready(id: StringName) -> bool:
	return INFO.has(id) and id not in drafts


## Le parti che un attore prende; vuoto per i nemici del primo capitolo, che sono la parte che portano.
static func roles(id: StringName) -> Array:
	return INFO[id][3] if INFO.has(id) and INFO[id].size() > 3 else []


## Già presentato prima di questo quadro della campagna. In un bonus vale il grado di difficoltà: ci si trova chi si è già incontrato.
static func met(id: StringName, stage: StageData) -> bool:
	return ready(id) and (first_stage(id) <= stage.level() if stage.bonus else first_stage(id) < stage.number and stage.number in Campaign.ORDER)


## Può comparire in questo quadro.
static func available(id: StringName, stage: StageData) -> bool:
	return ready(id) and (first_stage(id) == stage.number or met(id, stage))


## Il cast con cui si apre un quadro: { parte: attore }. Chi manca fa ancora se stesso.
static func cast_at(stage: StageData) -> Dictionary[StringName, StringName]:
	var cast: Dictionary[StringName, StringName] = {}
	for id: StringName in INFO:      # sono in ordine di debutto: l'ultimo arrivato prende la parte
		if met(id, stage):
			for role: StringName in roles(id):
				cast[role] = id
	return cast


## Chi si può incontrare in questo quadro, per preparare solo quelle immagini: il cast di apertura, chi debutta e chi è chiamato per nome.
static func on_stage(stage: StageData) -> Array[StringName]:
	var cast := cast_at(stage)
	var out: Array[StringName] = []
	for id: StringName in INFO:
		var playing: bool = id not in cast if roles(id).is_empty() else id in cast.values()
		if available(id, stage) and (playing or first_stage(id) == stage.number or "foe:%s" % id in stage.screenplay):
			out.append(id)
	return out
