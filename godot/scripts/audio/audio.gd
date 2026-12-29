extends Node
## Autoload «Audio»: l'unica porta del gioco verso i suoni. Vedi LEGGIMI.md.

signal volume_cambiato(bus: StringName, valore: float)
## Un brano senza ciclo (allarme, vittoria, sconfitta) è arrivato in fondo.
signal musica_finita(brano: StringName)

const Catalogo := preload("res://scripts/audio/catalogo.gd")
const Voci := preload("res://scripts/audio/voci.gd")
const Cicli := preload("res://scripts/audio/cicli.gd")
const Musica := preload("res://scripts/audio/musica.gd")
const Volumi := preload("res://scripts/audio/volumi.gd")
const Avvisi := preload("res://scripts/audio/avvisi.gd")

const CHIAVE_PERICOLO: StringName = &"_pericolo"
const RITARDO_SALVATAGGIO: float = 0.5
## Suoni sotto i quali la musica si abbassa da codice (solo web: altrove c'è il compressore).
const SOTTO: Array[StringName] = [&"esplosione_grande", &"esplosione_boss", &"bomba_giocatore",
		&"giocatore_colpito", &"giocatore_abbattuto", &"arma_mossa_lance", &"arma_mossa_strike", &"arma_mossa_storm",
		&"arma_mossa_chrono", &"arma_mossa_swarm", &"arma_mossa_nova", &"arma_mossa_guard", &"arma_mossa_slash",
		&"arma_mossa_dragon", &"arma_mossa_tide", &"arma_mossa_rift", &"arma_mossa_rain", &"arma_mossa_ice", &"arma_mossa_cyclone", &"arma_mossa_bloom"]
## Porta l'insieme alla sonorità di un gioco da telefono (circa -18 LUFS).
const MARGINE_DB: float = -3.0
## Dove il limitatore non esiste serve più margine, per non tagliare quando i suoni si sommano.
const MARGINE_CAMPIONI_DB: float = -6.0

## Se il gioco salva già i volumi per conto suo, mettere a falso.
var salva_volumi: bool = true
## Ferma l'audio quando la finestra perde il fuoco (di norma solo su telefono, anche nel browser).
var sospendi_senza_focus: bool = OS.has_feature("mobile") or OS.has_feature("web_android") \
		or OS.has_feature("web_ios")
## Riproduzione a campioni (di norma sul web): niente effetti dei bus, si compensa da codice.
var campioni: bool = int(ProjectSettings.get_setting_with_override(
		"audio/general/default_playback_type")) == 1

var catalogo := Catalogo.new()
var volumi := Volumi.new()
var voci: Voci
var cicli: Cicli
var lettore_musica: Musica
var radice: String = "res://assets/audio/"

var _in_pausa: bool = false
var _in_secondo_piano: bool = false
var _senza_focus: bool = false
var _sospeso: bool = false
var _ultimo_us: int = 0
var _attesa_salvataggio: float = 0.0


func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func _ready() -> void:
	voci = Voci.new()
	cicli = Cicli.new()
	lettore_musica = Musica.new()
	cicli.campioni = campioni
	lettore_musica.campioni = campioni
	volumi.margine_db = MARGINE_CAMPIONI_DB if campioni else MARGINE_DB
	for modulo: Node in [voci, cicli, lettore_musica]:
		add_child(modulo)
	lettore_musica.finita.connect(func(brano: StringName) -> void: musica_finita.emit(brano))
	lettore_musica.radice = radice
	catalogo.campioni = campioni
	catalogo.carica(radice)
	volumi.carica()
	_dichiara_sessione()
	_collega_pacchi.call_deferred()
	_ultimo_us = Time.get_ticks_usec()


## Sul web i suoni arrivano a pacchi mentre si guarda il menu: «ExtraPack» avvisa quando se ne apre uno.
func _collega_pacchi() -> void:
	var pacchi: Node = get_node_or_null(^"/root/ExtraPack")
	if pacchi != null and pacchi.has_signal(&"mounted"):
		pacchi.connect(&"mounted", func(_pacco: StringName) -> void: file_arrivati())


## Cerca i suoni e i brani che prima mancavano. I suoni si caricano uno per fotogramma.
func file_arrivati() -> void:
	catalogo.cerca(radice)
	riprova_musica()


