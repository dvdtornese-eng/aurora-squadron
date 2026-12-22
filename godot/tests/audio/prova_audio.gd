extends SceneTree
## Prove automatiche dell'audio. Prima: python3 tests/audio/genera_finti.py e godot --headless --import
## godot --headless --audio-driver Dummy --path . --script res://tests/audio/prova_audio.gd
## Esce con codice 0 se è tutto a posto, 1 altrimenti.

const Catalogo := preload("res://scripts/audio/catalogo.gd")
const Volumi := preload("res://scripts/audio/volumi.gd")
const Avvisi := preload("res://scripts/audio/avvisi.gd")
const Autoload := preload("res://scripts/audio/audio.gd")

const RADICE_FINTI: String = "res://tests/audio/finti/"
const CFG_PROVA: String = "user://prova_audio_volumi.cfg"


## Raccoglie errori e avvisi del motore: alla fine non ce ne deve essere nessuno.
class Registro extends Logger:
	var problemi: PackedStringArray = []
	var _serratura := Mutex.new()

	func _log_error(function: String, file: String, line: int, code: String, rationale: String,
			_editor_notify: bool, _error_type: int, _script_backtraces: Array[ScriptBacktrace]) -> void:
		_serratura.lock()
		problemi.append("%s:%d %s %s %s" % [file, line, function, code, rationale])
		_serratura.unlock()


var audio: Autoload
var _registro := Registro.new()
var _fatte: int = 0
var _fallite: PackedStringArray = []
var _finiti: Array[StringName] = []
var _cambi_volume: Array[StringName] = []


func _initialize() -> void:
	OS.add_logger(_registro)
	_esegui.call_deferred()


func _esegui() -> void:
	Engine.max_fps = 120
	await process_frame
	audio = root.get_node_or_null("Audio") as Autoload
	if audio == null:
		print("FALLITA: manca l'autoload Audio nel project.godot")
		quit(1)
		return
	if not ResourceLoader.exists(RADICE_FINTI + "effetti/ui_sposta_1.wav"):
		print("FALLITA: mancano i toni finti (python3 tests/audio/genera_finti.py, poi --import)")
		quit(1)
		return
	Avvisi.silenzioso = true
	audio.volumi.percorso = CFG_PROVA
	for bus: StringName in Volumi.BUS:
		audio.volume(bus, 1.0)
	audio.muto(false)
	audio.sospendi_senza_focus = false
	audio.imposta_radice(RADICE_FINTI)
	audio.musica_finita.connect(func(b: StringName) -> void: _finiti.append(b))
	audio.volume_cambiato.connect(func(b: StringName, _v: float) -> void: _cambi_volume.append(b))
	var nodi_prima: int = _conta(audio)
	var nodi_albero: int = int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))

	_interfaccia_e_catalogo()
	_varianti()
	await _intervallo_e_limiti()
	await _furto()
	await _cicli_e_panorama()
	await _musica_strati()
	await _musica_cambi()
	await _musica_mancanti_e_finali()
	await _file_in_ritardo()
	await _musica_in_ritardo()
	await _pausa_pericolo_sospensione()
	await _abbassamento_e_limitatore()
	await _volumi()
	await _campioni()
	await _prestazioni()
	await _banco()

	audio.voci.ferma_tutto()
	audio.cicli.ferma_tutto()
	audio.lettore_musica.azzera()
	await _aspetta(0.3)
	_ok(_conta(audio) == nodi_prima, "nessun nodo in più dentro Audio (%d)" % nodi_prima)
	_ok(int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)) == nodi_albero,
			"nessun nodo in più nell'albero (%d)" % nodi_albero)
	_ok(_registro.problemi.is_empty(), "nessun errore o avviso del motore nel registro")
	for p: String in _registro.problemi:
		print("   ", p)
	DirAccess.remove_absolute(CFG_PROVA)

	print("\n%d prove, %d fallite" % [_fatte, _fallite.size()])
	for f: String in _fallite:
		print("  FALLITA: ", f)
	OS.remove_logger(_registro)
	quit(0 if _fallite.is_empty() else 1)


# --- Aiuti -----------------------------------------------------------------

func _ok(vero: bool, cosa: String) -> void:
	_fatte += 1
	if vero:
		print("  ok       ", cosa)
	else:
		print("  FALLITA  ", cosa)
		_fallite.append(cosa)


func _titolo(testo: String) -> void:
	print("\n== ", testo)


func _aspetta(secondi: float) -> void:
	var fine: int = Time.get_ticks_usec() + int(secondi * 1000000.0)
	while Time.get_ticks_usec() < fine:
		await process_frame


func _conta(nodo: Node) -> int:
	var n: int = 1
	for figlio: Node in nodo.get_children(true):
		n += _conta(figlio)
	return n


func _centro() -> Vector2:
	return root.get_visible_rect().size * 0.5


func _evento(nome: StringName) -> Catalogo.Evento:
	return audio.catalogo.evento(nome)


## Ferma tutto e toglie l'attesa minima, per provare un caso alla volta.
func _libera() -> void:
	audio.voci.ferma_tutto()
	for e: Catalogo.Evento in audio.catalogo.eventi.values():
		e.ultimo_us = -1000000000


func _cattura(bus: StringName) -> AudioEffectCapture:
	var c := AudioEffectCapture.new()
	c.buffer_length = 2.0
	AudioServer.add_bus_effect(AudioServer.get_bus_index(bus), c)
	return c


func _togli_cattura(bus: StringName) -> void:
	var i: int = AudioServer.get_bus_index(bus)
	AudioServer.remove_bus_effect(i, AudioServer.get_bus_effect_count(i) - 1)


## Livello medio (RMS) sinistra/destra e picco di ciò che passa nei prossimi secondi.
func _misura(c: AudioEffectCapture, secondi: float) -> Vector3:
	c.clear_buffer()
	await _aspetta(secondi)
	var dati: PackedVector2Array = c.get_buffer(c.get_frames_available())
	var somma := Vector2.ZERO
	var picco: float = 0.0
	for f: Vector2 in dati:
		somma += f * f
		picco = maxf(picco, maxf(absf(f.x), absf(f.y)))
	var n: int = maxi(dati.size(), 1)
	return Vector3(sqrt(somma.x / n), sqrt(somma.y / n), picco)


