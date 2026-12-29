extends RefCounted
## Catalogo degli eventi sonori: un dato per evento e le varianti scoperte dai file.

const Avvisi := preload("res://scripts/audio/avvisi.gd")

const ARMI: StringName = &"Armi"
const ESPLOSIONI: StringName = &"Esplosioni"
const AMBIENTE: StringName = &"Ambiente"
const INTERFACCIA: StringName = &"Interfaccia"

const MASSIMO_VARIANTI: int = 16


class Evento:
	var nome: StringName
	var bus: StringName
	## Voci contemporanee massime di questo evento.
	var voci: int
	## Secondi minimi tra due suoni uguali.
	var intervallo: float
	## Variazione casuale del tono (0.05 = più o meno 5 %).
	var tono: float
	## Variazione casuale del volume in dB.
	var variazione_db: float
	## Più alto = più importante (non viene rubato da uno più basso).
	var priorita: int
	var db: float
	var posizionale: bool
	## Se > 0 le varianti salgono in ordine finché le chiamate distano meno di "scala" secondi.
	var scala: float = 0.0
	var varianti: Array[AudioStream] = []
	var ultima: int = -1
	var ultimo_us: int = -1000000000

	## Indice della variante da suonare: a caso senza ripetere l'ultima, oppure a salire.
	func scegli(adesso_us: int) -> int:
		var n: int = varianti.size()
		var i: int = 0
		if scala > 0.0:
			var di_seguito: bool = ultima >= 0 and adesso_us - ultimo_us <= int(scala * 1000000.0)
			i = mini(ultima + 1, n - 1) if di_seguito else 0
		elif n > 1:
			if ultima < 0:
				i = randi() % n
			else:
				i = randi() % (n - 1)
				if i >= ultima:
					i += 1
		ultima = i
		return i


