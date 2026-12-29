extends RefCounted
## Avvisi dati una sola volta: un file mancante non deve riempire il registro.

## Se vero gli avvisi vengono solo contati (lo usano le prove).
static var silenzioso: bool = false
static var _visti: Dictionary[String, bool] = {}


static func una_volta(testo: String) -> void:
	if _visti.has(testo):
		return
	_visti[testo] = true
	if not silenzioso:
		push_warning("Audio: " + testo)


static func quanti(parte: String = "") -> int:
	var n: int = 0
	for testo: String in _visti:
		if parte.is_empty() or testo.contains(parte):
			n += 1
	return n


static func azzera() -> void:
	_visti.clear()
