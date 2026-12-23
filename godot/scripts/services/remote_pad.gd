class_name RemotePad
extends Node
## Il telefono del secondo giocatore, visto dal gioco. La pagina (platforms/web/due.js) tiene il collegamento;
## qui si legge soltanto la sua levetta: una stringa "x,y" tra -1 e 1, vuota quando non c'è nessuno.

## Chi dà la stringa: () -> String. Sul web è la pagina; nelle prove lo mette la prova.
var source := Callable()
var _page: JavaScriptObject


func _ready() -> void:
	if not source.is_valid() and OS.has_feature("web"):
		_page = JavaScriptBridge.get_interface("auroraDue")
		if _page != null:
			source = func() -> String: return str(_page.read())


## Prima di ogni passo: fa entrare, muove o fa uscire il secondo aereo.
func feed(sim: Sim) -> void:
	if not source.is_valid():
		return
	var parts := str(source.call()).split_floats(",", false)
	if parts.size() < 2:
		if sim.mate != null:
			Wingman.leave(sim)
		return
	if sim.mate == null:
		Wingman.join(sim)
	# La sensibilità vale per ogni comando, anche per la levetta dell'amico.
	sim.mate_axis = Vector2(parts[0], parts[1]) * Settings.sensitivity