# I file sono già tarati uno contro l'altro (vedi controlla_effetti.py): la colonna dB è il ritocco in partita,
# scelto misurando partite vere col pilota automatico (tests/audio/registra_partita.gd).
# nome: [bus, voci, intervallo, tono, var. dB, priorità, dB, posizionale]
const _TABELLA: Dictionary = {
	&"arma_mitragliatrice": [ARMI, 4, 0.06, 0.04, 1.0, 50, -12.0, true],
	&"arma_pesante": [ARMI, 4, 0.06, 0.04, 1.0, 52, -11.0, true],
	&"arma_missili": [ARMI, 3, 0.15, 0.04, 1.0, 55, -5.0, true],
	&"arma_energia": [ARMI, 4, 0.06, 0.03, 1.0, 50, -12.0, true],
	&"arma_onde": [ARMI, 4, 0.06, 0.04, 1.0, 50, -12.0, true],
	&"arma_siluro": [ARMI, 2, 0.2, 0.04, 1.0, 55, -5.0, true],
	&"bomba_sgancio": [ARMI, 2, 0.2, 0.03, 1.0, 55, -6.0, true],
	&"arma_laser": [ARMI, 3, 0.15, 0.03, 1.0, 54, -8.0, true],
	&"arma_fiamma": [ARMI, 3, 0.25, 0.07, 1.5, 54, -7.0, true],
	&"arma_sfrigolio": [ARMI, 3, 0.08, 0.1, 2.0, 30, -8.0, true],
	&"arma_tesla": [ARMI, 3, 0.18, 0.07, 1.5, 54, -8.0, true],
	&"arma_razzo": [ARMI, 3, 0.2, 0.05, 1.0, 56, -7.0, true],
	&"arma_gregari": [ARMI, 3, 0.12, 0.05, 1.5, 40, -13.0, true],
	&"arma_presa": [ARMI, 1, 0.3, 0.0, 0.0, 86, -3.0, false],
	&"arma_finita": [ARMI, 1, 0.3, 0.0, 0.0, 84, -4.0, false],
	&"arma_carica_pronta": [ARMI, 1, 0.5, 0.0, 0.0, 90, -2.0, false],
	&"arma_mossa_lance": [ARMI, 1, 0.5, 0.0, 0.0, 98, -2.0, false],
	&"arma_mossa_strike": [ARMI, 1, 0.5, 0.0, 0.0, 98, -2.0, false],
	&"arma_mossa_storm": [ARMI, 1, 0.5, 0.0, 0.0, 98, -2.0, false],
	&"arma_mossa_chrono": [ARMI, 1, 0.5, 0.0, 0.0, 98, -2.0, false],
	&"arma_mossa_swarm": [ARMI, 1, 0.5, 0.0, 0.0, 98, -2.0, false],
	&"arma_mossa_nova": [ARMI, 1, 0.5, 0.0, 0.0, 98, -1.0, false],
	&"arma_mossa_guard": [ARMI, 1, 0.5, 0.0, 0.0, 98, -2.0, false],
	&"arma_mossa_slash": [ARMI, 1, 0.5, 0.0, 0.0, 98, -2.0, false],
	&"arma_mossa_dragon": [ARMI, 1, 0.5, 0.0, 0.0, 98, -2.0, false],
	&"arma_mossa_tide": [ARMI, 1, 0.5, 0.0, 0.0, 98, -2.0, false],
	&"arma_mossa_rift": [ARMI, 1, 0.5, 0.0, 0.0, 98, -2.0, false],
	&"arma_mossa_rain": [ARMI, 1, 0.5, 0.0, 0.0, 98, -2.0, false],
	&"arma_mossa_ice": [ARMI, 1, 0.5, 0.0, 0.0, 98, -2.0, false],
	&"arma_mossa_cyclone": [ARMI, 1, 0.5, 0.0, 0.0, 98, -2.0, false],
	&"arma_mossa_bloom": [ARMI, 1, 0.5, 0.0, 0.0, 98, -2.0, false],
	&"arma_mossa_ritorno": [ARMI, 1, 0.5, 0.0, 0.0, 88, -3.0, false],
	&"arma_mossa_fine": [ARMI, 1, 0.5, 0.0, 0.0, 86, -4.0, false],
	&"arma_saetta": [ARMI, 3, 0.17, 0.08, 1.5, 62, -7.0, true],
	&"nemico_mitragliatrice": [ARMI, 4, 0.07, 0.07, 2.0, 30, -9.0, true],
	&"nemico_contraerea": [ARMI, 4, 0.08, 0.08, 2.0, 35, -7.0, true],
	&"nemico_cannone": [ARMI, 3, 0.25, 0.05, 1.5, 45, -10.0, true],
	&"sparo_mutante": [ARMI, 4, 0.08, 0.08, 2.0, 30, -9.0, true],
	&"sparo_macchina": [ARMI, 4, 0.08, 0.05, 2.0, 30, -9.0, true],
	&"sparo_alieno": [ARMI, 4, 0.08, 0.06, 2.0, 30, -9.0, true],
	&"sparo_zombie": [ARMI, 4, 0.08, 0.08, 2.0, 30, -9.0, true],
	&"raggio_carica": [ARMI, 1, 0.4, 0.0, 0.0, 85, -2.0, true],
	&"raggio_fuoco": [ARMI, 2, 0.3, 0.03, 0.0, 84, -5.0, true],
	&"sferzata": [ARMI, 2, 0.3, 0.05, 1.0, 82, -4.0, true],
	&"esplosione_piccola": [ESPLOSIONI, 5, 0.05, 0.08, 2.0, 40, -8.0, true],
	&"esplosione_media": [ESPLOSIONI, 4, 0.08, 0.06, 1.5, 60, -6.0, true],
	&"esplosione_grande": [ESPLOSIONI, 3, 0.15, 0.04, 1.0, 75, -3.0, true],
	&"esplosione_razzo": [ESPLOSIONI, 3, 0.09, 0.06, 1.0, 64, -6.0, true],
	&"esplosione_boss": [ESPLOSIONI, 2, 0.5, 0.02, 0.0, 92, -1.0, true],
	&"esplosione_acqua": [ESPLOSIONI, 3, 0.08, 0.07, 1.5, 38, -7.0, true],
	&"morte_mutante": [ESPLOSIONI, 3, 0.1, 0.09, 1.5, 58, -7.0, true],
	&"morte_macchina": [ESPLOSIONI, 3, 0.1, 0.07, 1.5, 58, -7.0, true],
	&"morte_alieno": [ESPLOSIONI, 3, 0.1, 0.07, 1.5, 58, -7.0, true],
	&"morte_zombie": [ESPLOSIONI, 3, 0.1, 0.09, 1.5, 58, -7.0, true],
	&"roccia": [ESPLOSIONI, 3, 0.08, 0.1, 1.5, 50, -6.0, true],
	&"bomba_giocatore": [ESPLOSIONI, 2, 0.5, 0.01, 0.0, 100, -1.0, false],
	&"impatto_metallo": [ESPLOSIONI, 4, 0.04, 0.1, 2.0, 10, -10.0, true],
	&"impatto_corazza": [ESPLOSIONI, 3, 0.05, 0.08, 2.0, 15, -11.0, true],
	&"impatto_carne": [ESPLOSIONI, 3, 0.05, 0.1, 2.0, 12, -8.0, true],
	&"impatto_scudo": [ESPLOSIONI, 3, 0.05, 0.08, 2.0, 12, -8.0, true],
	&"impatto_roccia": [ESPLOSIONI, 3, 0.05, 0.1, 2.0, 12, -8.0, true],
	&"impatto_tonfo": [ESPLOSIONI, 3, 0.12, 0.12, 1.5, 44, -5.0, true],
	&"impatto_abbattuto": [ESPLOSIONI, 3, 0.08, 0.09, 1.0, 70, -4.0, true],
	&"giocatore_colpito": [ESPLOSIONI, 2, 0.12, 0.04, 1.0, 95, -3.0, false],
	&"giocatore_abbattuto": [ESPLOSIONI, 1, 0.5, 0.0, 0.0, 100, -2.0, false],
	&"motore_giocatore_ciclo": [AMBIENTE, 1, 0.0, 0.0, 0.0, 90, -2.0, true],
	&"motore_bimotore_ciclo": [AMBIENTE, 1, 0.0, 0.0, 0.0, 90, -2.0, true],
	&"motore_nemici_ciclo": [AMBIENTE, 3, 0.0, 0.0, 0.0, 40, -3.0, true],
	&"motore_alieno_ciclo": [AMBIENTE, 1, 0.0, 0.0, 0.0, 90, -2.0, true],
	&"sciame_mutante_ciclo": [AMBIENTE, 1, 0.0, 0.0, 0.0, 40, -3.0, true],
	&"sciame_macchina_ciclo": [AMBIENTE, 1, 0.0, 0.0, 0.0, 40, -3.0, true],
	&"sciame_alieno_ciclo": [AMBIENTE, 1, 0.0, 0.0, 0.0, 40, -3.0, true],
	&"sciame_zombie_ciclo": [AMBIENTE, 1, 0.0, 0.0, 0.0, 40, -3.0, true],
	&"vento_ciclo": [AMBIENTE, 1, 0.0, 0.0, 0.0, 50, -6.0, true],
	&"mare_ciclo": [AMBIENTE, 1, 0.0, 0.0, 0.0, 50, -5.0, true],
	&"giungla_ciclo": [AMBIENTE, 1, 0.0, 0.0, 0.0, 50, -4.0, true],
	&"palude_ciclo": [AMBIENTE, 1, 0.0, 0.0, 0.0, 50, -5.0, true],
	&"relitti_ciclo": [AMBIENTE, 1, 0.0, 0.0, 0.0, 50, -5.0, true],
	&"fabbrica_ciclo": [AMBIENTE, 1, 0.0, 0.0, 0.0, 50, -5.0, true],
	&"pianeta_ciclo": [AMBIENTE, 1, 0.0, 0.0, 0.0, 50, -5.0, true],
	&"vuoto_ciclo": [AMBIENTE, 1, 0.0, 0.0, 0.0, 50, -5.0, true],
	&"lava_ciclo": [AMBIENTE, 1, 0.0, 0.0, 0.0, 50, -5.0, true],
	&"cimitero_ciclo": [AMBIENTE, 1, 0.0, 0.0, 0.0, 50, -5.0, true],
	&"pioggia_ciclo": [AMBIENTE, 1, 0.0, 0.0, 0.0, 50, -2.0, true],
	&"fuoco_ciclo": [AMBIENTE, 4, 0.0, 0.0, 0.0, 45, -3.0, true],
	&"passaggio_aereo": [AMBIENTE, 3, 0.25, 0.06, 1.5, 35, -8.0, true],
	&"picchiata_nemico": [AMBIENTE, 2, 0.3, 0.05, 1.0, 45, -7.0, true],
	&"passaggio_mutante": [AMBIENTE, 2, 0.3, 0.07, 1.5, 36, -7.0, true],
	&"passaggio_macchina": [AMBIENTE, 2, 0.3, 0.06, 1.5, 36, -7.0, true],
	&"passaggio_alieno": [AMBIENTE, 2, 0.3, 0.06, 1.5, 36, -7.0, true],
	&"urlo_zombie": [AMBIENTE, 2, 0.5, 0.08, 1.0, 46, -6.0, true],
	&"verso_mutante": [AMBIENTE, 1, 1.0, 0.03, 0.0, 88, -3.0, true],
	&"verso_macchina": [AMBIENTE, 1, 1.0, 0.03, 0.0, 88, -3.0, true],
	&"verso_alieno": [AMBIENTE, 1, 1.0, 0.03, 0.0, 88, -3.0, true],
	&"verso_zombie": [AMBIENTE, 1, 1.0, 0.03, 0.0, 88, -3.0, true],
	&"tuono": [AMBIENTE, 2, 0.5, 0.08, 2.0, 30, -4.0, true],
	&"sirena_allarme": [AMBIENTE, 1, 1.0, 0.0, 0.0, 90, -4.0, false],
	&"ui_sposta": [INTERFACCIA, 2, 0.04, 0.02, 0.5, 70, -3.0, false],
	&"ui_conferma": [INTERFACCIA, 2, 0.05, 0.01, 0.0, 85, 0.0, false],
	&"ui_indietro": [INTERFACCIA, 2, 0.05, 0.01, 0.0, 85, 0.0, false],
	&"ui_avvia": [INTERFACCIA, 1, 0.5, 0.0, 0.0, 95, 0.0, false],
	&"ui_errore": [INTERFACCIA, 1, 0.15, 0.0, 0.0, 85, 0.0, false],
	&"ui_pausa": [INTERFACCIA, 1, 0.1, 0.0, 0.0, 90, 0.0, false],
	&"ui_carta": [INTERFACCIA, 2, 0.08, 0.03, 0.5, 70, 0.0, false],
	&"ui_radio_apri": [INTERFACCIA, 1, 0.1, 0.01, 0.0, 80, 0.0, false],
	&"ui_radio_chiudi": [INTERFACCIA, 1, 0.1, 0.01, 0.0, 80, 0.0, false],
	&"radio_nova": [INTERFACCIA, 1, 0.3, 0.0, 0.0, 82, 0.0, false],
	&"radio_doc": [INTERFACCIA, 1, 0.3, 0.0, 0.0, 82, 0.0, false],
	&"radio_bolt": [INTERFACCIA, 1, 0.3, 0.0, 0.0, 82, 0.0, false],
	&"radio_octopus": [INTERFACCIA, 1, 0.3, 0.0, 0.0, 86, 0.0, false],
	&"prigioniero_libero": [INTERFACCIA, 1, 0.3, 0.0, 0.0, 84, -2.0, false],
	&"raccolta_potenziamento": [INTERFACCIA, 2, 0.08, 0.01, 0.0, 80, -3.0, false],
	&"raccolta_moneta": [INTERFACCIA, 3, 0.04, 0.0, 0.5, 45, -9.0, false],
	&"scudo_attivo": [INTERFACCIA, 1, 0.2, 0.0, 0.0, 80, -3.0, false],
	&"scudo_fine": [INTERFACCIA, 1, 0.2, 0.0, 0.0, 80, -3.0, false],
	&"potenza_fine": [INTERFACCIA, 1, 0.2, 0.0, 0.0, 75, -3.0, false],
	&"combo": [INTERFACCIA, 2, 0.1, 0.0, 0.0, 65, -5.0, false],
	&"squadriglia": [INTERFACCIA, 1, 0.2, 0.0, 0.0, 70, -4.0, false],
	&"vita_bassa_ciclo": [INTERFACCIA, 1, 0.0, 0.0, 0.0, 90, 0.0, false],
	&"record": [INTERFACCIA, 1, 0.5, 0.0, 0.0, 90, -2.0, false],
}
# Eventi le cui varianti salgono di tono: secondi entro cui si sale al gradino successivo.
const _SCALE: Dictionary = {&"raccolta_moneta": 1.0, &"combo": 4.0}

