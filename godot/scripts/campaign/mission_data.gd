class_name MissionData
extends Resource
## Una missione dentro a un quadro: scortare un convoglio o difendere una base mentre il copione normale si ferma.
## Nel copione del quadro la parola `mission` dice tra quali azioni cade. Come regolarla: docs/ARCHITETTURA.md, «Le missioni».

enum Kind { ESCORT, DEFEND }

@export var kind := Kind.ESCORT
## Titolo mostrato all'inizio. A dire che cosa fare è un personaggio (`mission` in `StageData.calls`).
@export var title: String
## Tratto di strada: dove comincia, quanto è lungo, a che andatura si percorre.
@export var start := 0.0
@export var length := 1200.0
@export var speed := 28.0
## Ondate a intervalli uguali. `torpedo:2` e `bomb:2` sono aerosiluranti che mirano agli alleati, `heavy` un bombardiere;
## `mini`, `jets` e `fighters` attaccano il giocatore, `rest` è una pausa.
@export_multiline var raids: String
@export_group("Alleati")
## Navi del convoglio.
@export var ships := 3
## Edifici della base: posizione (x del campo, strada) e tipo di ognuno.
@export var sites := PackedVector2Array()
@export var site_ids: Array[StringName] = []


## Come si chiamano gli alleati nei messaggi.
func noun() -> String:
	return "SHIPS" if kind == Kind.ESCORT else "BUILDINGS"
