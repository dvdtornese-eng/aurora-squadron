extends SceneTree
## I rumori continui (motore dell'aereo, nemici, mare, tempo, allarme della vita bassa) si sentono solo mentre si vola.
## Una sentinella guarda ogni fotogramma di un percorso vero: se il mondo è fermo da un po', per qualunque motivo (pausa, storia,
## caricamento, rapporto, menu, o una schermata che ancora non esiste), nessun ciclo deve restare acceso.
## godot --headless --audio-driver Dummy --path . --script res://tests/audio/prova_silenzio.gd

## Secondi concessi alle sfumature prima di pretendere silenzio (e, al contrario, il motore).
const GRACE := 2.0
const SAVE := "user://silenzio_profilo.json"

var _errors := 0
var _game: Node
var _cicli: Node
var _main: Node
## La sentinella: dove siamo, da quanto il mondo è fermo o si muove, e cosa ha trovato di sbagliato.
var _place := ""
var _last_sim: Sim
var _last_time := -1.0
var _since := 0
var _was_flying := false
var _noisy := {}
var _mute := {}


func _initialize() -> void:
	for f in ["", ".bak", ".tmp"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE + f))
	_run.call_deferred()


func _check(ok: bool, what: String, more: Variant = "") -> void:
	if not ok:
		_errors += 1
	print("%s  %s %s" % ["OK" if ok else "NO", what, "" if ok else str(more)])


## I lettori dei cicli che in questo momento suonano davvero.
func _sounding() -> Array[StringName]:
	var out: Array[StringName] = []
	for c: RefCounted in _cicli._tutti:
		var player: Node = c.mobile if c.mobile != null else c.fisso
		if player.playing and not player.stream_paused:
			out.append(c.evento)
	return out


## Nessun lettore di ciclo è messo in pausa dal motore: nel browser quella pausa è una velocità zero, che non tutti rispettano.
func _held() -> Array[StringName]:
	var out: Array[StringName] = []
	for c: RefCounted in _cicli._tutti:
		var player: Node = c.mobile if c.mobile != null else c.fisso
		if player.stream_paused:
			out.append(c.evento)
	return out


func _watch() -> void:
	var sim: Sim = _game.sim
	# Una partita appena creata non si è ancora mossa.
	var moving: bool = sim != null and sim == _last_sim and sim.time != _last_time
	_last_sim = sim
	_last_time = sim.time if sim != null else -1.0
	var flying: bool = moving and sim.playing and _game.state == _game.State.PLAY
	if flying != _was_flying:
		_was_flying = flying
		_since = Time.get_ticks_msec()
	if Time.get_ticks_msec() - _since < GRACE * 1000.0:
		return
	var heard := _sounding()
	if not flying and not heard.is_empty():
		_noisy[_place] = heard
	if flying and _cicli.ciclo(&"motore") == null:
		_mute[_place] = heard


## Aspetta `seconds` secondi veri, o finché `done` è vero, con la sentinella accesa. Falso se `done` non arriva.
func _run_for(seconds: float, done := Callable(), each := Callable()) -> bool:
	var until := Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < until:
		if done.is_valid() and done.call():
			return true
		if each.is_valid():
			each.call()
		await process_frame
		_watch()
	return done.is_valid() and done.call()


