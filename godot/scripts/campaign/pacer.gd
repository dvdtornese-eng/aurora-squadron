class_name Pacer
extends RefCounted
## La difficoltà della campagna, decisa dal gioco. Due pezzi che si sommano, in gradi da 1 a 11 come quelli di `Campaign`:
##   il disegno   una curva che sale piano da un quadro all'altro, con un respiro all'inizio di ogni posto (`authored`), più la correzione
##                misurata quadro per quadro facendoli volare a un giocatore medio simulato (`SortieTuning.TRIM`)
##   il passo     quanto spostarla per chi sta giocando: lo si impara dopo ogni volo e si salva nel profilo (`learn`)
##
## Dopo ogni volo si dà un voto a com'è andata, da 0 a 1 (`read`), e lo si confronta con quello che ci si aspetta a quel punto della campagna
## (`target`): all'inizio si deve uscire quasi intatti, verso la fine si deve faticare. Se è andata meglio il passo sale, se peggio scende, sempre
## di poco. Le prime volte impara in fretta, poi si muove piano. Chi perde più volte di fila lo stesso quadro trova subito respiro.
##
## Il grado cambia quanto è pericoloso ciò che si incontra: cadenza e velocità dei colpi, andatura dei nemici, vita dei boss, e quante riserve
## entrano dalla panchina a dare man forte. Copione, ordini e posto degli altri restano gli stessi: chi riprova ritrova il quadro che conosce.

## Grado del primo e dell'ultimo quadro, e quanto la salita è più lenta all'inizio.
const FIRST := 1.5
const LAST := 11.0
const BEND := 1.12
## Il respiro: il primo quadro di un posto sta un po' sotto la curva, l'ultimo un po' sopra.
const BREATH := 0.3
## Quanto più fitto si spara lungo la strada, all'inizio e alla fine della campagna. Contro i boss no: hanno già il loro ritmo.
static var HEAT := Vector2(2.0, 4.6)
## Quanti colpi in più regge ogni nemico: chi vola è armato meglio di quanto i nemici si aspettino.
static var HIDE := Vector2(1.5, 5.5)
## Quanto corrono di più i loro colpi.
static var RUSH := Vector2(1.0, 1.45)
## Secondi che passano fra uno scudo e l'altro lasciati cadere dai nemici, e lo stesso fra due riparazioni. Senza questa attesa lo scudo restava
## acceso fino a nove decimi del volo, e nessun colpo contava.
static var AID := Vector2(20.0, 200.0)
## Lo stesso fra una bomba e l'altra, e fra due casse di missili (`Loot.pick_kind`). Senza, chi le usa appena le ha ne lanciava una ogni dieci
## secondi per tutto il volo, e il cielo restava vuoto da solo.
static var BOMBS := Vector2(40.0, 70.0)
static var RACKS := Vector2(20.0, 34.0)
## Quanti abbattimenti in più ci vogliono per ricaricare la stella: mentre è accesa chi vola non si può colpire.
static var STAR := Vector2(1.0, 2.5)
## Oltre l'ultimo grado cadenza, resistenza, velocità e attesa salgono ancora un poco, poi si fermano.
const CEILING := 1.3
## Voto che ci si aspetta all'inizio e alla fine della campagna.
const EASY_GOING := 0.92
const HARD_FOUGHT := 0.55
## Voto di una vittoria senza un graffio e di una per un soffio; perdendo conta la strada fatta.
const CLEAN := 1.0
const NARROW := 0.55
const LOST := 0.45
## Gradi di differenza per ogni punto di voto: alla prima lezione e a regime.
const QUICK := 4.0
const STEADY := 2.8
## Voli dopo i quali l'apprendimento è dimezzato.
const SETTLE := 5.0
## Il passo più lungo in un volo solo, il sollievo in più per ogni sconfitta di fila dopo la prima, e fin dove può arrivare.
const STRIDE := 0.8
const RELIEF := 0.35
const LEAST := -5.0
const MOST := 6.0
## Quanto cambiano la vita e la furia di un boss per ogni grado.
const BOSS_HEALTH := 0.08
const BOSS_FURY := 0.05
## Le riserve pronte per ogni azione del copione, e quante ne entrano al primo grado e all'undicesimo, da 0 a 1.
const BENCH := 6
## Il corredo che ci si aspetta lungo la campagna: livelli dei potenziamenti (sono venti in tutto) e grado della mossa, che si compra dopo questi
## quadri (`Powers.PRICES`). Chi ne ha di più trova il gioco più duro di `KIT` gradi, chi ne ha di meno più dolce: solo in parte, perché comprare deve sentirsi.
const KIT := Vector2(2.6, 2.4)
const KIT_LEAST := -1.5
const RANK_AFTER: Array[int] = [3, 8, 15, 25, 36, 49]
static var CROWD := Vector2(0.60, 1.10)


