class_name BossArt
extends RefCounted
## Le immagini degli effetti dei boss, calcolate una volta a schermo nero: sbuffi tondi e creste illuminati dall'alto a sinistra,
## come il resto del gioco, per acqua, polvere, energia, veleno, inchiostro e fuoco. Sono pochi pixel e non pesano nel pacco.
## Si disegnano con lo shader di serie, quindi non c'è niente di nuovo da compilare in volo.

enum Kind { FIRE, WATER, DUST, ENERGY, VENOM, INK }

## Ombra, mezzo, luce di ogni materia.
const RAMPS := {
	Kind.FIRE: [Color("5a1206"), Color("f0701a"), Color("fff0b0")],
	Kind.WATER: [Color("0b4466"), Color("2f9fc0"), Color("f2feff")],
	Kind.DUST: [Color("4a3524"), Color("a8825a"), Color("f7dfb4")],
	Kind.ENERGY: [Color("321470"), Color("36a8ff"), Color("f0ffff")],
	Kind.VENOM: [Color("1d3f08"), Color("86c41e"), Color("f4ffb0")],
	Kind.INK: [Color("040108"), Color("220838"), Color("9c52d6")],
}
const THEMES := {&"magnatoll": Kind.WATER, &"drowned_king": Kind.WATER, &"kraken": Kind.WATER, &"arachne": Kind.DUST,
		&"land_cruiser": Kind.DUST, &"hive_mind": Kind.ENERGY, &"harvester": Kind.ENERGY, &"overseer": Kind.ENERGY,
		&"queen": Kind.VENOM, &"octopus": Kind.INK}
const PUFF := 64
## Da dove arriva la luce, sullo schermo.
const LIGHT := Vector2(-0.55, -0.83)

static var _puffs: Dictionary[int, ImageTexture] = {}
static var _ridges: Dictionary[int, ImageTexture] = {}
static var _glow: ImageTexture


static func theme_of(type: StringName) -> Kind:
	return THEMES.get(type, Kind.FIRE)


## Il colore chiaro di una materia, per bagliori e scintille.
static func tint(kind: Kind) -> Color:
	return (RAMPS[kind][1] as Color).lerp(RAMPS[kind][2], 0.45)


## Prepara tutto ciò che serve a un boss: da chiamare a schermo nero.
static func prepare(type: StringName) -> void:
	var kind := theme_of(type)
	puff(kind)
	ridge(kind)
	puff(Kind.FIRE)
	puff(Kind.DUST)
	puff(Kind.WATER)
	glow()


## Macchia di luce morbida, bianca: si tinge con il colore del vertice.
static func glow() -> ImageTexture:
	if _glow == null:
		var data := PackedByteArray()
		data.resize(64 * 64 * 4)
		for y in 64:
			for x in 64:
				var r := Vector2(x - 31.5, y - 31.5).length() / 31.5
				var a := clampf(1.0 - r, 0.0, 1.0)
				_put(data, (y * 64 + x) * 4, Color(1.0, 1.0, 1.0, a * a))
		_glow = ImageTexture.create_from_image(Image.create_from_data(64, 64, false, Image.FORMAT_RGBA8, data))
	return _glow


## Due sbuffi tondi affiancati (128×64): una palla bozzuta con la sua ombra propria e il colpo di luce.
static func puff(kind: Kind) -> ImageTexture:
	if not _puffs.has(kind):
		var ramp: Array = RAMPS[kind]
		var data := PackedByteArray()
		data.resize(PUFF * 2 * PUFF * 4)
		var light := Vector3(LIGHT.x, LIGHT.y, 0.62).normalized()
		for v in 2:
			for y in PUFF:
				for x in PUFF:
					var p := Vector2(x + 0.5, y + 0.5) / PUFF * 2.0 - Vector2.ONE
					var n := _fbm(x / 11.0 + v * 17.0, y / 11.0, 1000)
					var m := _fbm(x / 9.0 + 41.0 + v * 7.0, y / 9.0 + 13.0, 1000)
					var r := p.length() + (n - 0.5) * 0.55
					var a := clampf((0.96 - r) / 0.2, 0.0, 1.0)
					if a <= 0.0:
						continue
					var z := sqrt(maxf(0.0, 1.0 - minf(1.0, p.length_squared())))
					var normal := Vector3(p.x + (n - 0.5) * 1.3, p.y + (m - 0.5) * 1.3, z).normalized()
					var d := clampf(normal.dot(light) * 0.62 + 0.46, 0.0, 1.0)
					var c := _ramp(ramp, d)
					var spark := pow(clampf(normal.dot((light + Vector3(0, 0, 1)).normalized()), 0.0, 1.0), 18.0)
					c = c.lerp(ramp[2], spark * (0.75 if kind != Kind.DUST else 0.25))
					c.a = a * (0.96 if kind != Kind.DUST else 0.88)
					_put(data, (y * PUFF * 2 + x + v * PUFF) * 4, c)
		var img := Image.create_from_data(PUFF * 2, PUFF, false, Image.FORMAT_RGBA8, data)
		_puffs[kind] = ImageTexture.create_from_image(img)
	return _puffs[kind]