var eventi: Dictionary[StringName, Evento] = {}
## Vero sul web in modalità Sample: i suoni si decodificano quando si caricano, non al primo colpo. Lo imposta Audio.
var campioni: bool = false
var _coda: Array[Array] = []  # [evento, nome del file, percorso] ancora da caricare
var _caricati: Dictionary[String, bool] = {}


func _init() -> void:
	for nome: StringName in _TABELLA:
		var riga: Array = _TABELLA[nome]
		var e := Evento.new()
		e.nome = nome
		e.bus = riga[0]
		e.voci = riga[1]
		e.intervallo = riga[2]
		e.tono = riga[3]
		e.variazione_db = riga[4]
		e.priorita = riga[5]
		e.db = riga[6]
		e.posizionale = riga[7]
		e.scala = _SCALE.get(nome, 0.0)
		eventi[nome] = e


static func e_ciclo(nome: StringName) -> bool:
	return String(nome).ends_with("_ciclo")


## Restituisce l'evento, oppure null (con un avviso) se il nome è sconosciuto.
func evento(nome: StringName) -> Evento:
	var e: Evento = eventi.get(nome)
	if e == null:
		Avvisi.una_volta("evento sconosciuto «%s»" % nome)
	return e


## Carica subito tutte le varianti che esistono.
func carica(radice: String) -> void:
	for e: Evento in eventi.values():
		e.varianti.clear()
		e.ultima = -1
		e.ultimo_us = -1000000000
	_caricati.clear()
	cerca(radice)
	while avanza():
		pass


