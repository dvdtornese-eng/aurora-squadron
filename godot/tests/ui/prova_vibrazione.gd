extends SceneTree
## Vibrazione: chi vibra (telefono o controller), quando e quanto. I motori veri sono sostituiti da due registratori.
## godot --headless --path . --script res://tests/ui/prova_vibrazione.gd   (circa 10 secondi)

## Più della vibrazione più lunga: dopo, la successiva non trova niente in corso.
const REST := 750
## PlayerInput.Device: nominare la classe qui farebbe cercare gli autoload prima che esistano.
const TOUCH := 1
const GAMEPAD := 3

var _errors := 0
var _checks := 0
## Una riga per vibrazione: [chi, millisecondi, forza].
var _felt: Array[Array] = []
var _haptics: RefCounted
## Che cosa risponde la pagina a chi chiede una vibrazione.
var _answer := "sent"
var _sim: Sim


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, what: String, seen: Variant = _felt) -> void:
	_checks += 1
	_errors += 0 if ok else 1
	print("%s  %s  [%s]" % ["  ok" if ok else "  NO", what, seen])


## Che cosa si è sentito facendo questo, partendo da motori fermi.
func _feel(action: Callable, rest := REST) -> Array[Array]:
	OS.delay_msec(rest)
	_felt.clear()
	action.call()
	return _felt


func _enemy(kind: Enemy.Kind, heavy := false) -> Enemy:
	var e := Enemy.new()
	e.kind = kind
	e.heavy = heavy
	return e


func _kill(kind := Enemy.Kind.PROP, heavy := false) -> void:
	_sim.enemy_destroyed.emit(_enemy(kind, heavy))


func _hurt(shield := 0.0) -> void:
	_sim.inv = 0.0
	_sim.lives = 3
	_sim.shield = shield
	Combat.hurt_player(_sim)


func _run() -> void:
	var settings := root.get_node("Settings")
	var game := root.get_node("Game")
	var main: Node = (load("res://scenes/boot/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await process_frame
	var ui: CanvasLayer = main.ui
	_haptics = ui.get("haptics")
	_check(_haptics != null, "tutte le vibrazioni passano da ui.haptics", "manca" if _haptics == null else "c'è")
	if _haptics == null:
		_end()
		return
	_haptics.phone = func(ms: int, strength: float) -> void: _felt.append(["telefono", ms, strength])
	_haptics.pad = func(index: int, ms: int, strength: float) -> String:
		_felt.append(["controller %d" % index, ms, strength])
		return _answer
	settings.haptics = true

	# Nella scena vera un colpo ricevuto si sente una volta sola, dal telefono o dal controller.
	game.start(1)
	for i in 5:
		await process_frame
	_sim = game.sim
	ui.device = TOUCH
	_feel(_hurt)
	_check(_felt.size() == 1 and _felt[0][0] == "telefono", "col dito, un colpo ricevuto fa vibrare una volta il telefono")
	ui.device = GAMEPAD
	Bindings.pad = 2
	_feel(_hurt)
	_check(_felt.size() == 1 and _felt[0][0] == "controller 2", "col controller vibra solo quello in mano")
	var said := {}
	for a: String in ["sent", "nopad", "nomotor"]:
		_answer = a
		_feel(func() -> void: said[_haptics.try_pad()] = true)
	_check(_felt.size() == 1 and _felt[0][1] >= 500 and _felt[0][2] == 1.0, "la prova dalle impostazioni è lunga e piena")
	_check(said.size() == 3, "e dice com'è andata: partita, nessun controller, browser che non può", said.keys())
	paused = true

	# Il resto su una partita ferma, senza nemici veri che si mettano in mezzo.
	_sim = Sim.new(Campaign.pilot(&"vega"))
	_sim.start(1)
	_haptics.bind(_sim)
	ui.device = TOUCH
	var small: float = _strength(_feel(_kill))
	var big: float = _strength(_feel(_kill.bind(Enemy.Kind.SHIP)))
	var heavy: float = _strength(_feel(_kill.bind(Enemy.Kind.TANK, true)))
	var shield: float = _strength(_feel(_hurt.bind(5.0)))
	var hurt: float = _strength(_feel(_hurt))
	_check(small > 0.0 and big > small and heavy == big, "abbattere si sente, un bersaglio grosso di più", [small, big, heavy])
	_check(shield > 0.0 and hurt > shield and hurt > big, "essere colpiti si sente più che colpire, lo scudo attutisce", [shield, hurt])
	for event: Signal in [_sim.boss_part_destroyed, _sim.boss_dying, _sim.boss_destroyed, _sim.bomb_dropped, _sim.player_destroyed]:
		_feel(func() -> void: event.emit.callv([] if event == _sim.player_destroyed else [Vector2.ZERO] if event == _sim.bomb_dropped
				else [null, null] if event == _sim.boss_part_destroyed else [null]))
		_check(_felt.size() == 1 and _felt[0][2] >= big, "si sente: %s" % event.get_name())

	_feel(func() -> void: for i in 8: _kill())
	_check(_felt.size() == 1, "otto abbattuti insieme sono un colpo solo, non un ronzio")
	_feel(func() -> void: _hurt(); _kill())
	_check(_felt.size() == 1 and _felt[0][2] == hurt, "un abbattuto non interrompe la vibrazione del colpo ricevuto")
	_feel(func() -> void: _kill(); _hurt())
	_check(_felt.size() == 2 and _felt[1][2] == hurt, "il colpo ricevuto passa sopra a quella di un abbattuto")

	_feel(func() -> void: settings.haptics = false; _hurt(); _kill())
	_check(_felt.is_empty(), "interruttore spento: niente")
	_feel(func() -> void: settings.haptics = true)
	_check(_felt.size() == 1, "riaccendendolo si sente subito com'è")
	_end()


func _strength(felt: Array[Array]) -> float:
	return felt[0][2] if felt.size() == 1 else 0.0


func _end() -> void:
	print("%s: %d errori su %d controlli" % ["ERRORI" if _errors else "TUTTO BENE", _errors, _checks])
	quit(1 if _errors else 0)
