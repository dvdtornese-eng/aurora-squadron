extends SceneTree
## Decolla dal menu, vola un quadro con il pilota automatico usando a turno tutte le mosse speciali, e poi lo ricomincia; scrive a che punto è, per prova_shader.sh.
## -- quadro=1 secondi=110 qualita=3      le luci ci sono da 3 (alta) in su; 2 è quella dei telefoni

const AGAIN := 25.0      # secondi del secondo volo

var _opt := {"quadro": "1", "secondi": "110", "qualita": "3"}
var _main: Node
var _sim: Sim
var _flights := 0
var _moves := 0


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		_opt[a.get_slice("=", 0)] = a.get_slice("=", 1)
	root.size = Vector2i(270, 480)
	root.get_node("Settings").quality = int(_opt.qualita)
	root.get_node("Profile").tutorial_done = true
	_main = (load("res://scenes/boot/main.tscn") as PackedScene).instantiate()
	root.add_child(_main)


func _process(_delta: float) -> bool:
	var sim: Sim = root.get_node("Game").sim
	if sim == null or sim == _sim and sim.time > (float(_opt.secondi) if _flights == 1 else AGAIN):
		if _flights == 2:
			return true
		_main.ui.play_requested.emit(int(_opt.quadro), &"vega")      # finché non decolla le altre richieste non contano
		return false
	if sim != _sim:
		_sim = sim
		_flights += 1
		sim.rng.seed = 7
	sim.lives = sim.max_lives
	sim.input_target = Vector2(K.W / 2.0 + 90.0 * sin(sim.time * 0.8), sim.field_h - 130.0)
	if sim.special_t <= 0.0 and sim.playing and sim.time > 2.0 and _moves < Specials.KINDS.size():
		sim.pilot.special = Specials.KINDS[_moves]
		sim.pilot.special_rank = Powers.MAX
		sim.charge = 1.0
		_moves += int(sim.use_special())
	if sim.time > 0.2:
		printerr("@@ volo %d, secondo %.1f, mossa %s" % [_flights, sim.time, sim.pilot.special])
	return false
