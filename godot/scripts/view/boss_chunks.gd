class_name BossChunks
extends Node2D
## Lamiere e carne che si staccano da un boss: schegge irregolari ritagliate dalla sua stessa immagine (o dai suoi rottami),
## con spessore, ombra e il bordo ancora rovente. Girano su se stesse, saltano verso chi guarda e poi cadono. Nessuna collisione.

const MAX_CHUNKS := 56
const CORNERS := 7


class Chunk extends RefCounted:
	var texture: Texture2D
	## Contorno in unità logiche attorno al centro, e il posto di ogni punto nell'immagine.
	var shape := PackedVector2Array()
	var uv := PackedVector2Array()
	var at := Vector2.ZERO
	var velocity := Vector2.ZERO
	var height := 0.0
	var lift := 0.0
	var turn := 0.0
	var spin := 0.0
	var flip := 0.0
	var flip_speed := 0.0
	var t := 0.0
	var life := 1.6
	var smoke := -1.0


var _chunks: Array[Chunk] = []
## Fette, facce e orli di tutte le schegge ritagliate dalla stessa immagine: un disegno solo invece di una quindicina a scheggia.
var _batch := BossBatch.new()


func clear() -> void:
	_chunks.clear()
	queue_redraw()


## Stacca `n` schegge da un boss fermo in `centre`. `reach` è quanto è larga la zona da cui partono (0..1), `force` la spinta.
func burst(b: Boss, centre: Vector2, n: int, force := 1.0, reach := 0.65, big := 1.0) -> void:
	var look := b.look if b.look != &"" else b.type
	var e := SpriteLibrary.get_entry(look)
	var sheet := SpriteLibrary.sheet(e, "debris")
	var parts: Array = e.info.get("debris", {}).get("parts", [])
	var unit := float(e.info.get("debris", {}).get("scale", e.info.get("scale", 3.0))) if sheet != null else 1.0 / e.scale
	var texture := sheet if sheet != null else e.texture
	var size := texture.get_size()
	var frame := Vector2(e.texture.get_width() / float(e.frames), e.texture.get_height())
	for i in n:
		if _chunks.size() >= MAX_CHUNKS:
			_chunks.pop_front()
		var c := Chunk.new()
		c.texture = texture
		var from := Vector2.from_angle(randf() * TAU) * sqrt(randf())
		from *= Vector2(b.half_w, b.half_h) * reach
		var radius := randf_range(9.0, 19.0) * big * clampf(b.half_w / 70.0, 0.75, 1.25)
		# il punto dell'immagine da cui si ritaglia
		var pick: Vector2
		if sheet != null and not parts.is_empty():
			var r: Array = parts[randi() % parts.size()].rect
			pick = Vector2(r[0], r[1]) + Vector2(r[2], r[3]) * Vector2(randf_range(0.3, 0.7), randf_range(0.3, 0.7))
		else:
			var local := (from / e.scale).clamp(-frame * 0.36, frame * 0.36)
			pick = Vector2(frame.x * e.level, 0.0) + frame / 2.0 + local
		for k in CORNERS:
			var a := TAU * (k + randf_range(-0.3, 0.3)) / CORNERS
			var p := Vector2.from_angle(a) * radius * (randf_range(0.35, 0.6) if k % 3 == 1 else randf_range(0.8, 1.25))
			c.shape.append(p)
			c.uv.append((pick + p * unit) / size)
		c.at = centre + from
		var out := (from + Vector2.from_angle(randf() * TAU) * 14.0).normalized()
		c.velocity = out * randf_range(80.0, 210.0) * force + Vector2(0.0, -20.0)
		c.lift = randf_range(30.0, 130.0) * force
		c.turn = randf() * TAU
		c.spin = randf_range(2.0, 7.0) * (1.0 if randf() < 0.5 else -1.0)
		c.flip = randf() * TAU
		c.flip_speed = randf_range(4.0, 10.0)
		c.life = randf_range(1.1, 2.0)
		if i % 4 == 0:
			c.smoke = 0.0
		_chunks.append(c)
	queue_redraw()


func update(delta: float) -> void:
	if _chunks.is_empty():
		return
	for i in range(_chunks.size() - 1, -1, -1):
		var c := _chunks[i]
		c.t += delta
		if c.t >= c.life:
			_chunks.remove_at(i)
			continue
		c.velocity *= 1.0 - 0.7 * delta
		c.velocity.y += 75.0 * delta
		c.at += c.velocity * delta
		c.lift -= 170.0 * delta
		c.height += c.lift * delta
		c.turn += c.spin * delta
		c.flip += c.flip_speed * delta
		if c.smoke >= 0.0:
			c.smoke -= delta
			if c.smoke < 0.0 and c.t < c.life * 0.7:
				c.smoke = 0.09
				Vfx.play(&"smoke_puff", c.at, 0.55)
	queue_redraw()


