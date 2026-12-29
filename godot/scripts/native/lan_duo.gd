extends Node
## Il secondo giocatore senza il sito, per il gioco installato: questo telefono apre due porte sulla sua Wi-Fi (o sul suo hotspot), l'amico
## inquadra il QR e dal browser prende la pagina del controller (data/joy) e manda dito e tasti. Non serve internet e non esce niente dalla rete di casa.
## Ha gli stessi comandi di `window.auroraDue` (platforms/web/due.js): `RemotePad`, `GameUI` e `InviteScreen` non vedono la differenza.
## Qui si aspetta soltanto: chi riceve collegamenti su iPhone non deve chiedere il permesso per la rete locale, chi li fa sì (Apple, TN3179). Perciò
## niente ricerche in rete e niente collegamenti in partenza. docs/DUE_GIOCATORI.md, «Nell'app».
## Sta in scripts/native, che nella versione web non c'è: il suo motore non ha `WebSocketPeer`. Si prende da `RemotePad.link_page`.

## La prima porta che si prova: la pagina sta qui, i comandi arrivano su quella dopo.
const PORT := 8042
const TRIES := 10
const LETTERS := 4
## Senza lettere e cifre che si confondono.
const ALPHABET := "ABCDEFGHJKMNPQRSTUVWXYZ23456789"
## Dopo quanti secondi di silenzio l'amico non c'è più.
const FRESH := 1.5
const BEAT := 1.0
const LOOK_EVERY := 2.0
## Chi si collega e non finisce la domanda.
const PATIENCE := 5.0
const LONGEST_ASK := 4096
const CROWD := 16
## Le reti che non sono di casa: gestore, VPN, il telefono stesso.
const AWAY := ["lo", "pdp_ip", "rmnet", "utun", "tun", "ppp", "ipsec", "docker"]
const FILES := {"/joy.js": "text/javascript", "/joy.css": "text/css"}
const FOLDER := "res://data/joy"
const OLD := "<!DOCTYPE html><html lang=\"en\"><meta charset=\"utf-8\"><meta name=\"viewport\" content=\"width=device-width\"><title>Aurora Squadron</title><body><h1>This code is no longer open</h1><p>Scan the one on the other phone.</p></body></html>"

## Una domanda del browser: chi la fa, che cosa ha detto finora, che cosa resta da mandargli.
class Guest extends RefCounted:
	var line: StreamPeerTCP
	var asked := PackedByteArray()
	var answer := PackedByteArray()
	var age := 0.0


## Come si trova l'indirizzo di questo telefono: () -> String, "" se non c'è rete.
var find_address := func() -> String: return choose(IP.get_local_interfaces())
var port := 0

var _pages := TCPServer.new()
var _sticks := TCPServer.new()
var _guests: Array[Guest] = []
var _knocking: Array[WebSocketPeer] = []
var _friend: WebSocketPeer
var _leaving: Array[WebSocketPeer] = []      # salutati: si ascoltano finché il saluto non è partito
var _shape := RegEx.create_from_string("^-?\\d{1,6}(\\.\\d{1,6})?,-?\\d{1,6}(\\.\\d{1,6})?(,\\d{1,6}){4}$")
var _address := ""
var _code := ""
var _line := ""
var _quiet := INF      # secondi dall'ultima riga
var _met := false
var _failed := false
var _beat := 0.0
var _look := 0.0


## L'indirizzo a cui l'amico può arrivare, fra quelli di `IP.get_local_interfaces()`: solo reti private, mai quella del gestore o una VPN.
static func choose(faces: Array) -> String:
	for start: String in ["192.168.", "172.", "10."]:
		for face: Dictionary in faces:
			if AWAY.any(func(no: String) -> bool: return str(face.name).begins_with(no)):
				continue
			for address: String in face.addresses:
				if address.begins_with(start) and (start != "172." or address.get_slice(".", 1).to_int() in range(16, 32)):
					return address
	# Una rete solo IPv6, che Apple prova sempre (2.5.5): prima gli indirizzi di casa, poi gli altri. Quelli «fe80» il browser non li apre.
	for start: String in ["fd", "fc", "2", "3"]:
		for face: Dictionary in faces:
			if AWAY.any(func(no: String) -> bool: return str(face.name).begins_with(no)):
				continue
			for address: String in face.addresses:
				if address.contains(":") and address.to_lower().begins_with(start):
					return address
	return ""


func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func can() -> bool:
	return true


func guest() -> bool:
	return false


func screen(_menu: bool, _own: bool) -> void:
	pass


## L'ultima riga dell'amico, o vuota se non c'è.
func read() -> String:
	return _line if _quiet < FRESH else ""


func state() -> String:
	var now := "error" if _failed else "idle"
	if _code != "":
		now = "linked" if read() != "" else "lost" if _met else "waiting"
	return "%s|%s" % [_code, now]


## Quello che si legge nel QR: maiuscolo, che occupa meno.
func link() -> String:
	var host := "[%s]" % _address.to_upper() if _address.contains(":") else _address
	return "HTTP://%s:%d/%s" % [host, port, _code] if _code != "" else ""


## Quanti browser stanno aspettando una risposta.
func guests() -> int:
	return _guests.size()


func invite() -> void:
	if _code != "":
		return
	_failed = not _listen()
	if not _failed:
		for b in Crypto.new().generate_random_bytes(LETTERS):
			_code += ALPHABET[b % ALPHABET.length()]
		_met = false


