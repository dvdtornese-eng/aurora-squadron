class_name Difficulty
extends RefCounted
## Le tre difficoltà. «normal» è la campagna com'è regolata in `Campaign`, nei boss e nei copioni: le altre due la moltiplicano.
## Copioni, numero di nemici e debutti restano uguali: cambia quanto è pericoloso ciò che si incontra. I punti seguono il rischio,
## così un solo primato e una sola classifica bastano per tutte.

const IDS: Array[StringName] = [&"easy", &"normal", &"ace"]

var id: StringName
var title: String
## Che cosa cambia, per chi deve scegliere.
var note: String
## Velocità dei colpi nemici e colpi al minuto, boss compresi.
var shot_speed := 1.0
var fire_rate := 1.0
var boss_health := 1.0
## Colpi in più che regge l'aereo.
var armor := 0
var score := 1.0
## Quanto spesso cadono bombe e missili.
var supplies := 1.0
## In quanto tempo il gioco stringe su chi vola senza un graffio, rispetto a `Director.CLIMB`. Zero: mai.
var edge := 1.0
## Quanta esperienza vale un volo.
var xp := 1.0


## Un nome sconosciuto vale «normal».
static func of(name: StringName) -> Difficulty:
	var d := Difficulty.new()
	match name:
		&"easy":
			d.id = &"easy"
			d.title = "EASY"
			d.note = "Two spare planes. The enemy fires less, and slower."
			d.shot_speed = 0.8
			d.fire_rate = 0.6
			d.boss_health = 0.8
			d.armor = 2
			d.score = 0.5
			d.supplies = 1.5
			d.edge = 0.0
			d.xp = 0.75
		&"ace":
			d.id = &"ace"
			d.title = "ACE"
			d.note = "Faster, heavier fire, fewer supplies, tougher bosses."
			d.shot_speed = 1.1
			d.fire_rate = 1.2
			d.boss_health = 1.2
			d.score = 1.5
			d.supplies = 0.8
			d.edge = 1.6
			d.xp = 1.25
		_:
			d.id = &"normal"
			d.title = "NORMAL"
			d.note = "The campaign as it was planned."
	return d


## La più facile delle due: un volo cominciato su «easy» resta segnato così anche se poi si sale.
static func easier(a: StringName, b: StringName) -> StringName:
	return IDS[mini(IDS.find(of(a).id), IDS.find(of(b).id))]
