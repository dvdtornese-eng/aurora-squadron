extends Node
## Musica adattiva: strati sincronizzati di un brano, due lettori A/B per cambiare brano,
## passa-basso del bus Musica per pausa e pericolo.
## Sul web (modalità Sample, vedi "campioni") niente strati sincronizzati né effetti dei bus:
## un lettore per strato, avviati insieme, e tutto il resto si fa col volume. I file sono quelli leggeri di
## musica_web/, li decodifica il browser (musica_browser.gd) e possono arrivare a partita già iniziata.

signal finita(brano: StringName)

const Avvisi := preload("res://scripts/audio/avvisi.gd")
const Browser := preload("res://scripts/audio/musica_browser.gd")

const BUS: StringName = &"Musica"
const STRATI: Array[StringName] = [&"base", &"ritmo", &"eroico"]
## Brani che suonano una volta sola, se musica.json non dice altro.
const SENZA_CICLO: Array[StringName] = [&"allarme", &"vittoria", &"sconfitta"]
const VOLUME_DB: float = 0.0
const PAUSA_DB: float = -8.0
const TAGLIO_APERTO: float = 20500.0
const TAGLIO_PAUSA: float = 900.0
const TAGLIO_PERICOLO: float = 2200.0
## I brani con «calma» in musica.json: a cielo vuoto la musica è velata, e si apre appena arrivano i primi nemici.
const TAGLIO_CALMA: float = 3000.0
const CALMA_VUOTA: float = 0.02
const CALMA_FINITA: float = 0.1
const SFUMATURA: float = 1.5
const SFUMATURA_BATTUTA: float = 0.25
## Secondi per passare da tensione 0 a 1 e da 1 a 0: si sale in fretta, si torna alla calma piano.
const SALITA_STRATO: float = 2.5
const DISCESA_STRATO: float = 7.0
# Solo con i campioni, al posto di compressore e passa-basso.
const PERICOLO_DB: float = -4.0
const SOTTO_DB: float = -4.0
const SOTTO_TENUTA: float = 0.35
const SOTTO_ATTACCO: float = 0.04
const SOTTO_RILASCIO: float = 0.35
## Secondi di silenzio, aspettando un brano che deve ancora arrivare, prima di suonare quello di riserva.
const ATTESA_RISERVA: float = 8.0
## Pacchetti Ogg che restano di uno strato quando i suoi campioni si liberano.
const PACCHETTI_RESTO: int = 4


class Brano:
	var nome: StringName
	var ciclo: bool = true
	var calma: bool = false  # velato finché la tensione è bassa
	var battuta_s: float = 0.0  # durata di una battuta; 0 = sconosciuta
	var coda: float = 0.0  # secondi dell'inizio ripetuti in fondo al file: il giro riparte dopo
	var in_attesa: Dictionary[StringName, String] = {}  # strato -> percorso in caricamento
	var strati: Array[StringName] = []
	var volumi: PackedFloat32Array = PackedFloat32Array()  # ampiezza 0..1 di ogni strato
	var tensione: float = 0.0  # quella che si sente: insegue la tensione chiesta dal gioco
	var flusso: AudioStreamSynchronized
	var flussi: Array[AudioStream] = []  # gli stessi strati, uno per uno
	var tracce: PackedStringArray = PackedStringArray()  # gli strati, quando li suona il browser
	var decodificato: bool = false  # i campioni sono nella memoria del browser
	var mancante: bool = false

	func pronto() -> bool:
		return flusso != null or (decodificato and not tracce.is_empty())


class Lettore:
	var indice: int
	var nodo: AudioStreamPlayer  # il primo di "nodi": fa fede per posizione e fine
	var nodi: Array[AudioStreamPlayer] = []  # uno per strato; senza campioni si usa solo il primo
	var brano: Brano
	var sfumo: float = 0.0
	var passo: float = 0.0