# --- Prove -----------------------------------------------------------------

func _interfaccia_e_catalogo() -> void:
	_titolo("Interfaccia e catalogo")
	for metodo: String in ["suona", "avvia_ciclo", "regola_ciclo", "ferma_ciclo", "musica", "tensione",
			"ferma_musica", "prepara_musica", "pausa", "pericolo", "volume", "leggi_volume", "muto"]:
		_ok(audio.has_method(metodo), "c'è Audio.%s()" % metodo)
	_ok(audio.has_signal("volume_cambiato") and audio.has_signal("musica_finita"), "segnali presenti")
	_ok(audio.process_mode == Node.PROCESS_MODE_ALWAYS, "funziona anche con l'albero in pausa")
	for bus: StringName in Volumi.BUS:
		_ok(AudioServer.get_bus_index(bus) >= 0, "bus %s" % bus)
	_ok(AudioServer.get_bus_send(AudioServer.get_bus_index(&"Armi")) == &"Effetti"
			and AudioServer.get_bus_send(AudioServer.get_bus_index(&"Ambiente")) == &"Effetti", "invii dei bus")
	var limite := AudioServer.get_bus_effect(0, 0) as AudioEffectHardLimiter
	_ok(limite != null and is_equal_approx(limite.ceiling_db, -1.0), "limitatore a -1 dB sul Master")
	var musica_bus: int = AudioServer.get_bus_index(&"Musica")
	_ok(AudioServer.get_bus_effect(musica_bus, 0) is AudioEffectLowPassFilter
			and not AudioServer.is_bus_effect_enabled(musica_bus, 0), "passa-basso spento sulla Musica")
	var comp := AudioServer.get_bus_effect(musica_bus, 1) as AudioEffectCompressor
	_ok(comp != null and comp.sidechain == &"Esplosioni", "compressore con sidechain Esplosioni")
	_ok(audio.catalogo.eventi.size() == 90, "90 eventi in catalogo (%d)" % audio.catalogo.eventi.size())
	var senza: PackedStringArray = []
	for e: Catalogo.Evento in audio.catalogo.eventi.values():
		if e.varianti.is_empty():
			senza.append(e.nome)
	_ok(senza.is_empty(), "ogni evento ha almeno un file %s" % ", ".join(senza))
	_ok(_evento(&"arma_mitragliatrice").varianti.size() == 8, "8 varianti della mitragliatrice")
	var wav := _evento(&"mare_ciclo").varianti[0] as AudioStreamWAV
	_ok(wav.loop_mode == AudioStreamWAV.LOOP_FORWARD and wav.loop_end == 44100,
			"il ciclo è chiuso sul file intero")
	audio.suona(&"evento_che_non_esiste")
	audio.suona(&"evento_che_non_esiste")
	audio.avvia_ciclo(&"boh")
	_ok(Avvisi.quanti("evento_che_non_esiste") == 1, "evento sconosciuto: un solo avviso")


func _varianti() -> void:
	_titolo("Varianti")
	var ripetute: int = 0
	var incomplete: PackedStringArray = []
	for e: Catalogo.Evento in audio.catalogo.eventi.values():
		if e.varianti.size() < 2 or e.scala > 0.0:
			continue
		var viste: Dictionary[int, bool] = {}
		var prima: int = -1
		for i: int in 400:
			var v: int = e.scegli(0)
			if v == prima:
				ripetute += 1
			prima = v
			viste[v] = true
		if viste.size() != e.varianti.size():
			incomplete.append(e.nome)
	_ok(ripetute == 0, "mai la stessa variante due volte di fila")
	_ok(incomplete.is_empty(), "tutte le varianti escono %s" % ", ".join(incomplete))
	var moneta: Catalogo.Evento = _evento(&"raccolta_moneta")
	moneta.ultima = -1
	var serie: Array[int] = []
	for i: int in 6:
		var t: int = i * 200000
		serie.append(moneta.scegli(t))
		moneta.ultimo_us = t
	_ok(serie == [0, 1, 2, 3, 3, 3], "le monete salgono di tono %s" % str(serie))
	_ok(moneta.scegli(10000000) == 0, "dopo una pausa si ricomincia dal basso")


func _intervallo_e_limiti() -> void:
	_titolo("Intervallo minimo e limiti di voci")
	_libera()
	var p: Vector2 = _centro()
	audio.suona(&"arma_mitragliatrice", p)
	audio.suona(&"arma_mitragliatrice", p)
	_ok(audio.voci.attive(&"arma_mitragliatrice") == 1, "due colpi insieme: uno solo suona")
	await _aspetta(0.08)
	audio.suona(&"arma_mitragliatrice", p)
	_ok(audio.voci.attive(&"arma_mitragliatrice") == 2, "passato l'intervallo suona il secondo")
	audio.suona(&"ui_sposta", p, 0.0)
	_ok(audio.voci.attive(&"ui_sposta") == 0, "intensità 0: nessun suono")

	var sbagliati: PackedStringArray = []
	for e: Catalogo.Evento in audio.catalogo.eventi.values():
		if Catalogo.e_ciclo(e.nome):
			continue
		_libera()
		var attesa: float = e.intervallo
		e.intervallo = 0.0
		for i: int in e.voci + 7:
			audio.suona(e.nome, p)
		if audio.voci.attive(e.nome) != e.voci:
			sbagliati.append("%s=%d" % [e.nome, audio.voci.attive(e.nome)])
		e.intervallo = attesa
	_ok(sbagliati.is_empty(), "ogni evento rispetta il suo massimo di voci %s" % ", ".join(sbagliati))

	_libera()
	var mitra: Catalogo.Evento = _evento(&"arma_mitragliatrice")
	mitra.intervallo = 0.0
	var rubate: int = audio.voci.rubate
	for i: int in 3:
		audio.suona(&"arma_mitragliatrice")  # senza posizione
	for i: int in 3:
		audio.suona(&"arma_mitragliatrice", p)  # con posizione
	_ok(audio.voci.attive(&"arma_mitragliatrice") == 4 and audio.voci.rubate - rubate == 2,
			"il limite vale insieme per voci con e senza posizione")
	mitra.intervallo = 0.06


