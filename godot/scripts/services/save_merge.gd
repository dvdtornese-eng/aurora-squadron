class_name SaveMerge
extends RefCounted
## Unisce due salvataggi della stessa persona fatti su dispositivi diversi, senza perdere niente. Solo conti: né rete né file.
##
## Un salvataggio dell'account: { era, parts, profile, settings }.
##   profile, settings  come li scrivono `Profile.snapshot()` e `Settings.shared()`
##   parts    quanto ha contribuito ogni dispositivo alle quantità che si sommano (COUNTED): il totale è la somma delle parti. Ogni dispositivo
##            aumenta solo la sua, quindi unire due volte la stessa cosa non la conta due volte
##   era      cresce quando si azzera tutto: l'era più alta vince, e l'azzeramento vale su ogni dispositivo
##
## Per le scelte (pilota, livrea, punto di ripresa…) si guarda anche `base`, l'ultimo salvataggio che i due avevano in comune: vince chi ha
## cambiato, e se hanno cambiato tutti e due vince questo dispositivo.

enum Rule {
	MOST,        ## il numero più alto
	MOST_EACH,   ## il più alto, voce per voce
	EVER,        ## vero se lo è stato una volta
	UNION,       ## l'elenco di tutti e due
	SUM,         ## somma delle parti di ogni dispositivo
	LAST,        ## l'ultima scelta
	LAST_EACH,   ## l'ultima scelta, voce per voce e dentro ogni voce
	OWN,         ## ha la sua funzione qui sotto
}
## Ogni campo di `Profile.snapshot()` deve stare qui: `tests/prova_salvataggi.gd` fallisce se ne manca uno.
const RULES: Dictionary[String, Rule] = {
	"version": Rule.MOST, "stage_reached": Rule.MOST, "best_score": Rule.MOST, "best_distance": Rule.MOST, "best_combo": Rule.MOST,
	"stage_best": Rule.MOST_EACH, "mission_best": Rule.MOST_EACH, "sortie_stars": Rule.MOST_EACH, "sortie_best": Rule.MOST_EACH, "duo_stars": Rule.MOST_EACH, "duo_best": Rule.MOST_EACH, "upgrades": Rule.MOST_EACH, "upgrade_gifts": Rule.MOST_EACH, "powers": Rule.MOST_EACH, "xp_gifts": Rule.MOST_EACH,
	"tutorial_done": Rule.EVER, "campaign_won": Rule.EVER,
	"scenes_seen": Rule.UNION, "power_gifts": Rule.UNION, "planes": Rule.UNION, "plane_gifts": Rule.UNION,
	"runs_played": Rule.SUM, "total_coins": Rule.SUM, "career": Rule.SUM,
	"pilot": Rule.LAST, "difficulty": Rule.LAST, "garage": Rule.LAST_EACH,
	"xp": Rule.OWN, "coins_spent": Rule.OWN, "survival": Rule.OWN, "top_runs": Rule.OWN, "checkpoint": Rule.OWN, "pace": Rule.OWN, "fleet": Rule.OWN,
}
## Le quantità che si sommano, e dove stanno nel profilo.
static var COUNTED: Dictionary[String, Array] = _counted()
const COUNTS: Dictionary[String, Array] = {
	"runs_played": ["runs_played"], "total_coins": ["total_coins"], "career": ["career"],
	"kills": ["survival", "kills"], "waves_runs": ["survival", "runs"],
}
const BEST_RUNS := 10


## L'esperienza si somma aereo per aereo.
static func _counted() -> Dictionary[String, Array]:
	var out := COUNTS.duplicate()
	for id in Campaign.PILOT_IDS:
		out["xp_" + id] = ["xp", String(id)]
	return out


## Il salvataggio di questo dispositivo. La sua parte di ogni quantità è il totale meno ciò che `base` dice degli altri.
static func document(profile: Dictionary, settings: Dictionary, base: Dictionary, era: int, me: String) -> Dictionary:
	var parts: Dictionary = base.parts.duplicate(true)
	parts.erase(me)
	var mine := {}
	for key in COUNTED:
		mine[key] = maxf(0.0, _at(profile, COUNTED[key]) - _total(parts, key))
	parts[me] = mine
	return {"era": era, "parts": parts, "profile": profile, "settings": settings}


