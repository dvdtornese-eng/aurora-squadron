class_name StageData
extends Resource
## Scheda di un quadro della campagna. I file stanno in data/stages/, uno per quadro.

enum World { ISLANDS, JUNGLE, OCEAN, RIVER }

@export var number := 1
@export var title: String
@export_multiline var brief: String
@export var world := World.ISLANDS
## Aspetto dello scenario: clear, jungle, storm, atoll, base.
@export var look: StringName = &"clear"
@export_group("Boss")
@export var boss_type: StringName
@export var boss_name: String
## Quale nave o aereo si vede (nome nel manifest). Vuoto: quello di base del suo tipo.
@export var boss_look: StringName
@export_group("Copione")
## Sequenza delle azioni del quadro (vedi scripts/campaign/screenplay.gd). Ogni nemico nuovo ha la sua azione `debut:<nome>`.
@export_multiline var screenplay: String
## Missione che interrompe il copione dove c'è la parola `mission`. Vuota: il quadro non ne ha.
@export var mission: MissionData


func scenery_id() -> StringName:
	return StringName("stage_%02d" % number)


func is_sea() -> bool:
	return world == World.OCEAN


## Ci possono passare le navi.
func has_water() -> bool:
	return world == World.OCEAN or world == World.ISLANDS


## Ci sono strade lunghe abbastanza per colonne e camion.
func has_land_war() -> bool:
	return world != World.OCEAN


## Solo nella giungla e lungo il fiume passano i treni.
func has_rail() -> bool:
	return world == World.JUNGLE or world == World.RIVER


## Il boss è una nave: sotto di lei ci deve essere mare aperto.
func has_naval_boss() -> bool:
	return boss_type == &"carrier" or boss_type == &"dread"
