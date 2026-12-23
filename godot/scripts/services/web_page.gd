class_name WebPage
extends RefCounted
## La pagina del browser in cui gira il gioco (platforms/web/shell.js): che versione è, e se si può ricaricare adesso.
## Fuori dal browser non fa niente.

static var _page: JavaScriptObject
## Per le prove: l'altezza da credere al posto di quella vera.
static var tall_as := 0.0


static func _find() -> JavaScriptObject:
	if _page == null and OS.has_feature("web"):
		_page = JavaScriptBridge.get_interface("auroraVersion")
	return _page


## La versione pubblicata, per esempio «23/12 15:04 · 9f2d8cd»; vuota fuori dal sito.
static func version() -> String:
	var page := _find()
	return String(page.label()) if page != null else ""


## Vero mentre si vola o si carica: se è uscita una versione nuova, la pagina aspetta a ricaricarsi.
static func busy(value: bool) -> void:
	var page := _find()
	if page != null:
		page.busy(value)


## Altezza dello schermo in punti, come la vede chi guarda. Sul computer senza pagina non conta: la finestra piccola la sceglie chi gioca.
static func tall() -> float:
	if tall_as > 0.0:
		return tall_as
	if OS.has_feature("web"):
		return float(JavaScriptBridge.get_interface("auroraDisplay").tall())
	return DisplayServer.window_get_size().y / maxf(1.0, DisplayServer.screen_get_scale()) if OS.has_feature("mobile") else INF
