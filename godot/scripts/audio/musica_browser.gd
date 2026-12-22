extends RefCounted
## Le musiche della versione web suonate dal browser (platforms/web/musica.js): le decodifica per conto suo, senza fermare
## il gioco. Un «lettore» è 0 o 1, come in musica.gd; una traccia è uno strato, col nome del suo file.

enum Stato { FALLITA = -1, IN_CORSO, PRONTA }

var _js: JavaScriptObject
var _volumi: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]


## Falso fuori dal browser, o se la pagina non ha musica.js.
func collega() -> bool:
	if OS.has_feature("web"):
		_js = JavaScriptBridge.get_interface("auroraMusica")
	return _js != null and bool(_js.disponibile())


func apri(traccia: String, dati: PackedByteArray, coda: float, ciclo: bool) -> void:
	_js.apri(traccia, Marshalls.raw_to_base64(dati), coda, ciclo)


func stato(traccia: String) -> Stato:
	return int(_js.stato(traccia)) as Stato


func libera(traccia: String) -> void:
	_js.libera(traccia)


func suona(lettore: int, tracce: PackedStringArray, ampiezze: Vector3) -> void:
	_volumi[lettore] = ampiezze
	_js.suona(lettore, ",".join(tracce), ampiezze.x, ampiezze.y, ampiezze.z)


## Ampiezza di ogni strato, volumi del gioco compresi. Si può chiamare a ogni fotogramma.
func volumi(lettore: int, ampiezze: Vector3) -> void:
	if not ampiezze.is_equal_approx(_volumi[lettore]):
		_volumi[lettore] = ampiezze
		_js.volumi(lettore, ampiezze.x, ampiezze.y, ampiezze.z)


## Il passa-basso del bus Musica, che qui non arriva.
func taglio(hz: float) -> void:
	_js.taglio(hz)


func ferma(lettore: int) -> void:
	_js.ferma(lettore)


func sospendi(lettore: int, si: bool) -> void:
	_js.sospendi(lettore, si)


func posizione(lettore: int) -> float:
	return float(_js.posizione(lettore))


func finito(lettore: int) -> bool:
	return bool(_js.finito(lettore))
