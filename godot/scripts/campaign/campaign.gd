class_name Campaign
extends RefCounted
## Accesso ai dati della campagna e curva di difficoltà. Capitoli, bonus e storia: docs/CAMPAGNA.md.

## Quadri della storia. Il numero è la chiave dei salvataggi: i bonus vengono dopo, anche se si volano in mezzo.
const STAGE_COUNT := 11
const CHAPTER_COUNT := 4
## L'ordine di volo: ogni capitolo finisce con il suo bonus.
const ORDER: Array[int] = [1, 2, 3, 12, 4, 5, 6, 13, 7, 8, 9, 14, 10, 11, 15]
## Quadri che aspettano ancora lo scenario: non si volano e sulla mappa non ci sono.
static var drafts: Array[int] = []
const PILOT_IDS: Array[StringName] = [&"vega", &"marco", &"kofi", &"zyx", &"aiko", &"rafael", &"archie", &"sora", &"mei",
	&"marsh", &"ooma", &"greta", &"misha", &"arjan", &"colette"]


static func stage(n: int) -> StageData:
	return load("res://data/stages/stage_%02d.tres" % n)


static func chapter(n: int) -> ChapterData:
	return load("res://data/chapters/chapter_%d.tres" % clampi(n, 1, CHAPTER_COUNT))


static func is_bonus(n: int) -> bool:
	return n > STAGE_COUNT and n in ORDER


## Capitolo di un quadro; fuori dalla campagna vale il primo.
static func chapter_of(n: int) -> int:
	for c in range(1, CHAPTER_COUNT + 1):
		if chapter(c).has(n):
			return c
	return 1


## Il quadro che si vola dopo; 0 quando la storia è finita. L'ultimo bonus si apre vincendo e si sceglie dalla mappa.
static func next_of(n: int) -> int:
	if n == STAGE_COUNT or n not in ORDER:
		return 0
	for i in range(ORDER.find(n) + 1, ORDER.size()):
		if ORDER[i] not in drafts:
			return ORDER[i]
	return 0


## Il prossimo quadro della storia, saltando il bonus: da lì si riprende se si esce; 0 se non c'è.
static func next_in_story(n: int) -> int:
	var after := next_of(n)
	return next_of(after) if is_bonus(after) else after


## Quello che si racconta tra un quadro e il successivo, una pagina per volta: la fine di un capitolo, l'inizio del prossimo o tutt'e due.
static func story(from: int, to: int) -> Array[Dictionary]:
	var pages: Array[Dictionary] = []
	var now := chapter(chapter_of(from))
	if from == now.last():
		pages.append({"chapter": now.number, "ending": true})
	if chapter_of(to) != now.number:
		pages.append({"chapter": chapter_of(to), "ending": false})
	return pages


static func pilot(id: StringName) -> PilotData:
	return load("res://data/pilots/%s.tres" % (id if id in PILOT_IDS else PILOT_IDS[0]))


# ================= curva di difficoltà =================
# `n` è il grado di difficoltà, da 1 a 11 (`StageData.rank`, `Sim.level`): nella storia è il numero del quadro. Nella campagna ha la virgola
# e si sposta un po' con chi gioca (`Pacer`, `Sim.grade`).

## Posto nella campagna, da 0 (il primo) a 1 (l'ultimo).
static func ramp(n: float) -> float:
	return (n - 1) / float(STAGE_COUNT - 1)


## Scorrimento all'inizio e alla fine del quadro. Il primo ha già un passo vivace; l'andatura piena arriva solo negli ultimi.
static func speed_min(n: float) -> float:
	return 40.0 + 23.0 * ramp(n)


static func speed_max(n: float) -> float:
	return 59.0 + 67.0 * ramp(n)


## Quanto vanno più in fretta gli aerei nemici rispetto alla loro andatura di base: si sente soprattutto all'inizio.
static func briskness(n: float) -> float:
	return 1.14 - 0.10 * ramp(n)


## Da 0 a 1: velocità e fuoco dei nemici, aerei per squadriglia. Ogni quadro riparte un po' sotto la fine del precedente.
static func difficulty_min(n: float) -> float:
	return maxf(0.0, 0.45 * ramp(n))      # sotto il primo grado si ferma a zero: un valore negativo toglierebbe la pausa fra due colpi (`Sim.fire_pause`)


static func difficulty_max(n: float) -> float:
	return 0.14 + 0.86 * ramp(n)


## Secondi di volo prima del boss.
static func flight_time(n: int) -> float:
	return 98.0 + 90.0 * ramp(n)


## Lunghezza del quadro in unità di scorrimento: quanta strada si fa in `seconds`, o in `flight_time`, mentre l'andatura sale.
static func stage_length(n: int, seconds := 0.0) -> float:
	var a := speed_min(n)
	var b := speed_max(n)
	var seconds_per_unit := Sim.CLIMB * log(b / a) / (b - a) + (1.0 - Sim.CLIMB) / b
	return (seconds if seconds > 0.0 else flight_time(n)) / seconds_per_unit
