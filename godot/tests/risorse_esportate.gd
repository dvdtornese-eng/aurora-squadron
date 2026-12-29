extends SceneTree
## Stampa tutti i valori delle risorse .tres date come argomenti. tools/esporta_web.sh lo lancia sul progetto e sul pacco
## esportato e confronta: un valore perso nell'esportazione (è successo con le proprietà Packed...Array che avevano [] come
## valore iniziale) non dà errori nell'editor ma spegne effetti e terreni nel gioco pubblicato.

const SKIP := ["resource_path", "script", "resource_local_to_scene", "resource_name"]


func _initialize() -> void:
	for file in OS.get_cmdline_user_args():
		var r: Resource = load(file)
		if r == null:
			print("RISORSA ", file, " MANCA")
			continue
		for p in r.get_property_list():
			if p.usage & PROPERTY_USAGE_STORAGE and p.name not in SKIP and not String(p.name).begins_with("metadata/"):
				print("RISORSA ", file, " ", p.name, " = ", _text(r.get(p.name)))
	quit()


func _text(v: Variant) -> String:
	if v is Resource:
		return "<%s>" % (v as Resource).resource_path
	if v is Array:
		return str((v as Array).map(_text))
	return var_to_str(v)
