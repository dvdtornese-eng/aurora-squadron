extends SceneTree
## Memoria del gioco nel menu e in ogni quadro, letta dal motore: immagini sulla scheda grafica, altri dati grafici, memoria del programma.
## xvfb-run -a godot --path . --script res://tests/platforms/prova_memoria.gd [-- quadri=1,6,11 massimo=700]
## Con `massimo` la prova fallisce se le immagini superano quei megabyte. Serve uno schermo (anche finto): senza, il motore non le carica.

var _stages: PackedInt32Array = [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11]
var _limit := INF
var _i := -1
var _frames := 0
var _worst := 0.0


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=")
		if kv[0] == "quadri":
			_stages = PackedInt32Array(Array(kv[1].split(",")).map(func(s: String) -> int: return int(s)))
		elif kv[0] == "massimo":
			_limit = float(kv[1])
	root.add_child((load("res://scenes/boot/main.tscn") as PackedScene).instantiate())


func _process(_d: float) -> bool:
	_frames += 1
	if _frames < 12:
		return false
	_frames = 0
	_print("menu" if _i < 0 else "quadro %d" % _stages[_i])
	_i += 1
	if _i >= _stages.size():
		print("TUTTO BENE" if _worst <= _limit else "TROPPA MEMORIA: %d MB, il massimo è %d" % [_worst, _limit])
		quit(0 if _worst <= _limit else 1)
		return true
	root.get_node("Profile").tutorial_done = true
	root.get_node("Game").start(_stages[_i])
	return false


func _print(what: String) -> void:
	const MB := 1048576.0
	var textures := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED) / MB
	var buffers := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_BUFFER_MEM_USED) / MB
	_worst = maxf(_worst, textures)
	print("%-10s immagini %4d MB   altro %3d MB   programma %4d MB" % [what, textures, buffers, OS.get_static_memory_usage() / MB])