## Mette in coda i file non ancora caricati. Li carica «avanza», uno per volta.
## I suoni corti sono WAV, quelli lunghi e i cicli Ogg: per il web ce n'è una copia leggera in effetti_web/.
## Usa solo ResourceLoader, così funziona anche esportato.
func cerca(radice: String) -> void:
	_coda.clear()
	var posti: Array[String] = ["effetti/%s.wav", "effetti/%s.ogg", "effetti_web/%s.ogg"]
	if campioni:
		posti = ["effetti/%s.wav", "effetti_web/%s.ogg", "effetti/%s.ogg"]
	for e: Evento in eventi.values():
		var nomi: Array[String] = [e.nome]
		if not e_ciclo(e.nome):
			nomi.clear()
			for n: int in range(1, MASSIMO_VARIANTI + 1):
				nomi.append("%s_%d" % [e.nome, n])
		for nome: String in nomi:
			if _caricati.has(nome):
				continue
			for posto: String in posti:
				if ResourceLoader.exists(radice.path_join(posto % nome)):
					_coda.append([e, nome, radice.path_join(posto % nome)])
					break


## Carica il prossimo suono in coda. Falso quando sono finiti.
func avanza() -> bool:
	if _coda.is_empty():
		return false
	var voce: Array = _coda.pop_front()
	_aggiungi(voce[0], voce[1], voce[2])
	return true


