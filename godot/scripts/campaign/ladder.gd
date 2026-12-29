class_name Ladder
extends RefCounted
## La scala della campagna: che cosa arriva, e quando. Una novità alla volta, e quello che è arrivato resta (docs/SORTITE.md, «La scala»).
##   il fuoco nemico   si comincia coi soli puntini rossi; ogni tanto un quadro insegna una forma nuova, che poi resta in mano a chi la sa usare
##   i premi           le armi delle casse si vincono finendo certi quadri, due per capitolo, e si sommano a quelle di prima
## Conta il posto del quadro, non che cosa ha vinto chi gioca: aprendone uno avanzato si trova tutto quello che lo precede.

## Quadro -> forma (`FoeFire.Look`) che i nemici sparano da lì in poi. I raggi stanno qui sotto.
const FIRE: Dictionary[int, FoeFire.Look] = {
	21: FoeFire.Look.COMET, 211: FoeFire.Look.DART, 261: FoeFire.Look.MINE,
	41: FoeFire.Look.SLIME, 51: FoeFire.Look.STINGER, 221: FoeFire.Look.VOID, 271: FoeFire.Look.BALL,
	71: FoeFire.Look.SAW, 231: FoeFire.Look.BOLT,
	101: FoeFire.Look.PLASMA, 251: FoeFire.Look.CRYSTAL,
}
## Quadro da cui i nemici comuni sparano raggi, e da cui certi raggi girano.
const RAYS := 31
const SWEEPS := 82
## Quante forme diverse dal puntino rosso possono incontrarsi in un quadro, capitolo per capitolo: valgono le ultime imparate, gli altri
## sparano solo puntini. Troppe insieme sono una zuppa.
const AT_ONCE: Array[int] = [3, 3, 4, 4]
## Una scarica su quante è di forma diversa, capitolo per capitolo: le altre sono puntini rossi.
const ONE_IN: Array[int] = [4, 3, 3, 2]

## Quadro -> premio di chi lo finisce: un'arma di `Arsenal.IDS`, o una miglioria di quelle che ci sono già.
const PRIZES: Dictionary[int, StringName] = {
	23: &"rockets", 33: &"wings",
	222: &"flame", 62: &"tesla",
	83: &"laser", 92: &"long_burn",
	252: &"escort",
}
const UPGRADES: Dictionary[StringName, String] = {&"long_burn": "LONGER WEAPONS", &"escort": "FOUR WINGMEN"}
## Secondi fra una cassa d'armi e l'altra, capitolo per capitolo.
const CRATE_EVERY: Array[float] = [38.0, 32.0, 28.0, 24.0]


## A che punto della campagna sta una scheda, da 1. Nel volo NON-STOP un posto vale come il suo ultimo quadro; fuori dalla campagna c'è tutto.
static func step(c: StageData) -> int:
	if c.sortie > 0:      # una partita per due sta dove sta il quadro da cui prende i nemici
		return Sorties.number(DuoBook.row(c.sortie).like if DuoBook.has(c.sortie) else c.sortie)
	return Sorties.number(Sorties.of_place(c.number)[-1]) if c.number in Sorties.PLACES else Sorties.COUNT


static func chapter(c: StageData) -> int:
	return Sorties.chapter_of(Sorties.at(step(c)))


static func reached(id: int, c: StageData) -> bool:
	return Sorties.number(id) <= step(c)


## Tutte le forme insegnate fin qui, dalla più vecchia.
static func learned(c: StageData) -> Array[FoeFire.Look]:
	var out: Array[FoeFire.Look] = []
	for id: int in FIRE:
		if reached(id, c):
			out.append(FIRE[id])
	return out


## Quelle che si incontrano in questo quadro oltre al puntino rosso: le più nuove fra quelle di chi ci può comparire.
static func fire(c: StageData) -> Array[FoeFire.Look]:
	var held := Roster.on_stage(c).map(func(id: StringName) -> FoeFire.Look: return FoeFire.GUNS.get(id, FoeFire.Look.ORB))
	return learned(c).filter(func(l: FoeFire.Look) -> bool: return l in held).slice(-AT_ONCE[chapter(c) - 1])


## I premi già in mano quando si vola questo quadro: quelli dei quadri prima, in ordine di arrivo.
static func prizes(c: StageData) -> Array[StringName]:
	var out: Array[StringName] = []
	for id: int in PRIZES:
		if Sorties.number(id) < step(c):
			out.append(PRIZES[id])
	return out


static func weapons(c: StageData) -> Array[StringName]:
	if DuoBook.has(c.sortie) and not DuoBook.row(c.sortie).has("crates"):      # l'arma è la regola della partita
		return []
	return prizes(c).filter(func(p: StringName) -> bool: return p in Arsenal.IDS)


## L'arma vinta nel quadro appena prima: la prima cassa è la sua. Vuoto se non ce n'è una.
static func fresh(c: StageData) -> StringName:
	var won: StringName = PRIZES.get(Sorties.before(c.sortie), &"") if c.sortie > 0 and not DuoBook.has(c.sortie) else &""
	return &"wings" if won == &"escort" else won if won in Arsenal.IDS else &""


static func prize_name(prize: StringName) -> String:
	return UPGRADES[prize] if prize in UPGRADES else Arsenal.NAMES[prize]