func _furto() -> void:
	_titolo("Voci finite: furto")
	_libera()
	var p: Vector2 = _centro()
	var salvati: Dictionary[StringName, float] = {}
	for e: Catalogo.Evento in audio.catalogo.eventi.values():
		salvati[e.nome] = e.intervallo
		e.intervallo = 0.0
	# 32 voci con posizione, tutte di priorità 40 o più.
	for nome: StringName in [&"esplosione_piccola", &"arma_mitragliatrice", &"arma_pesante", &"arma_missili",
			&"arma_siluro", &"bomba_sgancio", &"nemico_cannone", &"esplosione_media", &"esplosione_grande",
			&"esplosione_boss"]:
		for i: int in _evento(nome).voci:
			audio.suona(nome, p)
	_ok(audio.voci.attive() == 32, "32 voci con posizione occupate (%d)" % audio.voci.attive())
	var scartate: int = audio.voci.scartate
	audio.suona(&"impatto_metallo", p)
	audio.suona(&"tuono", p)
	_ok(audio.voci.scartate - scartate == 2 and audio.voci.attive(&"impatto_metallo") == 0,
			"un suono meno importante viene scartato")
	var acqua: Catalogo.Evento = _evento(&"esplosione_acqua")
	acqua.priorita = 99
	audio.suona(&"esplosione_acqua", p)
	_ok(audio.voci.attive(&"esplosione_acqua") == 1 and audio.voci.attive(&"esplosione_piccola") == 4,
			"uno più importante ruba la voce meno importante")
	acqua.priorita = 38
	audio.suona(&"ui_conferma")
	_ok(audio.voci.attive(&"ui_conferma") == 1, "l'interfaccia ha voci sue")
	for nome: StringName in salvati:
		_evento(nome).intervallo = salvati[nome]
	await _aspetta(2.3)
	_ok(audio.voci.attive() == 0, "a suoni finiti le voci tornano libere (%d)" % audio.voci.attive())


func _cicli_e_panorama() -> void:
	_titolo("Cicli e panorama")
	_libera()
	var cattura: AudioEffectCapture = _cattura(&"Ambiente")
	audio.avvia_ciclo(&"motore_giocatore_ciclo", &"motore")
	await _aspetta(0.5)
	var fisso: Vector3 = await _misura(cattura, 0.4)
	var c := audio.cicli.ciclo(&"motore")
	var lettore: AudioStreamPlayer = c.fisso
	var pos_prima: float = lettore.get_playback_position()
	audio.avvia_ciclo(&"motore_giocatore_ciclo", &"motore")
	_ok(audio.cicli.quanti_attivi() == 1 and lettore.get_playback_position() >= pos_prima - 0.02,
			"stessa chiave: il ciclo non riparte")
	await _aspetta(1.0)
	_ok(lettore.playing, "il ciclo continua oltre la durata del file")
	audio.regola_ciclo(&"motore", 0.25, 1.5)
	await process_frame
	await process_frame
	_ok(c.volume > 0.6 and c.tono < 1.3, "la regolazione è graduale (%.2f, %.2f)" % [c.volume, c.tono])
	await _aspetta(0.6)
	_ok(absf(c.volume - 0.25) < 0.02 and absf(c.tono - 1.5) < 0.02, "e arriva al valore chiesto")
	audio.ferma_ciclo(&"motore", 0.3)
	await _aspetta(0.1)
	_ok(audio.cicli.quanti_attivi() == 1, "sfuma prima di fermarsi")
	await _aspetta(0.4)
	_ok(audio.cicli.quanti_attivi() == 0 and not lettore.playing, "poi si ferma")

	var nodo := Node2D.new()
	root.add_child(nodo)
	nodo.global_position = _centro()
	audio.avvia_ciclo(&"motore_giocatore", &"motore", nodo)  # senza «_ciclo»
	await _aspetta(0.6)
	var centro: Vector3 = await _misura(cattura, 0.4)
	nodo.global_position = _centro() + Vector2(_centro().x, 0.0)
	await _aspetta(0.3)
	var destra: Vector3 = await _misura(cattura, 0.4)
	var diff: float = linear_to_db(centro.x / fisso.x)
	_ok(absf(diff) < 1.0, "al centro il suono con posizione ha lo stesso livello (%.2f dB)" % diff)
	var pan: float = linear_to_db(destra.y / destra.x)
	_ok(pan > 6.0 and pan < 12.0, "a bordo destro va a destra (%.1f dB di differenza)" % pan)
	c = audio.cicli.ciclo(&"motore")
	_ok(c.mobile.global_position.is_equal_approx(nodo.global_position), "segue il nodo")
	nodo.global_position = _centro() + Vector2(0.0, 900.0)
	await _aspetta(0.3)
	var lontano: Vector3 = await _misura(cattura, 0.3)
	var calo: float = linear_to_db(lontano.x / centro.x)
	_ok(calo < -0.5 and calo > -4.5, "lontano si sente ancora, un po' più piano (%.1f dB)" % calo)
	nodo.free()
	await _aspetta(0.6)
	_ok(audio.cicli.quanti_attivi() == 0 and audio.cicli.chiavi().is_empty(),
			"se il nodo sparisce il ciclo si spegne")
	for i: int in 6:
		audio.avvia_ciclo(&"fuoco_ciclo", StringName("fuoco%d" % i))
	_ok(audio.cicli.quanti_attivi() == 6, "più cicli dello stesso suono con chiavi diverse")
	for i: int in 6:
		audio.ferma_ciclo(StringName("fuoco%d" % i), 0.0)
	_ok(audio.cicli.quanti_attivi() == 0, "fermati subito con sfumatura 0")
	_togli_cattura(&"Ambiente")