## Un suono chiesto mentre aspetta il suo turno passa davanti.
func anticipa(e: Evento) -> void:
	for voce: Array in _coda.filter(func(v: Array) -> bool: return v[0] == e):
		_coda.erase(voce)
		_aggiungi(voce[0], voce[1], voce[2])


func _aggiungi(e: Evento, nome: String, percorso: String) -> void:
	_caricati[nome] = true
	var flusso := load(percorso) as AudioStream
	if flusso == null:
		Avvisi.una_volta("file non leggibile %s" % percorso)
		return
	var wav := flusso as AudioStreamWAV
	if wav != null and e_ciclo(e.nome) and wav.loop_mode == AudioStreamWAV.LOOP_DISABLED:
		# L'importazione non ha messo il ciclo: lo si imposta su tutto il file.
		wav.loop_begin = 0
		wav.loop_end = roundi(wav.get_length() * wav.mix_rate)
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	var ogg := flusso as AudioStreamOggVorbis
	if ogg != null:
		ogg.loop = e_ciclo(e.nome)
		if campioni:
			# La decodifica lascia 2 campioni muti in testa: il ciclo riparte dopo, se no si sente un tic.
			ogg.loop_offset = 2.0 / AudioServer.get_mix_rate()
	if campioni:
		AudioServer.register_stream_as_sample(flusso)
	e.varianti.append(flusso)
