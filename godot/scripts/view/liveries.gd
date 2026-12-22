class_name Liveries
extends RefCounted
## Seconde livree dei nemici in volo: cambia solo il disegno, così i quadri non si somigliano.
## I fogli hanno le stesse misure e gli stessi campi dell'originale (strumenti/sprite/mezzi/livree2.py).

const BY_STAGE: Dictionary[int, Dictionary] = {
	3: {&"hornet": &"hornet_grigio"},
	4: {&"hornet": &"hornet_grigio", &"wasp": &"wasp_grigio"},
	5: {&"raptor": &"raptor_verde"},
	6: {&"lancer": &"lancer_metallo"},
	7: {&"raptor": &"raptor_verde", &"titan": &"titan_verde"},
	8: {&"wasp": &"wasp_grigio", &"hornet": &"hornet_grigio"},
	10: {&"viper": &"viper_oliva", &"titan": &"titan_verde", &"raptor": &"raptor_verde"},
	11: {&"lancer": &"lancer_metallo", &"wasp": &"wasp_grigio"},
}


## Che foglio usare in un quadro al posto di quello di base.
static func of_stage(stage: int) -> Dictionary:
	return BY_STAGE.get(stage, {})
