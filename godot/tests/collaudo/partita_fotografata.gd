extends SceneTree
## Gioca un quadro intero nella scena vera, boss e passaggio al quadro dopo compresi, e lo fotografa: ogni tanti secondi e a ogni fatto importante.
## xvfb-run -a godot --path . --audio-driver Dummy --fixed-fps 60 --script res://tests/collaudo/partita_fotografata.gd -- quadro=3 cartella=/tmp/foto
##   pilota=vega livello=esperto ogni=8 misura=1080x1920 seme=7 mortale=0 da=0.0 arma=0 dopo=6 (secondi del quadro dopo) max=900 dal=0 (nessuna foto prima di questi secondi)
## quadro=20 sono le ondate: ondata=5 comincia dalla quinta. sortita=4 vola quella sortita, fino al suo risultato; sortita=901 una partita per due, col computer sul secondo aereo (insieme=1: su tutti e due).
## Stampa una riga «FATTO <secondi> <avanzamento> …» per ogni cosa che succede. Il disegno si accende solo attorno alle foto.

const Umano := preload("res://tests/collaudo/pilota_umano.gd")
const PRIMA := 0.6

var _opt := {"quadro": "1", "pilota": "vega", "livello": "esperto", "ogni": "8", "misura": "1080x1920", "seme": "7", "mortale": "0",
	"da": "0", "arma": "0", "dopo": "6", "max": "900", "ondata": "1", "sortita": "0", "cartella": "/tmp/foto", "insieme": "0", "dal": "0"}
var _uno: Copilot
var _u: RefCounted
var _t := 0.0
var _prossima := 0.0
var _foto: Array = []      # [istante, nome]
var _n := 0
var _avviato := false
var _fine := INF
var _s: Sim
var _visti: Dictionary[StringName, float] = {}


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=")
		_opt[kv[0]] = kv[1]
	DirAccess.make_dir_recursive_absolute(_opt.cartella)
	var m: PackedStringArray = _opt.misura.split("x")
	root.size = Vector2i(int(m[0]), int(m[1]))
	root.add_child((load("res://scenes/boot/main.tscn") as PackedScene).instantiate())


func _fatto(testo: String, foto_tra := -1.0) -> void:
	print("FATTO %.1f %.2f %s" % [_t, _s.progress(), testo])
	if foto_tra >= 0.0 and _t >= float(_opt.dal):
		_foto.append([_t + foto_tra, testo.get_slice(" ", 0)])