func leave() -> void:
	if _friend != null:
		_friend.send_text("bye")
	_drop()
	_shut()
	_code = ""
	_failed = false
	port = 0


func _notification(what: int) -> void:
	# In secondo piano l'iPhone chiude le porte senza dirlo: tornando si riaprono, con lo stesso codice.
	if what == NOTIFICATION_APPLICATION_RESUMED and _code != "":
		_listen()


func _process(delta: float) -> void:
	for gone: WebSocketPeer in _leaving.duplicate():
		gone.poll()
		if gone.get_ready_state() == WebSocketPeer.STATE_CLOSED:
			_leaving.erase(gone)
	if _code == "":
		return
	_quiet += delta
	_look += delta
	if _look > LOOK_EVERY:      # si è cambiata Wi-Fi, o non c'era ancora
		_look = 0.0
		var now: String = find_address.call()
		if now != "" and (now != _address or not _pages.is_listening()):
			_listen()
	_serve(delta)
	_meet()
	_hear(delta)


## Apre le due porte sull'indirizzo di casa e solo lì; quelle di prima, se si può, così il QR già inquadrato vale ancora.
func _listen() -> bool:
	_shut()
	_address = find_address.call()
	if _address == "":
		return false
	for i in TRIES:
		var at := port if i == 0 and port > 0 else PORT + 2 * i
		if _pages.listen(at, _address) == OK:
			if _sticks.listen(at + 1, _address) == OK:
				port = at
				return true
			_pages.stop()
	return false


func _shut() -> void:
	_pages.stop()
	_sticks.stop()
	_guests.clear()
	_knocking.clear()


func _drop() -> void:
	if _friend != null:
		_friend.close()
		_leaving.append(_friend)
	_friend = null
	_line = ""
	_quiet = INF


## Le pagine: si legge la prima riga della domanda, si risponde, si chiude.
func _serve(delta: float) -> void:
	while _pages.is_connection_available():
		var fresh := Guest.new()
		fresh.line = _pages.take_connection()
		if _guests.size() < CROWD:
			_guests.append(fresh)
	for g: Guest in _guests.duplicate():
		if not _attend(g, delta):
			g.line.disconnect_from_host()
			_guests.erase(g)


## Falso quando con lui si è finito.
func _attend(g: Guest, delta: float) -> bool:
	g.age += delta
	g.line.poll()
	if g.age > PATIENCE or g.line.get_status() != StreamPeerTCP.STATUS_CONNECTED:
		return false
	if g.answer.is_empty():
		var there := g.line.get_available_bytes()
		if there > 0:
			g.asked.append_array(g.line.get_data(mini(there, LONGEST_ASK + 1))[1])
		var words := g.asked.get_string_from_ascii()
		if g.asked.size() > LONGEST_ASK or not (words.begins_with("GET ") or "GET ".begins_with(words) and g.asked.size() < 4):
			return false
		if not words.contains("\r\n\r\n"):
			return true
		g.answer = _answer(words.get_slice(" ", 1))
	var sent: Array = g.line.put_partial_data(g.answer)
	if sent[0] != OK:
		return false
	g.answer = g.answer.slice(sent[1])
	return not g.answer.is_empty()


func _answer(path: String) -> PackedByteArray:
	var kind := "text/html"
	var body := OLD
	var good := true
	if path.to_upper() == "/" + _code:
		body = FileAccess.get_file_as_string(FOLDER + "/joy.html").replace("<html ", "<html data-near ")
	elif FILES.has(path):
		kind = FILES[path]
		body = FileAccess.get_file_as_string(FOLDER + path)
	else:
		good = false
	var bytes := body.to_utf8_buffer()
	var head := "HTTP/1.1 %s\r\nContent-Type: %s; charset=utf-8\r\nContent-Length: %d\r\nCache-Control: no-store\r\nConnection: close\r\n\r\n" % [
		"200 OK" if good else "404 Not Found", kind, bytes.size()]
	return head.to_utf8_buffer() + bytes


## Chi bussa alla porta dei comandi entra solo con il codice, e prende il posto di chi c'era.
func _meet() -> void:
	while _sticks.is_connection_available():
		var line := _sticks.take_connection()
		line.set_no_delay(true)
		var fresh := WebSocketPeer.new()
		if _knocking.size() < CROWD and fresh.accept_stream(line) == OK:
			_knocking.append(fresh)
	for k: WebSocketPeer in _knocking.duplicate():
		k.poll()
		if k.get_ready_state() == WebSocketPeer.STATE_CONNECTING:
			continue
		_knocking.erase(k)
		if k.get_ready_state() == WebSocketPeer.STATE_OPEN and k.get_requested_url().get_file().to_upper() == _code:
			_drop()
			_friend = k


func _hear(delta: float) -> void:
	if _friend == null:
		return
	_friend.poll()
	while _friend != null and _friend.get_available_packet_count() > 0:
		var told := _friend.get_packet().get_string_from_ascii()
		if told == "bye":      # è uscito lui: il suo aereo esce subito
			_drop()
		elif _shape.search(told) != null:
			_line = told
			_quiet = 0.0
			_met = true
	if _friend == null:
		return
	if _friend.get_ready_state() == WebSocketPeer.STATE_CLOSED:
		_drop()
		return
	_beat += delta
	if _beat > BEAT:      # l'altro telefono capisce da qui che ci siamo ancora
		_beat = 0.0
		_friend.send_text("hb")