var radice: String = ""
## Vero sul web in modalità Sample. Lo imposta Audio.
var campioni: bool = false
var _cartella: String = "musica"
var _browser: Browser  # nullo se le musiche le suona il motore
var _json: Dictionary = {}
var _json_letto: bool = false
var _brani: Dictionary[StringName, Brano] = {}
var _lettori: Array[Lettore] = []
var _attivo: int = 0
var _tensione: float = 0.0

var _richiesto: Brano
var _assente: StringName = &""  # brano chiesto quando il suo file non c'era ancora
var _riserva: StringName = &""  # che cosa suonare se tarda
var _attesa_riserva: float = 0.0
var _transizione: StringName = &"battuta"
var _confine: float = -1.0  # posizione (s) della battuta a cui cambiare
var _resto: float = 0.0  # secondi che mancano al confine
var _posizione_prima: float = 0.0
var _blocco: float = 0.012  # di quanto avanza la posizione a ogni mix (secondi)

var _in_pausa: bool = false
var _in_pericolo: bool = false
var _sospesa: bool = false
var _attenuazione_db: float = 0.0
var _taglio: float = TAGLIO_APERTO
var _sotto_db: float = 0.0
var _sotto_s: float = 0.0
var _preparati: Array[Brano] = []  # gli ultimi due chiesti: i loro campioni si tengono
var _filtro: AudioEffectLowPassFilter
var _indice_filtro: int = -1


func _ready() -> void:
	for i: int in 2:
		var l := Lettore.new()
		l.indice = i
		for s: StringName in STRATI:
			var nodo := AudioStreamPlayer.new()
			nodo.bus = BUS
			add_child(nodo)
			l.nodi.append(nodo)
		l.nodo = l.nodi[0]
		_lettori.append(l)
	var bus: int = AudioServer.get_bus_index(BUS)
	if bus >= 0:
		for i: int in AudioServer.get_bus_effect_count(bus):
			var effetto := AudioServer.get_bus_effect(bus, i) as AudioEffectLowPassFilter
			if effetto != null:
				_filtro = effetto
				_indice_filtro = i
				AudioServer.set_bus_effect_enabled(bus, i, false)
				break
	if _filtro == null:
		Avvisi.una_volta("manca il passa-basso sul bus Musica (default_bus_layout.tres)")


# --- Caricamento -----------------------------------------------------------

func _leggi_json() -> void:
	if _json_letto:
		return
	_json_letto = true
	_browser = null
	_cartella = "musica"
	if FileAccess.file_exists(radice.path_join("musica_web/musica.json")) \
			and (campioni or not ResourceLoader.exists(radice.path_join("musica/musica.json"))):
		_cartella = "musica_web"
		var browser := Browser.new()
		if browser.collega():
			_browser = browser
	var percorso: String = radice.path_join(_cartella).path_join("musica.json")
	var dati: Variant = null
	if ResourceLoader.exists(percorso):
		var risorsa := load(percorso) as JSON
		if risorsa != null:
			dati = risorsa.data
	elif FileAccess.file_exists(percorso):
		dati = JSON.parse_string(FileAccess.get_file_as_string(percorso))
	if dati is Dictionary:
		_json = dati
	else:
		Avvisi.una_volta("manca %s" % percorso)


