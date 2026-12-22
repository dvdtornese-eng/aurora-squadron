extends Node
## Suoni in ciclo (motori, vento, vita bassa), con chiave, sfumature e regolazioni senza scalini.

const Avvisi := preload("res://scripts/audio/avvisi.gd")
const Voci := preload("res://scripts/audio/voci.gd")

const NUMERO: int = 10  # lettori per tipo (fissi e posizionali)
const ENTRATA: float = 0.2  # secondi di sfumatura in ingresso
const MORBIDEZZA: float = 0.08  # costante di tempo di volume e tono


class Ciclo:
	var fisso: AudioStreamPlayer
	var mobile: AudioStreamPlayer2D
	var chiave: StringName
	var evento: StringName
	var nodo: Node2D
	var segue: bool = false
	var db: float = 0.0
	var volume: float = 1.0
	var volume_voluto: float = 1.0
	var tono: float = 1.0
	var tono_voluto: float = 1.0
	var sfumo: float = 0.0
	var passo: float = 0.0  # variazione di "sfumo" al secondo (negativa = in uscita)
	var attivo: bool = false
	var da_avviare: bool = false
	var avvio_ms: int = 0

	func avvia() -> void:
		da_avviare = false
		avvio_ms = Time.get_ticks_msec()
		if mobile != null:
			mobile.play()
		else:
			fisso.play()

	func ferma() -> void:
		attivo = false
		da_avviare = false
		nodo = null
		if mobile != null:
			mobile.stop()
		else:
			fisso.stop()

	func applica() -> void:
		var livello: float = db + linear_to_db(maxf(volume * sfumo, 0.0001))
		if mobile != null:
			mobile.volume_db = livello + Voci.COMPENSAZIONE_2D_DB
			mobile.pitch_scale = tono
		else:
			fisso.volume_db = livello
			fisso.pitch_scale = tono


## Riproduzione a campioni (web). Lo imposta Audio prima di aggiungere il nodo.
var campioni: bool = false
var _tutti: Array[Ciclo] = []
var _per_chiave: Dictionary[StringName, Ciclo] = {}
var _sospesi: bool = false


func _ready() -> void:
	for i: int in NUMERO * 2:
		var c := Ciclo.new()
		if i < NUMERO:
			c.fisso = AudioStreamPlayer.new()
			# In modalità Sample (web) volume e tono si regolano lo stesso: non serve forzare Stream.
			if not campioni:
				c.fisso.playback_type = AudioServer.PLAYBACK_TYPE_STREAM
			add_child(c.fisso)
		else:
			c.mobile = AudioStreamPlayer2D.new()
			if not campioni:
				c.mobile.playback_type = AudioServer.PLAYBACK_TYPE_STREAM
			c.mobile.max_distance = Voci.DISTANZA_MASSIMA
			c.mobile.panning_strength = Voci.FORZA_PANORAMA
			add_child(c.mobile)
		_tutti.append(c)


func avvia(chiave: StringName, evento: StringName, flusso: AudioStream, bus: StringName, db: float,
		nodo: Node2D) -> void:
	var posizionale: bool = nodo != null
	var c: Ciclo = _per_chiave.get(chiave)
	if c != null:
		if c.evento == evento and (c.mobile != null) == posizionale:
			# Già in corso: si annulla l'eventuale uscita senza ripartire da capo.
			c.passo = 1.0 / ENTRATA
			c.nodo = nodo
			c.segue = posizionale
			return
		_fai_uscire(c, ENTRATA)
		_per_chiave.erase(chiave)
	c = _libero(posizionale)
	if c == null:
		Avvisi.una_volta("troppi cicli insieme, «%s» ignorato" % chiave)
		return
	c.chiave = chiave
	c.evento = evento
	c.nodo = nodo
	c.segue = posizionale
	c.db = db
	c.volume = 1.0
	c.volume_voluto = 1.0
	c.tono = 1.0
	c.tono_voluto = 1.0
	c.sfumo = 0.0
	c.passo = 1.0 / ENTRATA
	c.attivo = true
	if posizionale:
		c.mobile.stream = flusso
		c.mobile.bus = bus
		c.mobile.global_position = nodo.global_position
	else:
		c.fisso.stream = flusso
		c.fisso.bus = bus
	c.applica()
	_per_chiave[chiave] = c
	if _sospesi:
		c.da_avviare = true
	else:
		c.avvia()


