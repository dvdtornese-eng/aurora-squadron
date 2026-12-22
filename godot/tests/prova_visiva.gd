extends SceneTree
## Gioca un quadro con il pilota automatico e salva delle immagini, per guardare la grafica senza schermo.
## xvfb-run godot --path . --script res://tests/prova_visiva.gd -- quadro=1 salto=0.0 ogni=2.0 quante=6 cartella=/tmp/foto [boss] [pilota=vega]
## Per un filmato con l'audio: --write-movie /tmp/clip.avi --quit-after <fotogrammi>, e ogni=999 disegna=9999.

var _opt := {"quadro": "1", "salto": "0", "ogni": "2", "quante": "6", "cartella": "/tmp/foto", "pilota": "vega", "misura": "1080x1920", "gun": "0", "disegna": "0.6"}
var _main: Node
var _shots := 0
var _t := 0.0
var _started := false


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=")
		_opt[kv[0]] = kv[1] if kv.size() > 1 else "1"
	DirAccess.make_dir_recursive_absolute(_opt.cartella)
	var m: PackedStringArray = _opt.misura.split("x")
	root.size = Vector2i(int(m[0]), int(m[1]))
	_main = (load("res://scenes/boot/main.tscn") as PackedScene).instantiate()
	root.add_child(_main)


func _game() -> Node:
	return root.get_node("Game")


func _process(_delta: float) -> bool:
	var game := _game()
	if not _started:
		_started = true
		root.get_node("Profile").pilot = StringName(_opt.pilota)
		root.get_node("Profile").tutorial_done = true
		game.start(int(_opt.quadro))
		var s: Sim = game.sim
		s.rng.seed = 7
		s.scroll = s.stage_length * float(_opt.salto)
		while s.next_cue < s.script_cues.size() and s.script_cues[s.next_cue].at < float(_opt.salto):
			s.next_cue += 1
		if _opt.has("boss"):
			s.scroll = s.stage_length - 20.0
			s.next_cue = s.script_cues.size()
		s.fade = 0.0
		s.fade_dir = 0
		s.banner_t = 0.0
		return false
	var sim: Sim = game.sim
	sim.lives = sim.max_lives
	if int(_opt.gun) > 0:
		sim.boost = int(_opt.gun) - 1
		sim.boost_t = 10.0
	_pilot(sim)
	_t += _delta
	# Senza scheda grafica disegnare è lento: si disegna solo poco prima di ogni foto, il gioco intanto va avanti.
	RenderingServer.render_loop_enabled = _t > float(_opt.ogni) * (_shots + 1) - float(_opt.disegna)
	if _t >= float(_opt.ogni) * (_shots + 1):
		_shots += 1
		root.get_texture().get_image().save_jpg("%s/%s_%02d.jpg" % [_opt.cartella, _opt.quadro, _shots], 0.92)
		print("foto %d  scorrimento %d  nemici %d+%d  colpi %d" % [_shots, sim.scroll, sim.air.size(), sim.ground.size(), sim.enemy_shots.size()])
	return _shots >= int(_opt.quante)


func _pilot(s: Sim) -> void:
	var goal := Vector2(K.W / 2.0 + 70.0 * sin(s.time * 0.9), s.field_h - 130.0)
	if s.boss != null:
		goal.x = s.boss.x + 60.0 * sin(s.time)
	elif not s.air.is_empty():
		# Punta il nemico più vicino davanti a sé, con un'ondulazione che lo fa sembrare guidato da una persona.
		var near: Enemy = null
		for e in s.air:
			if e.y > 20.0 and e.y < s.player.y - 60.0 and (near == null or absf(e.x - s.player.x) < absf(near.x - s.player.x)):
				near = e
		if near != null:
			goal = Vector2(near.x, s.field_h - 150.0 + 30.0 * sin(s.time * 0.7))
	for it in s.pickups:
		goal = Vector2(it.x, clampf(it.y, 250.0, s.field_h - 60.0))
	s.input_target = s.input_target.lerp(goal, 0.12) if s.input_target.is_finite() else goal
