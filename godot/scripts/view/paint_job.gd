class_name PaintJob
extends RefCounted
## Prepara i materiali che ridipingono un aereo secondo il suo allestimento: uno per foglio di immagini, ognuno con la sua mappa
## di vernice (assets/paint/, cotte da strumenti/sprite/mappe.py). Sul web le mappe stanno in un pacco a parte per ogni aereo.

const FOLDER := "res://assets/paint/"
const FLIGHT_SHADER := preload("res://shaders/view/player_paint.gdshader")
const MENU_SHADER := preload("res://shaders/ui/paint.gdshader")

static var _manifest: Dictionary = {}


## Il pacco web delle mappe di un aereo.
static func pack_of(sprite: StringName) -> StringName:
	return StringName("paint_" + sprite)


## Il materiale per un foglio: `sheet` è "" (volo), "roll", "debris", "a" o "b" (hangar), "flight" (menu).
## Null se l'aereo è di fabbrica o la mappa non è ancora arrivata: allora si vede com'è.
static func material(sprite: StringName, setup: Dictionary, sheet := "", menu := false) -> ShaderMaterial:
	if not Garage.painted(setup):
		return null
	var file := FOLDER + String(sprite) + ("_" + sheet if sheet != "" else "") + ".webp"
	if not ResourceLoader.exists(file):
		return null
	var m := ShaderMaterial.new()
	m.shader = MENU_SHADER if menu else FLIGHT_SHADER
	m.set_shader_parameter(&"paint_map", load(file))
	dress(m, sprite, setup)
	return m


## Mette su un materiale i colori e il disegno scelti.
static func dress(m: ShaderMaterial, sprite: StringName, setup: Dictionary) -> void:
	if _manifest.is_empty():
		_manifest = JSON.parse_string(FileAccess.get_file_as_string(FOLDER + "manifest.json"))
	var info: Dictionary = _manifest[String(sprite)]
	m.set_shader_parameter(&"span", Vector4(info.x[0], info.x[1], info.y[0], info.y[1]))
	m.set_shader_parameter(&"ref_lum", Vector2(info.lum[0], info.lum[1]))
	var body := color_of(setup, &"paint")
	var trim := color_of(setup, &"trim")
	m.set_shader_parameter(&"body_color", body)
	m.set_shader_parameter(&"trim_color", trim)
	# Il disegno prende il colore di rifinitura scelto; senza, avorio, o quasi nero sopra una livrea chiara. Le fiamme: rosso fuoco.
	var ink := trim
	if ink.a == 0.0:
		ink = Color("20232a") if body.a > 0.0 and body.get_luminance() > 0.55 else Color("ece8dc")
		if Garage.choice(setup, &"pattern") == &"flames":
			ink = Color("d8381a")
	m.set_shader_parameter(&"pattern_color", ink)
	m.set_shader_parameter(&"pattern", _index(Garage.PATTERNS, Garage.choice(setup, &"pattern")))
	m.set_shader_parameter(&"finish", _index(Garage.FINISHES, Garage.choice(setup, &"finish")))


static func color_of(setup: Dictionary, slot: StringName) -> Color:
	return Garage.item(slot, Garage.choice(setup, slot))[3]


static func _index(list: Array, id: StringName) -> int:
	for i in list.size():
		if list[i][0] == id:
			return i
	return 0
