extends SceneTree
## Il mare sta fermo sotto l'aereo: xvfb-run -a godot --path . --rendering-driver opengl3 -s res://tests/environments/prova_mare.gd
## Le onde si muovono sul posto. Se tutti gli strati d'acqua scivolano dalla stessa parte sembra che si muova il mare, non l'aereo.
## A inquadratura ferma si cerca di quanto si è spostata la trama dell'acqua in un po' di tempo.

const VIEW := Vector2(360, 640)
const PLACES := {&"midway": 7650.0, &"santa_cruz": 400.0}      ## mare aperto, calmo e in burrasca
const WAIT := 0.5
const REACH := 8                  ## unità cercate in ogni direzione
const LIMIT := 2.0                ## unità al secondo


func _initialize() -> void:
	root.size = Vector2i(VIEW * 2.0)
	root.canvas_transform = Transform2D(0.0, Vector2.ONE * 2.0, 0.0, Vector2.ZERO)
	var failed := 0
	for level: StringName in PLACES:
		for quality: WorldScenery.Quality in WorldScenery.Quality.values():
			var speed: float = (await _slide(level, quality)).length() / WAIT
			print("%s, qualità %d: l'acqua scivola di %.1f unità al secondo" % [level, quality, speed])
			if speed > LIMIT:
				failed += 1
				printerr("FALLITO: il mare corre rispetto alla terra")
	quit(1 if failed > 0 else 0)


func _slide(level: StringName, quality: WorldScenery.Quality) -> Vector2:
	var scenery: WorldScenery = load("res://scenes/environments/world_scenery.tscn").instantiate()
	root.add_child(scenery)
	await process_frame
	scenery.setup(level, VIEW, quality)
	for layer: CanvasItem in [scenery.clouds, scenery.above, scenery.cloud_shadows, scenery.veil]:
		layer.hide()
	scenery.theme.lightning = 0.0
	var before := await _photo(scenery, PLACES[level], 5.0)
	var after := await _photo(scenery, PLACES[level], WAIT)
	scenery.free()
	return _shift(before, after)


## Un pixel per unità, in grigio.
func _photo(scenery: WorldScenery, distance: float, delta: float) -> Image:
	scenery.set_scroll(distance, 0.0, delta)
	for i in 3:
		await process_frame
	var image := root.get_texture().get_image()
	image.convert(Image.FORMAT_L8)
	image.resize(int(VIEW.x), int(VIEW.y), Image.INTERPOLATE_BILINEAR)
	return image


func _shift(a: Image, b: Image) -> Vector2:
	var best := Vector2.ZERO
	var least := INF
	var one := a.get_data()
	var two := b.get_data()
	var w := a.get_width()
	for dy in range(-REACH, REACH + 1):
		for dx in range(-REACH, REACH + 1):
			var sum := 0.0
			for y in range(40, a.get_height() - 40, 7):
				for x in range(20, w - 20, 5):
					sum += absf(one[y * w + x] - two[(y + dy) * w + x + dx])
			if sum < least:
				least = sum
				best = Vector2(dx, dy)
	return best
