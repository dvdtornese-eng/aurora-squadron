extends "res://tests/prova_visiva.gd"
## Gioca un quadro intero col pilota automatico (boss, vittoria e inizio del quadro dopo) e registra tutto l'audio:
## un file per bus (float 32 bit, stereo, senza intestazione) e un diario di fasi, musica, tensione e suoni.
## godot --headless --audio-driver Dummy --path . --script res://tests/audio/registra_livello.gd -- quadro=4 cartella=/tmp/audio [lotta=60]
## Con lotta=60 il boss cade comunque dopo 60 secondi di lotta: il pilota automatico da solo può metterci dieci minuti.
## Le misure le fa controlla_livelli.py. Dura quanto la partita vera: più quadri insieme si lanciano in parallelo.

const BUS: Array[StringName] = [&"Master", &"Musica", &"Effetti", &"Interfaccia"]
const CODA := 25.0          ## secondi registrati dopo la fine del quadro
const LIMITE := 1200.0      ## se il pilota non arriva in fondo

var _presa: Dictionary[StringName, AudioEffectCapture] = {}
var _file: Dictionary[StringName, FileAccess] = {}
var _diario: FileAccess
var _campioni := 0
var _visti: Dictionary[StringName, int] = {}
var _fase := -1
var _brano: StringName = &""
var _prossima_riga := 0.0
var _finito_a := -1.0
var _boss_da := -1.0


func _initialize() -> void:
	_opt["ogni"] = "99999"
	_opt["cartella"] = "/tmp/audio"
	super._initialize()
	var radice: String = "%s/q%02d" % [_opt.cartella, int(_opt.quadro)]
	_diario = FileAccess.open(radice + ".jsonl", FileAccess.WRITE)
	for b: StringName in BUS:
		var c := AudioEffectCapture.new()
		c.buffer_length = 4.0
		AudioServer.add_bus_effect(AudioServer.get_bus_index(b), c)
		_presa[b] = c
		_file[b] = FileAccess.open("%s_%s.f32" % [radice, b], FileAccess.WRITE)


func _process(delta: float) -> bool:
	super._process(delta)
	# Stessa quantità da ogni bus: i file restano allineati.
	var n := 1 << 30
	for b: StringName in BUS:
		n = mini(n, _presa[b].get_frames_available())
	for b: StringName in BUS:
		_file[b].store_buffer(_presa[b].get_buffer(n).to_byte_array())
	_campioni += n
	var ora := _campioni / AudioServer.get_mix_rate()
	_annota(ora)
	var game := _game()
	_abbatti_boss(game.sim, ora)
	if _finito_a < 0.0 and (game.sim.level != int(_opt.quadro) or game.state == game.State.OVER):
		_finito_a = ora
		_scrivi({"t": ora, "fine": true})
	if (_finito_a < 0.0 or ora < _finito_a + CODA) and ora < LIMITE:
		return false
	for b: StringName in BUS:
		_file[b].close()
	_scrivi({"t": ora, "rubate": root.get_node("Audio").voci.rubate, "scartate": root.get_node("Audio").voci.scartate})
	_diario.close()
	print("QUADRO %s REGISTRATO in %.0f s" % [_opt.quadro, ora])
	return true


func _abbatti_boss(sim: Sim, ora: float) -> void:
	if sim.phase != Sim.Phase.BOSS or not _opt.has("lotta"):
		_boss_da = -1.0
	elif _boss_da < 0.0:
		_boss_da = ora
	elif sim.boss != null and ora > _boss_da + float(_opt.lotta):
		BossFight.kill(sim, sim.boss)


func _annota(ora: float) -> void:
	var audio := root.get_node("Audio")
	var sim: Sim = _game().sim
	if sim.phase != _fase:
		_fase = sim.phase
		_scrivi({"t": ora, "fase": Sim.Phase.keys()[_fase], "quadro": sim.level})
	if audio.musica_corrente() != _brano:
		_brano = audio.musica_corrente()
		_scrivi({"t": ora, "brano": _brano})
	for e: RefCounted in audio.catalogo.eventi.values():
		if e.ultimo_us > 0 and _visti.get(e.nome, 0) != e.ultimo_us:
			_visti[e.nome] = e.ultimo_us
			_scrivi({"t": ora, "suono": e.nome, "variante": e.ultima + 1})
	if ora >= _prossima_riga:
		_prossima_riga = ora + 0.25
		_scrivi({"t": ora, "tensione": snappedf(audio.lettore_musica.leggi_tensione(), 0.01), "minaccia": snappedf(sim.director.threat, 0.1),
				"voci": audio.voci.attive(), "nemici": sim.air.size() + sim.ground.size(), "arma": sim.gun_level(), "pos": audio.lettore_musica.posizione()})


func _scrivi(riga: Dictionary) -> void:
	riga["t"] = snappedf(riga["t"], 0.001)
	_diario.store_line(JSON.stringify(riga))