## Cambia la cartella dei suoni (le prove usano toni finti). Ferma tutto.
func imposta_radice(percorso: String) -> void:
	radice = percorso
	voci.ferma_tutto()
	cicli.ferma_tutto()
	lettore_musica.azzera()
	lettore_musica.radice = radice
	catalogo.carica(radice)


# --- Effetti ---------------------------------------------------------------

func suona(evento: StringName, posizione := Vector2.INF, intensita := 1.0) -> void:
	var e: Catalogo.Evento = catalogo.evento(evento)
	if e == null or intensita <= 0.0 or _sospeso:
		return
	var interfaccia: bool = e.bus == Catalogo.INTERFACCIA
	if _in_pausa and not interfaccia:
		return
	if e.varianti.is_empty():
		catalogo.anticipa(e)
	if e.varianti.is_empty():
		Avvisi.una_volta("nessun file per «%s» in %s" % [evento, radice])
		return
	var adesso: int = Time.get_ticks_usec()
	if adesso - e.ultimo_us < int(e.intervallo * 1000000.0):
		return
	var flusso: AudioStream = e.varianti[e.scegli(adesso)]
	e.ultimo_us = adesso
	var db: float = e.db + randf_range(-e.variazione_db, e.variazione_db) \
			+ linear_to_db(minf(intensita, 2.0))
	var tono: float = 1.0 + randf_range(-e.tono, e.tono)
	if voci.suona(evento, e.bus, e.priorita, e.voci, flusso,
			posizione if e.posizionale else Vector2.INF, db, tono, interfaccia) and SOTTO.has(evento):
		lettore_musica.abbassa()


func avvia_ciclo(evento: StringName, chiave: StringName = &"", nodo: Node2D = null) -> void:
	if not Catalogo.e_ciclo(evento):
		evento = StringName(String(evento) + "_ciclo")
	var e: Catalogo.Evento = catalogo.evento(evento)
	if e == null:
		return
	if e.varianti.is_empty():
		catalogo.anticipa(e)
	if e.varianti.is_empty():
		Avvisi.una_volta("nessun file per «%s» in %s" % [evento, radice])
		return
	cicli.avvia(evento if chiave.is_empty() else chiave, evento, e.varianti[0], e.bus, e.db,
			nodo if e.posizionale else null)


func regola_ciclo(chiave: StringName, livello: float, tono: float) -> void:
	cicli.regola(chiave, livello, tono)


func ferma_ciclo(chiave: StringName, sfumatura := 0.3) -> void:
	cicli.ferma(chiave, sfumatura)


# --- Musica ----------------------------------------------------------------

## Il brano può non essere ancora arrivato (web): entra in dissolvenza quando arriva, e intanto c'è silenzio.
## `riserva` è quello da suonare se tarda troppo, o subito se la musica non si può interrompere (vedi `Musica.suona`).
func musica(brano: StringName, transizione := &"battuta", riserva: StringName = &"") -> void:
	lettore_musica.suona(brano, transizione, riserva)


## Da chiamare quando è arrivato un pacco con della musica: se si aspettava uno dei suoi brani, parte adesso.
func riprova_musica() -> void:
	lettore_musica.riprova()


## Carica un brano in anticipo, in secondo piano, per evitare attese al cambio.
func prepara_musica(brano: StringName) -> void:
	lettore_musica.prepara(brano)


func tensione(valore: float) -> void:
	lettore_musica.tensione(valore)


func ferma_musica(sfumatura := 0.8) -> void:
	lettore_musica.ferma(sfumatura)


func musica_corrente() -> StringName:
	return lettore_musica.corrente()


# --- Pausa e pericolo --------------------------------------------------------

func pausa(attiva: bool) -> void:
	if attiva == _in_pausa:
		return
	_in_pausa = attiva
	lettore_musica.pausa(attiva)
	_applica_sospensioni()


## La partita in pausa si abbandona o ricomincia: gli effetti rimasti a metà non riprendono con `pausa(false)`.
func scarta_sospesi() -> void:
	voci.scarta_sospesi()


func pericolo(attivo: bool) -> void:
	lettore_musica.pericolo(attivo)
	if attivo:
		avvia_ciclo(&"vita_bassa_ciclo", CHIAVE_PERICOLO)
	else:
		ferma_ciclo(CHIAVE_PERICOLO)


