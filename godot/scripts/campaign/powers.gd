class_name Powers
extends RefCounted
## I poteri della stella: ogni aereo ha il suo (`PilotData.special`), con sette gradi che si comprano con l'esperienza fatta volando proprio con quello. A grado zero la
## stella non fa niente. Solo regole: quali gradi si hanno sta in `Profile`, che cosa succede in `Specials` e `Wonders`. Specifica: docs/POTERI.md.

const MAX := 7
## Il primo grado di chi comincia è compreso, solo con questo aereo.
const FIRST: StringName = &"vega"
## Esperienza per comprare ogni grado, dal primo. Un quadro vinto ne dà fra 80 e 120: un potere pieno è lungo quanto tutta la campagna
## (docs/POTERI.md, «I prezzi»; la scaletta è `Pacer.RANK_AFTER`).
const PRICES: Array[int] = [100, 300, 500, 800, 1000, 1200, 1400]
## Esperienza di un volo: vinto, per ogni stella, perso (tutta la strada), per un'ondata di zombie e per un quadro del volo lungo.
const WON := 60
const STAR := 20
const LOST := 40
const WAVE := 15
const STAGE := 60
## Le misure di ogni grado. Salendo nessuna cala e almeno una cresce.
const STEPS: Dictionary[StringName, Dictionary] = {
	&"strike": {"seconds": [2.4, 4.8, 4.8, 6.6, 6.6, 8.0, 8.0], "passes": [1, 2, 2, 3, 3, 4, 4], "gifts": [0, 0, 1, 1, 2, 2, 3]},
	&"storm": {"seconds": [3.0, 4.5, 4.5, 5.5, 5.5, 6.5, 6.5], "leaps": [0, 0, 2, 2, 3, 3, 5]},
	&"nova": {"seconds": [1.0, 1.0, 2.0, 2.0, 3.0, 3.0, 4.0], "waves": [1, 1, 2, 2, 3, 3, 4], "shield": [6, 12, 12, 16, 16, 20, 24]},
	&"lance": {"seconds": [2.8, 4.2, 4.2, 5.2, 5.2, 6.2, 6.2], "half": [58, 58, 88, 88, 108, 108, 130]},
	&"chrono": {"seconds": [6.0, 8.5, 8.5, 10.0, 10.0, 11.5, 11.5], "coins": [0, 0, 24, 24, 40, 40, 60], "tempo": [1.6, 1.6, 1.6, 1.6, 1.9, 1.9, 2.2]},
	&"swarm": {"seconds": [1.4, 2.0, 2.0, 2.4, 2.4, 2.9, 2.9], "rockets": [36, 60, 60, 78, 78, 96, 96], "burst": [0, 0, 42, 42, 54, 54, 68]},
	&"guard": {"seconds": [8.0, 8.0, 8.0, 10.0, 10.0, 12.0, 12.0], "planes": [3, 5, 5, 6, 6, 7, 7], "salvo": [0, 0, 6, 6, 7, 7, 8]},
	&"slash": {"seconds": [1.6, 2.5, 2.5, 3.1, 3.1, 3.7, 3.7], "cuts": [5, 8, 8, 10, 10, 12, 12], "cross": [0, 0, 1, 1, 1, 1, 1], "half": [22, 22, 22, 22, 28, 28, 36]},
	&"dragon": {"seconds": [2.8, 5.0, 5.0, 7.2, 7.2, 7.2, 7.2], "passes": [1, 2, 2, 3, 3, 3, 3], "dragons": [1, 1, 2, 2, 2, 3, 3], "half": [32, 32, 32, 32, 41, 41, 50]},
	&"tide": {"seconds": [2.4, 3.3, 3.3, 4.2, 4.2, 5.1, 5.1], "waves": [2, 3, 3, 4, 4, 5, 5], "gifts": [0, 0, 1, 1, 2, 2, 3]},
	&"rift": {"seconds": [3.4, 4.6, 4.6, 5.6, 5.6, 6.6, 6.6], "radius": [150, 205, 205, 205, 230, 230, 255], "thrown": [0, 0, 28, 28, 36, 36, 48]},
	&"rain": {"seconds": [2.4, 3.6, 3.6, 4.6, 4.6, 5.6, 5.6], "rate": [8.7, 12.5, 12.5, 13.5, 13.5, 14.5, 14.5], "splash": [40, 40, 80, 80, 96, 96, 114]},
	&"ice": {"seconds": [4.0, 6.0, 6.0, 7.0, 7.0, 8.0, 8.0], "splinters": [0, 0, 80, 80, 110, 110, 145], "brittle": [1.7, 1.7, 1.7, 1.7, 2.0, 2.0, 2.4]},
	&"cyclone": {"seconds": [4.5, 4.5, 4.5, 6.0, 6.0, 7.5, 7.5], "twisters": [1, 2, 3, 3, 4, 4, 5], "coins": [0, 0, 3, 3, 4, 4, 5]},
	&"bloom": {"seconds": [3.6, 5.4, 5.4, 6.4, 6.4, 7.4, 7.4], "pierce": [0, 0, 1, 1, 2, 2, 3]},
}
## Che cosa aggiunge ogni grado, come si legge nel negozio. Fra graffe, le misure di quel grado.
const CARDS: Dictionary[StringName, Array] = {
	&"strike": ["Your squadron sweeps up the screen, bombing everything", "The squadron makes a second pass", "Then they drop you supplies",
		"The squadron passes three times", "Two supply drops when they leave", "The squadron passes four times", "A third supply drop: a shield"],
	&"storm": ["Lightning hammers your enemies for {seconds} seconds", "The storm rages for {seconds} seconds", "Every bolt leaps to two more enemies",
		"{seconds} seconds of storm", "Every bolt leaps to {leaps} more enemies", "{seconds} seconds of storm", "Every bolt leaps to {leaps} more enemies"],
	&"nova": ["A shockwave wipes the sky clean, then shields you", "The shield lasts {shield} seconds", "A second shockwave follows the first",
		"The shield lasts {shield} seconds", "{waves} shockwaves", "The shield lasts {shield} seconds", "{waves} shockwaves and a {shield} second shield"],
	&"lance": ["A column of light burns whatever is ahead of you", "The light burns for {seconds} seconds", "A far wider column",
		"{seconds} seconds of light", "The column covers more than half the sky", "{seconds} seconds of light", "Almost nowhere left to hide"],
	&"chrono": ["Enemies and bullets crawl while you fly on", "Time stays slow for {seconds} seconds", "When time returns, the bullets turn into coins",
		"{seconds} seconds of calm", "You shoot faster, and up to {coins} bullets become coins", "{seconds} seconds of calm", "Faster still, and up to {coins} coins"],
	&"swarm": ["{rockets} homing rockets, all at once", "{rockets} rockets", "Every rocket bursts like a firework",
		"{rockets} rockets at once", "Bigger bursts", "{rockets} rockets", "The biggest bursts of all"],
	&"guard": ["Three Spitfires circle you, shoot and stop bullets", "Five Spitfires", "They leave with a farewell salvo of rockets",
		"Six Spitfires, for {seconds} seconds", "A bigger salvo: {salvo} rockets each", "Seven Spitfires, for {seconds} seconds", "{salvo} rockets each as they leave"],
	&"slash": ["Five blades of light cut the sky in two", "Eight blades", "Every cut becomes a cross",
		"{cuts} blades", "Wider blades", "{cuts} blades", "The widest blades of all"],
	&"dragon": ["A jade dragon winds up the screen", "The dragon turns back for more", "Two dragons, side by side",
		"They cross the sky three times", "Bigger dragons", "A third dragon flies between them", "The great dragons"],
	&"tide": ["Two giant waves wash bullets and enemies away", "Three waves", "The first wave repairs your armor",
		"{waves} waves", "The second wave brings a bomb", "{waves} waves", "The third wave brings a shield"],
	&"rift": ["A black hole swallows bullets and enemies, then bursts", "Wider, and open for {seconds} seconds", "It throws back every bullet it swallowed",
		"Open for {seconds} seconds", "Wider, and it throws back more", "Open for {seconds} seconds", "It fills the sky, and throws back up to {thrown} rockets"],
	&"rain": ["Rockets fall from the sky on marked targets", "Far more rockets", "Blasts twice as wide",
		"The rain falls for {seconds} seconds", "Wider blasts", "The rain falls for {seconds} seconds", "The widest blasts of all"],
	&"ice": ["Everything freezes, and frozen things break easily", "The frost holds for {seconds} seconds", "Shattered enemies wound those near them",
		"{seconds} seconds of frost", "Splinters fly further, and frozen things are weaker", "{seconds} seconds of frost", "One hit can shatter a whole formation"],
	&"cyclone": ["A tornado hunts your enemies down", "Two tornadoes", "Three, and their victims drop coins",
		"They hunt for {seconds} seconds", "Four tornadoes", "They hunt for {seconds} seconds", "Five tornadoes, and {coins} coins for each victim"],
	&"bloom": ["Enemy bullets turn into petals and fly back", "The dance lasts {seconds} seconds", "Petals cut through one enemy into the next",
		"{seconds} seconds of dance", "Petals cut through two enemies", "{seconds} seconds of dance", "Petals cut through three enemies"],
}


