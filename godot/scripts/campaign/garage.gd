class_name Garage
extends RefCounted
## L'officina degli aerei (docs/OFFICINA.md): che cosa si può montare, da che grado, quando si apre ogni aereo
## e quanto cambia l'assetto. Solo regole: il salvataggio sta in `Profile`, il disegno in `PaintJob`.
## Un «allestimento» è { slot: scelta } per un aereo; quello che manca vale come di fabbrica.

## Punti di tutta la carriera che servono per ogni grado, dal primo.
const GRADES: Array[int] = [0, 8000, 25000, 60000, 120000, 220000, 380000, 600000, 900000, 1400000, 2000000, 2800000]
const GRADE_NAMES: Array[String] = ["CADET", "AIRMAN", "SERGEANT", "FLIGHT SERGEANT", "PILOT OFFICER", "FLYING OFFICER",
	"LIEUTENANT", "CAPTAIN", "MAJOR", "COMMANDER", "COLONEL", "ACE OF ACES"]

## Gli aerei di chi comincia adesso, e a quanti quadri vinti si aprono gli altri, nell'ordine di `Campaign.PILOT_IDS`.
const STARTERS: Array[StringName] = [&"vega", &"marco", &"kofi"]
const FLEET_AT: Array[int] = [2, 4, 7, 10, 15, 22, 30, 37, 45]
## Gli aerei speciali: non arrivano vincendo, si comprano con le monete e sono i traguardi più lunghi. La campagna si finisce anche senza.
const SPECIAL: Dictionary[StringName, int] = {&"sora": 12000, &"marsh": 20000, &"ooma": 35000}
## Con quanti voli si aprivano prima della versione 5 dei salvataggi: chi li aveva li tiene.
const SPECIAL_BEFORE_5: Dictionary[StringName, int] = {&"sora": 14, &"marsh": 22, &"ooma": 26}

## Le scelte di ogni casella: [nome, etichetta, grado, valore]. La prima è quella di fabbrica.
const COLORS: Array = [
	[&"factory", "FACTORY", 1, Color(0, 0, 0, 0)],
	[&"olive", "OLIVE DRAB", 1, Color("5d6b38")], [&"navy", "DEEP NAVY", 1, Color("27406e")], [&"sand", "DESERT SAND", 1, Color("c4a875")],
	[&"slate", "SLATE GREY", 2, Color("6f7f8e")], [&"crimson", "CRIMSON", 2, Color("a8232b")], [&"forest", "FOREST", 2, Color("2e5c3b")],
	[&"sky", "SKY BLUE", 3, Color("5c9fd2")], [&"ivory", "IVORY", 3, Color("e6e2d6")], [&"black", "NIGHT BLACK", 4, Color("282a31")],
	[&"orange", "SIGNAL ORANGE", 4, Color("dd6d26")], [&"teal", "LAGOON", 5, Color("1d8b8a")], [&"violet", "VIOLET", 5, Color("6c3f9e")],
	[&"yellow", "SUNBURST", 6, Color("e9bd2c")], [&"rose", "ROSE", 6, Color("d9608c")], [&"cobalt", "COBALT", 7, Color("1f5fe0")],
	[&"lime", "LIME", 8, Color("76c23f")],
]
const PATTERNS: Array = [
	[&"none", "PLAIN", 1], [&"stripes", "RACING STRIPES", 2], [&"tips", "WING TIPS", 2], [&"bands", "INVASION BANDS", 3],
	[&"nose", "NOSE CONE", 3], [&"tail", "TAIL FLASH", 4], [&"half", "TWO TONE", 4], [&"checker", "CHECKER NOSE", 5],
	[&"chevron", "CHEVRONS", 6], [&"tiger", "TIGER", 7], [&"splinter", "SPLINTER", 8], [&"flames", "FLAMES", 9],
]
const FINISHES: Array = [
	[&"factory", "FACTORY", 1], [&"matte", "MATTE", 2], [&"worn", "BATTLE WORN", 3], [&"gloss", "POLISHED", 5], [&"chrome", "CHROME", 8],
]
const TRACERS: Array = [
	[&"factory", "FACTORY", 1, Color(0, 0, 0, 0)], [&"cyan", "CYAN", 2, Color("55e6ff")], [&"green", "GREEN", 3, Color("7dff6a")],
	[&"magenta", "MAGENTA", 4, Color("ff5fd2")], [&"red", "RED", 5, Color("ff5a3c")], [&"violet", "VIOLET", 7, Color("b58bff")],
	[&"white", "WHITE HOT", 10, Color("fff6e0")],
]
const TRAILS: Array = [
	[&"factory", "NONE", 1, Color(0, 0, 0, 0)], [&"white", "VAPOR", 3, Color(0.95, 0.97, 1.0, 0.8)], [&"red", "RED SMOKE", 4, Color(1.0, 0.25, 0.2, 0.85)],
	[&"blue", "BLUE SMOKE", 5, Color(0.25, 0.6, 1.0, 0.85)], [&"green", "GREEN SMOKE", 7, Color(0.35, 0.95, 0.4, 0.85)],
	[&"gold", "GOLD DUST", 9, Color(1.0, 0.8, 0.25, 0.9)], [&"violet", "AURORA", 11, Color(0.7, 0.45, 1.0, 0.9)],
]
const SLOTS: Dictionary[StringName, Array] = {
	&"paint": COLORS, &"trim": COLORS, &"pattern": PATTERNS, &"finish": FINISHES, &"tracer": TRACERS, &"trail": TRAILS,
}

