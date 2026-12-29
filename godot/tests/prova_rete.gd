extends SceneTree
## Il secondo telefono senza il sito (docs/DUE_GIOCATORI.md, «Nell'app»): il gioco apre una porta sulla Wi-Fi, il telefono dell'amico prende di lì
## la pagina del controller e manda dito e tasti. Qui fa da amico un altro collegamento dello stesso computer.
## godot --headless --path . --script res://tests/prova_rete.gd   (venti secondi)

## Il QR di un indirizzo, letto una volta con un lettore vero (zxing): se cambia, va riletto.
const URL := "HTTP://192.168.1.23:8042/K7QX"
const URL_PRINT := "2f5cd9c6886ffeff78dc408e49136b69"

const URL6 := "HTTP://[FD00:1234:5678:9ABC:DEF0:1234:5678:9ABC]:8042/K7QX"
const URL6_PRINT := "1934858c2baf2607d8c898781c592fb6"

const LanDuo := preload("res://scripts/native/lan_duo.gd")

var _errors := 0
var _host := "127.0.0.1"
var _lan: Node


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_square()
	_addresses()
	_lan = LanDuo.new()
	_lan.find_address = func() -> String: return ""
	root.add_child(_lan)
	_check(_lan.state() == "|idle" and _lan.link() == "" and not await _knocks(LanDuo.PORT), "finché nessuno chiede il codice la porta è chiusa")
	_lan.invite()
	_check(_lan.state() == "|error", "senza Wi-Fi lo dice")
	_lan.find_address = func() -> String: return "127.0.0.1"
	_lan.invite()
	var code: String = _lan.state().get_slice("|", 0)
	_check(code.length() == LanDuo.LETTERS and _lan.state().ends_with("|waiting") and _lan.link() == "HTTP://127.0.0.1:%d/%s" % [_lan.port, code], "il codice: " + _lan.link())
	await _pages(code)
	await _friend(code)
	await _six()
	_lan.queue_free()
	print("TUTTO BENE" if _errors == 0 else "%d ERRORI" % _errors)
	quit(mini(_errors, 1))


func _square() -> void:
	print("QR")
	var img := QrCode.image(URL)
	_check(img.get_width() == QrCode.SIZE + 2 * QrCode.QUIET and img.get_width() == img.get_height(), "quadrato, col suo bordo chiaro")
	_check(img.get_data().hex_encode().md5_text() == URL_PRINT, "è quello letto dal lettore vero: " + img.get_data().hex_encode().md5_text())
	_check(QrCode.image("HTTP://192.168.100.200:8042/WWWW") != null and QrCode.image("a".repeat(5)) == null and QrCode.image("A".repeat(39)) == null, "il più lungo ci sta; minuscole e testi troppo lunghi no")
	var wide := QrCode.image(URL6)
	_check(wide != null and wide.get_width() == 33 + 2 * QrCode.QUIET and wide.get_data().hex_encode().md5_text() == URL6_PRINT, "quello IPv6 è quello letto dal lettore vero")


func _addresses() -> void:
	print("Indirizzo")
	var face := func(id: String, all: Array) -> Dictionary: return {"name": id, "addresses": all}
	_check(LanDuo.choose([face.call("lo0", ["127.0.0.1"]), face.call("pdp_ip0", ["10.8.0.3"]), face.call("en0", ["fe80:0:0:0:1:2:3:4", "192.168.1.23"])]) == "192.168.1.23", "la Wi-Fi e non la rete del telefono")
	_check(LanDuo.choose([face.call("pdp_ip0", ["10.8.0.3"]), face.call("bridge100", ["172.20.10.1"])]) == "172.20.10.1", "l'hotspot di questo telefono")
	_check(LanDuo.choose([face.call("utun3", ["10.7.0.2"]), face.call("en0", ["169.254.3.4"]), face.call("en1", ["81.2.3.4"])]) == "", "né VPN, né reti senza indirizzo, né indirizzi pubblici")
	_check(LanDuo.choose([face.call("en0", ["fd00:0:0:0:1:2:3:4", "192.168.1.23"])]) == "192.168.1.23", "se c'è IPv4 si usa quello, col quadrato piccolo")
	_check(LanDuo.choose([face.call("pdp_ip0", ["2a02:1:0:0:0:0:0:9"]), face.call("en0", ["192.0.0.2", "fe80:0:0:0:1:2:3:4", "2001:db8:0:0:0:0:0:7", "fd00:0:0:0:1:2:3:4"])]) == "fd00:0:0:0:1:2:3:4", "su una rete solo IPv6 l'indirizzo di casa")
	_check(LanDuo.choose([face.call("pdp_ip0", ["2a02:1:0:0:0:0:0:9"]), face.call("en0", ["fe80:0:0:0:1:2:3:4"])]) == "", "mai quello del gestore, né uno che il browser non apre")