## Il grado disegnato di un quadro, dal suo posto sulla mappa.
static func authored(n: int) -> float:
	var id := Sorties.at(n)
	var flights := Sorties.of_place(Sorties.place_of(id))
	var here := flights.find(id) / maxf(1.0, flights.size() - 1.0)
	return clampf(lerpf(FIRST, LAST, pow(Sorties.along(id), BEND)) + lerpf(-BREATH, BREATH, here), 1.0, Campaign.STAGE_COUNT)


## Colpi al minuto lungo la strada, rispetto ai capitoli.
static func heat(grade: float) -> float:
	return _along(HEAT, grade)


static func hide(grade: float) -> float:
	return _along(HIDE, grade)


static func rush(grade: float) -> float:
	return _along(RUSH, grade)


static func aid(grade: float) -> float:
	return _along(AID, grade)


static func bombs(grade: float) -> float:
	return _along(BOMBS, grade)


static func racks(grade: float) -> float:
	return _along(RACKS, grade)


static func star(grade: float) -> float:
	return _along(STAR, grade)


static func _along(ends: Vector2, grade: float) -> float:
	return lerpf(ends.x, ends.y, minf(CEILING, Campaign.ramp(grade)))


## Il voto che ci si aspetta, dal posto sulla mappa.
static func target(n: int) -> float:
	return lerpf(EASY_GOING, HARD_FOUGHT, (n - 1) / float(Sorties.COUNT - 1))


## Di quanti gradi il corredo di un aereo è avanti o indietro rispetto a chi arriva al quadro `n` comprando via via.
static func lead(p: PilotData, n: int) -> float:
	var along := (n - 1) / float(Sorties.COUNT - 1)
	var levels := p.upgrades / float(Upgrades.IDS.size() * Upgrades.MAX) - sqrt(along)
	var ranks := (maxi(1, p.special_rank) - 1 - RANK_AFTER.filter(func(after: int) -> bool: return n > after).size()) / float(Powers.MAX - 1)
	return maxf(KIT_LEAST, KIT.x * levels + KIT.y * ranks)


## Il voto di un volo: `hits` i colpi presi, `armor` quanti l'aereo ne regge, `road` la parte di quadro fatta, da 0 a 1.
static func read(won: bool, hits: int, armor: int, road: float) -> float:
	if won:
		return lerpf(CLEAN, NARROW, minf(1.0, hits / float(maxi(1, armor))))
	return LOST * clampf(road, 0.0, 1.0)


## Che cosa si sa di chi gioca, dopo un altro volo. `known` è quello di prima, vuoto per chi comincia: { offset, flights, stage, lost }.
static func learn(known: Dictionary, n: int, won: bool, grade: float) -> Dictionary:
	var flights := int(known.get("flights", 0))
	var lost := 0 if won else int(known.get("lost", 0)) + 1 if int(known.get("stage", 0)) == n else 1
	var gain := lerpf(STEADY, QUICK, SETTLE / (SETTLE + flights))
	var by := clampf((grade - target(n)) * gain, -STRIDE, STRIDE)
	if not won:
		by = minf(by, 0.0) - RELIEF * (lost - 1)
	return {"offset": clampf(float(known.get("offset", 0.0)) + by, LEAST, MOST), "flights": flights + 1, "stage": n, "lost": lost}


## Quello che si è salvato, senza valori rovinati.
static func clean(from: Dictionary) -> Dictionary:
	var number := func(key: String, least: float, most: float) -> float:
		var v: Variant = from.get(key)
		return clampf(v, least, most) if (v is float and is_finite(v)) or v is int else 0.0
	return {"offset": number.call("offset", LEAST, MOST), "flights": int(number.call("flights", 0.0, 1e6)), "stage": int(number.call("stage", 0.0, Sorties.COUNT)), "lost": int(number.call("lost", 0.0, 1e3))}


## Vero se questa riserva entra, al grado `grade`. Salendo se ne aggiungono, e quelle di prima restano: sono sempre le stesse.
static func enters(grade: float, cue: Screenplay.Cue) -> bool:
	return cue.beat != &"reserve" or fmod(cue.order * 0.618, 1.0) < lerpf(CROWD.x, CROWD.y, Campaign.ramp(grade))


## Vita e furia di un boss, a tanti gradi da com'è disegnato. Ogni boss combatte a modo suo: la prima correzione è quella misurata
## (`SortieTuning.TRIM`), poi c'è il passo di chi gioca.
static func boss_health(offset: float) -> float:
	return maxf(0.3, 1.0 + BOSS_HEALTH * offset)


static func boss_fury(offset: float) -> float:
	return maxf(0.5, 1.0 + BOSS_FURY * offset)
