class_name Campaign
extends RefCounted
## Accesso ai dati della campagna e curva di difficoltà degli undici quadri.

const STAGE_COUNT := 11
const PILOT_IDS: Array[StringName] = [&"vega", &"marco", &"kofi", &"zyx", &"aiko", &"rafael", &"archie", &"sora", &"mei"]


static func stage(n: int) -> StageData:
	return load("res://data/stages/stage_%02d.tres" % clampi(n, 1, STAGE_COUNT))


static func pilot(id: StringName) -> PilotData:
	return load("res://data/pilots/%s.tres" % (id if id in PILOT_IDS else PILOT_IDS[0]))


## Posto del quadro nella campagna, da 0 (il primo) a 1 (l'ultimo).
static func ramp(n: int) -> float:
	return (n - 1) / float(STAGE_COUNT - 1)


## Scorrimento all'inizio e alla fine del quadro. Il primo si vola con calma; l'andatura piena arriva solo negli ultimi.
static func speed_min(n: int) -> float:
	return 34.0 + 26.0 * ramp(n)


static func speed_max(n: int) -> float:
	return 50.0 + 70.0 * ramp(n)


## Da 0 a 1: velocità e fuoco dei nemici, aerei per squadriglia. Ogni quadro riparte un po' sotto la fine del precedente.
static func difficulty_min(n: int) -> float:
	return 0.45 * ramp(n)


static func difficulty_max(n: int) -> float:
	return 0.14 + 0.86 * ramp(n)


## Secondi di volo prima del boss.
static func flight_time(n: int) -> float:
	return 105.0 + 95.0 * ramp(n)


## Lunghezza del quadro in unità di scorrimento: quanta strada si fa in `flight_time` mentre l'andatura sale.
static func stage_length(n: int) -> float:
	var a := speed_min(n)
	var b := speed_max(n)
	var seconds_per_unit := Sim.CLIMB * log(b / a) / (b - a) + (1.0 - Sim.CLIMB) / b
	return flight_time(n) / seconds_per_unit