func _applica_sospensioni() -> void:
	_sospeso = _in_secondo_piano or _senza_focus
	voci.sospendi(_in_pausa or _sospeso, _sospeso)
	cicli.sospendi(_in_pausa or _sospeso)
	lettore_musica.sospendi(_sospeso)


# --- Volumi ----------------------------------------------------------------

func volume(bus: StringName, valore: float) -> void:
	if volumi.imposta(bus, valore):
		_attesa_salvataggio = RITARDO_SALVATAGGIO
		_dichiara_sessione()
		volume_cambiato.emit(bus, volumi.leggi(bus))


func leggi_volume(bus: StringName) -> float:
	return volumi.leggi(bus)


func muto(attivo: bool) -> void:
	volumi.imposta_muto(attivo)
	_dichiara_sessione()
	_attesa_salvataggio = RITARDO_SALVATAGGIO


func e_muto() -> bool:
	return volumi.muto


## Scrive subito i volumi, se ci sono modifiche e il salvataggio è attivo.
func salva_subito() -> void:
	if salva_volumi and volumi.da_salvare:
		volumi.salva()


## Sul web dice al telefono se il gioco vuole suonare anche con l'interruttore del silenzioso (platforms/web/musica.js).
func _dichiara_sessione() -> void:
	if not OS.has_feature("web"):
		return
	var pagina: JavaScriptObject = JavaScriptBridge.get_interface("window")
	if pagina != null:
		pagina.auroraSessione(volumi.muto or volumi.leggi(&"Master") <= 0.0)


# --- Vita dell'app -------------------------------------------------------------

func _process(_delta: float) -> void:
	# Godot 4.8 può liberare i volumi di un suono mentre il filo audio li legge, e il gioco si chiude (godotengine/godot#124217).
	# Aspettare a ogni fotogramma che il filo abbia finito lo impedisce. Togliere quando Godot lo corregge.
	AudioServer.lock()
	AudioServer.unlock()
	# Tempo reale: rallentare il gioco (hit-stop) non deve rallentare le sfumature.
	var adesso: int = Time.get_ticks_usec()
	var delta: float = minf((adesso - _ultimo_us) / 1000000.0, 0.1)
	_ultimo_us = adesso
	catalogo.avanza()
	cicli.aggiorna(delta)
	lettore_musica.aggiorna(delta)
	if volumi.da_salvare:
		_attesa_salvataggio -= delta
		if _attesa_salvataggio <= 0.0:
			salva_subito()


func _notification(what: int) -> void:
	if voci == null:
		return
	# Nel browser arriva il fuoco della finestra, non quello dell'app.
	if OS.has_feature("web"):
		if what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
			what = NOTIFICATION_APPLICATION_FOCUS_OUT
		elif what == NOTIFICATION_WM_WINDOW_FOCUS_IN:
			what = NOTIFICATION_APPLICATION_FOCUS_IN
	match what:
		NOTIFICATION_APPLICATION_PAUSED:
			_in_secondo_piano = true
			salva_subito()
			_applica_sospensioni()
		NOTIFICATION_APPLICATION_RESUMED:
			_in_secondo_piano = false
			_applica_sospensioni()
		NOTIFICATION_APPLICATION_FOCUS_OUT:
			if sospendi_senza_focus:
				_senza_focus = true
				_applica_sospensioni()
		NOTIFICATION_APPLICATION_FOCUS_IN:
			if _senza_focus:
				_senza_focus = false
				_applica_sospensioni()
		NOTIFICATION_WM_CLOSE_REQUEST:
			salva_subito()
		NOTIFICATION_EXIT_TREE:
			salva_subito()
			_chiudi()


## Alla chiusura: se qualcosa suona ancora, Godot segnalerebbe risorse non liberate.
## Si ferma tutto e si lascia al mixer il tempo di un blocco per lasciarle andare.
func _chiudi() -> void:
	var suonava: bool = voci.attive() > 0 or cicli.quanti_attivi() > 0 or lettore_musica.lettori_attivi() > 0
	voci.ferma_tutto()
	cicli.ferma_tutto()
	lettore_musica.azzera()
	if suonava:
		OS.delay_msec(120)