func _musica_strati() -> void:
	_titolo("Musica: strati e tensione")
	audio.tensione(0.0)
	audio.prepara_musica(&"menu")
	await _aspetta(0.2)
	audio.musica(&"menu", &"subito")
	await _aspetta(0.3)
	var m := audio.lettore_musica
	_ok(audio.musica_corrente() == &"menu" and m.posizione() > 0.1, "il brano suona")
	for caso: Array in [[0.0, 1.0, 0.0, 0.0], [0.35, 1.0, 0.5, 0.0], [0.55, 1.0, 1.0, 0.0],
			[0.7, 0.707, 0.707, 0.707], [1.0, 0.0, 0.0, 1.0]]:
		var t: float = caso[0]
		audio.tensione(t)
		var salto: float = 0.0
		var prima: float = m.volume_strato(&"ritmo")
		var fine: int = Time.get_ticks_msec() + 2700
		while Time.get_ticks_msec() < fine:
			await process_frame
			salto = maxf(salto, absf(m.volume_strato(&"ritmo") - prima))
			prima = m.volume_strato(&"ritmo")
		var b: float = m.volume_strato(&"base")
		var r: float = m.volume_strato(&"ritmo")
		var e: float = m.volume_strato(&"eroico")
		_ok(absf(b - float(caso[1])) < 0.02 and absf(r - float(caso[2])) < 0.02 and absf(e - float(caso[3])) < 0.02
				and salto < 0.1,
				"tensione %.2f: base %.2f ritmo %.2f eroico %.2f, rampa senza salti (%.3f)" % [t, b, r, e, salto])
	audio.tensione(0.0)
	audio.musica(&"teatro_03", &"subito")
	await _aspetta(1.0)
	_ok(absf(m.taglio() - m.TAGLIO_CALMA) < 40.0 and AudioServer.is_bus_effect_enabled(AudioServer.get_bus_index(&"Musica"), 0),
			"brano di un quadro senza nemici: musica velata (%.0f Hz)" % m.taglio())
	audio.tensione(0.15)
	await _aspetta(3.0)
	_ok(m.taglio() == m.TAGLIO_APERTO, "bastano i primi nemici, e la musica si apre (%.0f Hz)" % m.taglio())
	audio.tensione(0.0)
	audio.musica(&"menu", &"subito")
	await _aspetta(1.3)
	_ok(m.taglio() == m.TAGLIO_APERTO, "il menu non si vela mai")


func _musica_cambi() -> void:
	_titolo("Musica: cambi di brano")
	var m := audio.lettore_musica
	for brano: StringName in [&"teatro_01", &"boss_predoni", &"teatro_02"]:
		audio.prepara_musica(brano)
	audio.musica(&"menu", &"subito")  # già in corso: non riparte
	_ok(m.posizione() > 1.0, "chiedere il brano in corso non lo fa ripartire")

	# Alla battuta: «menu» è a 120 bpm, battuta di 2 secondi.
	await _fino_a(0.6)
	audio.musica(&"teatro_01")
	_ok(audio.musica_corrente() == &"menu" and m.richiesto() == &"teatro_01", "aspetta la battuta")
	var scarto: float = await _scarto_al_cambio(2.0)
	_ok(audio.musica_corrente() == &"teatro_01" and absf(scarto) < 0.06,
			"cambia sulla battuta (scarto %.0f ms)" % [scarto * 1000.0])
	_ok(m.lettori_attivi() == 2, "il vecchio esce con una breve dissolvenza")
	await _aspetta(0.5)
	_ok(m.lettori_attivi() == 1 and m.posizione() < 0.8, "poi resta solo il nuovo, partito da capo")

	audio.musica(&"menu", &"subito")
	await _aspetta(0.15)
	_ok(audio.musica_corrente() == &"menu" and m.lettori_attivi() == 1, "subito")
	await _fino_a(7.2)  # ultima battuta: il confine è il punto di ciclo
	audio.musica(&"teatro_01")
	scarto = await _scarto_al_cambio(8.0)
	_ok(audio.musica_corrente() == &"teatro_01" and absf(scarto) < 0.06,
			"cambia anche al punto di ciclo (scarto %.0f ms)" % [scarto * 1000.0])

	await _aspetta(0.4)
	audio.musica(&"boss_predoni", &"sfuma")
	await _aspetta(0.6)
	_ok(m.lettori_attivi() == 2 and audio.musica_corrente() == &"boss_predoni", "dissolvenza incrociata")
	await _aspetta(1.3)
	_ok(m.lettori_attivi() == 1, "dissolvenza finita")
	audio.ferma_musica(0.3)
	await _aspetta(0.6)
	_ok(m.lettori_attivi() == 0 and audio.musica_corrente() == &"", "ferma_musica")


func _fino_a(secondi: float) -> void:
	var inizio: int = Time.get_ticks_msec()
	while audio.lettore_musica.posizione() < secondi and Time.get_ticks_msec() - inizio < 12000:
		await process_frame


## Aspetta il cambio e dice di quanto il nuovo brano è partito fuori dalla griglia del vecchio.
## Si legge la differenza tra le due posizioni, che avanzano insieme nello stesso mix.
## (Il driver finto mescola a blocchi di 93 ms: su un dispositivo vero sono 10-20 ms.)
func _scarto_al_cambio(griglia: float) -> float:
	var m := audio.lettore_musica
	var inizio: int = Time.get_ticks_msec()
	while audio.musica_corrente() == &"menu" and Time.get_ticks_msec() - inizio < 4000:
		await process_frame
	await _aspetta(0.12)
	var differenza: float = m.posizione_uscente() - m.posizione()
	return fposmod(differenza + griglia * 0.5, griglia) - griglia * 0.5


func _musica_mancanti_e_finali() -> void:
	_titolo("Musica: file mancanti e brani senza ciclo")
	var m := audio.lettore_musica
	audio.musica(&"menu", &"subito")
	await _aspetta(0.3)
	_finiti.clear()
	audio.musica(&"hangar")
	audio.musica(&"hangar")
	await _aspetta(0.2)
	_ok(audio.musica_corrente() == &"menu" and Avvisi.quanti("hangar»") >= 1 and _finiti.is_empty(),
			"brano mancante: resta quello in corso")
	var avvisi: int = Avvisi.quanti()
	audio.musica(&"hangar")
	_ok(Avvisi.quanti() == avvisi, "nessun secondo avviso")
	audio.musica(&"sconfitta")
	await _aspetta(0.2)
	_ok(_finiti == [&"sconfitta"], "finale mancante: il segnale arriva lo stesso")
	audio.musica(&"teatro_02", &"subito")
	await _aspetta(0.5)
	_ok(audio.musica_corrente() == &"teatro_02" and m.volume_strato(&"ritmo") < 0.0
			and Avvisi.quanti("teatro_02_ritmo") == 1, "strato mancante: un avviso e si suona la base")
	audio.tensione(1.0)
	await _aspetta(0.3)
	_ok(m.volume_strato(&"base") > 0.99, "e la tensione non rompe nulla")
	audio.tensione(0.0)
	_finiti.clear()
	audio.musica(&"vittoria", &"subito")
	await _aspetta(2.3)
	_ok(_finiti == [&"vittoria"], "vittoria suona una volta e segnala %s" % str(_finiti))
	_ok(audio.musica_corrente() == &"" and m.lettori_attivi() == 0, "poi silenzio")
	_finiti.clear()
	audio.musica(&"allarme", &"subito")  # due strati, senza ciclo
	await _aspetta(1.6)
	_ok(_finiti == [&"allarme"], "allarme (due strati) segnala la fine")


