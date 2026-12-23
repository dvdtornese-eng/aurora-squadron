extends SceneTree
## Rifà i quadretti della mappa dei voli: ogni luogo visto dall'alto, dal suo vero terreno. Su una copia del progetto già importata:
##   xvfb-run -a godot --path . --rendering-driver opengl3 -s res://tools/mappa_luoghi.gd -- [luoghi=1,12] [scelte=6]
## Scrive assets/ui/saga/place_NN.webp, da riportare nel repository. Con «scelte» scatta più punti per luogo in user://luoghi, per scegliere
## quello da mettere in DOVE: ci vogliono coste, strade, isole, e niente di spezzato al centro, dove passa il sentiero.

const VIEW := Vector2(864, 1200)
## Con uno schermo finto più piccolo di così il quadretto esce tagliato (xvfb-run parte da 1280 x 1024).
const ZOOM := 0.8
const SIZE := Vector2i(540, 750)
const QUALITY := 0.62
## Da che punto della mappa si guarda ogni luogo.
const DOVE: Dictionary[int, float] = {
	1: 3350.0, 2: 1320.0, 3: 2617.0, 4: 1870.0, 5: 1250.0, 6: 3100.0, 7: 1870.0, 8: 3100.0, 9: 1250.0, 10: 1250.0,
	11: 2480.0, 12: 1250.0, 13: 2480.0, 14: 1870.0, 15: 640.0, 21: 5210.0, 22: 5210.0, 23: 2617.0, 24: 3916.0, 25: 5210.0, 26: 662.0, 27: 2797.0,
}


func _initialize() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		args[a.get_slice("=", 0)] = a.get_slice("=", 1)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	root.size = Vector2i(VIEW * ZOOM)
	var places: Array = Array(args.luoghi.split(",")).map(func(s: String) -> int: return int(s)) if args.has("luoghi") else Array(Sorties.PLACES)
	DirAccess.make_dir_recursive_absolute("user://luoghi")
	DirAccess.make_dir_recursive_absolute("res://assets/ui/saga")
	for n: int in places:
		await _place(n, int(args.get("scelte", 0)))
	quit()


func _place(n: int, choices: int) -> void:
	var scenery: WorldScenery = load("res://scenes/environments/world_scenery.tscn").instantiate()
	root.add_child(scenery)
	await process_frame
	scenery.setup(StringName(Campaign.stage(n).scenery), VIEW, WorldScenery.Quality.HIGH)
	root.canvas_transform = Transform2D(0.0, Vector2.ONE * ZOOM, 0.0, (VIEW * 0.5 - WorldScenery.FIELD_CENTER) * ZOOM)
	for layer: CanvasItem in [scenery.clouds, scenery.above, scenery.cloud_shadows, scenery.veil]:
		layer.hide()
	scenery.theme.lightning = 0.0
	var all: PackedFloat32Array = [DOVE.get(n, 0.0)]
	if choices > 0:
		all.clear()
		for i in choices:
			all.append(200.0 + i * (scenery.map.length - 400.0) / choices)
	for at in all:
		scenery.set_scroll(at, 0.0, 1.0)
		for i in 4:
			await process_frame
		var image := root.get_texture().get_image()
		image.resize(SIZE.x, SIZE.y, Image.INTERPOLATE_LANCZOS)
		var file := "user://luoghi/%02d_%05d.png" % [n, int(at)] if choices > 0 else "res://assets/ui/saga/place_%02d.webp" % n
		if choices > 0:
			image.save_png(file)
		else:
			image.save_webp(file, true, QUALITY)
		print(file)
	scenery.free()
