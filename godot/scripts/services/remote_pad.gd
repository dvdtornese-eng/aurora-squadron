class_name RemotePad
extends Node
## Il telefono del secondo giocatore, visto dal gioco. Il collegamento lo tiene la pagina (platforms/web/due.js) o, nel gioco
## installato, scripts/native/lan_duo.gd; qui si legge soltanto la sua ultima riga, "x,y,bombe,missili,speciale,pausa": x e y sono la strada fatta in tutto dal suo dito (in
## larghezze dello schermo), gli altri quante volte ha toccato ogni tasto. Sono totali e non passi: un messaggio perso non
## perde niente. Vuota quando non c'è nessuno.

## Il secondo giocatore ha toccato pausa (o ripresa).
signal pause_pressed

const FIELDS := 6
const NEARBY := "res://scripts/native/lan_duo.gd"

## Chi dà la riga: () -> String. Nelle prove lo mette la prova.
var source := Callable()
var _page: Object
var _last := PackedFloat64Array()
static var _near: Node


## Chi tiene il collegamento con l'amico, uno solo per tutto il gioco. Si carica per nome: la versione web quel file non ce l'ha.
static func link_page() -> Object:
	if OS.has_feature("web"):
		return JavaScriptBridge.get_interface("auroraDue")
	if not ResourceLoader.exists(NEARBY):
		return null
	if not is_instance_valid(_near):
		_near = load(NEARBY).new()
		(Engine.get_main_loop() as SceneTree).root.add_child.call_deferred(_near)
	return _near


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if not source.is_valid():
		_page = link_page()
		if _page != null:
			source = func() -> String: return str(_page.read())


## A gioco fermo si ascolta solo il tasto pausa; il resto di quello che fa intanto si butta.
func _process(_delta: float) -> void:
	if not get_tree().paused or not source.is_valid():
		return
	var now := _read()
	if now.size() < FIELDS:
		return
	var tapped := _last.size() == FIELDS and now[5] > _last[5]
	_last = now
	if tapped:
		pause_pressed.emit()


## Prima di ogni passo: fa entrare, muove, comanda o fa uscire il secondo aereo.
func feed(sim: Sim) -> void:
	if not source.is_valid():
		return
	var now := _read()
	if now.size() < FIELDS:
		_last.clear()
		if sim.duo != null:      # nelle partite per due il posto di chi manca lo prende il computer
			sim.duo.auto = true
		elif sim.mate != null:
			Wingman.leave(sim)
		return
	if sim.duo != null and sim.duo.auto:
		sim.duo.auto = false
		sim.mate_goal = Vector2.INF
		_last.clear()
	if sim.mate == null:
		Wingman.join(sim)
		_last.clear()      # quello che il dito ha fatto prima di entrare non conta
	var before := _last
	_last = now
	if before.size() < FIELDS:
		return
	# La sensibilità del suo dito la sceglie lui, sul suo telefono: quella di chi ospita non la tocca.
	Wingman.drag(sim, Vector2(now[0] - before[0], now[1] - before[1]) * K.W)
	if now[2] > before[2]:
		Wingman.bomb(sim)
	if now[3] > before[3]:
		Wingman.missiles(sim)
	if now[4] > before[4]:
		Wingman.special(sim)
	if now[5] > before[5]:
		pause_pressed.emit()


func _read() -> PackedFloat64Array:
	return str(source.call()).split_floats(",", false)