func _draw() -> void:
	var sheet: Texture2D
	for c in _chunks:
		if c.texture != sheet:
			_batch.flush(self, sheet)
			sheet = c.texture
		var turning := cos(c.flip)
		var squash := signf(turning) * maxf(0.22, absf(turning)) if turning != 0.0 else 0.22
		var near := clampf(1.0 + c.height / 130.0, 0.45, 1.7)
		var fade := clampf((c.life - c.t) * 3.5, 0.0, 1.0)
		var form := Transform2D(c.turn, c.at)
		var points := PackedVector2Array()
		var shade := PackedVector2Array()
		var edge := PackedVector2Array()
		var drop := Vector2(6.0, 10.0) + Vector2(0.08, 0.14) * maxf(0.0, c.height)
		for p in c.shape:
			var q := form * (p * Vector2(squash, 1.0) * near)
			points.append(q)
			shade.append(q + drop)
			edge.append(q)
		_fan(shade, c.uv, Color(0.0, 0.0, 0.02, 0.32 * fade))
		for layer in [3.0, 2.0, 1.0]:      # lo spessore: fette scure una sopra l'altra
			var slab := PackedVector2Array()
			for q in edge:
				slab.append(q + Vector2(1.5, 2.3) * near * layer)
			_fan(slab, c.uv, Color(0.2 - 0.04 * layer, 0.12 - 0.022 * layer, 0.09 - 0.016 * layer, fade))
		# la faccia prende luce mentre si gira: chiara di taglio verso l'alto, scura di spalle
		var lit := 1.05 + 0.55 * maxf(0.0, turning) + 0.15 * sin(c.flip * 2.0)
		var far := clampf(0.55 + 0.45 * near, 0.5, 1.0)
		_fan(points, c.uv, Color(lit * far, lit * far * 0.96, lit * far * 0.93, fade), 0.75)
		_bevel(c, points, fade)
		var heat := clampf(1.3 - c.t * 1.3, 0.0, 1.0)
		if heat > 0.0:      # il bordo strappato è ancora rovente
			for k in points.size():
				_lip(c, points, k, 0.24, Color(2.6, 1.0, 0.25, heat * fade))
	_batch.flush(self, sheet)


## Il metallo prende luce sugli orli rivolti verso l'alto a sinistra.
func _bevel(c: Chunk, points: PackedVector2Array, fade: float) -> void:
	for k in points.size():
		var out := (points[k].lerp(points[(k + 1) % points.size()], 0.5) - c.at).normalized()
		var facing := out.dot(BossArt.LIGHT)
		if facing > 0.15:
			_lip(c, points, k, 0.17, Color(3.0, 2.9, 2.6, facing * fade))


## Una striscia lungo il lato `k`, ritagliata dalla stessa immagine: dove questa è vuota non si disegna niente.
func _lip(c: Chunk, points: PackedVector2Array, k: int, deep: float, color: Color) -> void:
	var next := (k + 1) % points.size()
	var middle := Vector2.ZERO
	for uv in c.uv:
		middle += uv / c.uv.size()
	var inner := Color(color.r, color.g, color.b, 0.0)
	_batch.quad(points[k], points[next], points[next].lerp(c.at, deep), points[k].lerp(c.at, deep),
			c.uv[k], c.uv[next], c.uv[next].lerp(middle, deep), c.uv[k].lerp(middle, deep), color, color, inner, inner)


## Un ventaglio di triangoli dal centro: il contorno è a stella, quindi non si accavallano.
## Con `bulge` la faccia è bombata: chiara verso la luce, scura dall'altra parte.
func _fan(shape: PackedVector2Array, uv: PackedVector2Array, color: Color, bulge := 0.0) -> void:
	var points := shape.duplicate()
	var uvs := uv.duplicate()
	var centre := Vector2.ZERO
	var middle := Vector2.ZERO
	for i in shape.size():
		centre += shape[i]
		middle += uv[i]
	points.append(centre / shape.size())
	uvs.append(middle / uv.size())
	var indices := PackedInt32Array()
	var n := shape.size()
	for i in n:
		indices.append_array([i, (i + 1) % n, n])
	var colors := PackedColorArray()
	colors.resize(n + 1)
	colors.fill(color)
	if bulge > 0.0:
		var middle_point := points[n]
		for i in n:
			var k := 1.0 + bulge * (points[i] - middle_point).normalized().dot(BossArt.LIGHT) - 0.18 * bulge
			colors[i] = Color(color.r * k, color.g * k, color.b * k, color.a)
		colors[n] = Color(color.r * 1.2, color.g * 1.2, color.b * 1.2, color.a)
	_batch.mesh(points, uvs, colors, indices)