func _run() -> void:
	_game = root.get_node("Game")
	_cicli = root.get_node("Audio").cicli
	var profile := root.get_node("Profile")
	profile.load_from(SAVE)
	profile.tutorial_done = true
	_main = (load("res://scenes/boot/main.tscn") as PackedScene).instantiate()
	root.add_child(_main)
	await process_frame
	var view: Node = _main.get_node("GameView")
	var open := func() -> StringName: return _main.ui.top().id if _main.ui.top() != null else &""

	_place = "in volo"
	_game.start(3)
	await _run_for(4.0, Callable(), _survive)
	_check(_sounding().has(&"motore_giocatore_ciclo"), "in volo il motore si sente", _sounding())

	_place = "pausa"
	_game.pause()
	await _run_for(3.0)
	_check(_sounding().is_empty(), "in pausa nessun rumore continuo", _sounding())
	_check(_held().is_empty(), "e nessuno è solo «messo in pausa»: sono fermi davvero", _held())
	_game.resume()
	await _run_for(3.0, Callable(), _survive)
	_check(_sounding().has(&"motore_giocatore_ciclo"), "alla ripresa il motore torna", _sounding())

	_place = "mondo fermo"
	view.set_process(false)
	await _run_for(3.0)
	_check(_sounding().is_empty(), "se il mondo si ferma per qualsiasi motivo i rumori si spengono", _sounding())
	view.set_process(true)
	await _run_for(3.0, Callable(), _survive)
	_check(_sounding().has(&"motore_giocatore_ciclo"), "e tornano quando si muove", _sounding())

	_place = "vita bassa, mondo fermo"
	await _run_for(1.0, Callable(), func() -> void: _game.sim.lives = 1; _game.sim.inv = 9.0)
	view.set_process(false)
	await _run_for(3.0)
	_check(_sounding().is_empty(), "anche l'allarme della vita bassa tace", _sounding())
	view.set_process(true)

	_place = "storia tra i capitoli"
	_to_boss()
	_check(await _run_for(90.0, func() -> bool: return open.call() == &"story", _beat_boss), "finito il capitolo si apre la storia")
	await _run_for(4.0)
	_check(open.call() == &"story" and _sounding().is_empty(), "mentre si legge la storia il motore è spento", _sounding())
	var pressed := 0
	while open.call() == &"story" and pressed < 20:
		_main.ui.top().first_focus().pressed.emit()
		pressed += 1
		await process_frame
	_place = "quadro dopo"
	_check(await _run_for(30.0, func() -> bool: return _game.sim.stage.number == 12 and open.call() == &"", _survive), "poi si vola nel quadro dopo")
	await _run_for(4.0, Callable(), _survive)
	_check(_sounding().has(&"motore_giocatore_ciclo"), "con il suo motore", _sounding())

	_place = "rapporto di fine partita"
	_game.to_menu()
	_game.start(2)
	await _run_for(4.0, Callable(), _survive)
	_check(await _run_for(60.0, func() -> bool: return _game.state == _game.State.OVER, _crash), "senza vite la partita finisce")
	await _run_for(4.0)
	_check(_sounding().is_empty(), "sul rapporto nessun rumore continuo", _sounding())

	_place = "menu"
	_game.to_menu()
	await _run_for(3.0)
	_check(_sounding().is_empty(), "nel menu nessun rumore continuo", _sounding())

	_place = "scena fra due luoghi"
	_main.ui.open(&"scene", {"scene": &"3"})
	await _run_for(6.0)
	_check(open.call() == &"scene" and _sounding().is_empty(), "nelle scene fra i luoghi nessun rumore continuo", _sounding())
	_game.to_menu()

	_check(_noisy.is_empty(), "La sentinella non ha mai sentito rumori di volo a mondo fermo", _noisy)
	_check(_mute.is_empty(), "La sentinella ha sempre sentito il motore mentre si volava", _mute)
	print("TUTTO BENE" if _errors == 0 else "ERRORI: %d" % _errors)
	quit(mini(_errors, 1))


func _survive() -> void:
	_game.sim.lives = _game.sim.max_lives
	_game.sim.inv = 9.0


func _to_boss() -> void:
	var s: Sim = _game.sim
	s.scroll = s.stage_origin + s.stage_length - 20.0
	s.next_cue = s.script_cues.size()


func _beat_boss() -> void:
	var s: Sim = _game.sim
	s.lives = s.max_lives
	s.inv = 9.0
	if s.boss != null:
		s.input_target = Vector2(s.boss.x, s.field_h - 130.0)
		s.boost = 4
		s.boost_t = 10.0
		for p in s.boss.parts:
			p.hp = minf(p.hp, 3.0)
		s.boss.hp = minf(s.boss.hp, 40.0)


func _crash() -> void:
	var s: Sim = _game.sim
	s.lives = 1
	s.inv = 0.0
	s.shield = 0.0
	if s.enemy_shots.is_empty():
		s.add_enemy_shot(s.player.x, s.player.y - 20.0, 0.0, 60.0)
	s.input_target = Vector2(s.player.x, s.player.y)
