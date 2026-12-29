class_name TentacleSkin
extends RefCounted
## Disegna un tentacolo lungo una spina: un tubo con la luce del gioco (in alto a sinistra) calcolata punto per punto, così ha
## volume in qualunque direzione si pieghi, con la sua pelle, le ventose e l'ombra. La base sfuma nell'acqua da cui esce.
## Lo usano i tentacoli in volo (`TentacleView`) e le braccia del Kraken (`RigBossView`).

const LIGHT := Vector3(-0.46, -0.56, 0.69)
## Punti di ogni sezione, da un fianco all'altro; l'ultimo giro per parte è trasparente e ammorbidisce il contorno.
const ACROSS: Array[float] = [-1.12, -0.96, -0.72, -0.36, 0.0, 0.36, 0.72, 0.96, 1.12]
const SHADE := Color(0.34, 0.30, 0.52)
const WATER := Color(0.16, 0.42, 0.52)
## Quante volte si ripete la pelle su un'unità di lunghezza.
const GRAIN := 1.0 / 64.0


## `widths` sono le mezze larghezze, punto per punto. `side` (-1 o 1) è il fianco delle ventose; `wet` quanta parte della base è
## sott'acqua, da 0 a 1; `shadow` lo sposta e lo scurisce al suo posto.
static func draw(on: CanvasItem, spine: PackedVector2Array, widths: PackedFloat32Array, skin: Texture2D, sucker: Texture2D,
		side: float, wet := 0.2, tint := Color.WHITE, shadow := Vector2.ZERO) -> void:
	var n := spine.size()
	if n < 3:
		return
	var cols := ACROSS.size()
	var points := PackedVector2Array()
	var colors := PackedColorArray()
	var uvs := PackedVector2Array()
	points.resize(n * cols)
	colors.resize(n * cols)
	uvs.resize(n * cols)
	var half := LIGHT + Vector3(0.0, 0.0, 1.0)
	half = half.normalized()
	var run := 0.0
	var normals := PackedVector2Array()
	normals.resize(n)
	for i in n:
		var ahead := spine[mini(i + 1, n - 1)] - spine[maxi(i - 1, 0)]
		var across := ahead.orthogonal().normalized()
		normals[i] = across
		if i > 0:
			run += spine[i].distance_to(spine[i - 1])
		var along := i / float(n - 1)
		var under := 1.0 - smoothstep(0.0, maxf(wet, 0.001), along) if wet > 0.0 else 0.0
		var w := widths[i]
		for c in cols:
			var u := ACROSS[c]
			var k := i * cols + c
			points[k] = spine[i] + across * w * u + shadow
			uvs[k] = Vector2(run * GRAIN, 0.5 + clampf(u, -1.0, 1.0) * 0.48)
			var edge := 0.0 if absf(u) > 1.0 else 1.0
			if shadow != Vector2.ZERO:
				colors[k] = Color(0.0, 0.05, 0.12, 0.34 * edge * (1.0 - under))
				continue
			var cu := clampf(u, -1.0, 1.0)
			var normal := Vector3(across.x * cu, across.y * cu, sqrt(maxf(0.0, 1.0 - cu * cu)))
			var lit := maxf(0.0, normal.dot(LIGHT))
			var shine := pow(maxf(0.0, normal.dot(half)), 26.0) * 0.55
			var rim := smoothstep(0.7, 1.0, absf(cu)) * 0.18
			var col := SHADE.lerp(Color(1.28, 1.2, 1.12), lit)
			col = Color(col.r + shine + rim, col.g + shine + rim * 0.6, col.b + shine + rim * 0.8)
			col = col.lerp(WATER, under * 0.85) * tint
			col.a = edge * (1.0 - under * under) * tint.a
			colors[k] = col
	var index := PackedInt32Array()
	index.resize((n - 1) * (cols - 1) * 6)
	var at := 0
	for i in n - 1:
		for c in cols - 1:
			var a := i * cols + c
			var b := a + cols
			for v: int in [a, a + 1, b, a + 1, b + 1, b]:
				index[at] = v
				at += 1
	var rid := on.get_canvas_item()
	var tex := skin.get_rid() if shadow == Vector2.ZERO else RID()
	RenderingServer.canvas_item_add_triangle_array(rid, index, points, colors, uvs if shadow == Vector2.ZERO else PackedVector2Array(),
			PackedInt32Array(), PackedFloat32Array(), tex)
	# la punta è tonda
	var tip := spine[n - 1]
	if shadow != Vector2.ZERO:
		return
	on.draw_circle(tip, widths[n - 1], Color(0.62, 0.2, 0.26) * tint)
	# le ventose lungo il fianco interno, più piccole verso la punta
	var i := 2
	while i < n - 1:
		var along := i / float(n - 1)
		if along > wet:
			var w := widths[i]
			var size := maxf(3.0, w * 0.86)
			var c := spine[i] + normals[i] * side * w * 0.52
			on.draw_texture_rect(sucker, Rect2(c - Vector2.ONE * size * 0.5, Vector2.ONE * size), false, tint)
		i += 1 if widths[i] < 7.0 else 2