func _pages(code: String) -> void:
	print("Pagina del controller")
	var page := await _ask("/" + code)
	_check(page.begins_with("HTTP/1.1 200") and page.contains("text/html") and page.contains("data-near") and page.contains("id=\"pad\""), "con il codice arriva il controller")
	_check((await _ask("/" + code.to_lower())).begins_with("HTTP/1.1 200"), "anche scritto minuscolo")
	_check((await _ask("/joy.js")).contains("text/javascript") and (await _ask("/joy.css")).contains("text/css"), "con il suo script e il suo stile")
	var wrong := await _ask("/ZZZZ")
	_check(wrong.begins_with("HTTP/1.1 404") and wrong.contains("Scan") and not wrong.contains(code), "codice sbagliato: dice di inquadrare quello nuovo")
	for path: String in ["/", "/../project.godot", "/project.godot", "/%2e%2e/project.godot", "/joy.html"]:
		_check((await _ask(path)).begins_with("HTTP/1.1 404"), "non dà altro: " + path)
	_check(await _say(PackedByteArray([22, 3, 1, 2, 0, 1, 0]), 0.5) == "" and _lan.guests() == 0, "chi non parla la sua lingua viene chiuso")
	_check(await _say(("GET /" + "a".repeat(9000)).to_ascii_buffer(), 0.5) == "" and _lan.guests() == 0, "anche chi parla troppo")


## Su una rete solo IPv6 la pagina e i comandi passano allo stesso modo.
func _six() -> void:
	print("Solo IPv6")
	if not IP.get_local_addresses().has("0:0:0:0:0:0:0:1"):
		print("  --  questo computer non ha IPv6: la prova con la pagina vera si salta")
		return
	_lan.find_address = func() -> String: return "::1"
	_lan.invite()
	_check(_lan.link().begins_with("HTTP://[::1]:"), "l'indirizzo sta fra parentesi: " + _lan.link())
	_host = "::1"
	var code: String = _lan.state().get_slice("|", 0)
	_check((await _ask("/" + code)).begins_with("HTTP/1.1 200"), "la pagina arriva")
	var joy := await _dial(code)
	_say_line(joy, "0,0,0,0,0,0")
	await _pass(0.2, joy)
	_check(_lan.state() == code + "|linked", "e l'amico è a bordo")
	_lan.leave()
	await _pass(0.4, joy)


