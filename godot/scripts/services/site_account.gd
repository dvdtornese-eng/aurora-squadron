class_name SiteAccount
extends Node
## Le chiamate al sito che ospita il gioco, con l'accesso già fatto. Vive solo nella versione web: altrove `origin` resta vuoto.

const SESSION := "/api/sessione.php"

var origin := ""
## Chi ha fatto l'accesso; vuoto se nessuno o se non si sa ancora.
var user := ""
var _token := ""


## Il nome del sito com'è scritto nel suo indirizzo: www.esempio.it dà «Esempio». Il gioco non dipende da quale sito lo ospita.
static func title() -> String:
	return title_of(str(JavaScriptBridge.get_interface("location").hostname)) if OS.has_feature("web") else title_of("")


static func title_of(host: String) -> String:
	var parts := host.split(".")
	return parts[-2].capitalize() if parts.size() > 1 and not host.is_valid_ip_address() else "this site"


func words(shared: bool) -> String:
	return ("Progress saved to your %s account" if shared else "Progress saved on this device, not yet on your %s account") % title()


## `from` serve alle prove; nel gioco lo dice la pagina.
func start(from := "") -> void:
	if from == "" and OS.has_feature("web"):
		from = str(JavaScriptBridge.get_interface("location").origin)
	origin = from


## Chiede chi ha fatto l'accesso e il gettone per scrivere.
func greet() -> void:
	var session := await ask(SESSION)
	_token = str(session.get("csrf", ""))
	user = str(session.utente) if session.get("utente") is String else ""


## Vuoto se il sito non risponde come deve.
func ask(path: String, body: Variant = null) -> Dictionary:
	var http := HTTPRequest.new()
	http.timeout = 12.0
	http.accept_gzip = not OS.has_feature("web")      # il browser consegna i dati già aperti: aprirli di nuovo dà errore
	add_child(http)
	var head := PackedStringArray(["Accept: application/json"])
	var how := HTTPClient.METHOD_GET
	if body != null:
		head.append_array(["Content-Type: application/json", "X-CSRF-Token: " + _token])
		how = HTTPClient.METHOD_POST
	var answer: Array = []
	if http.request(origin + path, head, how, "" if body == null else JSON.stringify(body)) == OK:
		answer = await http.request_completed
	http.queue_free()
	if answer.is_empty() or answer[0] != HTTPRequest.RESULT_SUCCESS:
		return {}
	# `parse` e non `parse_string`, che scrive un errore se al posto dei dati arriva una pagina.
	var json := JSON.new()
	return json.data if json.parse((answer[3] as PackedByteArray).get_string_from_utf8()) == OK and json.data is Dictionary else {}