## La sezione di un fronte che avanza (128×64, si ripete di lato): v=0 il labbro davanti, poi la cresta piena, poi la coda che sfuma.
static func ridge(kind: Kind) -> ImageTexture:
	if not _ridges.has(kind):
		var ramp: Array = RAMPS[kind]
		var data := PackedByteArray()
		data.resize(128 * 64 * 4)
		for y in 64:
			var v := (y + 0.5) / 64.0
			for x in 128:
				var n := _fbm(x / 12.8, y / 9.0, 10)
				var streak := _fbm(x / 8.0 + 31.0, y / 22.0, 16)
				var vv := clampf(v + (n - 0.5) * 0.22, 0.0, 1.0)
				# altezza della sezione: sale di colpo, scende piano
				var h := smoothstep(0.02, 0.24, vv) * (1.0 - smoothstep(0.24, 0.95, vv))
				var slope := 1.0 if vv < 0.24 else 0.0
				var c := _ramp(ramp, clampf(h * 0.68 + slope * 0.2 + (n - 0.5) * 0.9, 0.0, 1.0))
				var foam := smoothstep(0.56, 0.74, streak) * (1.0 - smoothstep(0.35, 0.8, vv))
				c = c.lerp(ramp[2], foam)
				c = c.lerp(ramp[2], (1.0 - smoothstep(0.0, 0.07, absf(vv - 0.14))) * 0.85)
				c.a = smoothstep(0.0, 0.09, vv) * (1.0 - smoothstep(0.42, 1.0, vv)) * clampf(0.72 + (n - 0.5) * 0.9 + foam * 0.4, 0.0, 1.0)
				_put(data, (y * 128 + x) * 4, c)
		_ridges[kind] = ImageTexture.create_from_image(Image.create_from_data(128, 64, false, Image.FORMAT_RGBA8, data))
	return _ridges[kind]


static func _ramp(ramp: Array, d: float) -> Color:
	var mid: Color = ramp[1]
	return (ramp[0] as Color).lerp(mid, d * 2.0) if d < 0.5 else mid.lerp(ramp[2], (d - 0.5) * 2.0)


static func _put(data: PackedByteArray, i: int, c: Color) -> void:
	data[i] = int(clampf(c.r, 0.0, 1.0) * 255.0)
	data[i + 1] = int(clampf(c.g, 0.0, 1.0) * 255.0)
	data[i + 2] = int(clampf(c.b, 0.0, 1.0) * 255.0)
	data[i + 3] = int(clampf(c.a, 0.0, 1.0) * 255.0)


## Numero fisso fra 0 e 1 per un punto della griglia.
static func hash01(x: int, y: int) -> float:
	var h := (x * 374761393 + y * 668265263) & 0x7fffffff
	h = ((h ^ (h >> 13)) * 1274126177) & 0x7fffffff
	return float(h ^ (h >> 16)) / float(0x7fffffff) if h != 0 else 0.0


static func _value(x: float, y: float, period: int) -> float:
	var ix := floori(x)
	var iy := floori(y)
	var fx := x - ix
	var fy := y - iy
	fx = fx * fx * (3.0 - 2.0 * fx)
	fy = fy * fy * (3.0 - 2.0 * fy)
	var a := posmod(ix, period)
	var b := posmod(ix + 1, period)
	return lerpf(lerpf(hash01(a, iy), hash01(b, iy), fx), lerpf(hash01(a, iy + 1), hash01(b, iy + 1), fx), fy)


## Rumore a due ottave; `period` è dopo quante caselle si ripete in orizzontale.
static func _fbm(x: float, y: float, period: int) -> float:
	return _value(x, y, period) * 0.66 + _value(x * 2.0, y * 2.0, period * 2) * 0.34
