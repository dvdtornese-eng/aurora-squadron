class_name SceneryTheme
extends Resource
## Aspetto di un teatro: luce, mare, terra, cielo. Si modifica dall'Inspector, senza codice.
## `later` è lo stesso teatro alla fine del livello: lo scenario passa dall'uno all'altro con `set_progress()`.

@export_group("Luce")
@export var sun_tint := Color(1.05, 1.02, 0.95)
@export var shade_tint := Color(0.42, 0.49, 0.62)
@export var haze_color := Color(0.72, 0.82, 0.88)
@export_range(0.0, 0.9) var haze := 0.05
@export_range(0.0, 1.0) var mist := 0.0
@export_range(0.0, 1.0) var cloud_shadow := 0.28
@export_range(0.0, 1.5) var saturation := 0.92
@export_range(0.0, 1.0) var shadow_strength := 0.46

@export_group("Terra")
@export var beach_width := 13.0
@export var sand_tint := Color(1.0, 1.0, 1.0)
@export var grass_tint := Color(1.0, 1.0, 1.0)
@export var grass_tint_b := Color(1.1, 1.05, 0.85)
@export var canopy_tint := Color(1.0, 1.0, 1.0)
@export var rock_tint := Color(1.0, 1.0, 1.0)
@export var plant_tint := Color(1.0, 1.0, 1.0)
@export var snow_line := 9999.0

@export_group("Mare")
@export var water_absorb := Vector3(0.300, 0.072, 0.050)
@export var water_shallow := Color(0.13, 0.48, 0.52)
@export var water_deep := Color(0.045, 0.215, 0.330)
@export var sky_tint := Color(0.62, 0.76, 0.86)
@export var glint_color := Color(1.0, 0.97, 0.88)
@export_range(0.0, 3.0) var glint := 0.6
@export_range(0.0, 3.0) var waves := 1.0
@export_range(0.0, 1.0) var whitecaps := 0.10
@export_range(0.0, 1.5) var caustics := 0.55
@export var foam_color := Color(0.95, 0.98, 0.97)

@export_group("Cielo")
@export_range(0.0, 1.0) var clouds := 0.45          ## quante nuvole basse, sotto gli aerei
@export_range(0.0, 1.0) var cloud_alpha := 0.80
@export_range(0.0, 1.0) var high_clouds := 0.35     ## quante nuvole alte, sopra gli aerei
@export var cloud_lit := Color(1.0, 0.99, 0.96)
@export var cloud_dark := Color(0.60, 0.69, 0.80)
@export_range(0.0, 1.0) var veil := 0.0             ## nubi basse continue
@export var veil_color := Color(0.86, 0.91, 0.95)
@export_range(0.0, 2.0) var night_lights := 0.0
@export_range(0.0, 1.0) var lightning := 0.0        ## lampi al minuto = valore x 12
@export_range(0.0, 1.0) var flares := 0.0           ## bengala notturni: quanti e quanto forti

@export_group("Gioco")
## Luce consigliata per aerei, navi ed effetti (CanvasModulate o modulate del livello di gioco).
@export var actor_light := Color(1.0, 1.0, 1.0)
## Nome da passare a Vfx.ambient(): rain, storm, ash, embers, spray, dust o vuoto.
@export var weather: StringName = &""

@export_group("Mondi inventati")
## Usa il terreno `ground_strange_*`: liquidi che fanno luce e vene nella roccia. Costa un po' di più: solo dove serve.
@export var strange := false
## Niente terreno: stelle, nebulosa e un pianeta (`ground_space`). Prende i colori da hot_color, core_color e vein_color.
@export var space := false
@export_range(0.0, 2.0) var molten := 0.0           ## quanta luce fa il liquido
@export_range(0.0, 1.0) var crust := 0.0            ## 0 acqua con correnti luminose, 1 lava con la crosta
@export var hot_color := Color(1.0, 0.34, 0.06)
@export var core_color := Color(1.0, 0.86, 0.42)
@export var crust_color := Color(0.10, 0.075, 0.075)
@export_range(0.0, 2.0) var veins := 0.0
@export var vein_color := Color(0.30, 1.0, 0.45)
## Colori delle luci sugli oggetti, al posto di quelli della guerra (finestre, piste, fuochi). Vuoto: quelli di sempre.
@export var glow_tints := PackedColorArray()
@export var smoke_tint := Color(1.0, 1.0, 1.0)

@export_group("Suoli e viaggio")
## Oggetti dello scenario: cartella dentro assets/environments/props. Vuoto: quelli del Pacifico.
@export var atlas: StringName = &""
## Texture dei sei strati: sabbia, erba, roccia, terra, chioma o neve, barriera.
@export var soils := PackedStringArray(["sand", "grass", "rock", "dirt", "canopy", "reef"])
@export var later: SceneryTheme

const _FIXED: PackedStringArray = ["soils", "later", "weather", "beach_width", "snow_line", "crust"]


## Tema intermedio: numeri e colori sfumati, il resto dal tema di partenza.
func blended(amount: float, into: SceneryTheme) -> SceneryTheme:
	for p: Dictionary in into._numbers():
		var from: Variant = get(p.name)
		into.set(p.name, from if later == null or p.name in _FIXED else lerp(from, later.get(p.name), amount))
	into.weather = later.weather if later != null and amount > 0.5 else weather
	return into


static var _cached: Array[Dictionary] = []

func _numbers() -> Array[Dictionary]:
	if _cached.is_empty():
		for p: Dictionary in get_property_list():
			if p.usage & PROPERTY_USAGE_SCRIPT_VARIABLE and p.type in [TYPE_FLOAT, TYPE_COLOR, TYPE_VECTOR3]:
				_cached.append(p)
	return _cached
