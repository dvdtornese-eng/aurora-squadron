extends SceneTree
## Fotografa le mosse speciali nella scena vera: per guardarle, e per rifare le immagini del negozio dei poteri (docs/POTERI.md).
## xvfb-run -a godot --path . --fixed-fps 60 --script res://tests/foto_poteri.gd -- piloti=mei,sora grado=3 istanti=0.35,0.7 cartella=/tmp/poteri
##     [misura=1080x1920] [quadro=3] [negozio]      negozio: scrive assets/ui/art/powers/<pilota>.webp, un solo istante, senza comandi a video

## L'istante più bello di ogni mossa, come parte della sua durata.
const BEST: Dictionary[StringName, float] = {
	&"lance": 0.3, &"strike": 0.27, &"storm": 0.40, &"chrono": 0.2, &"swarm": 0.36, &"nova": 0.10, &"guard": 0.25, &"slash": 0.468,
	&"dragon": 0.27, &"tide": 0.17, &"rift": 0.4, &"rain": 0.42, &"ice": 0.12, &"cyclone": 0.2, &"bloom": 0.045,
}
## Dove finisce in basso il ritaglio, come parte dello schermo: sotto ci va il nome.
const LOW: Dictionary[StringName, float] = {&"rift": 0.70, &"dragon": 0.56, &"slash": 0.56, &"rain": 0.62, &"cyclone": 0.80, &"ice": 0.66, &"storm": 0.78, &"bloom": 0.84}
const SHOP := Vector2i(720, 560)

var _opt := {"piloti": "all", "grado": "2", "istanti": "", "cartella": "/tmp/poteri", "misura": "1080x1920", "quadro": "3"}


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=")
		_opt[kv[0]] = kv[1] if kv.size() > 1 else "1"
	_run.call_deferred()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(_opt.cartella)
	var m: PackedStringArray = _opt.misura.split("x")
	root.size = Vector2i(int(m[0]), int(m[1]))
	var main: Node = (load("res://scenes/boot/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await process_frame
	if _opt.has("negozio"):
		(main.ui as CanvasLayer).hide()
	var profile: Node = root.get_node("Profile")
	profile.tutorial_done = true
	var who: Array = Campaign.PILOT_IDS if _opt.piloti == "all" else Array(_opt.piloti.split(",")).map(func(p: String) -> StringName: return StringName(p))
	for id: StringName in who:
		await _shoot(id)
	quit()


func _shoot(id: StringName) -> void:
	var game: Node = root.get_node("Game")
	root.get_node("Profile").pilot = id
	RenderingServer.render_loop_enabled = false
	game.start(int(_opt.quadro))
	var s: Sim = game.sim
	s.rng.seed = 7
	s.fade = 0.0
	s.fade_dir = 0
	s.crate_t = INF
	for i in 2400:      # si aspetta una scena piena
		s.inv = 9.0
		s.gun_cd = 1.0
		s.banner_t = 0.0
		s.input_target = Vector2(K.W * 0.5, s.field_h * 0.74)
		await process_frame
		if i > 200 and Arsenal.targets(s).size() >= 6 and s.enemy_shots.size() >= 6:
			break
	s.pilot.special_rank = int(_opt.grado)
	if _opt.has("negozio"):
		_stage(s)
	s.charge = 1.0
	s.use_special()
	s.banner_t = 0.0
	var moments: Array = [BEST[s.pilot.special]] if _opt.istanti == "" else Array(_opt.istanti.split(",")).map(func(t: String) -> float: return float(t))
	var n := 0
	for at: float in moments:
		while s.special_t > 0.0 and 1.0 - s.special_t / s.special_time < at:
			s.gun_cd = 1.0 if s.pilot.special in [&"guard", &"bloom", &"rain"] else s.gun_cd
			s.input_target = Vector2(K.W * 0.5, s.field_h * 0.74)
			s.foe.clear()
			RenderingServer.render_loop_enabled = 1.0 - s.special_t / s.special_time > at - 0.5 / s.special_time
			await process_frame
		RenderingServer.render_loop_enabled = true
		await RenderingServer.frame_post_draw
		var picture := root.get_texture().get_image()
		n += 1
		if _opt.has("negozio"):
			_for_shop(picture, id, LOW.get(s.pilot.special, 0.88))
		else:
			picture.save_jpg("%s/%s_%s_%d_%d.jpg" % [_opt.cartella, id, s.pilot.special, int(_opt.grado), n], 0.9)
	print("%s %s grado %s: %d foto, %d disegni" % [id, s.pilot.special, _opt.grado, n, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])


## Una scena uguale per tutti: otto caccia che resistono davanti al muso e una manciata di colpi.
func _stage(s: Sim) -> void:
	for e in s.air + s.ground:
		e.gone = true
	s.enemy_shots.clear()
	s.foe.clear()
	s.script_cues.clear()
	for i in 8:
		var e := Spawner.new_enemy(Enemy.Kind.FIGHTER, &"hornet", 90.0, 13.0, 0)
		e.x = 62.0 + (i % 4) * 78.0
		e.y = s.field_h * (0.26 if i < 4 else 0.40) + 14.0 * (i % 2)
		e.v0 = 16.0
		e.cd = 99.0
		s.add_air(e)
	for i in 40 if s.pilot.special == &"bloom" else 12:
		s.add_enemy_shot(40.0 + (i * 97) % 290, s.field_h * (0.44 + 0.027 * ((i * 5) % 9)), -14.0 + 28.0 * (i % 2), 46.0)


## Il pezzo di schermo attorno alla mossa, alla misura del negozio.
func _for_shop(picture: Image, id: StringName, low: float) -> void:
	var w := picture.get_width()
	var h := w * SHOP.y / SHOP.x
	picture = picture.get_region(Rect2i(0, roundi(picture.get_height() * low) - h, w, h))
	picture.resize(SHOP.x, SHOP.y, Image.INTERPOLATE_LANCZOS)
	picture.save_webp("res://assets/ui/art/powers/%s.webp" % id, true, 0.8)