## Come sul web: suoni e musiche arrivano in un pacco dopo l'avvio.
func _file_in_ritardo() -> void:
	_titolo("File che arrivano dopo")
	const TARDI: String = "res://tests/audio/tardi/"
	const PACCO: String = "user://prova_audio_tardi.pck"
	audio.imposta_radice(TARDI)
	_ok(_evento(&"ui_errore").varianti.is_empty(), "all'inizio il suono non c'è")
	audio.suona(&"ui_errore")
	audio.musica(&"menu", &"subito")
	await _aspetta(0.1)
	_ok(audio.musica_corrente() == &"", "né la musica, e nessuno si lamenta")
	audio.file_arrivati()
	await _aspetta(0.1)
	_ok(audio.musica_corrente() == &"", "un pacco che non la contiene non cambia niente")
	var pacco := PCKPacker.new()
	pacco.pck_start(PACCO)
	for f: String in ["effetti/ui_errore_1.wav.import", "effetti/mare_ciclo.wav.import", "musica/menu_base.ogg.import", "musica/musica.json"]:
		pacco.add_file(TARDI + f, RADICE_FINTI + f)
	pacco.flush()
	_ok(ProjectSettings.load_resource_pack(PACCO, false), "arriva il pacco")
	audio.file_arrivati()
	audio.avvia_ciclo(&"mare_ciclo")
	_ok(audio.cicli.quanti_attivi() == 1, "un suono chiesto subito passa davanti agli altri")
	audio.ferma_ciclo(&"mare_ciclo", 0.0)
	await _aspetta(0.3)
	_ok(audio.musica_corrente() == &"menu" and audio.lettore_musica.posizione() > 0.05, "la musica chiesta prima parte da sola")
	_ok(_evento(&"ui_errore").varianti.size() == 1 and _evento(&"mare_ciclo").varianti.size() == 1, "i suoni ci sono")
	audio.ferma_musica(0.0)
	audio.musica(&"boss_mutanti", &"subito")
	audio.ferma_musica(0.0)
	audio.file_arrivati()
	await _aspetta(0.1)
	_ok(audio.musica_corrente() == &"", "una musica fermata non riparte quando arriva un pacco")
	audio.imposta_radice(RADICE_FINTI)
	DirAccess.remove_absolute(PACCO)
	audio.imposta_radice("res://assets/audio/")
	var mare := _evento(&"mare_ciclo").varianti[0] as AudioStreamOggVorbis
	var botto := _evento(&"esplosione_boss").varianti[0] as AudioStreamOggVorbis
	_ok(mare != null and mare.loop and botto != null and not botto.loop, "suoni veri lunghi in Ogg: girano solo i cicli")
	_ok(audio.catalogo.eventi.values().all(func(e: Catalogo.Evento) -> bool: return not e.varianti.is_empty()),
			"ogni evento del catalogo ha il suo suono vero")
	audio.imposta_radice(RADICE_FINTI)


func _pausa_pericolo_sospensione() -> void:
	_titolo("Pausa, pericolo, app in secondo piano")
	var m := audio.lettore_musica
	var bus: int = AudioServer.get_bus_index(&"Musica")
	_libera()
	audio.musica(&"menu", &"subito")
	audio.avvia_ciclo(&"mare_ciclo")
	audio.suona(&"esplosione_boss", _centro())
	audio.suona(&"sirena_allarme")
	await _aspetta(0.3)
	_ok(audio.voci.attive() == 2, "due effetti in corso")
	paused = true
	audio.pausa(true)
	await _aspetta(0.8)
	var mare := audio.cicli.ciclo(&"mare_ciclo").fisso
	_ok(audio.voci.attive() == 0 and mare.stream_paused, "effetti e cicli fermi")
	_ok(AudioServer.is_bus_effect_enabled(bus, 0) and m.taglio() < 950.0, "passa-basso acceso (%.0f Hz)" % m.taglio())
	_ok(m.attenuazione_db() < -7.5, "musica abbassata, anche con l'albero in pausa")
	audio.suona(&"esplosione_media", _centro())
	audio.suona(&"ui_conferma")
	_ok(audio.voci.attive(&"esplosione_media") == 0, "in pausa niente effetti di gioco")
	_ok(audio.voci.attive(&"ui_conferma") == 1, "ma l'interfaccia suona")
	audio.pericolo(true)
	await _aspetta(0.2)
	_ok(m.taglio() < 950.0, "in pausa il pericolo non riapre il filtro")
	paused = false
	audio.pausa(false)
	await _aspetta(0.8)
	_ok(audio.voci.attive(&"esplosione_boss") == 1 and not mare.stream_paused, "alla ripresa tutto riparte")
	_ok(absf(m.taglio() - 2200.0) < 60.0 and audio.cicli.ciclo(&"_pericolo") != null
			and audio.cicli.ciclo(&"_pericolo").fisso.playing,
			"pericolo: passa-basso leggero e ciclo vita bassa (%.0f Hz)" % m.taglio())
	audio.pericolo(false)
	await _aspetta(0.8)
	_ok(not AudioServer.is_bus_effect_enabled(bus, 0) and audio.cicli.ciclo(&"_pericolo") == null,
			"fine pericolo: filtro spento")

	# Un suono 2D avviato nello stesso istante della pausa non deve scappare.
	_libera()
	audio.suona(&"esplosione_boss", _centro())
	audio.pausa(true)
	await _aspetta(0.2)
	_ok(audio.voci.attive() == 0, "suono avviato nel fotogramma della pausa: fermato")
	audio.pausa(false)
	audio.suona(&"esplosione_boss", _centro())
	audio.suona(&"sirena_allarme")
	await _aspetta(0.2)
	audio.pausa(true)
	audio.scarta_sospesi()
	audio.pausa(false)
	await _aspetta(0.1)
	_ok(audio.voci.attive() == 0, "partita abbandonata in pausa: gli effetti a metà non riprendono")
	for e: Catalogo.Evento in audio.catalogo.eventi.values():
		e.ultimo_us = -1000000000      # si toglie solo l'intervallo minimo tra due suoni uguali
	audio.suona(&"esplosione_boss", _centro())
	audio.suona(&"sirena_allarme")
	await _aspetta(0.1)
	_ok(audio.voci.attive() == 2, "e quelli nuovi si sentono")
	_libera()
	audio.pausa(true)
	audio.avvia_ciclo(&"vento_ciclo", &"vento", null)
	_ok(not audio.cicli.ciclo(&"vento").fisso.playing, "ciclo chiesto in pausa: aspetta")
	audio.pausa(false)
	_ok(audio.cicli.ciclo(&"vento").fisso.playing, "e parte alla ripresa")

	root.propagate_notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	var prima: float = m.posizione()
	await _aspetta(0.4)
	_ok(absf(m.posizione() - prima) < 0.05, "in secondo piano la musica si ferma")
	audio.suona(&"ui_sposta")
	_ok(audio.voci.attive(&"ui_sposta") == 0, "e non parte nulla")
	root.propagate_notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	await _aspetta(0.4)
	_ok(m.posizione() > prima + 0.25, "al ritorno riprende da dov'era")
	root.propagate_notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	await _aspetta(0.2)
	prima = m.posizione()
	await _aspetta(0.2)
	_ok(m.posizione() > prima, "su PC perdere il fuoco non ferma la musica")
	root.propagate_notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	audio.sospendi_senza_focus = true
	root.propagate_notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	await _aspetta(0.2)
	prima = m.posizione()
	await _aspetta(0.2)
	_ok(absf(m.posizione() - prima) < 0.02, "su telefono invece sì")
	root.propagate_notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	audio.sospendi_senza_focus = false
	audio.ferma_ciclo(&"vento", 0.0)
	audio.ferma_ciclo(&"mare_ciclo", 0.0)