func _libero(posizionale: bool) -> Ciclo:
	var in_uscita: Ciclo = null
	for c: Ciclo in _tutti:
		if (c.mobile != null) != posizionale:
			continue
		if not c.attivo:
			return c
		if c.passo < 0.0 and (in_uscita == null or c.sfumo < in_uscita.sfumo):
			in_uscita = c
	if in_uscita != null:
		in_uscita.ferma()
	return in_uscita


func regola(chiave: StringName, volume: float, tono: float) -> void:
	var c: Ciclo = _per_chiave.get(chiave)
	if c == null:
		return
	c.volume_voluto = clampf(volume, 0.0, 2.0)
	c.tono_voluto = clampf(tono, 0.25, 4.0)


func ferma(chiave: StringName, sfumatura: float) -> void:
	var c: Ciclo = _per_chiave.get(chiave)
	if c == null:
		return
	_per_chiave.erase(chiave)
	_fai_uscire(c, sfumatura)


func _fai_uscire(c: Ciclo, sfumatura: float) -> void:
	c.segue = false
	c.chiave = &""
	if sfumatura <= 0.0 or _sospesi:
		c.ferma()  # in pausa le sfumature non scorrono: si ferma subito
	else:
		c.passo = -1.0 / sfumatura


func ferma_tutto() -> void:
	_per_chiave.clear()
	for c: Ciclo in _tutti:
		c.ferma()
		if c.mobile != null:
			c.mobile.stream = null
		else:
			c.fisso.stream = null


func sospendi(si: bool) -> void:
	_sospesi = si
	var adesso: int = Time.get_ticks_msec()
	for c: Ciclo in _tutti:
		if not c.attivo:
			continue
		if si and c.passo < 0.0:
			c.ferma()  # stava già sfumando via: alla ripresa non deve ricomparire
			continue
		if si and c.mobile != null and adesso - c.avvio_ms < 40:
			# Appena avviato: il lettore 2D non è ancora partito e la pausa non lo raggiungerebbe.
			c.mobile.stop()
			c.da_avviare = true
		elif c.mobile != null:
			c.mobile.stream_paused = si
		else:
			c.fisso.stream_paused = si
		if not si and c.da_avviare:
			c.avvia()


func aggiorna(delta: float) -> void:
	if _sospesi:
		return
	var morbido: float = 1.0 - exp(-delta / MORBIDEZZA)
	for c: Ciclo in _tutti:
		if not c.attivo:
			continue
		if c.segue:
			if is_instance_valid(c.nodo) and c.nodo.is_inside_tree():
				c.mobile.global_position = c.nodo.global_position
			else:
				# Il nodo seguito è sparito: il ciclo si spegne da solo.
				_per_chiave.erase(c.chiave)
				_fai_uscire(c, 0.3)
				if not c.attivo:
					continue
		c.sfumo = clampf(c.sfumo + c.passo * delta, 0.0, 1.0)
		if c.passo < 0.0 and c.sfumo <= 0.0:
			c.ferma()
			continue
		c.volume = lerpf(c.volume, c.volume_voluto, morbido)
		c.tono = lerpf(c.tono, c.tono_voluto, morbido)
		c.applica()


## Il ciclo con questa chiave, o null (per le prove).
func ciclo(chiave: StringName) -> Ciclo:
	return _per_chiave.get(chiave)


func quanti_attivi() -> int:
	var n: int = 0
	for c: Ciclo in _tutti:
		if c.attivo:
			n += 1
	return n


func chiavi() -> Array[StringName]:
	return _per_chiave.keys()
