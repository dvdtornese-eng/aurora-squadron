class_name StageData
extends Resource
## Scheda di un quadro della campagna. I file stanno in data/stages/, uno per quadro.

## LAND: terra senz'acqua né binari. SPACE: vuoto, solo nemici in volo.
enum World { ISLANDS, JUNGLE, OCEAN, RIVER, LAND, SPACE }

@export var number := 1
@export var title: String
## Due righe per la mappa e per l'attesa prima del volo.
@export_multiline var brief: String
## Chi parla in volo e quando: «momento personaggio parole» (vedi `Speaker`). Poche e brevi, non in ogni quadro.
@export var calls := PackedStringArray()
@export var world := World.ISLANDS
## Cartella dello scenario in assets/environments/levels/.
@export var scenery: StringName
## Brano in volo (nome in scripts/audio/musica.gd). Vuoto: quello con il numero del quadro.
@export var music: StringName
@export_group("Quadro bonus")
## Breve, pieno di monete: chi cade non perde la partita. Senza `boss_type` finisce quando finisce la strada.
@export var bonus := false
## Grado di difficoltà da 1 a 11 e secondi di volo. Zero: lo decide il numero del quadro.
@export var rank := 0
@export var seconds := 0.0
## Che massi cadono (`rock_lava`, `rock_ice`, `rock_moon`, `rock_space`). Vuoto: nessuno, e le azioni `rocks` non fanno niente.
@export var rocks: StringName
@export_group("Boss")
@export var boss_type: StringName
@export var boss_name: String
## Quale nave o aereo si vede (nome nel manifest). Vuoto: quello di base del suo tipo.
@export var boss_look: StringName
## Un secondo boss, che arriva appena cade il primo (il finale). Vuoto: nessuno.
@export var boss_after: StringName
@export var boss_after_name: String
@export_group("Copione")
## Sequenza delle azioni del quadro (vedi scripts/campaign/screenplay.gd). Ogni nemico nuovo ha la sua azione `debut:<nome>`.
@export_multiline var screenplay: String
## Missione che interrompe il copione dove c'è la parola `mission`. Vuota: il quadro non ne ha.
@export var mission: MissionData

## Quale sortita è, e chi ci si è già incontrato in quelle prima: le riempie `Sorties.card`, nei file restano vuote.
var sortie := 0
var met: Array[StringName] = []


func scenery_id() -> StringName:
	return scenery


func level() -> int:
	return rank if rank > 0 else number


func length() -> float:
	return Campaign.stage_length(level(), seconds)


func has_boss() -> bool:
	return boss_type != &""


## Che quadro è, per i titoli: «STAGE 4 OF 11».
func heading() -> String:
	if sortie > 0:
		return "SORTIE %d" % sortie
	if number == Survival.STAGE:
		return "ZOMBIE WAVES"
	return "BONUS STAGE" if bonus else "STAGE %d OF %d" % [number, Campaign.STAGE_COUNT]


## Il nome del posto, senza la seconda parte del titolo.
func place() -> String:
	return title.get_slice(" · ", 0)


## Il brano che si sente in volo.
func song() -> StringName:
	return music if music != &"" else StringName("teatro_%02d" % number)


func is_sea() -> bool:
	return world == World.OCEAN


## Niente sotto: né terra né mare.
func is_space() -> bool:
	return world == World.SPACE


## Ci possono passare le navi.
func has_water() -> bool:
	return world == World.OCEAN or world == World.ISLANDS


## Ci sono strade lunghe abbastanza per colonne e camion.
func has_land_war() -> bool:
	return world != World.OCEAN and world != World.SPACE


## Solo nella giungla e lungo il fiume passano i treni.
func has_rail() -> bool:
	return world == World.JUNGLE or world == World.RIVER


## Il boss è una nave: sotto di lei ci deve essere mare aperto.
func has_naval_boss() -> bool:
	return has_boss() and BossBrain.for_type(boss_type).place == Boss.Place.SEA
