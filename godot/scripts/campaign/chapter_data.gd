class_name ChapterData
extends Resource
## Un capitolo della campagna: i suoi quadri, il bonus che apre e la storia che lo chiude. I file stanno in data/chapters/.

@export var number := 1
@export var title: String
## Una riga sotto al titolo, sulla mappa.
@export var tagline: String
## Quadri nell'ordine in cui si volano, senza il bonus.
@export var stages := PackedInt32Array()
@export var bonus := 0
## I cinque posti della campagna lunga (`Sorties`), in ordine: quelli dei quadri e uno in più.
@export var places := PackedInt32Array()
## Colore del capitolo sulla mappa e nei titoli.
@export var tint := Color.WHITE
@export_group("Storia")
## Si legge entrando nel capitolo. Chi parla è un personaggio (`Speaker`).
@export_multiline var opening: String
@export var opening_by := &"nova"
## Le due scritte dopo il suo ultimo boss, sul bagliore o sul nero.
@export var turn_title: String
@export_multiline var turn_text: String
@export var turn_by := &"nova"
## Quadro dipinto della sua fine, in assets/ui/art/.
@export var turn_art: StringName
## Il capitolo si chiude con un'esplosione: lo schermo diventa bianco invece che nero.
@export var blast := false


## Il quadro che lo chiude.
func last() -> int:
	return stages[-1]


func has(stage: int) -> bool:
	return stage == bonus or stage in stages or stage in places
