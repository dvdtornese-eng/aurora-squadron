extends SceneTree
## Niente cartone (ART-BIBLE-2D.md, «Volume»): ogni attore che vola, si libera o sta a terra e in mare deve avere la misura di quanto è piatto,
## presa dalla geometria con strumenti/bestiario/rilievo.py, e restare sotto il tetto. Un disegno nuovo senza misura non passa.
##   godot --headless --path . --script res://tests/collaudo/prova_volume.gd

const FOLDERS: Array[String] = ["enemies/raiders", "enemies/mutation", "enemies/machines", "enemies/invasion", "enemies/rescue",
	"enemies/ground", "enemies/sea", "enemies/rocks", "bosses", "zombies", "effects/armory"]
## Parte del contorno che guarda dritta verso chi gioca: oltre, è un ritaglio di cartone.
const TOP := 0.45
## Non sono masse: relitti schiacciati, bagliori, pale sfocate, raggi, la striscia dei cingoli, le sagome sott'acqua
## e la pelle dei tentacoli (il rilievo lo fa il gioco).
const NOT_BODIES: Array[String] = ["_dead", "glow_", "rotor", "_beam", "tread", "_debris", "_under", "_skin"]

var failures := 0


func _initialize() -> void:
	var seen := 0
	for folder in FOLDERS:
		var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/%s/manifest.json" % folder))
		for id: String in data:
			if NOT_BODIES.any(func(s: String) -> bool: return id.contains(s)):
				continue
			seen += 1
			var d: Dictionary = data[id]
			if not d.has("piatto"):
				_fail("%s/%s: manca la misura del volume (strumenti/bestiario/rilievo.py)" % [folder, id])
			elif float(d.piatto) > TOP:
				_fail("%s/%s: piatto %.2f, il tetto è %.2f" % [folder, id, d.piatto, TOP])
	print("Volume: %d disegni controllati, %d fuori" % [seen, failures])
	quit(1 if failures else 0)


func _fail(text: String) -> void:
	failures += 1
	printerr(text)
