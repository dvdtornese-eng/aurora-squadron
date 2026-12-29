class_name DeviceProfile
extends RefCounted
## Che cosa cambia da un dispositivo all'altro: da quale gradino parte la qualità automatica, quanti fotogrammi al secondo, la finestra.
## Solo funzioni senza stato: le usano Settings (primo avvio, finestra) e AutoQuality (qualità, fotogrammi).

const GB := 1073741824.0
## Telefoni Android sotto questa memoria hanno anche una scheda grafica modesta: si parte alleggeriti invece di scoprirlo volando.
## Un telefono venduto con 4 GB ne dichiara circa 3,7, uno da 3 circa 2,8.
const SMALL_MEMORY := 3.2
const MEDIUM_MEMORY := 4.6
const MOBILE_FPS := 60
const PAUSE_FPS := 30
## Parte dello schermo occupata in altezza dalla finestra su PC e Mac.
const WINDOW_HEIGHT := 0.88


## PC e Mac, non il browser: c'è una finestra vera da misurare.
static func is_desktop() -> bool:
	return OS.has_feature("pc") and DisplayServer.get_name() != "headless"


## L'app per iPad aperta sul Mac (platforms/ios/puntatore.swift): per Godot è un telefono, ma si gioca con mouse e tastiera.
static func ipad_on_mac() -> bool:
	return OS.has_environment("AURORA_POINTER")


## Telefono o tablet in mano, non il browser.
static func handheld() -> bool:
	return OS.has_feature("mobile") and not ipad_on_mac()


static func phone_browser() -> bool:
	return OS.has_feature("web_android") or OS.has_feature("web_ios")


## Gradino di partenza della qualità automatica (vedi AutoQuality): 0 pieno, 2 leggero.
static func first_level() -> int:
	return level_for(OS.get_name(), float(OS.get_memory_info().get("physical", -1)) / GB)


## Gli iPhone che possono installare il gioco hanno tutti una scheda grafica veloce, anche quelli con poca memoria.
static func level_for(system: String, memory: float) -> int:
	if system != "Android" or memory <= 0.0:
		return 0
	if memory < SMALL_MEMORY:
		return 2
	return 1 if memory < MEDIUM_MEMORY else 0


## Fotogrammi al secondo più alti da disegnare su telefoni e tablet; 0 vuol dire quanti ne mostra lo schermo.
## A 120 Hz bastano 60: scaldano meno e la batteria dura di più. Chi sceglie qualità alta li vuole tutti.
## A 90 Hz il limite non si mette: 60 non è un suo divisore e il movimento andrebbe a scatti.
static func frame_cap(refresh: float, paused: bool, rich: bool) -> int:
	if paused:
		return PAUSE_FPS
	return MOBILE_FPS if refresh >= 110.0 and not rich else 0


## Finestra verticale grande quasi quanto lo schermo, al centro. `screen` è la parte libera da barre e menu, in pixel veri:
## una misura fissa sarebbe minuscola sugli schermi Retina.
static func window_rect(screen: Rect2i) -> Rect2i:
	var h := roundi(screen.size.y * WINDOW_HEIGHT)
	var w := mini(roundi(h * K.W / K.H), screen.size.x)
	var size := Vector2i(w, h)
	return Rect2i(screen.position + (screen.size - size) / 2, size)


static func fit_window(window: Window) -> void:
	var r := window_rect(DisplayServer.screen_get_usable_rect(window.current_screen))
	window.size = r.size
	window.position = r.position