func _abbassamento_e_limitatore() -> void:
	_titolo("Abbassamento sotto le esplosioni e limitatore")
	_libera()
	audio.musica(&"menu", &"subito")
	var cattura: AudioEffectCapture = _cattura(&"Musica")
	await _aspetta(0.8)
	var libera: Vector3 = await _misura(cattura, 0.4)
	audio.suona(&"esplosione_boss")  # tono finto a -6 dB di picco
	await _aspetta(0.1)
	var sotto: Vector3 = await _misura(cattura, 0.5)
	var calo: float = linear_to_db(libera.x / sotto.x)
	_ok(calo > 2.0 and calo < 6.0, "la musica si abbassa di %.1f dB" % calo)
	_togli_cattura(&"Musica")

	var finale: AudioEffectCapture = _cattura(&"Master")
	audio.voci.ferma_tutto()
	for e: Catalogo.Evento in audio.catalogo.eventi.values():
		e.ultimo_us = -1000000000
		if not Catalogo.e_ciclo(e.nome):
			audio.suona(e.nome, Vector2.INF, 2.0)
	var pieno: Vector3 = await _misura(finale, 0.4)
	_ok(pieno.z <= db_to_linear(-0.9) and pieno.z > 0.5,
			"con tutto insieme il Master resta sotto -1 dB (picco %.2f dB)" % linear_to_db(pieno.z))
	_togli_cattura(&"Master")


func _volumi() -> void:
	_titolo("Volumi e salvataggio")
	var i: int = AudioServer.get_bus_index(&"Musica")
	_cambi_volume.clear()
	audio.volume(&"Musica", 0.5)
	_ok(absf(AudioServer.get_bus_volume_db(i) + 12.04) < 0.1 and not AudioServer.is_bus_mute(i),
			"0,5 vale -12 dB")
	_ok(_cambi_volume == [&"Musica"], "segnale volume_cambiato")
	audio.volume(&"Musica", 0.5)
	_ok(_cambi_volume.size() == 1, "stesso valore: nessun segnale")
	audio.volume(&"Armi", 0.0)
	_ok(AudioServer.is_bus_mute(AudioServer.get_bus_index(&"Armi")), "0 è muto")
	audio.volume(&"Effetti", 7.0)
	_ok(audio.leggi_volume(&"Effetti") == 1.0, "valori limitati tra 0 e 1")
	audio.muto(true)
	_ok(AudioServer.is_bus_mute(0) and audio.leggi_volume(&"Master") == 1.0, "muto generale")
	await _aspetta(0.8)
	var riletto := Volumi.new()
	riletto.percorso = CFG_PROVA
	var file := ConfigFile.new()
	_ok(file.load(CFG_PROVA) == OK and is_equal_approx(file.get_value("volumi", "Musica"), 0.5)
			and file.get_value("volumi", "muto") == true, "salvato in user:// dopo mezzo secondo")
	riletto.carica()
	_ok(riletto.leggi(&"Musica") == 0.5 and riletto.leggi(&"Armi") == 0.0 and riletto.muto, "riletto")
	audio.salva_volumi = false
	audio.volume(&"Musica", 0.9)
	await _aspetta(0.8)
	audio.salva_subito()
	file.load(CFG_PROVA)
	_ok(is_equal_approx(file.get_value("volumi", "Musica"), 0.5), "salvataggio disattivabile")
	audio.salva_volumi = true
	audio.muto(false)
	for bus: StringName in Volumi.BUS:
		audio.volume(bus, 1.0)
	audio.salva_subito()
	audio.volume(&"nessuno", 0.3)
	_ok(Avvisi.quanti("nessuno") == 1, "bus sconosciuto: un avviso")