## Avvia il caricamento in secondo piano di un brano (se non è già pronto).
func prepara(nome: StringName) -> Brano:
	var b: Brano = _brani.get(nome)
	if b != null:
		_ricorda(b)
		if campioni and b.flusso != null and not b.decodificato:
			_decodifica(b)
		elif not b.pronto() and not b.mancante and b.in_attesa.is_empty():
			_chiedi(b)  # il browser l'aveva già lasciato andare
		return b
	_leggi_json()
	b = Brano.new()
	b.nome = nome
	b.ciclo = not SENZA_CICLO.has(nome)
	_brani[nome] = b
	_ricorda(b)
	var scheda: Dictionary = _json.get(String(nome), {})
	var dichiarati: Array = scheda.get("strati", [])
	if scheda.is_empty():
		if not _json.is_empty():
			Avvisi.una_volta("il brano «%s» non è in musica.json" % nome)
	else:
		b.ciclo = scheda.get("ciclo", b.ciclo)
		b.calma = scheda.get("calma", false)
		b.coda = scheda.get("coda", 0.0)
		var bpm: float = scheda.get("bpm", 0.0)
		var battute: float = scheda.get("battute", 0.0)
		var durata: float = scheda.get("durata", 0.0)
		if battute > 0.0 and durata > 0.0:
			b.battuta_s = durata / battute
		elif bpm > 0.0:
			b.battuta_s = 240.0 / bpm
	_chiedi(b)
	if b.in_attesa.is_empty():
		b.mancante = true
	# Sul web è normale che un brano arrivi più tardi (vedi `riprova`).
	if _cartella == "musica":
		for strato: String in dichiarati:
			if not b.in_attesa.has(StringName(strato)):
				Avvisi.una_volta("manca lo strato %s" % _percorso(nome, StringName(strato)))
		if b.mancante:
			Avvisi.una_volta("manca il brano «%s»" % nome)
	return b


func _percorso(nome: StringName, strato: StringName) -> String:
	return radice.path_join("%s/%s_%s.ogg" % [_cartella, nome, strato])


## Mette in attesa gli strati che ci sono. Quelli di musica_web/ sono file così come sono, non risorse importate.
func _chiedi(b: Brano) -> void:
	for strato: StringName in STRATI:
		var percorso: String = _percorso(b.nome, strato)
		if _cartella != "musica":
			if FileAccess.file_exists(percorso):
				b.in_attesa[strato] = percorso
		elif ResourceLoader.exists(percorso) \
				and ResourceLoader.load_threaded_request(percorso, "AudioStream") == OK:
			b.in_attesa[strato] = percorso


func _controlla_caricamenti() -> void:
	for b: Brano in _brani.values():
		if b.pronto() or b.mancante or b.in_attesa.is_empty():
			continue
		if _browser != null:
			_segui_browser(b)
			continue
		if _cartella != "musica":
			_componi(b)
			continue
		var finiti: bool = true
		for percorso: String in b.in_attesa.values():
			if ResourceLoader.load_threaded_get_status(percorso) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
				finiti = false
				break
		if finiti:
			_componi(b)


func _componi(b: Brano) -> void:
	var flussi: Array[AudioStream] = []
	for strato: StringName in STRATI:
		if not b.in_attesa.has(strato):
			continue
		var percorso: String = b.in_attesa[strato]
		var flusso: AudioStream
		if _cartella == "musica":
			flusso = ResourceLoader.load_threaded_get(percorso) as AudioStream
		else:
			flusso = _leggi_grezzo(percorso, b.coda * 0.5)
		if flusso == null:
			Avvisi.una_volta("strato non leggibile %s" % percorso)
			continue
		var ogg := flusso as AudioStreamOggVorbis
		if ogg != null:
			ogg.loop = b.ciclo
			ogg.loop_offset = _inizio_giro(ogg, b)
		flussi.append(flusso)
		b.strati.append(strato)
	b.in_attesa.clear()
	if flussi.is_empty():
		b.mancante = true
		return
	var insieme := AudioStreamSynchronized.new()
	insieme.stream_count = flussi.size()
	for i: int in flussi.size():
		insieme.set_sync_stream(i, flussi[i])
	b.volumi.resize(flussi.size())
	b.flussi = flussi
	b.flusso = insieme
	if campioni:
		_decodifica(b)


## Un file di musica_web/ per il motore. La compressione sporca gli ultimi istanti: si tolgono `taglio_s` secondi in fondo,
## così il giro passa da un punto pulito della coda allo stesso punto dell'inizio.
func _leggi_grezzo(percorso: String, taglio_s: float) -> AudioStreamOggVorbis:
	var ogg := AudioStreamOggVorbis.load_from_buffer(FileAccess.get_file_as_bytes(percorso))
	if ogg != null and taglio_s > 0.0:
		var pacchetti: OggPacketSequence = ogg.packet_sequence
		var fine: PackedInt64Array = pacchetti.granule_positions
		fine[-1] -= roundi(taglio_s * pacchetti.sampling_rate)
		pacchetti.granule_positions = fine
		ogg.packet_sequence = pacchetti
	return ogg