func _avvia() -> void:
	var m: PackedStringArray = _opt.misura.split("x")
	root.size = Vector2i(int(m[0]), int(m[1]))      # il gioco, partendo, rimette la sua finestra
	var game := root.get_node("Game")
	var profilo := root.get_node("Profile")
	profilo.load_from("user://collaudo_%s.json" % OS.get_process_id())
	profilo.pilot = StringName(_opt.pilota)
	profilo.tutorial_done = true
	if int(_opt.sortita) > 0:
		_opt.quadro = str(Sorties.place_of(int(_opt.sortita)))
		game.start_sortie(int(_opt.sortita))
	else:
		game.start(int(_opt.quadro))
	_s = game.sim
	_s.rng.seed = int(_opt.seme)
	_u = Umano.new(StringName(_opt.livello), int(_opt.seme))
	if float(_opt.da) > 0.0:
		_s.scroll = _s.stage_length * float(_opt.da)
		while _s.next_cue < _s.script_cues.size() and _s.script_cues[_s.next_cue].at < float(_opt.da):
			_s.next_cue += 1
	_s.new_threat.connect(func(id: StringName) -> void: _fatto("minaccia %s" % id, 1.0))
	_s.player_hurt.connect(func() -> void: _fatto("ferita vite=%d" % _s.lives))
	_s.player_destroyed.connect(func() -> void: _fatto("abbattuto", 0.7))
	_s.mission_started.connect(func(_m: Mission) -> void: _fatto("missione-comincia", 2.5))
	_s.enemy_added.connect(func(e: Enemy) -> void: if e.kind == Enemy.Kind.TORPEDO: _fatto("siluro", 1.0))
	_s.bomb_released.connect(func(_at: Vector2) -> void: _fatto("bomba-cade", 0.5))
	_s.ally_hit.connect(func(a: Ally, _at: Vector2) -> void: _fatto("alleato-colpito %s %d" % [a.id, a.hp], 0.3))
	_s.ally_lost.connect(func(a: Ally) -> void: _fatto("alleato-perso %s" % a.id, 1.0))
	_s.mission_ended.connect(func(m: Mission) -> void: _fatto("missione-finisce salvi=%d" % m.saved(), 1.2))
	_s.boss_arrived.connect(func(_b: Boss) -> void: _fatto("boss-arriva", 3.5))
	_s.boss_enraged.connect(func(_b: Boss) -> void: _fatto("boss-furia", 0.6))
	_s.boss_part_destroyed.connect(func(_b: Boss, _p: Boss.Part) -> void: _fatto("boss-pezzo", 0.4))
	_s.boss_dying.connect(func(_b: Boss) -> void: _fatto("boss-muore", 0.5); _foto.append([_t + 1.8, "boss-muore2"]))
	_s.boss_destroyed.connect(func(_b: Boss) -> void: _fatto("boss-distrutto", 0.5))
	_s.stage_cleared.connect(func(n: int) -> void: _fatto("superato %d" % n, 2.0))
	_s.bomb_dropped.connect(func(_a: Vector2) -> void: _fatto("bomba", 0.3))
	_s.missiles_launched.connect(func() -> void: _fatto("missili", 0.5))
	_s.stage_started.connect(func(n: int) -> void:
		_fatto("quadro %d" % n, 1.5)
		if n != int(_opt.quadro):
			_fine = _t + float(_opt.dopo))
	_s.finished.connect(func(vinto: bool) -> void: _fatto("fine vinto=%s" % vinto, 2.0); _fine = _t + 3.0)
	if _s.duo != null:
		_s.duo.fell.connect(func(chi: int) -> void: _fatto("bolla %d" % chi, 0.8))
		_s.duo.happened.connect(func(cosa: StringName, _at: Vector2) -> void:
			if _t - _visti.get(cosa, -20.0) > 20.0:      # di ogni momento una foto ogni tanto
				_visti[cosa] = _t
				_fatto("due-%s" % cosa, 0.25))
	if _s.survival != null:
		_s.survival.wave = int(_opt.ondata) - 1
		_s.survival.wave_started.connect(func(n: int) -> void: _fatto("ondata %d" % n, 4.0))
		_s.survival.wave_cleared.connect(func(n: int) -> void: _fatto("pausa %d" % n, 1.6))
		_s.survival.perk_taken.connect(func(id: StringName) -> void: _fatto("premio %s" % id))
		_s.survival.power_started.connect(func(id: StringName) -> void: _fatto("aiuto-%s" % id, 0.4))
	_fatto("via quadro %s %s" % [_opt.quadro, _opt.pilota], 1.5)


func _process(delta: float) -> bool:
	if not _avviato:
		_avviato = true
		_prossima = float(_opt.dal)
		_avvia()
		return false
	_t += delta
	if _opt.mortale == "0":
		_s.lives = _s.max_lives
	if int(_opt.arma) > 0:
		_s.boost = int(_opt.arma) - 1
		_s.boost_t = 10.0
	if _s.playing and _opt.insieme == "1" and _s.duo != null:      # tutti e due col copilota, che fa il gioco della partita
		if _uno == null:
			_uno = Copilot.new(Duo.ONE, int(_opt.seme))
		_s.input_target = _s.duo.at(_s, Duo.ONE) + _uno.steer(_s, _s.duo, delta) * 40.0
	elif _s.playing:
		_u.muovi(_s, delta)
	if _t >= float(_opt.dal) and _t >= _prossima - PRIMA and _foto.all(func(f: Array) -> bool: return f[1] != "ogni"):
		_foto.append([maxf(_prossima, _t), "ogni"])
		_prossima += float(_opt.ogni)
	var disegna := false
	for i in range(_foto.size() - 1, -1, -1):
		var f: Array = _foto[i]
		disegna = disegna or _t >= f[0] - PRIMA
		if _t >= f[0]:
			_scatta(f[1])
			_foto.remove_at(i)
	RenderingServer.render_loop_enabled = disegna
	if _t > float(_opt.max):
		_fatto("TEMPO SCADUTO fase=%d" % _s.phase)
		return true
	return _t >= _fine


func _scatta(nome: String) -> void:
	_n += 1
	var file := "%s/%03d_%04d_%s.jpg" % [_opt.cartella, _n, int(_t), nome]
	root.get_texture().get_image().save_jpg(file, 0.95)
	print("FOTO %s avanz=%.2f vite=%d arma=%d aria=%d terra=%d colpi=%d" % [file.get_file(), _s.progress(), _s.lives, _s.gun_level(), _s.air.size(), _s.ground.size(), _s.enemy_shots.size()])
