extends RefCounted
## Volumi dei bus da 0 a 1, muto generale e salvataggio in user://.

const Avvisi := preload("res://scripts/audio/avvisi.gd")

const BUS: Array[StringName] = [
	&"Master", &"Musica", &"Effetti", &"Interfaccia", &"Armi", &"Esplosioni", &"Ambiente"]
const SEZIONE: String = "volumi"

var percorso: String = "user://audio.cfg"
var muto: bool = false
## dB tolti al Master senza che il giocatore li veda.
var margine_db: float = 0.0
var da_salvare: bool = false
var _valori: Dictionary[StringName, float] = {}


func _init() -> void:
	for bus: StringName in BUS:
		_valori[bus] = 1.0


func leggi(bus: StringName) -> float:
	return _valori.get(bus, 1.0)


## Imposta un volume. Restituisce vero se è cambiato.
func imposta(bus: StringName, valore: float) -> bool:
	if not _valori.has(bus):
		Avvisi.una_volta("bus sconosciuto «%s»" % bus)
		return false
	var v: float = clampf(valore, 0.0, 1.0)
	if is_equal_approx(v, _valori[bus]):
		return false
	_valori[bus] = v
	_applica(bus)
	da_salvare = true
	return true


func imposta_muto(attivo: bool) -> void:
	if attivo == muto:
		return
	muto = attivo
	_applica(&"Master")
	da_salvare = true


func _applica(bus: StringName) -> void:
	var i: int = AudioServer.get_bus_index(bus)
	if i < 0:
		Avvisi.una_volta("manca il bus «%s» (default_bus_layout.tres)" % bus)
		return
	var v: float = _valori[bus]
	# Curva quadratica: metà cursore = -12 dB, vicino a come sente l'orecchio.
	var margine: float = margine_db if bus == &"Master" else 0.0
	AudioServer.set_bus_volume_db(i, linear_to_db(maxf(v * v, 0.0001)) + margine)
	AudioServer.set_bus_mute(i, v <= 0.0 or (bus == &"Master" and muto))


func carica() -> void:
	var file := ConfigFile.new()
	if file.load(percorso) == OK:
		muto = bool(file.get_value(SEZIONE, "muto", false))
		for bus: StringName in BUS:
			_valori[bus] = clampf(float(file.get_value(SEZIONE, String(bus), 1.0)), 0.0, 1.0)
	for bus: StringName in BUS:
		_applica(bus)
	da_salvare = false


func salva() -> void:
	da_salvare = false
	var file := ConfigFile.new()
	for bus: StringName in BUS:
		file.set_value(SEZIONE, String(bus), _valori[bus])
	file.set_value(SEZIONE, "muto", muto)
	var errore: Error = file.save(percorso)
	if errore != OK:
		Avvisi.una_volta("non riesco a salvare %s (%s)" % [percorso, error_string(errore)])
