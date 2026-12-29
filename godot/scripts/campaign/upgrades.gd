class_name Upgrades
extends RefCounted
## Potenziamenti che si comprano nell'hangar con le monete raccolte in volo. Ogni aereo ha i suoi e restano per sempre.
## Modificano una copia della scheda del pilota prima del decollo: chi fa le regole della partita non sa che esistono.

## Livelli di ogni potenziamento.
const MAX := 5
const IDS: Array[StringName] = [&"guns", &"missiles", &"bombs", &"shield"]
## Prezzo in monete di ogni livello. Un aereo completo costa quasi quanto si raccoglie in tutta la campagna (docs/ARCHITETTURA.md, «Monete e
## potenziamenti»): chi ne vuole più d'uno continua a volare.
const PRICES: Dictionary[StringName, Array] = {
	&"guns": [200, 600, 1500, 2700, 4200], &"missiles": [200, 600, 1500, 2700, 4200],
	&"bombs": [150, 400, 1000, 1900, 2900], &"shield": [150, 400, 1000, 1900, 2900],
}
## Quanto aggiunge ogni livello al danno dei cannoni e alla durata dello scudo.
const GUNS_STEP := 0.048
const SHIELD_STEP := 2.4 / 14.0      # due secondi e mezzo sui quattordici di partenza
## Missili e bombe in più alla partenza, e posto in più, a ogni livello.
const LOADED: Array[int] = [0, 1, 1, 2, 2, 3]
const ROOM: Array[int] = [0, 1, 2, 2, 3, 3]
## A che livello corrispondono oggi i tre di prima della versione 5 dei salvataggi: mai più debole di allora.
const BEFORE_5: Array[int] = [0, 2, 4, 5]


## La chiave di un potenziamento di un aereo nei salvataggi: «vega/guns». Una voce sola per ciascuno, così due dispositivi si uniscono facilmente.
static func key(pilot: StringName, id: StringName) -> StringName:
	return StringName("%s/%s" % [pilot, id])


## I livelli di un aereo solo, { nome: livello }, da tutti quelli che si hanno.
static func of(all: Dictionary, pilot: StringName) -> Dictionary:
	var out := {}
	for id in IDS:
		var level := _level(all, key(pilot, id))
		if level > 0:
			out[id] = level
	return out


## Quanto sono costati i livelli che si hanno, meno quelli avuti senza monete (`gifts`).
static func spent(all: Dictionary, gifts: Dictionary = {}) -> int:
	var sum := 0
	for one: Variant in all:
		var parts := String(one).split("/")
		if parts.size() == 2 and StringName(parts[1]) in IDS:
			for level in range(clampi(int(gifts.get(one, 0)), 0, MAX), clampi(int(all[one]), 0, MAX)):
				sum += price(StringName(parts[1]), level)
	return sum


## Monete per passare da `level` al livello dopo; 0 se non c'è altro da comprare.
static func price(id: StringName, level: int) -> int:
	return PRICES[id][level] if PRICES.has(id) and level < MAX else 0


## La scheda del pilota pronta per il volo: potenziamenti comprati e allestimento dell'officina. Quella originale non cambia.
static func fitted(base: PilotData, levels: Dictionary, setup: Dictionary = {}) -> PilotData:
	var p: PilotData = base.duplicate()
	Garage.tune(p, setup)
	p.damage *= 1.0 + GUNS_STEP * _level(levels, &"guns")
	p.shield_mult *= 1.0 + SHIELD_STEP * _level(levels, &"shield")
	p.start_missiles += LOADED[_level(levels, &"missiles")]
	p.max_missiles += ROOM[_level(levels, &"missiles")]
	p.start_bombs += LOADED[_level(levels, &"bombs")]
	p.max_bombs += ROOM[_level(levels, &"bombs")]
	for id in IDS:
		p.upgrades += _level(levels, id)
	return p


static func _level(levels: Dictionary, id: StringName) -> int:
	return clampi(levels.get(id, 0), 0, MAX)
