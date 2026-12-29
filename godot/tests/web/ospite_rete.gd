extends SceneTree
## Il telefono che ospita, per prova_rete.cjs: chiede il codice, scrive l'indirizzo e ogni cambio di stato o di riga. Obbedisce a ciò che legge nel
## file `ordini`: «muto» non risponde per tre secondi, «via» chiude la partita in due.

var _lan: Node
var _told := ""
var _orders := ""


func _initialize() -> void:
	_orders = OS.get_cmdline_user_args()[0]
	_lan = load("res://scripts/native/lan_duo.gd").new()
	_lan.find_address = func() -> String: return "127.0.0.1"
	root.add_child(_lan)
	_lan.invite()
	print("LINK ", _lan.link())


func _process(_delta: float) -> bool:
	var now := "%s %s" % [_lan.state(), _lan.read()]
	if now != _told:
		_told = now
		print("STATO ", now)
	if FileAccess.file_exists(_orders):
		var order := FileAccess.get_file_as_string(_orders)
		DirAccess.remove_absolute(_orders)
		if order == "muto":
			_lan.process_mode = Node.PROCESS_MODE_DISABLED
			create_timer(6.0).timeout.connect(func() -> void: _lan.process_mode = Node.PROCESS_MODE_ALWAYS)
		elif order == "via":
			_lan.leave()
	return false