## Il punto (in secondi) da cui riparte un ciclo suonato a campioni.
func _inizio_giro(ogg: AudioStreamOggVorbis, b: Brano) -> float:
	if not campioni:
		return b.coda * 0.5
	var mix: float = AudioServer.get_mix_rate()
	if b.coda == 0.0:
		return 2.0 / mix  # la decodifica lascia 2 campioni muti in testa: ripartendo da lì si sentirebbe un tic
	# Il motore ricampiona con un passo arrotondato a 1/65536: in un minuto resta indietro di una trentina di campioni.
	var passo: float = ogg.packet_sequence.sampling_rate / mix * 65536.0
	var giro: float = ogg.get_length() - b.coda * 0.5
	return ogg.get_length() - giro * passo / floorf(passo)


## Consegna gli strati al browser, uno per fotogramma, e aspetta che li abbia decodificati tutti.
func _segui_browser(b: Brano) -> void:
	for strato: StringName in b.in_attesa:
		var traccia: String = "%s_%s" % [b.nome, strato]
		if not b.tracce.has(traccia):
			b.tracce.append(traccia)
			b.strati.append(strato)
			_browser.apri(traccia, FileAccess.get_file_as_bytes(b.in_attesa[strato]), b.coda, b.ciclo)
			return
	for traccia: String in b.tracce:
		match _browser.stato(traccia):
			Browser.Stato.IN_CORSO:
				return
			Browser.Stato.FALLITA:
				_lascia_browser()
				return
	b.volumi.resize(b.strati.size())
	b.in_attesa.clear()
	b.decodificato = true
	_libera_campioni()


## Questo browser non legge gli Ogg (Safari prima della 18.4): da qui in poi le musiche le suona il motore.
func _lascia_browser() -> void:
	for l: Lettore in _lettori:
		_spegni(l)
	_browser = null
	for b: Brano in _brani.values():
		b.tracce.clear()
		b.strati.clear()
		b.decodificato = false
		if not b.mancante:
			b.in_attesa.clear()
			_chiedi(b)


# --- Campioni (web) ---------------------------------------------------------

## Decodifica subito gli strati, al caricamento, invece che al primo avvio (bloccherebbe il gioco).
func _decodifica(b: Brano) -> void:
	for flusso: AudioStream in b.flussi:
		var ogg := flusso as AudioStreamOggVorbis
		if ogg != null:
			ogg.loop_offset = _inizio_giro(ogg, b)
		AudioServer.register_stream_as_sample(flusso)
	b.decodificato = true
	_libera_campioni()


func _ricorda(b: Brano) -> void:
	_preparati.erase(b)
	_preparati.append(b)
	if _preparati.size() > 2:
		_preparati.remove_at(0)


## I campioni (circa 23 MB al minuto per strato) restano nel browser e Godot non permette di toglierli:
## per i brani che non servono più li si sostituisce con quelli di un pezzetto del file.
func _libera_campioni() -> void:
	for b: Brano in _brani.values():
		if not b.decodificato or b == _richiesto or _preparati.has(b) \
				or _lettori.any(func(l: Lettore) -> bool: return l.brano == b):
			continue
		if _browser != null:
			for traccia: String in b.tracce:
				_browser.libera(traccia)
			b.tracce.clear()
			b.strati.clear()
		for flusso: AudioStream in b.flussi:
			var ogg := flusso as AudioStreamOggVorbis
			if ogg == null:
				continue
			var intera: OggPacketSequence = ogg.packet_sequence
			var corta := OggPacketSequence.new()
			corta.sampling_rate = intera.sampling_rate
			corta.packet_data = intera.packet_data.slice(0, PACCHETTI_RESTO)
			corta.granule_positions = intera.granule_positions.slice(0, PACCHETTI_RESTO)
			ogg.packet_sequence = corta
			AudioServer.register_stream_as_sample(ogg)
			ogg.packet_sequence = intera
		b.decodificato = false


