extends Node
## Ogni quadro e il suo boss, e le ondate di zombie (la marea), dentro il browser vero, con il motore ridotto e i pacchi scaricati dal sito.
## Lo aggiunge tests/platforms/giro_browser.sh a una copia del gioco: nella versione pubblicata non c'è.

const FLIGHT_SECONDS := 9.0
const BOSS_SECONDS := 9.0

var _frames := 0
var _seconds := 1.0


func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	_run.call_deferred()


func _run() -> void:
	Profile.load_from("user://giro_browser.json")
	Profile.tutorial_done = true
	var stages: Array = range(1, 12) + [Survival.STAGE]
	if FileAccess.file_exists("res://giro_quadri.json"):      # per provarne solo alcuni: [1, 20]
		stages = JSON.parse_string(FileAccess.get_file_as_string("res://giro_quadri.json"))
	for stage: int in stages:
		print("GIRO quadro %d" % stage)
		var asked := Time.get_ticks_msec()
		get_tree().current_scene.ui.play_requested.emit(stage, Profile.pilot)
		if stage == 1:
			await get_tree().create_timer(0.5).timeout
			print("GIRO foto attesa")
		while Game.state != Game.State.PLAY:
			await get_tree().process_frame
		print("GIRO quadro %d: decollo dopo %.1f secondi" % [stage, (Time.get_ticks_msec() - asked) / 1000.0])
		await _fly(FLIGHT_SECONDS, 10.0)
		print("GIRO foto volo%d" % stage)
		print("GIRO quadro %d: %.0f fotogrammi al secondo" % [stage, _frames / _seconds])
		if stage == 1 and str(JavaScriptBridge.get_interface("location").search) == "?computer":
			await _hands()
		var music := Audio.lettore_musica
		print("GIRO quadro %d: musica «%s» a %.1f secondi, la suona %s" % [stage, music.corrente(), music.posizione(),
				"il browser" if music.dal_browser() else "il motore"])
		if Game.sim.survival != null:
			Game.sim.survival.wave = Survival.TIDE_EVERY - 1
			Game.sim.survival.rest(Game.sim, 0.1)
		else:
			Game.sim.scroll = Game.sim.stage_length - 20.0
			Game.sim.next_cue = Game.sim.script_cues.size()
		await _fly(BOSS_SECONDS, 0.0)
		print("GIRO foto boss%d" % stage)
		if Game.sim.survival != null:      # le ondate non hanno boss: deve essere arrivata la marea
			if not Game.sim.survival.is_tide(Game.sim.survival.wave):
				push_error("quadro %d, la marea non è arrivata" % stage)
		elif Game.sim.boss == null:
			push_error("quadro %d, il boss non è arrivato" % stage)
		else:
			BossFight.bomb(Game.sim)
			while Game.sim.boss != null and Game.sim.boss.phase == Boss.Phase.FIGHT:
				BossFight.bomb(Game.sim)
			await _fly(2.5, 0.0)
			print("GIRO foto fine%d" % stage)
		Game.to_menu()
		await get_tree().process_frame
	print("GIRO finito")


## `faster` fa scorrere il copione più in fretta del vero, per incontrare più nemici.
func _fly(seconds: float, faster: float) -> void:
	var t := 0.0
	var start := Time.get_ticks_usec()
	_frames = 0
	while t < seconds and Game.sim != null:
		Game.sim.lives = Game.sim.max_lives
		Game.sim.shield = 5.0
		if Game.sim.boss == null:
			Game.sim.scroll += faster
		t += get_process_delta_time()
		await get_tree().process_frame
		_frames += 1
	_seconds = (Time.get_ticks_usec() - start) / 1e6


## Tastiera e mouse veri: a ogni «GIRO mano» giro_browser.cjs fa quel gesto nella finestra, e qui si guarda se il gioco ha risposto.
func _hands() -> void:
	var sim: Sim = Game.sim
	sim.bombs = 9
	sim.missile_stock = 9
	var was := {}      # com'era prima del gesto: un dizionario, perché le funzioni qui sotto tengono una copia delle variabili semplici
	var wide := DisplayServer.window_get_size()
	var gestures := [
		["sinistra", func() -> bool: return sim.player.x < was.at.x - 20.0],
		["d", func() -> bool: return sim.player.x > was.at.x + 20.0],
		["su", func() -> bool: return sim.player.y < was.at.y - 20.0],
		["mouse", func() -> bool: return sim.player.x < was.at.x - 20.0],
		["bomba", func() -> bool: return sim.bombs < was.bombs],
		["missili", func() -> bool: return sim.missile_stock < was.missiles],
		["destro", func() -> bool: return sim.bombs < was.bombs],
		["clic", func() -> bool: return sim.missile_stock < was.missiles],
		["preciso", func() -> bool: return Input.is_action_pressed(&"precise")],
		["intero", func() -> bool: return DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN],
		["finestra", func() -> bool: return DisplayServer.window_get_mode() != DisplayServer.WINDOW_MODE_FULLSCREEN],
		["pausa", func() -> bool: return Game.state == Game.State.PAUSE],
		["riprendi", func() -> bool: return Game.state == Game.State.PLAY],
	]
	for g: Array in gestures:
		was.at = Vector2(sim.player.x, sim.player.y)
		was.bombs = sim.bombs
		was.missiles = sim.missile_stock
		print("GIRO mano " + g[0])
		var left := 15.0
		while left > 0.0 and not g[1].call():
			sim.lives = sim.max_lives
			sim.shield = 5.0
			left -= get_process_delta_time()
			await get_tree().process_frame
		if left > 0.0:
			print("GIRO risposta %s: sì" % g[0])
		else:
			push_error("il gioco non risponde a «%s»: aereo da %s a %s, diretto a %s" % [g[0], was.at, Vector2(sim.player.x, sim.player.y), sim.input_target])
		await get_tree().create_timer(1.5).timeout
	print("GIRO finestra %s, all'inizio %s" % [DisplayServer.window_get_size(), wide])
