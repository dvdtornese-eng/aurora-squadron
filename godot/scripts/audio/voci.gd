extends Node
## Gruppo di voci riusate per i suoni singoli. Tutti i lettori nascono in _ready e non se ne creano altri.

const VOCI_POSIZIONALI: int = 32
const VOCI_FISSE: int = 16
const VOCI_INTERFACCIA: int = 8
# Il lettore 2D dà metà ampiezza per canale al centro (-6 dB): si compensa per avere
# lo stesso livello di un suono senza posizione.
const COMPENSAZIONE_2D_DB: float = 6.0
# Moltiplica l'impostazione di progetto 2d_panning_strength (0.5): a bordo schermo circa 25/75.
const FORZA_PANORAMA: float = 2.0
# Oltre questa distanza Godot non suona più: tenuta molto grande, l'attenuazione resta leggera.
const DISTANZA_MASSIMA: float = 3000.0


class Voce:
	var fisso: AudioStreamPlayer
	var mobile: AudioStreamPlayer2D
	var evento: StringName = &""
	var priorita: int = 0
	var ordine: int = 0
	var avvio_ms: int = 0
	## Lo si tiene a mente qui: nel browser `stream_paused` risponde sempre falso.
	var in_pausa: bool = false

	func suona() -> bool:
		return mobile.playing if mobile != null else fisso.playing

	func ferma() -> void:
		if mobile != null:
			mobile.stop()
		else:
			fisso.stop()

	func sospendi(si: bool) -> void:
		in_pausa = si
		if mobile != null:
			mobile.stream_paused = si
		else:
			fisso.stream_paused = si


var _gioco: Array[Voce] = []
var _interfaccia: Array[Voce] = []
var _ordine: int = 0
## Contatori per le prove e la diagnosi.
var rubate: int = 0
var scartate: int = 0


func _ready() -> void:
	for i: int in VOCI_POSIZIONALI:
		_gioco.append(_crea(true))
	for i: int in VOCI_FISSE:
		_gioco.append(_crea(false))
	for i: int in VOCI_INTERFACCIA:
		_interfaccia.append(_crea(false))


func _crea(posizionale: bool) -> Voce:
	var v := Voce.new()
	if posizionale:
		v.mobile = AudioStreamPlayer2D.new()
		v.mobile.max_distance = DISTANZA_MASSIMA
		v.mobile.attenuation = 1.0
		v.mobile.panning_strength = FORZA_PANORAMA
		add_child(v.mobile)
	else:
		v.fisso = AudioStreamPlayer.new()
		add_child(v.fisso)
	return v


## Suona un flusso. Restituisce falso se il suono è stato scartato.
func suona(nome: StringName, bus: StringName, priorita: int, massimo: int, flusso: AudioStream,
		posizione: Vector2, db: float, tono: float, interfaccia: bool) -> bool:
	var posizionale: bool = not interfaccia and posizione.is_finite()
	var voci: Array[Voce] = _interfaccia if interfaccia else _gioco
	var libera: Voce = null
	var stessa: Voce = null  # la più vecchia dello stesso evento
	var vittima: Voce = null  # la meno importante e più vecchia tra quelle del tipo richiesto
	var uguali: int = 0
	for v: Voce in voci:
		var del_tipo: bool = (v.mobile != null) == posizionale
		if not v.suona():
			if libera == null and del_tipo:
				libera = v
			continue
		if v.evento == nome:
			uguali += 1
			if stessa == null or v.ordine < stessa.ordine:
				stessa = v
		if del_tipo and (vittima == null or v.priorita < vittima.priorita
				or (v.priorita == vittima.priorita and v.ordine < vittima.ordine)):
			vittima = v

	var scelta: Voce = libera
	if uguali >= massimo:
		# Limite dell'evento: si riparte dalla sua voce più vecchia.
		rubate += 1
		if (stessa.mobile != null) == posizionale:
			scelta = stessa
		else:
			stessa.ferma()
			if scelta == null:
				scelta = vittima
	elif scelta == null:
		if vittima == null or vittima.priorita > priorita:
			scartate += 1
			return false
		rubate += 1
		scelta = vittima
	if scelta == null:
		scartate += 1
		return false

	scelta.ferma()
	_ordine += 1
	scelta.ordine = _ordine
	scelta.evento = nome
	scelta.priorita = priorita
	scelta.avvio_ms = Time.get_ticks_msec()
	if posizionale:
		var m: AudioStreamPlayer2D = scelta.mobile
		m.stream = flusso
		m.bus = bus
		m.global_position = posizione
		m.volume_db = db + COMPENSAZIONE_2D_DB
		m.pitch_scale = tono
		m.play()
	else:
		var f: AudioStreamPlayer = scelta.fisso
		f.stream = flusso
		f.bus = bus
		f.volume_db = db
		f.pitch_scale = tono
		f.play()
	return true


## Mette in pausa (o riprende) gli effetti di gioco, e anche l'interfaccia se richiesto.
func sospendi(gioco: bool, interfaccia: bool) -> void:
	_sospendi_gruppo(_gioco, gioco)
	_sospendi_gruppo(_interfaccia, interfaccia)


func _sospendi_gruppo(voci: Array[Voce], si: bool) -> void:
	var adesso: int = Time.get_ticks_msec()
	for v: Voce in voci:
		# Un lettore 2D parte al passo fisico successivo: se è appena stato avviato
		# la pausa non lo raggiungerebbe, quindi lo si ferma.
		if si and v.mobile != null and adesso - v.avvio_ms < 40:
			v.ferma()
		else:
			v.sospendi(si)


## Butta gli effetti di gioco rimasti sospesi: se la partita in pausa si abbandona non devono riprendere.
func scarta_sospesi() -> void:
	for v: Voce in _gioco:
		if v.in_pausa:
			v.ferma()
			v.sospendi(false)


func ferma_tutto() -> void:
	for v: Voce in _gioco + _interfaccia:
		v.ferma()
		v.evento = &""
		if v.mobile != null:
			v.mobile.stream = null
		else:
			v.fisso.stream = null


## Quante voci stanno suonando (di un evento, o in tutto).
func attive(nome: StringName = &"") -> int:
	var n: int = 0
	for v: Voce in _gioco + _interfaccia:
		if v.suona() and (nome.is_empty() or v.evento == nome):
			n += 1
	return n
