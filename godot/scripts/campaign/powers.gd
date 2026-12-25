class_name Powers
extends RefCounted
## I poteri della stella: ogni aereo ha il suo (`PilotData.special`), con tre gradi. Il primo è di tutti, gli altri si comprano con i punti fatti
## volando. Solo regole: quali gradi si hanno sta in `Profile`, che cosa fanno in `Specials` e `Wonders`. Specifica: docs/POTERI.md.

const MAX := 3
## Punti per passare dal primo grado al secondo, e dal secondo al terzo.
const PRICES: Array[int] = [60000, 240000]
## Che cosa fa ogni grado, come si legge nel negozio.
const CARDS: Dictionary[StringName, Array] = {
	&"strike": ["Your squadron sweeps up the screen, bombing everything", "The squadron makes a second pass", "Then they drop you supplies"],
	&"storm": ["Lightning hammers your enemies", "The storm rages half as long again", "Every bolt leaps to two more enemies"],
	&"nova": ["A shockwave wipes the sky clean, then shields you", "The shield lasts twice as long", "A second shockwave follows the first"],
	&"lance": ["A column of light burns whatever is ahead of you", "The lances burn half as long again", "A far wider column"],
	&"chrono": ["Enemies and bullets crawl while you fly on", "Time stays slow for longer", "When time returns, the bullets turn into coins"],
	&"swarm": ["36 homing rockets, all at once", "60 rockets", "Every rocket bursts like a firework"],
	&"guard": ["Three Spitfires circle you, shoot and stop bullets", "Five Spitfires", "They leave with a farewell salvo of rockets"],
	&"slash": ["Five blades of light cut the sky in two", "Eight blades", "Every cut becomes a cross"],
	&"dragon": ["A jade dragon winds up the screen", "The dragon turns back for more", "Two dragons, side by side"],
	&"tide": ["Two giant waves wash bullets and enemies away", "Three waves", "The first wave repairs your armor"],
	&"rift": ["A black hole swallows bullets and enemies, then bursts", "Wider, and open for longer", "It throws back every bullet it swallowed"],
	&"rain": ["Rockets fall from the sky on marked targets", "Far more rockets", "Blasts twice as wide"],
	&"ice": ["Everything freezes, and frozen things break easily", "The frost holds for longer", "Shattered enemies wound those near them"],
	&"cyclone": ["A tornado hunts your enemies down", "Two tornadoes", "Three, and their victims drop coins"],
	&"bloom": ["Enemy bullets turn into petals and fly back", "The dance lasts longer", "Petals cut through one enemy into the next"],
}


## Punti per passare da `rank` al grado dopo; 0 se non c'è altro da comprare.
static func price(rank: int) -> int:
	return PRICES[rank - 1] if rank >= 1 and rank < MAX else 0


## Quanto sono costati in tutto i gradi che si hanno: { pilota: grado }. I nomi sconosciuti non contano.
static func spent(ranks: Dictionary) -> int:
	var sum := 0
	for id: Variant in ranks:
		if StringName(str(id)) in Campaign.PILOT_IDS:
			for rank in range(1, clampi(int(ranks[id]), 1, MAX)):
				sum += price(rank)
	return sum
