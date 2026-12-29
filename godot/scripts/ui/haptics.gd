class_name Haptics
extends RefCounted
## Vibrazione del controller, se si gioca con quello, altrimenti del telefono. È l'unico posto del gioco che fa vibrare qualcosa.
## Dove non si può (Safari su iPhone, Firefox, un PC senza controller) non succede niente e il gioco va avanti.

## Che cosa si sente: millisecondi e forza da 0 a 1. Colpire è un tocco, essere colpiti una botta.
const HIT := [30, 0.4]
const BIG_HIT := [70, 0.6]
const BOSS_PART := [100, 0.7]
const BOSS_HIT := [180, 0.8]
const BOSS_END := [500, 1.0]
const BOMB := [200, 0.8]
const SHIELD := [90, 0.7]
const HURT := [140, 0.9]
const LOST := [420, 1.0]
## Silenzio dopo una vibrazione, in millisecondi: tanti abbattuti di fila non diventano un ronzio.
const PAUSE := 120
## Il motore di un controller ci mette più di quello di un telefono a farsi sentire: sotto questa durata e questa forza non si avverte.
const PAD_MIN := 140
const PAD_SOFT := 0.55
## La prova dalle impostazioni: lunga e piena, non si può confondere.
const TRIAL := [900, 1.0]

var ui: GameUI
## I due motori: (millisecondi, forza) e (numero del controller, millisecondi, forza).
var phone := _phone
var pad := _pad
var _until := 0
var _strength := 0.0
var _page: JavaScriptObject


func _init(owner_ui: GameUI) -> void:
	ui = owner_ui
	_page = _open_page()
	Settings.changed.connect(_on_setting)


## Falso nei browser che non sanno far vibrare né il telefono né il controller.
static func available() -> bool:
	if not OS.has_feature("web"):
		return true
	var page := _open_page()
	return page != null and bool(page.can())


static func _open_page() -> JavaScriptObject:
	return JavaScriptBridge.get_interface("auroraHaptics") if OS.has_feature("web") else null


func bind(s: Sim) -> void:
	if OS.has_feature("ios") and Settings.haptics:      # la prima vibrazione ferma l'iPhone per quasi un decimo di secondo: meglio all'avvio, a forza zero
		Input.vibrate_handheld(1, 0.0)
	s.enemy_destroyed.connect(_on_enemy_destroyed)
	s.boss_part_destroyed.connect(func(_b: Boss, _p: Boss.Part) -> void: play(BOSS_PART))
	s.boss_phase.connect(func(_b: Boss, _stage: int) -> void: play(BOSS_HIT))
	s.boss_dying.connect(func(_b: Boss) -> void: play(BOSS_HIT))
	s.boss_destroyed.connect(func(_b: Boss) -> void: play(BOSS_END))
	s.bomb_dropped.connect(func(_at: Vector2) -> void: play(BOMB))
	s.shield_broken.connect(play.bind(SHIELD))
	s.player_hurt.connect(play.bind(HURT))
	s.player_destroyed.connect(play.bind(LOST))


## Una vibrazione più forte passa sopra a quella in corso; le altre aspettano che sia finita da un attimo, cioè si perdono.
func play(what: Array) -> void:
	var now := Time.get_ticks_msec()
	if not Settings.haptics or (now < _until and what[1] <= _strength):
		return
	_strength = what[1]
	_until = now + what[0] + PAUSE
	if ui.device == PlayerInput.Device.GAMEPAD:
		pad.call(Bindings.pad, maxi(what[0], PAD_MIN), maxf(what[1], PAD_SOFT))
	else:
		phone.call(what[0], what[1])


func _on_enemy_destroyed(e: Enemy) -> void:
	play(BIG_HIT if e.heavy or e.kind in [Enemy.Kind.BOMBER, Enemy.Kind.SHIP, Enemy.Kind.RAIL] else HIT)


## Chi l'accende sente subito com'è.
func _on_setting(key: StringName) -> void:
	if key == &"haptics":
		play(BIG_HIT)


func _phone(ms: int, strength: float) -> void:
	if _page != null:
		_page.phone(ms)
	elif not OS.has_feature("web"):
		Input.vibrate_handheld(ms, strength)


## Il motore grosso, più cupo, entra a fondo solo nelle botte forti. Torna «nopad», «nomotor» o «sent» (vedi shell.js).
func _pad(index: int, ms: int, strength: float) -> String:
	if _page != null:
		return str(_page.pad(index, ms, strength, strength * strength))
	if Input.get_connected_joypads().is_empty():
		return "nopad"
	Input.start_joy_vibration(index, strength, strength * strength, ms / 1000.0)
	return "sent"


## Fa vibrare il controller adesso, qualunque cosa si stia usando, e dice com'è andata a chi non sente niente.
func try_pad() -> String:
	match str(pad.call(Bindings.pad, TRIAL[0], TRIAL[1])):
		"nopad":
			return "No controller found. Press any of its buttons and try again."
		"nomotor":
			return "This browser cannot make the controller vibrate.\nOn a Mac use an up-to-date Chrome or Safari. iPhone and Firefox cannot."
	return "Vibration sent. If you felt nothing, try Safari or a USB cable."
