extends Node
## Un tornil.it finto per le prove: accesso e salvataggio nell'account, con le stesse regole di `giochi_salva()` del sito
## (server/_privato/giochi.php in tornil): chi scrive dice quale giro ha letto e, se intanto è cambiato, riceve ciò che c'è.

const TOKEN := "gettone"

var origin := ""
## Chi ha fatto l'accesso; vuoto se nessuno.
var user := "davide"
## Il sito non risponde.
var down := false
## Il prossimo salvataggio arriva, ma la risposta si perde per strada.
var lose_answer := false
## { persona: { dati, giro } }
var saves := {}
var writes := 0

var _server := TCPServer.new()
var _open: Array[StreamPeerTCP] = []
var _read: Array[PackedByteArray] = []


func _ready() -> void:
	_server.listen(0, "127.0.0.1")
	origin = "http://127.0.0.1:%d" % _server.get_local_port()


func _process(_delta: float) -> void:
	while _server.is_connection_available():
		_open.append(_server.take_connection())
		_read.append(PackedByteArray())
	for i in range(_open.size() - 1, -1, -1):
		var peer := _open[i]
		peer.poll()
		if peer.get_available_bytes() > 0:
			_read[i].append_array(peer.get_data(peer.get_available_bytes())[1])
		var text := _read[i].get_string_from_utf8()
		var head := text.find("\r\n\r\n")
		if head < 0:
			continue
		var length := 0
		for line in text.left(head).split("\r\n"):
			if line.to_lower().begins_with("content-length:"):
				length = int(line.get_slice(":", 1))
		if _read[i].size() < text.left(head).to_utf8_buffer().size() + 4 + length:
			continue
		var answer: Variant = null if down else _answer(text.left(head), text.substr(head + 4))
		if answer != null:
			var body := JSON.stringify(answer).to_utf8_buffer()
			peer.put_data(("HTTP/1.1 200 OK\r\nContent-Type: application/json\r\nConnection: close\r\nContent-Length: %d\r\n\r\n" % body.size()).to_utf8_buffer())
			peer.put_data(body)
		peer.disconnect_from_host()
		_open.remove_at(i)
		_read.remove_at(i)


func _answer(head: String, body: String) -> Variant:
	var path := head.get_slice(" ", 1)
	if path.begins_with("/api/sessione.php"):
		return {"ok": true, "autenticato": user != "", "utente": user if user != "" else null, "csrf": TOKEN}
	if user == "":
		return {"ok": false, "errore": "Accesso richiesto."}
	var kept: Dictionary = saves.get(user, {"dati": null, "giro": 0})
	if path.contains("azione=giochi.salvataggio&app=aurora-squadron-2d"):
		return {"ok": true, "dati": kept.dati, "giro": kept.giro}
	if path.contains("azione=giochi.salva") and head.begins_with("POST"):
		var sent: Dictionary = JSON.parse_string(body)
		if not head.contains(TOKEN) or sent.app != "aurora-squadron-2d":
			return {"ok": false, "errore": "Sessione scaduta: ricarica la pagina."}
		if int(sent.giro) != int(kept.giro):
			return {"ok": true, "salvato": false, "dati": kept.dati, "giro": kept.giro}
		saves[user] = {"dati": sent.dati, "giro": int(kept.giro) + 1}
		writes += 1
		if lose_answer:
			lose_answer = false
			return null
		return {"ok": true, "salvato": true, "giro": int(kept.giro) + 1}
	return {"ok": false, "errore": "Azione sconosciuta."}