## Come sul web: le musiche leggere vere arrivano una alla volta, a volo iniziato.
func _musica_in_ritardo() -> void:
	_titolo("Musica che arriva a volo iniziato")
	const WEB: String = "user://prova_audio_web/"
	var m := audio.lettore_musica
	var pesi: Dictionary[String, int] = {}
	for f: String in _tracce("musica_web"):
		var brano: String = f.get_slice("_", 0) + "_" + f.get_slice("_", 1)
		pesi[brano] = pesi.get(brano, 0) + FileAccess.get_file_as_bytes("res://assets/audio/musica_web/" + f).size()
	_ok(_tracce("musica_web") == _tracce("musica"), "ogni strato ha la sua versione leggera")
	_ok(pesi["teatro_01"] < 500000 and pesi["menu_base.ogg"] < 400000 and pesi.values().reduce(func(a: int, b: int) -> int: return a + b) < 9000000,
			"e pesa poco: quadro 1 %d kB, menu %d kB" % [pesi["teatro_01"] / 1000, pesi["menu_base.ogg"] / 1000])
	_arriva(WEB, "musica")
	_arriva(WEB, "menu_base")
	audio.imposta_radice(WEB)
	m.campioni = true
	audio.musica(&"menu", &"subito")
	await _aspetta(0.6)
	_ok(audio.musica_corrente() == &"menu", "suonano i file di musica_web/")
	var flusso := m._brani[&"menu"].flussi[0] as AudioStreamOggVorbis
	var menu: Dictionary = m._json["menu"]
	_ok(absf(flusso.get_length() - flusso.loop_offset - menu["battute"] * 240.0 / menu["bpm"]) < 0.002,
			"il giro salta la coda: %.3f s, %.3f di coda" % [flusso.get_length(), flusso.loop_offset])
	var avvisi: int = Avvisi.quanti("brano") + Avvisi.quanti("strato")
	audio.musica(&"teatro_05", &"sfuma", &"teatro_01")
	await _aspetta(0.5)
	_ok(m.lettori_attivi() == 1 and audio.musica_corrente() == &"", "il brano manca: quello di prima si spegne piano")
	await _aspetta(1.3)
	audio.riprova_musica()
	await _aspetta(0.2)
	_ok(m.lettori_attivi() == 0 and m.atteso() == &"teatro_05", "poi silenzio, anche se arriva un pacco che non lo contiene")
	_arriva(WEB, "teatro_05_base")
	audio.riprova_musica()
	await _aspetta(0.6)
	var entrata: float = m._lettori[m._attivo].sfumo
	_ok(audio.musica_corrente() == &"teatro_05" and entrata > 0.0 and entrata < 0.9,
			"arriva: entra in dissolvenza (%.2f)" % entrata)
	audio.musica(&"boss_mutanti", &"battuta", &"boss_predoni")
	await _aspetta(0.2)
	_ok(audio.musica_corrente() == &"teatro_05", "boss senza musica né riserva: continua quella del quadro")
	_arriva(WEB, "boss_predoni_base")
	m.riprova()
	audio.musica(&"boss_mutanti", &"subito", &"boss_predoni")
	await _aspetta(0.6)
	audio.riprova_musica()
	await _aspetta(0.6)
	_ok(audio.musica_corrente() == &"boss_predoni" and m.atteso() == &"boss_mutanti", "con la riserva: suona subito quella")
	_arriva(WEB, "boss_mutanti_base")
	audio.riprova_musica()
	await _aspetta(0.6)
	_ok(audio.musica_corrente() == &"boss_mutanti" and m.lettori_attivi() == 2, "e il brano giusto le subentra")
	audio.musica(&"teatro_07", &"sfuma", &"teatro_05")
	_ok(m._attesa_riserva == m.ATTESA_RISERVA, "un brano che tarda si aspetta in silenzio")
	m._attesa_riserva = 0.3
	await _aspetta(0.2)
	_ok(audio.musica_corrente() == &"", "per un po'")
	await _aspetta(0.7)
	_ok(audio.musica_corrente() == &"teatro_05" and m.atteso() == &"teatro_07", "poi suona la riserva")
	audio.musica(&"hangar", &"sfuma", &"teatro_05")
	await _aspetta(0.2)
	_ok(audio.musica_corrente() == &"teatro_05" and m.lettori_attivi() == 1, "se la riserva suona già non si ferma niente")
	_ok(Avvisi.quanti("brano") + Avvisi.quanti("strato") == avvisi, "e nessun avviso")
	audio.ferma_musica(0.0)
	m.campioni = false
	audio.imposta_radice(RADICE_FINTI)
	for f: String in DirAccess.get_files_at(WEB + "musica_web"):
		DirAccess.remove_absolute(WEB + "musica_web/" + f)


func _tracce(cartella: String) -> Array:
	return Array(DirAccess.get_files_at("res://assets/audio/" + cartella)).filter(func(f: String) -> bool: return f.ends_with(".ogg"))


func _arriva(cartella: String, nome: String) -> void:
	var file: String = "musica_web/%s.%s" % [nome, "json" if nome == "musica" else "ogg"]
	DirAccess.make_dir_recursive_absolute(cartella + "musica_web")
	DirAccess.copy_absolute("res://assets/audio/" + file, cartella + file)


