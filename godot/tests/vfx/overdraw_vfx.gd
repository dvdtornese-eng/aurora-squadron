extends Node
## Misura il sovradisegno degli effetti, indipendente dal dispositivo: ogni campo viene ridisegnato con una copia del
## suo shader che conta i pixel coperti (rosso) e quelli che l'originale lascerebbe invariati (verde).
##   xvfb-run -a godot --path . --resolution 270x480 res://tests/vfx/overdraw_vfx.tscn
## Stampa, per effetto e qualità, l'area disegnata in "schermi × secondo" e la quota invisibile.

const STEP: float = 1.0 / 60.0
const EFFECTS: Array[StringName] = [&"explosion_fighter", &"explosion_bomber", &"explosion_boss", &"boss_death", &"explosion_bomb", &"explosion_ship", &"explosion_ground", &"splash_large", &"smoke_heavy"]
const NAMES: Array[String] = ["flipbook", "scintille", "detriti", "lampi", "anelli", "segni"]

var _world := Node2D.new()
var _plane := Node2D.new()
var _shaders: Dictionary[Shader, Shader] = {}


func _ready() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	RenderingServer.set_default_clear_color(Color.BLACK)
	_world.scale = Vector2(3, 3)
	add_child(_world)
	_world.add_child(_plane)
	Vfx.set_process(false)
	for q: int in 3:
		Vfx.set_quality(q as Vfx.Quality)
		for id: StringName in EFFECTS:
			await _measure(id)
	get_tree().quit()


func _counting(s: Shader) -> Shader:
	if not _shaders.has(s):
		# set_code non risolve gli #include: la base comune va incollata.
		var code: String = s.code.replace("#include \"field.gdshaderinc\"", (load("res://shaders/vfx/field.gdshaderinc") as ShaderInclude).code)
		var seen: String = "max(max(COLOR.r, COLOR.g), max(COLOR.b, COLOR.a))"
		if code.contains("blend_add"):
			seen = "max(max(COLOR.r, COLOR.g), COLOR.b) * COLOR.a"
		elif code.contains("blend_mix"):
			seen = "COLOR.a"
		code = code.replace("blend_premul_alpha", "blend_add").replace("blend_mix", "blend_add")
		var end: int = code.rfind("}")
		code = code.substr(0, end) + "\tCOLOR = vec4(1.0 / 255.0, %s < 1.0 / 255.0 ? 1.0 / 255.0 : 0.0, 0.0, 1.0);\n}\n" % seen
		_shaders[s] = Shader.new()
		_shaders[s].code = code
	return _shaders[s]


func _measure(id: StringName) -> void:
	Vfx.bind(_world, _world, null, 1.0)
	Vfx._screen.visible = false
	Vfx._rng.seed = 7
	var stages: Array[VfxStage] = [Vfx._ground, Vfx._air]
	for s: VfxStage in stages:
		for f: VfxField in s.fields.values():
			(f.material as ShaderMaterial).shader = _counting((f.material as ShaderMaterial).shader)
	Vfx.tracers.visible = false
	_plane.position = Vector2(180, 320)
	var looping: bool = id == &"smoke_heavy"
	if looping:
		Vfx.attach(id, _plane)
	else:
		Vfx.play(id, _plane.global_position)
	var area := PackedFloat64Array()
	area.resize(6)
	var blank: float = 0.0
	var warp: float = 0.0
	var peak: float = 0.0
	var frame: int = 0
	var last: int = 0
	var length: int = 180 if looping else 360
	while frame < length:
		var every: int = 2 if frame < 24 else 8
		for i: int in every:
			if looping:
				_plane.position.y -= 1.0
			Vfx._process(STEP)
		frame += every
		var dt: float = (frame - last) * STEP
		last = frame
		var now_area: float = 0.0
		for s: VfxStage in stages:
			var shown: Array[bool] = []
			for f: VfxField in s.fields.values():
				shown.append(f.visible)
				f.visible = false
			var other: VfxStage = stages[1] if s == stages[0] else stages[0]
			var other_shown: Array[bool] = []
			for f: VfxField in other.fields.values():
				other_shown.append(f.visible)
				f.visible = false
			var i: int = 0
			for key: VfxLayer.Field in s.fields:
				if shown[i]:
					s.fields[key].visible = true
					await RenderingServer.frame_post_draw
					var img: Image = get_viewport().get_texture().get_image()
					img.convert(Image.FORMAT_RGB8)
					var data: PackedByteArray = img.get_data()
					var r: int = 0
					var g: int = 0
					for p: int in range(0, data.size(), 3):
						r += data[p]
						g += data[p + 1]
					var screens: float = float(r) / (img.get_width() * img.get_height())
					area[int(key)] += screens * dt
					blank += float(g) / (img.get_width() * img.get_height()) * dt
					now_area += screens
					s.fields[key].visible = false
				i += 1
			i = 0
			for f: VfxField in s.fields.values():
				f.visible = shown[i]
				i += 1
			i = 0
			for f: VfxField in other.fields.values():
				f.visible = other_shown[i]
				i += 1
		peak = maxf(peak, now_area)
		var rect: ColorRect = Vfx._screen._warp
		if rect.visible:
			var view := Rect2(Vector2.ZERO, rect.get_viewport_rect().size)
			warp += view.intersection(rect.get_global_rect()).get_area() / view.get_area() * dt
	var total: float = 0.0
	var parts := PackedStringArray()
	for i: int in 6:
		total += area[i]
		if area[i] > 0.0005:
			parts.append("%s %.3f" % [NAMES[i], area[i]])
	print("%-6s %-18s totale %.3f  picco %.2f  invisibile %2.0f%%  onda %.3f  | %s" % [Vfx.Quality.keys()[Vfx.quality], id, total, peak, 100.0 * blank / maxf(total, 0.0001), warp, ", ".join(parts)])
	Vfx.unbind()
	await get_tree().process_frame
