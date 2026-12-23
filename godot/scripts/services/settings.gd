extends Node
## Impostazioni del giocatore (autoload «Settings»). Ogni modifica si salva da sola in user://settings.cfg.
## I volumi non stanno qui: li tiene e li salva Audio.volume().

signal changed(key: StringName)

const PATH := "user://settings.cfg"
enum Quality { AUTO, LOW, MEDIUM, HIGH, ULTRA }

var quality: int = Quality.AUTO: set = _set_quality
## Forza delle scosse dello schermo: 0 nessuna, 1 piena.
var screen_shake := 1.0: set = _set_screen_shake
## Niente lampi a tutto schermo.
var reduced_flashes := false: set = _set_reduced_flashes
## Meno movimenti di camera e di interfaccia.
var reduced_motion := false: set = _set_reduced_motion
## Quanto si sposta l'aereo rispetto al dito.
var touch_sensitivity := 1.0: set = _set_touch_sensitivity
## Scambia di lato i pulsanti di bombe e missili.
var left_handed := false: set = _set_left_handed
var haptics := true: set = _set_haptics
var fullscreen := false: set = _set_fullscreen
var show_fps := false: set = _set_show_fps
## Modo di prova: ogni missione e ogni quadro si possono volare, e finché è acceso i progressi non si scrivono (vedi Profile).
var unlock_all := false: set = _set_unlock_all
## Gradino di alleggerimento trovato dalla qualità automatica (0 nessuno). Lo scrive AutoQuality.
var auto_level := 0: set = _set_auto_level

const _KEYS: Array[StringName] = [&"quality", &"screen_shake", &"reduced_flashes", &"reduced_motion", &"touch_sensitivity", &"left_handed", &"haptics", &"fullscreen", &"show_fps", &"unlock_all", &"auto_level"]
var _loading := false


func _ready() -> void:
	_loading = true
	auto_level = DeviceProfile.first_level()
	if DeviceProfile.is_desktop():
		_open_window()
	var cfg := ConfigFile.new()
	if cfg.load(PATH) == OK:
		for k in _KEYS:
			var v: Variant = cfg.get_value("settings", k, get(k))
			if typeof(v) == typeof(get(k)):
				set(k, v)
	elif DeviceProfile.is_desktop() and OS.has_feature("template"):
		# Primo avvio del gioco installato: a schermo intero, come ci si aspetta da un gioco. Dopo vale la scelta di chi gioca.
		fullscreen = true
	_loading = false


func _open_window() -> void:
	get_window().min_size = Vector2i(360, 480)
	# Una misura chiesta all'avvio (prove, filmati) resta quella.
	if get_window().mode == Window.MODE_WINDOWED and "--resolution" not in OS.get_cmdline_args():
		DeviceProfile.fit_window(get_window())


func _commit(key: StringName) -> void:
	changed.emit(key)
	if _loading:
		return
	var cfg := ConfigFile.new()
	for k in _KEYS:
		cfg.set_value("settings", k, get(k))
	cfg.save(PATH)


func _set_unlock_all(v: bool) -> void:
	unlock_all = v
	_commit(&"unlock_all")


func _set_quality(v: int) -> void:
	# Rimettere «Auto» riparte da capo: il dispositivo potrebbe essere stato solo occupato.
	if v == Quality.AUTO and quality != Quality.AUTO:
		auto_level = DeviceProfile.first_level()
	quality = clampi(v, Quality.AUTO, Quality.ULTRA)
	_commit(&"quality")


func _set_screen_shake(v: float) -> void:
	screen_shake = clampf(v, 0.0, 1.0)
	_commit(&"screen_shake")


func _set_reduced_flashes(v: bool) -> void:
	reduced_flashes = v
	_commit(&"reduced_flashes")


func _set_reduced_motion(v: bool) -> void:
	reduced_motion = v
	_commit(&"reduced_motion")


func _set_touch_sensitivity(v: float) -> void:
	touch_sensitivity = clampf(v, 0.6, 2.0)
	_commit(&"touch_sensitivity")


func _set_left_handed(v: bool) -> void:
	left_handed = v
	_commit(&"left_handed")


func _set_haptics(v: bool) -> void:
	haptics = v
	_commit(&"haptics")


func _set_show_fps(v: bool) -> void:
	show_fps = v
	_commit(&"show_fps")


func _set_auto_level(v: int) -> void:
	auto_level = clampi(v, 0, 3)
	_commit(&"auto_level")


## Nel browser si esce dallo schermo intero anche con Esc, senza passare dal gioco: conta com'è la pagina, non l'ultima scelta.
func toggle_fullscreen() -> void:
	fullscreen = get_window().mode < Window.MODE_FULLSCREEN if OS.has_feature("web") else not fullscreen


func _set_fullscreen(v: bool) -> void:
	fullscreen = v
	if DisplayServer.get_name() != "headless" and not OS.has_feature("mobile"):
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if v else DisplayServer.WINDOW_MODE_WINDOWED)
	_commit(&"fullscreen")