# --- Comandi ---------------------------------------------------------------

## Se il file non c'è ancora (sul web i brani arrivano a pacchi) il brano entra in dissolvenza appena arriva, vedi `riprova`.
## Intanto: con «sfuma» la musica di prima si spegne e, se dopo un po' manca ancora, parte `riserva`; con le altre
## transizioni si passa subito a `riserva`, o resta la musica di adesso.
func suona(nome: StringName, transizione: StringName, riserva: StringName = &"") -> void:
	_assente = &""
	var l: Lettore = _lettori[_attivo]
	if l.brano != null and l.brano.nome == nome and l.passo >= 0.0:
		_richiesto = null  # già in corso
		return
	if _richiesto != null and _richiesto.nome == nome:
		_transizione = transizione
		return
	var b: Brano = prepara(nome)
	if b.mancante:
		if not b.ciclo:
			# Il gioco potrebbe aspettare la fine di questo brano: non va lasciato appeso.
			finita.emit.call_deferred(nome)
		elif transizione == &"sfuma" and corrente() != riserva:
			ferma(SFUMATURA)
			_aspetta(nome, riserva, ATTESA_RISERVA)
		else:
			if not riserva.is_empty():
				suona(riserva, transizione)
			_aspetta(nome, &"", 0.0)
		return
	_richiesto = b
	_transizione = transizione
	_confine = -1.0
	_controlla_caricamenti()
	_prova_cambio(0.0)


func _aspetta(nome: StringName, riserva: StringName, secondi: float) -> void:
	_assente = nome
	_riserva = riserva
	_attesa_riserva = secondi


## Il brano atteso tarda troppo: si suona quello di riserva, e si continua ad aspettare.
func _controlla_riserva(delta: float) -> void:
	if _assente.is_empty() or _riserva.is_empty():
		return
	_attesa_riserva -= delta
	if _attesa_riserva <= 0.0:
		var nome: StringName = _assente
		suona(_riserva, &"sfuma")
		_aspetta(nome, &"", 0.0)


## Sono arrivati file nuovi: si dimenticano i brani che mancavano, e quello rimasto in sospeso entra in dissolvenza.
func riprova() -> void:
	for nome: StringName in _brani.keys():
		if _brani[nome].mancante:
			_preparati.erase(_brani[nome])
			_brani.erase(nome)
	if _json.is_empty():
		_json_letto = false
	if not _assente.is_empty():
		var riserva: StringName = _riserva
		var secondi: float = _attesa_riserva
		var nome: StringName = _assente
		if prepara(nome).mancante:
			_aspetta(nome, riserva, secondi)
		else:
			suona(nome, &"sfuma")


func ferma(sfumatura: float) -> void:
	_assente = &""
	_richiesto = null
	for l: Lettore in _lettori:
		if l.brano == null:
			continue
		if sfumatura <= 0.0:
			_spegni(l)
		else:
			l.passo = -1.0 / sfumatura


func tensione(valore: float) -> void:
	_tensione = clampf(valore, 0.0, 1.0)


func pausa(attiva: bool) -> void:
	_in_pausa = attiva


func pericolo(attivo: bool) -> void:
	_in_pericolo = attivo


## Un'esplosione grande: senza compressore la musica si fa da parte da qui.
func abbassa() -> void:
	if campioni:
		_sotto_s = SOTTO_TENUTA


## App in secondo piano: tutto fermo nello stesso punto.
func sospendi(si: bool) -> void:
	_sospesa = si
	for l: Lettore in _lettori:
		if _browser != null:
			_browser.sospendi(l.indice, si)
		for nodo: AudioStreamPlayer in l.nodi:
			nodo.stream_paused = si


func azzera() -> void:
	ferma(0.0)
	for l: Lettore in _lettori:
		for nodo: AudioStreamPlayer in l.nodi:
			nodo.stream = null
	_preparati.clear()
	_libera_campioni()
	_brani.clear()
	_browser = null
	_json = {}
	_json_letto = false


