class_name Campaign
extends RefCounted
## Accesso ai dati della campagna e curva di difficoltà degli undici quadri.

const STAGE_COUNT := 11
const PILOT_IDS: Array[StringName] = [&"vega", &"marco", &"kofi", &"zyx", &"aiko", &"rafael"]


static func stage(n: int) -> StageData:
	return load("res://data/stages/stage_%02d.tres" % clampi(n, 1, STAGE_COUNT))


static func pilot(id: StringName) -> PilotData:
	return load("res://data/pilots/%s.tres" % (id if id in PILOT_IDS else PILOT_IDS[0]))


static func _k(n: int) -> float:
	return (n - 1) / float(STAGE_COUNT - 1)


static func speed_min(n: int) -> float:
	return 48.0 + 50.0 * _k(n)


static func speed_max(n: int) -> float:
	return 115.0 + 120.0 * _k(n)


static func difficulty_min(n: int) -> float:
	return 0.02 + 0.4 * _k(n)


static func difficulty_max(n: int) -> float:
	return 0.32 + 0.68 * _k(n)


## Lunghezza del quadro in unità di scorrimento.
static func stage_length(n: int) -> float:
	return (140.0 + 100.0 * _k(n)) * (speed_min(n) + speed_max(n)) / 2.0