## Il percorso del web (modalità Sample), acceso a mano: qui i lettori restano Stream e si possono misurare.
func _campioni() -> void:
	_titolo("Web a campioni: un lettore per strato, tutto col volume")
	var m := audio.lettore_musica
	_ok(not audio.campioni and not m.campioni and audio.volumi.margine_db == Autoload.MARGINE_DB,
			"fuori dal web resta tutto com'era")
	m.abbassa()
	await _aspetta(0.2)
	_ok(m.abbassamento_db() == 0.0, "senza campioni la musica non si abbassa da codice")
	_libera()
	audio.ferma_musica(0.0)
	audio.imposta_radice(RADICE_FINTI)
	m.campioni = true
	audio.volumi.margine_db = Autoload.MARGINE_CAMPIONI_DB
	audio.muto(true)
	audio.muto(false)
	_ok(is_equal_approx(AudioServer.get_bus_volume_db(0), -6.0) and audio.leggi_volume(&"Master") == 1.0,
			"margine sul Master, senza toccare il cursore")
	audio.tensione(0.7)
	audio.prepara_musica(&"menu")
	await _aspetta(0.3)
	audio.musica(&"menu", &"subito")
	await _aspetta(0.5)
	var lettore: Array = m._lettori[m._attivo].nodi
	var posizioni: Array[float] = []
	for n: AudioStreamPlayer in lettore:
		posizioni.append(n.get_playback_position())
	_ok(lettore.all(func(n: AudioStreamPlayer) -> bool: return n.playing and n.stream is AudioStreamOggVorbis)
			and posizioni.max() - posizioni.min() < 0.001, "tre lettori in fase %s" % str(posizioni))
	_ok(absf((lettore[0] as AudioStreamPlayer).volume_db - (m.VOLUME_DB + linear_to_db(0.707))) < 0.2,
			"il volume di ogni strato sta sul suo lettore")
	audio.tensione(0.0)
	_libera()
	audio.suona(&"esplosione_piccola", _centro())
	await _aspetta(0.15)
	_ok(m.abbassamento_db() == 0.0, "le esplosioni piccole non abbassano la musica")
	for evento: StringName in Autoload.SOTTO:
		audio.suona(evento, _centro())
		await _aspetta(0.15)
		_ok(m.abbassamento_db() < -3.9, "%s abbassa la musica (%.1f dB)" % [evento, m.abbassamento_db()])
		await _aspetta(0.8)
		_ok(m.abbassamento_db() == 0.0, "e poi torna")
		_libera()
	audio.pericolo(true)
	await _aspetta(0.4)
	_ok(is_equal_approx(m.attenuazione_db(), -4.0), "pericolo: solo volume")
	audio.pausa(true)
	await _aspetta(0.4)
	_ok(is_equal_approx(m.attenuazione_db(), -8.0), "in pausa vale la pausa")
	audio.pausa(false)
	audio.pericolo(false)
	await _aspetta(0.5)

	await _fino_a(0.6)
	audio.musica(&"teatro_01")
	var scarto: float = await _scarto_al_cambio(2.0)
	_ok(audio.musica_corrente() == &"teatro_01" and absf(scarto) < 0.06,
			"cambia sulla battuta (scarto %.0f ms)" % [scarto * 1000.0])
	await _aspetta(0.5)
	_ok(m.lettori_attivi() == 1, "il vecchio è uscito")
	audio.prepara_musica(&"teatro_02")
	audio.prepara_musica(&"boss_predoni")
	await _aspetta(0.4)
	var menu: RefCounted = m._brani[&"menu"]
	var seq: OggPacketSequence = (menu.flussi[0] as AudioStreamOggVorbis).packet_sequence
	_ok(not menu.decodificato and m._brani[&"teatro_01"].decodificato and m._brani[&"boss_predoni"].decodificato,
			"si tengono in memoria il brano in corso e gli ultimi due preparati")
	_ok(seq.get_length() > 7.0, "il brano liberato resta intero")
	_finiti.clear()
	audio.musica(&"allarme", &"subito")
	await _aspetta(1.6)
	_ok(_finiti == [&"allarme"], "un brano senza ciclo segnala la fine")
	audio.musica(&"menu", &"subito")
	await _aspetta(0.3)
	_ok(menu.decodificato and m.posizione() > 0.1, "il brano liberato si ricarica e suona")
	audio.ferma_musica(0.0)
	audio.imposta_radice(RADICE_FINTI)
	m.campioni = false
	audio.volumi.margine_db = Autoload.MARGINE_DB
	audio.muto(true)
	audio.muto(false)
	audio.salva_subito()


func _prestazioni() -> void:
	_titolo("Prestazioni")
	_libera()
	audio.cicli.ferma_tutto()
	var nomi: Array[StringName] = [&"impatto_metallo", &"arma_mitragliatrice", &"nemico_mitragliatrice",
			&"esplosione_piccola", &"nemico_contraerea", &"impatto_corazza"]
	var p: Vector2 = _centro()
	var t: int = Time.get_ticks_usec()
	for i: int in 2000:
		audio.suona(nomi[i % nomi.size()], p)
	var normale: float = (Time.get_ticks_usec() - t) / 1000.0
	_ok(normale < 50.0, "2000 chiamate con gli intervalli del catalogo: %.2f ms (%.1f µs l'una)"
			% [normale, normale / 2.0])
	_ok(audio.voci.attive() <= nomi.size(), "e non si accumulano voci (%d)" % audio.voci.attive())
	var salvati: Dictionary[StringName, float] = {}
	for nome: StringName in audio.catalogo.eventi:
		salvati[nome] = _evento(nome).intervallo
		_evento(nome).intervallo = 0.0
	_libera()
	for e: Catalogo.Evento in audio.catalogo.eventi.values():
		if not Catalogo.e_ciclo(e.nome):
			for i: int in e.voci:
				audio.suona(e.nome, p)
	await process_frame
	t = Time.get_ticks_usec()
	for i: int in 2000:
		audio.suona(nomi[i % nomi.size()], p)
	var peggiore: float = (Time.get_ticks_usec() - t) / 1000.0
	_ok(peggiore < 500.0, "2000 chiamate che rubano sempre una voce: %.1f ms (%.1f µs l'una)"
			% [peggiore, peggiore / 2.0])
	for nome: StringName in salvati:
		_evento(nome).intervallo = salvati[nome]
	await _aspetta(0.5)
	# Un fotogramma «pieno»: 20 suoni diversi, come in una battaglia.
	_libera()
	t = Time.get_ticks_usec()
	for nome: StringName in nomi:
		audio.suona(nome, p)
	print("  (sei suoni in un fotogramma: %d µs)" % (Time.get_ticks_usec() - t))


func _banco() -> void:
	_titolo("Banco di prova")
	_libera()
	var scena := load("res://tests/audio/banco_audio.tscn") as PackedScene
	var banco: Node = scena.instantiate()
	root.add_child(banco)
	await _aspetta(0.3)
	var pulsanti: Array[Node] = banco.find_children("*", "BaseButton", true, false)
	_ok(pulsanti.size() > 70, "il banco ha %d comandi" % pulsanti.size())
	for n: Node in pulsanti:
		var b := n as BaseButton
		if b.toggle_mode:
			b.button_pressed = true
			b.button_pressed = false
		else:
			b.pressed.emit()
	for n: Node in banco.find_children("*", "HSlider", true, false):
		var s := n as HSlider
		var v: float = s.value
		s.value = s.min_value
		s.value = v
	await _aspetta(0.5)
	_ok(true, "tutti i comandi premuti")
	banco.free()
	audio.pausa(false)
	audio.pericolo(false)
	audio.muto(false)
	for bus: StringName in Volumi.BUS:
		audio.volume(bus, 1.0)
	audio.salva_subito()
	if audio.radice != RADICE_FINTI:
		audio.imposta_radice(RADICE_FINTI)