# --- Stato (per il banco e le prove) ---------------------------------------

func corrente() -> StringName:
	var l: Lettore = _lettori[_attivo]
	return l.brano.nome if l.brano != null and l.passo >= 0.0 else &""


func richiesto() -> StringName:
	return _richiesto.nome if _richiesto != null else &""


## Vero se le musiche le suona il browser, falso se le suona il motore.
func dal_browser() -> bool:
	return _browser != null


func leggi_tensione() -> float:
	return _tensione


## Ampiezza 0..1 di uno strato del brano in corso (-1 se non c'è).
func volume_strato(strato: StringName) -> float:
	var b: Brano = _lettori[_attivo].brano
	if b == null:
		return -1.0
	var i: int = b.strati.find(strato)
	return b.volumi[i] if i >= 0 else -1.0


func posizione() -> float:
	var l: Lettore = _lettori[_attivo]
	return _posizione(l) if l.brano != null else 0.0


## Posizione del brano che sta uscendo (-1 se non ce n'è).
func posizione_uscente() -> float:
	var l: Lettore = _lettori[1 - _attivo]
	return _posizione(l) if l.brano != null else -1.0


func _posizione(l: Lettore) -> float:
	return _browser.posizione(l.indice) if _browser != null else l.nodo.get_playback_position()


## Il brano che si aspetta perché il suo file non è ancora arrivato.
func atteso() -> StringName:
	return _assente


func taglio() -> float:
	return _taglio


func attenuazione_db() -> float:
	return _attenuazione_db


func abbassamento_db() -> float:
	return _sotto_db


func lettori_attivi() -> int:
	var n: int = 0
	for l: Lettore in _lettori:
		if l.brano != null:
			n += 1
	return n


# --- Aggiornamento ----------------------------------------------------------

func aggiorna(delta: float) -> void:
	if _sospesa:
		return
	_controlla_caricamenti()
	_controlla_riserva(delta)
	_prova_cambio(delta)
	_aggiorna_filtro(delta)
	_sotto_s -= delta
	var sotto: float = SOTTO_DB if _sotto_s > 0.0 else 0.0
	var tempo: float = SOTTO_ATTACCO if sotto < _sotto_db else SOTTO_RILASCIO
	_sotto_db = move_toward(_sotto_db, sotto, delta * absf(SOTTO_DB) / tempo)
	for l: Lettore in _lettori:
		if l.brano != null:
			_aggiorna_lettore(l, delta)


func _aggiorna_lettore(l: Lettore, delta: float) -> void:
	# Un brano senza ciclo è finito quando tutti i suoi strati sono finiti
	# (AudioStreamSynchronized non manda "finished").
	var finito: bool = _browser.finito(l.indice) if _browser != null else not l.nodo.playing
	# In modalità Sample il playback interno non "suona" mai: fa fede solo il lettore.
	if not finito and not campioni and l.nodo.has_stream_playback():
		finito = not l.nodo.get_stream_playback().is_playing()
	if finito:
		var nome: StringName = l.brano.nome
		var era_corrente: bool = l == _lettori[_attivo] and l.passo >= 0.0
		var una_volta: bool = not l.brano.ciclo
		_spegni(l)
		if era_corrente and una_volta:
			finita.emit(nome)
		return
	l.sfumo = clampf(l.sfumo + l.passo * delta, 0.0, 1.0)
	if l.passo < 0.0 and l.sfumo <= 0.0:
		_spegni(l)
		return
	# Si addolcisce la tensione, non i singoli volumi: così la somma degli strati resta costante.
	var durata: float = SALITA_STRATO if _tensione > l.brano.tensione else DISCESA_STRATO
	l.brano.tensione = move_toward(l.brano.tensione, _tensione, delta / durata)
	for i: int in l.brano.strati.size():
		l.brano.volumi[i] = _volume_voluto(l.brano, i)
		if not campioni:
			l.brano.flusso.set_sync_stream_volume(i, linear_to_db(maxf(l.brano.volumi[i], 0.0001)))
	_regola_volume(l)


