extends Node
## Misura il costo del sistema VFX con il laboratorio in "carico massimo" (14 esplosioni al secondo).
##   godot --path . --rendering-method mobile res://tests/vfx/bench_vfx.tscn
## Su un computer con scheda grafica stampa anche il tempo della scheda; con un renderer software quel numero non conta.

const WARMUP: int = 90
const FRAMES: int = 300


func _ready() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var lab: Node = preload("res://scenes/effects/vfx_lab.tscn").instantiate()
	add_child(lab)
	lab.get_node("Hud").visible = false     # i pulsanti falserebbero il conto delle chiamate
	var viewport: RID = get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(viewport, true)
	print("%s, %s, %s" % [RenderingServer.get_video_adapter_name(), RenderingServer.get_current_rendering_method(), get_viewport().get_visible_rect().size])
	for id: StringName in [&"impact_metal", &"explosion_fighter", &"explosion_bomber", &"explosion_boss"] as Array[StringName]:
		var t0: int = Time.get_ticks_usec()
		for i: int in 50:
			Vfx.play(id, Vector2(300, 300))
		print("play(%s): %.0f µs" % [id, (Time.get_ticks_usec() - t0) / 50.0])
		Vfx.clear()
	for q: int in 4:
		Vfx.set_quality(q as Vfx.Quality)
		Vfx.clear()
		lab.battle = true
		lab.stress = true
		var gpu: float = 0.0
		var calls: float = 0.0
		var particles: int = 0
		var vfx_us: float = 0.0
		for i: int in WARMUP + FRAMES:
			await get_tree().process_frame
			if i < WARMUP:
				continue
			gpu += RenderingServer.viewport_get_measured_render_time_gpu(viewport)
			calls += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
			particles = maxi(particles, Vfx.stats().particles)
			var t0: int = Time.get_ticks_usec()
			Vfx._process(0.0)
			vfx_us += Time.get_ticks_usec() - t0
		print("%-6s  particelle max %4d   chiamate di disegno %3.0f   aggiornamento VFX %4.0f µs   scheda grafica %.2f ms" % [Vfx.Quality.keys()[q], particles, calls / FRAMES, vfx_us / FRAMES, gpu / FRAMES])
	get_tree().quit()
