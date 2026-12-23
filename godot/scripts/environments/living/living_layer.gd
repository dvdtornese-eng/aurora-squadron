class_name LivingLayer
extends Node2D
## Base di un pezzo di vita dello scenario (battaglie lontane, bersagli, eventi): vedi docs/SCENARI.md, «I quadri vivi».
## Regole di tutti: non ferisce e non aiuta nessuno, non ferma i colpi, non usa il caso della partita (`sim.rng`), si legge sotto
## aerei e colpi senza confondersi con loro. Le coordinate sono quelle del campo (x 0..360, y verso il basso).

var sim: Sim
var scenery: WorldScenery
## Il teatro (`coral_sea`, `volcano`…): da lui si sceglie che cosa succede.
var place: StringName
## WorldScenery.Quality: in bassa si fa di meno.
var quality := WorldScenery.Quality.HIGH
## Caso proprio, dal teatro e dal quadro: lo stesso volo mostra le stesse cose.
var rng := RandomNumberGenerator.new()


func begin(s: Sim, sc: WorldScenery) -> void:
	end()
	sim = s
	scenery = sc
	place = sc.map.level
	quality = sc.quality
	rng.seed = hash([place, s.stage.number, s.stage.sortie, name])
	_begin()


func update(delta: float) -> void:
	if sim != null:
		_update(delta)


func end() -> void:
	if sim != null:
		_end()
	sim = null
	scenery = null
	for c in get_children():
		c.queue_free()


## La y di campo di un punto del terreno che sta a `wy`, e il contrario.
func screen_y(wy: float) -> float:
	return K.H + sim.scroll - wy


func world_y(y: float) -> float:
	return K.H + sim.scroll - y


func _begin() -> void:
	pass


func _update(_delta: float) -> void:
	pass


func _end() -> void:
	pass
