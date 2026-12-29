class_name SceneryLight
extends RefCounted
## L'ora del giorno di un volo: lo stesso teatro all'alba, al tramonto, di notte o nella tempesta, senza immagini nuove.
## Parte dal tema del teatro (`resources/environments`) e ne fa una copia con altri colori; il file non si tocca.

const ALL: Array[StringName] = [&"day", &"dawn", &"dusk", &"night", &"storm"]

## Per ogni luce: per quanto si moltiplicano i colori del tema (`times`), verso quale colore si spostano e di quanto (`toward`),
## i numeri che si sommano (`plus`) e quelli che si scrivono al loro posto (`put`).
const LIGHTS: Dictionary[StringName, Dictionary] = {
	&"dawn": {
		"times": {"sun_tint": Color(1.06, 0.90, 0.86), "shade_tint": Color(0.96, 0.88, 1.10), "sky_tint": Color(1.18, 0.96, 0.96), "actor_light": Color(1.03, 0.97, 0.97),
			"water_deep": Color(1.5, 0.92, 1.02), "cloud_lit": Color(1.0, 0.90, 0.86), "cloud_dark": Color(1.10, 0.90, 1.0)},
		"toward": {"haze_color": [Color(0.96, 0.74, 0.70), 0.65], "glint_color": [Color(1.0, 0.80, 0.70), 0.7]},
		"plus": {"mist": 0.14, "haze": 0.03, "glint": 0.35, "night_lights": 0.25},
	},
	&"dusk": {
		"times": {"sun_tint": Color(1.10, 0.80, 0.60), "shade_tint": Color(0.86, 0.72, 0.94), "sky_tint": Color(1.24, 0.84, 0.72), "actor_light": Color(1.04, 0.93, 0.86),
			"water_deep": Color(1.9, 0.80, 0.84), "water_shallow": Color(1.35, 0.86, 0.80), "cloud_lit": Color(1.0, 0.76, 0.58), "cloud_dark": Color(0.98, 0.72, 0.80)},
		"toward": {"haze_color": [Color(0.93, 0.56, 0.36), 0.7], "glint_color": [Color(1.0, 0.68, 0.38), 0.85]},
		"plus": {"haze": 0.03, "glint": 0.7, "night_lights": 0.55, "shadow_strength": 0.08},
	},
	&"night": {
		"times": {"sun_tint": Color(0.36, 0.49, 0.77), "shade_tint": Color(0.34, 0.41, 0.55), "sky_tint": Color(0.62, 0.70, 0.90), "actor_light": Color(0.80, 0.88, 1.02),
			"water_deep": Color(0.80, 0.52, 0.64), "water_shallow": Color(0.82, 0.62, 0.74), "cloud_lit": Color(0.44, 0.54, 0.74), "cloud_dark": Color(0.26, 0.30, 0.42),
			"foam_color": Color(0.86, 0.92, 1.0), "veil_color": Color(0.34, 0.42, 0.60)},
		"toward": {"haze_color": [Color(0.16, 0.24, 0.38), 0.85], "glint_color": [Color(0.72, 0.86, 1.0), 0.9]},
		"plus": {"glint": 0.8, "saturation": -0.22, "mist": 0.08, "night_lights": 1.1},
		"put": {"flares": 0.45, "caustics": 0.1},
	},
	&"storm": {
		"times": {"sun_tint": Color(0.70, 0.76, 0.84), "shade_tint": Color(0.80, 0.86, 0.94), "sky_tint": Color(0.80, 0.86, 0.92), "actor_light": Color(0.90, 0.94, 0.98),
			"water_deep": Color(1.1, 0.82, 0.78), "water_shallow": Color(1.05, 0.82, 0.80), "cloud_lit": Color(0.72, 0.76, 0.82), "cloud_dark": Color(0.60, 0.62, 0.68)},
		"toward": {"haze_color": [Color(0.52, 0.60, 0.68), 0.7]},
		"plus": {"haze": 0.05, "mist": 0.12, "clouds": 0.30, "high_clouds": 0.10, "waves": 0.6, "whitecaps": 0.22, "saturation": -0.16, "glint": -0.3, "night_lights": 0.35},
		"put": {"weather": &"storm", "lightning": 0.45},
	},
}


## Il tema con un'altra luce. Di giorno è quello di sempre.
static func on(theme: SceneryTheme, light: StringName) -> SceneryTheme:
	if light == &"day" or not LIGHTS.has(light):
		return theme
	var t: SceneryTheme = theme.duplicate()
	var how := LIGHTS[light]
	for p: String in how.times:
		var a: Color = t.get(p)
		var b: Color = how.times[p]
		t.set(p, Color(a.r * b.r, a.g * b.g, a.b * b.b, a.a))
	for p: String in how.toward:
		t.set(p, (t.get(p) as Color).lerp(how.toward[p][0], how.toward[p][1]))
	for p: String in how.plus:
		t.set(p, clampf(t.get(p) + how.plus[p], 0.0, 3.0))
	for p: String in how.get("put", {}):
		t.set(p, how.put[p])
	if theme.later != null:
		t.later = on(theme.later, light)
	return t