func _regola_volume(l: Lettore) -> void:
	# Curva a potenza costante per le dissolvenze incrociate.
	var ampiezza: float = sin(l.sfumo * PI * 0.5)
	var db: float = VOLUME_DB + _attenuazione_db + _sotto_db + linear_to_db(maxf(ampiezza, 0.0001))
	if _browser != null:
		_browser.volumi(l.indice, _ampiezze(l))
		return
	if not campioni:
		l.nodo.volume_db = db
		return
	for i: int in l.brano.strati.size():
		l.nodi[i].volume_db = db + linear_to_db(maxf(l.brano.volumi[i], 0.0001))


## Le ampiezze da dare al browser: non passano dai bus del motore, quindi i cursori del gioco si applicano qui.
func _ampiezze(l: Lettore) -> Vector3:
	var db: float = VOLUME_DB + _attenuazione_db + _sotto_db
	for bus: StringName in [BUS, &"Master"]:
		var i: int = AudioServer.get_bus_index(bus)
		if AudioServer.is_bus_mute(i):
			return Vector3.ZERO
		db += AudioServer.get_bus_volume_db(i)
	var tutto: float = sin(l.sfumo * PI * 0.5) * db_to_linear(db)
	var ampiezze := Vector3.ZERO
	for i: int in l.brano.volumi.size():
		ampiezze[i] = l.brano.volumi[i] * tutto
	return ampiezze


## Quanto si sente ogni strato alla tensione attuale.
## "base" (calma) ed "eroico" (battaglia) sono due esecuzioni dello stesso brano: si danno il cambio
## a potenza costante. "ritmo" è solo percussioni: entra prima e lascia il posto a "eroico", che ha le sue.
func _volume_voluto(b: Brano, i: int) -> float:
	var lotta: float = smoothstep(0.55, 0.85, b.tensione) if b.strati.has(&"eroico") else 0.0
	if b.strati.size() == 1:
		return 1.0
	match b.strati[i]:
		&"eroico":
			return sin(lotta * PI * 0.5)
		&"ritmo":
			return smoothstep(0.2, 0.5, b.tensione) * cos(lotta * PI * 0.5)
		_:
			return cos(lotta * PI * 0.5)


func _spegni(l: Lettore) -> void:
	if _browser != null:
		_browser.ferma(l.indice)
	for nodo: AudioStreamPlayer in l.nodi:
		nodo.stop()
	l.brano = null
	l.sfumo = 0.0
	l.passo = 0.0


func _prova_cambio(delta: float) -> void:
	if _richiesto == null or _sospesa:
		return
	if _richiesto.mancante:
		_richiesto = null
		return
	if not _richiesto.pronto():
		return
	var vecchio: Lettore = _lettori[_attivo]
	if _transizione == &"battuta" and vecchio.brano != null and vecchio.passo >= 0.0 \
			and vecchio.brano.battuta_s > 0.0 and not _al_confine(vecchio, delta):
		return
	_cambia(_richiesto, _transizione)
	_richiesto = null


## Vero quando il brano in corso arriva alla battuta successiva.
## Il nuovo brano parte al mix seguente, allineato alla posizione letta adesso: si cambia
## quando quella posizione è la più vicina alla battuta (errore: mezzo blocco di mix).
func _al_confine(l: Lettore, delta: float) -> bool:
	var battuta: float = l.brano.battuta_s
	var ora: float = _posizione(l)
	if _confine < 0.0:
		_confine = (floorf(ora / battuta) + 1.0) * battuta
		_resto = _confine - ora
		_posizione_prima = ora
		return false
	if ora < _posizione_prima - 0.1:
		return true  # il brano ha ricominciato il ciclo
	# Vicino alla fine del file la posizione di un Ogg in ciclo si ferma per circa un decimo
	# di secondo: lì si conta col tempo, altrove si segue la posizione vera.
	if _browser == null and ora >= l.brano.flusso.get_length() - 0.2:
		_resto -= delta
	elif ora > _posizione_prima:
		_blocco = minf(ora - _posizione_prima, 0.1)
		_resto = _confine - ora
	_posizione_prima = ora
	return _resto <= _blocco * 0.5


