extends SceneTree
## Tempo di calcolo per fotogramma (regole + scena), senza disegno: dice quanto resta per la grafica.
## godot --headless --path . --fixed-fps 60 --script res://tests/prova_prestazioni.gd -- quadro=11 [salto=0.6] [secondi=60] [boss]
## quadro=20 ondata=17 misura le ondate di zombie, che ripartono da lì ogni volta che finiscono.
## La fluidità vera si misura solo su un dispositivo con scheda grafica.

var _opt := {"quadro": "11", "salto": "0.6", "secondi": "60"}
var _ready_ := false
var _t := 0.0
var _last := 0
var _ms := PackedFloat32Array()
var _peak := 0


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=")
		_opt[kv[0]] = kv[1] if kv.size() > 1 else "1"
	Engine.max_fps = 0
	root.add_child((load("res://scenes/boot/main.tscn") as PackedScene).instantiate())


func _process(_d: float) -> bool:
	var game := root.get_node("Game")
	if not _ready_:
		_ready_ = true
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
		if s.survival != null:
			s.survival.wave = int(_opt.get("ondata", "1")) - 1
			s.survival.wave_cleared.connect(func(_n: int) -> void: s.survival.wave -= 1)
		return false
	var now := Time.get_ticks_usec()
	if _last > 0 and _t > 1.0:
		_ms.append((now - _last) / 1000.0)
	_last = now
	var sim: Sim = game.sim
	sim.lives = sim.max_lives
	sim.boost = 4
	sim.boost_t = 10.0
	sim.input_target = Vector2(K.W / 2.0 + 90.0 * sin(sim.time * 0.8), sim.field_h - 130.0)
	_peak = maxi(_peak, sim.air.size() + sim.ground.size() + sim.enemy_shots.size() + sim.player_shots.size())
	_t += 1.0 / 60.0
	if _t < float(_opt.secondi):
		return false
	_ms.sort()
	var tot := 0.0
	for v in _ms:
		tot += v
	print("quadro %s%s  fotogrammi %d  medio %.2f ms  95%% sotto %.2f  99%% sotto %.2f  peggiore %.2f  oggetti al massimo %d" % [_opt.quadro,
			" boss" if _opt.has("boss") else "", _ms.size(), tot / _ms.size(), _ms[int(_ms.size() * 0.95)], _ms[int(_ms.size() * 0.99)], _ms[-1], _peak])
	var late: Array = load("res://scripts/view/sprite_library.gd").late
	print("  immagini lette in volo: %s" % ("nessuna" if late.is_empty() else ", ".join(late)))
	return true
