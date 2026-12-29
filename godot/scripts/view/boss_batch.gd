class_name BossBatch
extends RefCounted
## Tanti quadrilateri con la stessa immagine in una sola chiamata di disegno.

var points := PackedVector2Array()
var colors := PackedColorArray()
var uvs := PackedVector2Array()
var indices := PackedInt32Array()


## Quattro angoli in giro, con il loro posto nell'immagine e il loro colore.
func quad(a: Vector2, b: Vector2, c: Vector2, d: Vector2, ua: Vector2, ub: Vector2, uc: Vector2, ud: Vector2,
		ca: Color, cb: Color, cc: Color, cd: Color) -> void:
	var n := points.size()
	points.append_array([a, b, c, d])
	uvs.append_array([ua, ub, uc, ud])
	colors.append_array([ca, cb, cc, cd])
	indices.append_array([n, n + 1, n + 2, n, n + 2, n + 3])


## Una forma qualsiasi già tagliata in triangoli; `triangles` conta dal primo dei suoi punti.
func mesh(shape: PackedVector2Array, places: PackedVector2Array, tints: PackedColorArray, triangles: PackedInt32Array) -> void:
	var n := points.size()
	points.append_array(shape)
	uvs.append_array(places)
	colors.append_array(tints)
	for i in triangles:
		indices.append(n + i)


## Un'immagine dritta centrata in `at`. `region` è la parte usata, da 0 a 1.
func stamp(at: Vector2, half: Vector2, color: Color, region := Rect2(0.0, 0.0, 1.0, 1.0)) -> void:
	quad(at - half, at + Vector2(half.x, -half.y), at + half, at + Vector2(-half.x, half.y),
			region.position, Vector2(region.end.x, region.position.y), region.end, Vector2(region.position.x, region.end.y),
			color, color, color, color)


## Uno dei due sbuffi di `BossArt.puff`, specchiato o no.
func puff(at: Vector2, radius: float, color: Color, variant: int) -> void:
	var u := 0.5 * (variant & 1)
	var region := Rect2(u + 0.5, 0.0, -0.5, 1.0) if variant & 2 else Rect2(u, 0.0, 0.5, 1.0)
	stamp(at, Vector2(radius, radius), color, region)


## Disegna su `item` e si svuota.
func flush(item: CanvasItem, texture: Texture2D) -> void:
	if indices.is_empty():
		return
	RenderingServer.canvas_item_add_triangle_array(item.get_canvas_item(), indices, points, colors, uvs,
			PackedInt32Array(), PackedFloat32Array(), texture.get_rid())
	points.clear()
	colors.clear()
	uvs.clear()
	indices.clear()