func _cambia(b: Brano, transizione: StringName) -> void:
	var vecchio: Lettore = _lettori[_attivo]
	var c_era: bool = vecchio.brano != null
	_attivo = 1 - _attivo
	var nuovo: Lettore = _lettori[_attivo]
	_spegni(nuovo)
	var uscita: float = 0.05
	if transizione == &"sfuma":
		uscita = SFUMATURA
	elif transizione == &"battuta":
		uscita = SFUMATURA_BATTUTA
	if c_era and vecchio.passo >= 0.0:
		vecchio.passo = -1.0 / uscita
	nuovo.brano = b
	b.tensione = _tensione
	for i: int in b.strati.size():
		b.volumi[i] = _volume_voluto(b, i)
		if not campioni:
			b.flusso.set_sync_stream_volume(i, linear_to_db(maxf(b.volumi[i], 0.0001)))
	var entra_piano: bool = transizione == &"sfuma"
	nuovo.sfumo = 0.0 if entra_piano else 1.0
	nuovo.passo = 1.0 / SFUMATURA if entra_piano else 0.0
	if _browser != null:
		_browser.suona(nuovo.indice, b.tracce, _ampiezze(nuovo))
		return
	var quanti: int = b.flussi.size() if campioni else 1
	for i: int in quanti:
		nuovo.nodi[i].stream = b.flussi[i] if campioni else b.flusso
		# Gli strati sincronizzati non esistono in modalità Sample.
		nuovo.nodi[i].playback_type = AudioServer.PLAYBACK_TYPE_DEFAULT if campioni \
				else AudioServer.PLAYBACK_TYPE_STREAM
	_regola_volume(nuovo)
	# Ogni play() dura abbastanza da far scorrere l'audio di qualche millisecondo: gli strati si
	# fermano appena partiti e si riprendono tutti insieme (pochi microsecondi), così restano in fase.
	for i: int in quanti:
		nuovo.nodi[i].play()
		if quanti > 1:
			nuovo.nodi[i].stream_paused = true
	for i: int in quanti:
		nuovo.nodi[i].stream_paused = false


func _taglio_brano() -> float:
	var b: Brano = _lettori[_attivo].brano
	if b == null or not b.calma or b.tensione >= CALMA_FINITA:
		return TAGLIO_APERTO
	return exp(lerpf(log(TAGLIO_CALMA), log(TAGLIO_APERTO), smoothstep(CALMA_VUOTA, CALMA_FINITA, b.tensione)))


func _aggiorna_filtro(delta: float) -> void:
	var calo: float = PAUSA_DB if _in_pausa else (PERICOLO_DB if campioni and _browser == null and _in_pericolo else 0.0)
	_attenuazione_db = move_toward(_attenuazione_db, calo, delta * 30.0)
	var voluto: float = _taglio_brano()
	if _in_pausa:
		voluto = TAGLIO_PAUSA
	elif _in_pericolo:
		voluto = minf(voluto, TAGLIO_PERICOLO)
	if _taglio == voluto:
		return
	# Si scorre in scala logaritmica: l'orecchio sente un passaggio uniforme.
	_taglio = exp(lerpf(log(_taglio), log(voluto), 1.0 - exp(-delta / 0.12)))
	if absf(_taglio - voluto) < voluto * 0.02:
		_taglio = voluto
	if _browser != null:
		_browser.taglio(_taglio)
	if _filtro == null:
		return
	_filtro.cutoff_hz = _taglio
	var bus: int = AudioServer.get_bus_index(BUS)
	var serve: bool = _taglio < TAGLIO_APERTO
	if AudioServer.is_bus_effect_enabled(bus, _indice_filtro) != serve:
		AudioServer.set_bus_effect_enabled(bus, _indice_filtro, serve)
