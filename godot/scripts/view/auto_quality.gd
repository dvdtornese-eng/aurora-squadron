class_name AutoQuality
extends Node
## Con la qualità su «Auto» misura i fotogrammi mentre si gioca e, se il dispositivo fatica, alleggerisce un gradino alla volta:
## prima gli effetti e la densità dello schermo nel browser, poi (dal quadro dopo) il disegno del terreno.
## Il gradino trovato si ricorda: la partita dopo parte già fluida. Non risale da solo, per non oscillare.

signal level_changed

const LAST := 3
## Sotto questa cadenza media, per una finestra intera, si scende di un gradino.
const MIN_FPS := 50.0
const WINDOW := 2.5
## Densità dello schermo nel browser a ogni gradino (pixel reali per punto).
const WEB_DENSITY := [2.0, 1.6, 1.3, 1.0]

var level := 0
var _t := 0.0
var _frames := 0
var _wait := 4.0


func _ready() -> void:
	level = clampi(Settings.auto_level, 0, LAST)
	Game.state_changed.connect(func(_s: Game.State) -> void: _limit_frames())
	apply()


## Solo iPhone e iPad avvisano che la memoria sta finendo, poco prima di chiudere il gioco: dal quadro dopo si disegna più leggero.
func _notification(what: int) -> void:
	if what == NOTIFICATION_OS_MEMORY_WARNING and active() and level < LAST:
		_lighten()


func active() -> bool:
	return Settings.quality == Settings.Quality.AUTO


## Un fotogramma di gioco vero, durato `delta` secondi. I primi secondi di un quadro non contano: si sta ancora caricando.
func measure(delta: float) -> void:
	if not active() or level >= LAST:
		return
	if _wait > 0.0:
		_wait -= delta
		return
	# Un singolo blocco (notifica, cambio di scheda) non dice nulla sulla potenza del dispositivo.
	if delta > 0.25:
		restart()
		return
	_t += delta
	_frames += 1
	if _t < WINDOW:
		return
	if _frames / _t < MIN_FPS:
		_lighten()
	_t = 0.0
	_frames = 0


func _lighten() -> void:
	level += 1
	Settings.auto_level = level
	apply()
	level_changed.emit()
	_wait = 1.5


func restart() -> void:
	_t = 0.0
	_frames = 0
	_wait = 4.0


func apply() -> void:
	_limit_frames()
	if not OS.has_feature("web"):
		return
	var density: float = WEB_DENSITY[level] if active() else [2.0, 1.0, 1.5, 2.0, 3.0][Settings.quality]
	var page: JavaScriptObject = JavaScriptBridge.get_interface("auroraDisplay")
	if page == null:
		return
	WorldScenery.small_canvases = not page.oneCanvas()
	if not is_equal_approx(page.getLimit(), density):
		page.setLimit(density)


## Su PC, Mac e browser il ritmo lo dà lo schermo.
func _limit_frames() -> void:
	if OS.has_feature("mobile"):
		Engine.max_fps = DeviceProfile.frame_cap(DisplayServer.screen_get_refresh_rate(), Game.state == Game.State.PAUSE,
				Settings.quality >= Settings.Quality.HIGH)


func effects() -> int:
	match Settings.quality:
		Settings.Quality.LOW: return Vfx.Quality.LOW
		Settings.Quality.MEDIUM: return Vfx.Quality.MEDIUM
		Settings.Quality.HIGH: return Vfx.Quality.HIGH
		Settings.Quality.ULTRA: return Vfx.Quality.ULTRA
	# Nel browser del telefono si parte senza luci e onde d'urto: metà degli shader da preparare prima del primo decollo.
	if level == 0 and not DeviceProfile.phone_browser():
		return Vfx.Quality.HIGH
	return Vfx.Quality.LOW if level == LAST else Vfx.Quality.MEDIUM


func scenery() -> WorldScenery.Quality:
	match Settings.quality:
		Settings.Quality.LOW: return WorldScenery.Quality.LOW
		Settings.Quality.MEDIUM: return WorldScenery.Quality.MEDIUM
		Settings.Quality.HIGH, Settings.Quality.ULTRA: return WorldScenery.Quality.HIGH
	if level >= 2:
		return WorldScenery.Quality.LOW
	return WorldScenery.Quality.MEDIUM if level == 1 or OS.has_feature("mobile") or OS.has_feature("web") else WorldScenery.Quality.HIGH
