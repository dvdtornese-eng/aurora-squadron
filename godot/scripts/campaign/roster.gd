class_name Roster
extends RefCounted
## Elenco dei nemici: nome mostrato, tipo e quadro in cui compaiono per la prima volta.
## In quel quadro il copione ha la loro azione «debut:<nome>»: prima di quella non si vedono (tests/prova_progressione.gd).
##
## Dal capitolo 2 arrivano gli attori: prendono la parte di un nemico di prima e ne portano avanti il lavoro con un'altra faccia.
## Il copione continua a chiedere la parte (`raptor`), e chi la fa lo decide il cast del momento (docs/CAMPAGNA.md).

## Nome mostrato, tipo, quadro del debutto e, per gli attori, le parti che prendono.
const INFO := {
	&"hornet": ["HORNET", "Raider fighter", 1],
	&"raptor": ["RAPTOR", "Twin-engine fighter", 1],
	&"tank": ["SCRAPPER", "Light tank", 2],
	&"truck": ["SUPPLY TRUCK", "Loot on wheels", 2],
	&"gunboat": ["GUNBOAT", "Raider patrol craft", 1],
	&"torpedo_boat": ["TORPEDO BOAT", "Fast attack craft", 3],
	&"destroyer": ["DESTROYER", "Three gun turrets", 6],
	&"submarine": ["SUBMARINE", "It fires, then it hides", 6],
	&"gunship": ["GUNSHIP", "Two rotors, four guns", 3],
	&"flak": ["FLAK NEST", "Anti-aircraft battery", 2],
	&"train": ["ARMOURED TRAIN", "Rail convoy", 7],
	&"wasp": ["WASP", "Flying-wing fighter", 3],
	&"torpedo": ["TORPEDO", "Shoot it in the water", 5],
	# ---- capitolo 2, Mutation ----
	&"spore": ["SPORE", "Drifting seed", 4, [&"hornet", &"wasp", &"ghost"]],
	&"stinger": ["STINGER", "Winged mutant", 4, [&"raptor", &"viper"]],
	&"serpent": ["SEA SERPENT", "It dives before it strikes", 4, [&"torpedo_boat", &"gunboat"]],
	&"manta": ["SKY MANTA", "Dives on its prey", 5, [&"lancer"]],
	&"crawler": ["CRAWLER", "Armoured crab", 5, [&"tank"]],
	&"bloom": ["ACID BLOOM", "Do not fly over it", 5, [&"flak"]],
	&"maw": ["THE MAW", "Winged beast", 6, [&"titan"]],
	# gli aerei del capitolo 1 rifatti a macchina, da quando la mutazione lascia il posto a chi la comanda
	&"hornet_mk2": ["HORNET REBUILT", "No pilot. Only wires", 6, [&"hornet"]],
	&"raptor_mk2": ["RAPTOR REBUILT", "No crew. It still shoots", 6, [&"raptor", &"viper"]],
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
	&"lance": ["LANCE", "It aims, then it falls", 11, [&"lancer"]],
	&"reaver": ["REAVER", "Alien cruiser", 11, [&"titan"]],
	# ---- i pirati e il Kraken (voli 211-220), che si chiamano per nome: non prendono la parte di nessuno ----
	&"sloop": ["CORSAIR", "Black sails, two cannons", 27],
	&"galleon": ["GALLEON", "Watch the broadside", 27],
	&"tentacle": ["KRAKEN ARM", "Bubbles first. Move!", 27],
	# ---- modalità a ondate (scripts/survival), fuori dalla campagna ----
	&"husk": ["HUSK", "It died in 1942. It still flies", 20],
	&"shrieker": ["SHRIEKER", "It screams, then it dives", 20],
	&"bloater": ["BLOATER", "Pops, and takes its friends along", 20],
	&"spitter": ["SPITTER", "Keep moving: it aims for you", 20],
	&"wraith": ["WRAITH", "Shot down once already", 20],
}
## Attori annunciati ma non ancora disegnati: il copione li salta e la parte resta a chi c'era. Chi li consegna li toglie da qui.
static var drafts: Array[StringName] = []


## Stanno solo nel loro posto: le loro immagini si preparano solo se il copione li chiama.
const LOCALS: Array[StringName] = [&"sloop", &"galleon", &"tentacle"]
## Gli altri disegni che servono con loro: si caricano insieme, prima del decollo.
const PARTS: Dictionary[StringName, Array] = {&"sloop": [&"sloop_dead"], &"galleon": [&"galleon_dead"], &"tentacle": [&"tentacle_skin", &"sucker"]}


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
## Nella campagna lunga l'ordine è un altro, e chi si conosce lo dice la scheda del volo.
static func met(id: StringName, stage: StageData) -> bool:
	if stage.sortie > 0:
		return id in stage.met
	return ready(id) and (first_stage(id) <= stage.level() if stage.bonus else first_stage(id) < stage.number and stage.number in Campaign.ORDER)


## Si presenta qui.
static func debuts(id: StringName, stage: StageData) -> bool:
	return first_stage(id) == stage.number if stage.sortie == 0 else id in Sorties.debuts(stage.screenplay)


## Può comparire in questo quadro.
static func available(id: StringName, stage: StageData) -> bool:
	return ready(id) and (debuts(id, stage) or met(id, stage))


## Il cast con cui si apre un quadro: { parte: attore }. Chi manca fa ancora se stesso.
static func cast_at(stage: StageData) -> Dictionary[StringName, StringName]:
	var cast: Dictionary[StringName, StringName] = {}
	for id: StringName in INFO:      # sono in ordine di debutto: l'ultimo arrivato prende la parte
		if met(id, stage):
			for role: StringName in roles(id):
				cast[role] = id
	# Chi si tuffa sugli alleati non ha una faccia sua finché non arriva la manta: fa la parte il caccia del momento.
	if not cast.has(&"lancer"):
		cast[&"lancer"] = cast.get(&"raptor", &"raptor")
	return cast


## Chi si può incontrare in questo quadro, per preparare solo quelle immagini: il cast di apertura, chi debutta e chi è chiamato per nome.
static func on_stage(stage: StageData) -> Array[StringName]:
	var cast := cast_at(stage)
	var out: Array[StringName] = []
	for id: StringName in INFO:
		if id in LOCALS and not (id in Sorties.debuts(stage.screenplay) or _asks(stage.screenplay, id)):
			continue
		var playing: bool = id not in cast if roles(id).is_empty() else id in cast.values()
		if available(id, stage) and (playing or debuts(id, stage) or "foe:%s" % id in stage.screenplay):
			out.append(id)
	return out


## Il copione lo chiama: per nome o con l'azione che lo porta.
static func _asks(screenplay: String, id: StringName) -> bool:
	if "foe:%s" % id in screenplay:
		return true
	return id == &"sloop" and "corsairs" in screenplay or id == &"tentacle" and "tentacles" in screenplay
