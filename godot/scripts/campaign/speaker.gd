class_name Speaker
extends RefCounted
## I personaggi che parlano al giocatore, in volo (`HudRadio`) e tra un capitolo e l'altro (`StoryScreen`). Chi sono: docs/CAMPAGNA.md.

## `art` quando il volto non porta il nome di chi parla; `tint` colora cornice e nome.
## `moves` sono le sole zone del ritratto (da 0 a 1) che cambiano mentre parla: bocca e mento, per la piovra tentacoli e occhi.
const CAST := {
	&"nova": {"name": "NOVA", "tint": Color("f8bd3d"), "moves": [Rect2(0.39, 0.46, 0.24, 0.23)]},
	&"doc": {"name": "DOC FIZZ", "tint": Color("93d18a"), "moves": [Rect2(0.37, 0.50, 0.27, 0.24)]},
	&"bolt": {"name": "BOLT", "tint": Color("86d3ea"), "moves": [Rect2(0.34, 0.49, 0.34, 0.24)]},
	&"octopus": {"name": "OCTOPUS", "tint": Color("b58cff"), "moves": [Rect2(0.09, 0.49, 0.24, 0.18), Rect2(0.65, 0.41, 0.28, 0.26),
			Rect2(0.32, 0.31, 0.14, 0.10), Rect2(0.55, 0.31, 0.14, 0.10)]},
	# Octopus prima che si faccia vedere: una voce che entra nella radio.
	&"shadow": {"name": "UNKNOWN SIGNAL", "tint": Color("b58cff"), "art": &"ombra", "moves": []},
}
const ART := "res://assets/ui/art/radio/%s.webp"


## Una battuta scritta nella scheda di un quadro: «momento personaggio parole».
## Momenti: `start`, `mission`, `boss` (quando arriva), `rage` (quando si infuria), `octopus` (il secondo boss dell'ultimo quadro), `cage` (la prima gabbia di prigionieri), `freed`
## (la prima aperta), `rush`, `dark`, `jam`, `bolts`, `clear` (comincia una svolta, finisce), `ace`, `aced`, `away` (l'asso arriva, cade, se ne va) o un numero,
## la percentuale di strada fatta.
class Line extends RefCounted:
	var moment: String
	var who: StringName
	var words: String


static func lines(stage: StageData) -> Array[Line]:
	var out: Array[Line] = []
	for text in stage.calls:
		var parts := text.split(" ", false, 2)
		var l := Line.new()
		l.moment = parts[0]
		l.who = StringName(parts[1])
		l.words = parts[2]
		out.append(l)
	return out


static func display_name(who: StringName) -> String:
	return CAST[who].name


## Il suono che lo annuncia alla radio. La voce sconosciuta ha già quello di Octopus.
static func sound(who: StringName) -> StringName:
	return StringName("radio_%s" % (&"octopus" if who == &"shadow" else who))


static func tint(who: StringName) -> Color:
	return CAST[who].tint


## Il volto a bocca chiusa o aperta; nulla se il suo pacco non è ancora arrivato (versione web).
static func face(who: StringName, talking := false) -> Texture2D:
	var file: String = ART % CAST[who].get("art", who)
	if talking and ResourceLoader.exists(ART % (who + "_parla")):
		file = ART % (who + "_parla")
	return load(file) if ResourceLoader.exists(file) else null