## `mine` con dentro tutto ciò che `theirs` ha di nuovo. Le ere devono essere già le stesse.
static func merge(base: Dictionary, mine: Dictionary, theirs: Dictionary) -> Dictionary:
	var parts := {}
	for from: Dictionary in [theirs.parts, mine.parts]:
		for device: String in from:
			parts[device] = _most_each(parts.get(device, {}), from[device])
	var b: Dictionary = base.profile
	var m: Dictionary = mine.profile
	var t: Dictionary = theirs.profile
	var out := {}
	for key: String in _keys(t, m):
		if not m.has(key):
			out[key] = t[key]      # un campo che questa versione del gioco non conosce resta com'è
			continue
		match RULES.get(key, Rule.LAST):
			Rule.MOST:
				out[key] = maxf(m[key], t.get(key, 0.0))
			Rule.MOST_EACH:
				out[key] = _most_each(m[key], t.get(key, {}))
			Rule.EVER:
				out[key] = m[key] or t.get(key, false)
			Rule.UNION:
				out[key] = m[key] + t.get(key, []).filter(func(one: Variant) -> bool: return one not in m[key])
			Rule.LAST:
				out[key] = _last(b.get(key), m[key], t.get(key))
			Rule.LAST_EACH:
				out[key] = {}
				for id: String in _keys(m[key], t.get(key, {})):
					var one := _last_each(b.get(key, {}).get(id, {}), m[key].get(id, {}), t.get(key, {}).get(id, {}))
					if not one.is_empty():
						out[key][id] = one
	out.fleet = "all" if "all" in [m.fleet, t.get("fleet")] else m.fleet
	out.survival = _most_each(m.survival, t.get("survival", {}))
	out.xp = {}
	for key in COUNTED:
		var place: Array = COUNTED[key]
		var into: Dictionary = out if place.size() == 1 else out[place[0]]
		if place[0] != "xp" or _total(parts, key) > 0.0:
			into[place[-1]] = _total(parts, key)
	out.coins_spent = minf(_cost(out), out.total_coins)
	out.top_runs = _runs(b.get("top_runs", []), m.top_runs, t.get("top_runs", []))
	out.checkpoint = _resume(b.get("checkpoint", {}), m.checkpoint, t.get("checkpoint", {}))
	out.pace = {}
	for mode: String in _keys(m.pace, t.get("pace", {})):
		out.pace[mode] = _pace(b.get("pace", {}).get(mode), m.pace.get(mode), t.get("pace", {}).get(mode))
	return {"era": mine.era, "parts": parts, "profile": out, "settings": _last_each(base.settings, mine.settings, theirs.settings)}


static func _last(base: Variant, mine: Variant, theirs: Variant) -> Variant:
	return theirs if theirs != null and _same(mine, base) else mine


## Una voce che manca è una scelta anche lei: vuol dire «di serie».
static func _last_each(base: Dictionary, mine: Dictionary, theirs: Dictionary) -> Dictionary:
	var out := {}
	for key: String in _keys(mine, theirs):
		var value: Variant = theirs.get(key) if _same(mine.get(key), base.get(key)) else mine.get(key)
		if value != null:
			out[key] = value
	return out


static func _most_each(a: Dictionary, b: Dictionary) -> Dictionary:
	var out := a.duplicate()
	for key: String in b:
		out[key] = maxf(out.get(key, 0.0), b[key])
	return out


## Le partite di tutti e due, meno quelle che uno dei due ha tolto (una ripresa dal boss riscrive la sua riga).
static func _runs(base: Array, mine: Array, theirs: Array) -> Array:
	var out := []
	for run: Dictionary in mine + theirs:
		var gone := base.has(run) and not (mine.has(run) and theirs.has(run))
		if not gone and not out.has(run):
			out.append(run)
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.score > b.score)
	return out.slice(0, BEST_RUNS)


## Se hanno giocato tutti e due resta il punto più lontano, con le stesse regole di `Profile.reach_stage()`.
static func _resume(base: Dictionary, mine: Dictionary, theirs: Dictionary) -> Dictionary:
	if _same(mine, base) or _same(theirs, base):
		return theirs if _same(mine, base) else mine
	if mine.is_empty() or theirs.is_empty():
		return theirs if mine.is_empty() else mine
	var worth := func(c: Dictionary) -> Array: return [c.stage, c.points, 1.0 if c.has("boss") else 0.0]
	return theirs if worth.call(theirs) > worth.call(mine) else mine


## Che cosa il gioco ha imparato di chi gioca: se è cambiato da tutti e due, vale chi ha volato di più.
static func _pace(base: Variant, mine: Variant, theirs: Variant) -> Dictionary:
	if mine == null or theirs == null:
		return theirs if mine == null else mine
	if _same(theirs, base) or (not _same(mine, base) and mine.flights >= theirs.flights):
		return mine
	return theirs


## Quante monete sono costati potenziamenti e aerei speciali, meno ciò che si è avuto senza monete.
static func _cost(profile: Dictionary) -> float:
	var sum := Upgrades.spent(profile.upgrades, profile.upgrade_gifts)
	for id: String in profile.planes:
		if id not in profile.plane_gifts:
			sum += Garage.SPECIAL.get(StringName(id), 0)
	return sum


static func _total(parts: Dictionary, key: String) -> float:
	return parts.values().reduce(func(sum: float, one: Dictionary) -> float: return sum + one.get(key, 0.0), 0.0)


static func _at(profile: Dictionary, place: Array) -> float:
	return profile[place[0]] if place.size() == 1 else profile.get(place[0], {}).get(place[1], 0.0)


static func _keys(a: Dictionary, b: Dictionary) -> Array:
	return a.merged(b).keys()


static func _same(a: Variant, b: Variant) -> bool:
	return typeof(a) == typeof(b) and a == b
