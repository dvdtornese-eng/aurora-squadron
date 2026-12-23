class_name Upgrades
extends RefCounted
## Potenziamenti che si comprano nell'hangar con le monete raccolte in volo. Restano per sempre e valgono per ogni pilota.
## Modificano una copia della scheda del pilota prima del decollo: chi fa le regole della partita non sa che esistono.

## Livelli di ogni potenziamento.
const MAX := 3
const IDS: Array[StringName] = [&"guns", &"missiles", &"bombs", &"shield"]
## Prezzo in monete del primo, secondo e terzo livello.
const PRICES: Dictionary[StringName, Array] = {
	&"guns": [100, 320, 800], &"missiles": [100, 320, 800], &"bombs": [60, 240, 600], &"shield": [60, 240, 600],
}
## Quanto aggiunge ogni livello al danno dei cannoni e alla durata dello scudo.
const GUNS_STEP := 0.08
const SHIELD_STEP := 2.0 / 7.0      # quattro secondi sui quattordici di partenza


## Monete per passare da `level` al livello dopo; 0 se non c'è altro da comprare.
static func price(id: StringName, level: int) -> int:
	return PRICES[id][level] if PRICES.has(id) and level < MAX else 0


## La scheda del pilota pronta per il volo: potenziamenti comprati e allestimento dell'officina. Quella originale non cambia.
static func fitted(base: PilotData, levels: Dictionary, setup: Dictionary = {}) -> PilotData:
	var p: PilotData = base.duplicate()
	Garage.tune(p, setup)
	p.damage *= 1.0 + GUNS_STEP * _level(levels, &"guns")
	p.shield_mult *= 1.0 + SHIELD_STEP * _level(levels, &"shield")
	p.start_missiles += _level(levels, &"missiles")
	p.max_missiles += _level(levels, &"missiles")
	p.start_bombs += _level(levels, &"bombs")
	p.max_bombs += _level(levels, &"bombs")
	return p


static func _level(levels: Dictionary, id: StringName) -> int:
	return clampi(levels.get(id, 0), 0, MAX)