## L'assetto: ogni regolazione va da -REACH a +REACH, dà una cosa e ne costa un'altra. [nome, grado, da una parte, dall'altra].
const REACH := 2
const TUNING: Array = [
	[&"engine", 2, "FIRE RATE", "SPEED"],
	[&"guns", 4, "FIREPOWER", "FIRE RATE"],
	[&"frame", 6, "MAGNET", "SMALL TARGET"],
]
const ENGINE_SPEED := 0.05
const ENGINE_RATE := 0.04
const GUNS_RATE := 0.05
const GUNS_DAMAGE := 0.05
const FRAME_RADIUS := 0.06
const FRAME_MAGNET := 0.2


## Il grado di chi ha tanti punti di carriera: da 1 a GRADES.size().
static func grade(career: int) -> int:
	var g := 0
	for need in GRADES:
		if career >= need:
			g += 1
	return maxi(g, 1)


## Gli aerei che si aprono vincendo, in ordine.
static func _earned() -> Array[StringName]:
	return Campaign.PILOT_IDS.filter(func(id: StringName) -> bool: return id not in STARTERS and not SPECIAL.has(id))


## Voli da vincere perché si apra l'aereo di un pilota; 0 per quelli di partenza e per gli speciali.
static func fleet_need(pilot: StringName) -> int:
	if pilot in STARTERS:
		return 0
	var others := _earned()
	var at := others.find(pilot)
	return FLEET_AT[mini(at, FLEET_AT.size() - 1)] if at >= 0 else 0


## Il pilota che porta il suo aereo con questo numero di voli vinti, &"" se nessuno.
static func unlocked_by(flights: int) -> StringName:
	var at := FLEET_AT.find(flights)
	if at < 0:
		return &""
	return _earned()[at]


## La voce di una scelta; quella di fabbrica se il nome non esiste.
static func item(slot: StringName, id: StringName) -> Array:
	for entry: Array in SLOTS[slot]:
		if entry[0] == id:
			return entry
	return SLOTS[slot][0]


## La prima cosa nuova che si apre a un grado, per dirlo a chi ci arriva.
static func news(at: int) -> Array[String]:
	var out: Array[String] = []
	for slot: StringName in [&"paint", &"pattern", &"finish", &"tracer", &"trail"]:
		for entry: Array in SLOTS[slot]:
			if entry[2] == at:
				out.append(String(entry[1]))
	for t: Array in TUNING:
		if t[1] == at:
			out.append("%s TUNING" % String(t[0]).to_upper())
	return out


## Un allestimento letto da un salvataggio, senza le voci rovinate e senza quelle di fabbrica.
static func clean(raw: Variant) -> Dictionary:
	var out := {}
	if not raw is Dictionary:
		return out
	for slot: StringName in SLOTS:
		var id := StringName(str(raw.get(String(slot), "")))
		if item(slot, id)[0] == id and id != SLOTS[slot][0][0]:
			out[String(slot)] = String(id)
	for t: Array in TUNING:
		var v: Variant = raw.get(String(t[0]))
		if (v is float or v is int) and is_finite(v) and int(v) != 0:
			out[String(t[0])] = clampi(int(v), -REACH, REACH)
	return out


static func choice(setup: Dictionary, slot: StringName) -> StringName:
	return item(slot, StringName(setup.get(String(slot), "")))[0]


static func step(setup: Dictionary, tuning: StringName) -> int:
	return clampi(int(setup.get(String(tuning), 0)), -REACH, REACH)


## Serve ridipingere l'aereo, cioè caricare la sua mappa di vernice?
static func painted(setup: Dictionary) -> bool:
	return [&"paint", &"trim", &"pattern", &"finish"].any(func(s: StringName) -> bool: return choice(setup, s) != SLOTS[s][0][0])


## Monta assetto e traccianti sulla scheda `p`, che è già una copia.
static func tune(p: PilotData, setup: Dictionary) -> void:
	var engine := step(setup, &"engine")
	var guns := step(setup, &"guns")
	var frame := step(setup, &"frame")
	p.speed *= 1.0 + ENGINE_SPEED * engine
	p.fire_rate *= (1.0 - ENGINE_RATE * engine) * (1.0 + GUNS_RATE * guns)
	p.damage *= 1.0 - GUNS_DAMAGE * guns
	p.hit_radius *= 1.0 - FRAME_RADIUS * frame
	p.magnet *= 1.0 - FRAME_MAGNET * frame
	var tracer := choice(setup, &"tracer")
	if tracer != &"factory":
		p.bolt_color = item(&"tracer", tracer)[3]