## Una misura della mossa a un certo grado.
static func at(kind: StringName, what: String, rank: int) -> float:
	return STEPS[kind][what][clampi(rank, 1, MAX) - 1]


## La riga del negozio per un grado.
static func card(kind: StringName, rank: int) -> String:
	var facts := {}
	for what: String in STEPS[kind]:
		facts[what] = String.num(at(kind, what, rank), 1).trim_suffix(".0")
	return String(CARDS[kind][rank - 1]).format(facts)


## Esperienza per passare da `rank` al grado dopo; 0 se non c'è altro da comprare.
static func price(rank: int) -> int:
	return PRICES[rank] if rank >= 0 and rank < MAX else 0


## Quanto è costato arrivare a un grado. Il primo non conta per il primo aereo e per chi l'ha avuto in regalo (`gifted`).
static func spent(who: StringName, rank: int, gifted := false) -> int:
	var sum := 0
	for step in range(1 if who == FIRST or gifted else 0, clampi(rank, 0, MAX)):
		sum += PRICES[step]
	return sum


## L'esperienza di un quadro. `road` è la strada fatta, da 0 a 1; `again` vale per chi l'aveva già vinto con almeno queste stelle. Non dipende dal
## numero del quadro: andare subito agli ultimi non fa crescere più in fretta.
static func earned(won: bool, stars: int, road: float, again: bool, factor := 1.0) -> int:
	return roundi((WON + STAR * stars if won else LOST * clampf(road, 0.0, 1.0)) * (0.5 if again else 1.0) * factor)
