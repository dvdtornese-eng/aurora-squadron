extends SceneTree
## I copioni degli undici quadri devono restare identici a quelli del gioco JavaScript da cui derivano:
## stesse comparse, stesso punto, stesso seme. Le impronte vengono da buildScript() di aurora-squadron/src/spawn.js.
## godot --headless --path . --script res://tests/prova_confronto_js.gd

const REFERENCE := [
	[126, "35e458a5f17c7271d64bb6c9f6528686"],
	[127, "1bb1d1654b05625038c99e75c60a3233"],
	[130, "c078e1c9a3499e3106e99db2df0f1266"],
	[132, "7ce52a956c320ab26b6faefc2576d3d1"],
	[143, "175682900f6339f96a699c5e4fe89744"],
	[136, "67eca938d006f4fce69c6e36522266dc"],
	[132, "b81b67ad6b0cdb39a6f35946a8867ca7"],
	[132, "f7dc3687efb80c7add1a3bf12c123857"],
	[160, "48abe457b045a1ecfa9b5acc37d153c0"],
	[141, "d2e4fe12fb6ba2fd813e9f0f654a9402"],
	[140, "5f2efc6edabd407af47de87ab5b4e163"],
]


func _init() -> void:
	var wrong := 0
	for i in REFERENCE.size():
		var parts := PackedStringArray()
		for c in Screenplay.build(Campaign.stage(i + 1)):
			parts.append("%d:%d:%s" % [roundi(c.at * 1e6), c.rng_seed, c.beat])
		if parts.size() != REFERENCE[i][0] or ",".join(parts).md5_text() != REFERENCE[i][1]:
			wrong += 1
			printerr("NO  quadro %d diverso dall'originale" % (i + 1))
	print("TUTTO BENE" if wrong == 0 else "ERRORI: %d" % wrong)
	quit(1 if wrong > 0 else 0)