func _friend(code: String) -> void:
	print("Collegamento")
	var wrong := await _dial("ZZZZ")
	await _pass(0.3, wrong)
	_check(wrong.get_ready_state() != WebSocketPeer.STATE_OPEN and _lan.read() == "" and _lan.state().ends_with("waiting"), "con un codice sbagliato non si entra")
	var pad: Node = load("res://scripts/services/remote_pad.gd").new()
	pad.source = _lan.read
	var sim := _sim()
	pad.feed(sim)
	_check(sim.mate == null, "senza amico si vola da soli")
	var joy := await _dial(code)
	_say_line(joy, "0,0,0,0,0,0")
	await _pass(0.2, joy)
	_check(_lan.state() == code + "|linked", "l'amico è a bordo: " + _lan.state())
	pad.feed(sim)
	_check(sim.mate != null, "e il suo aereo entra")
	var bombs := sim.bombs
	_say_line(joy, "0.1000,-0.0500,1,0,0,0")
	await _pass(0.1, joy)
	pad.feed(sim)
	_check(sim.bombs == bombs - 1, "il suo tasto lancia la bomba")
	for junk: String in ["nan,0,0,0,0,0", "inf,0,0,0,0,0", "1,2,3", "0,0,0,0,0,0,0", "ciao", "1e30,0,0,0,0,0", "0," .repeat(400)]:
		_say_line(joy, junk)
	await _pass(0.1, joy)
	_check(_lan.read() == "0.1000,-0.0500,1,0,0,0", "le righe storte si buttano: " + _lan.read())
	var beats := 0
	for i in 12:
		_say_line(joy, "0,0,1,0,0,0")
		await _pass(0.2, joy)
		while joy.get_available_packet_count() > 0:
			beats += int(joy.get_packet().get_string_from_ascii() == "hb")
	_check(beats in [2, 3], "il battito, uno al secondo: %d in 2,4 secondi" % beats)
	await _pass(LanDuo.FRESH + 0.3, joy)
	_check(_lan.read() == "" and _lan.state() == code + "|lost", "se tace l'aereo esce e lo si aspetta")
	_lan.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	_lan.notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	_check(_lan.state() == code + "|lost", "tornando nell'app il codice resta quello")
	var again := await _dial(code)
	_say_line(again, "0,0,0,0,0,0")
	await _pass(0.2, again)
	_check(_lan.state() == code + "|linked", "e l'amico rientra senza riscriverlo")
	again.send_text("bye")
	await _pass(0.2, again)
	_check(_lan.read() == "" and _lan.state() == code + "|lost", "LEAVE: esce subito")
	var last := await _dial(code)
	_say_line(last, "0,0,0,0,0,0")
	await _pass(0.2, last)
	_lan.leave()
	await _pass(0.4, last)      # il saluto «bye» lo legge il browser: tests/web/prova_rete.cjs
	_check(last.get_ready_state() == WebSocketPeer.STATE_CLOSED and _lan.state() == "|idle" and not await _knocks(LanDuo.PORT), "DISCONNECT: lo lascia e chiude la porta")
	pad.free()


func _sim() -> Sim:
	var s := Sim.new(Campaign.pilot(Campaign.PILOT_IDS[0]))
	s.start(1)
	s.script_cues.clear()
	s.fade = 0.0
	s.fade_dir = 0
	return s


func _say_line(joy: WebSocketPeer, line: String) -> void:
	joy.send_text(line)


func _dial(code: String) -> WebSocketPeer:
	var joy := WebSocketPeer.new()
	joy.connect_to_url("ws://%s:%d/%s" % ["[%s]" % _host if _host.contains(":") else _host, _lan.port + 1, code])
	for i in 100:
		await process_frame
		joy.poll()
		if joy.get_ready_state() != WebSocketPeer.STATE_CONNECTING:
			break
	return joy


func _pass(seconds: float, joy: WebSocketPeer) -> void:
	var until := Time.get_ticks_msec() + seconds * 1000.0
	while Time.get_ticks_msec() < until:
		await process_frame
		joy.poll()


func _ask(path: String) -> String:
	return await _say(("GET %s HTTP/1.1\r\nHost: 127.0.0.1\r\n\r\n" % path).to_ascii_buffer(), 2.0)


## Manda `what` e legge tutto finché il gioco non chiude, o fino a `wait` secondi.
func _say(what: PackedByteArray, wait: float) -> String:
	var line := await _open(_lan.port)
	line.put_data(what)
	var heard := PackedByteArray()
	var until := Time.get_ticks_msec() + wait * 1000.0
	while Time.get_ticks_msec() < until:
		await process_frame
		line.poll()
		if line.get_status() != StreamPeerTCP.STATUS_CONNECTED:
			break
		if line.get_available_bytes() > 0:
			heard.append_array(line.get_data(line.get_available_bytes())[1])
	return heard.get_string_from_utf8()


func _open(port: int) -> StreamPeerTCP:
	var line := StreamPeerTCP.new()
	line.connect_to_host(_host, port)
	for i in 100:
		line.poll()
		if line.get_status() != StreamPeerTCP.STATUS_CONNECTING:
			break
		await process_frame
	return line


func _knocks(port: int) -> bool:
	return (await _open(port)).get_status() == StreamPeerTCP.STATUS_CONNECTED


func _check(ok: bool, what: String) -> void:
	print("  %s %s" % ["ok " if ok else "NO ", what])
	if not ok:
		_errors += 1
