class_name Shapes
extends RefCounted
## Tante forme piane (dischi, archi, linee, poligoni) in un disegno solo. Ogni `draw_arc` o `draw_circle` è un disegno a parte per la
## scheda grafica: un pulsante con le tacche ne faceva una trentina, metà di tutto quello che si disegna in volo.
## Si riempie dentro `_draw` e si chiude con `flush`. I conti li fa GDScript: va bene per ciò che si ridisegna solo quando cambia.

## Quanto sfuma il bordo, come nelle forme lisce del motore.
const SOFT := 1.25

var _points := PackedVector2Array()
var _colors := PackedColorArray()
var _indices := PackedInt32Array()


func disc(at: Vector2, r: float, color: Color, steps := 32) -> void:
	var first := _points.size()
	_add(at, color)
	for i in steps:
		var d := Vector2.from_angle(TAU * i / steps)
		_add(at + d * r, color)
		_add(at + d * (r + SOFT), Color(color, 0.0))
	for i in steps:
		var a := first + 1 + i * 2
		var b := first + 1 + (i + 1) % steps * 2
		_indices.append_array([first, a, b, a, a + 1, b, b, a + 1, b + 1])


func arc(at: Vector2, r: float, from: float, to: float, steps: int, color: Color, width: float) -> void:
	# scritta per esteso, senza passare da `strip`: è la forma più usata in volo e così costa un terzo in meno
	var first := _points.size()
	var inner := r - width / 2.0
	var outer := r + width / 2.0
	var clear := Color(color, 0.0)
	var d := Vector2.from_angle(from)
	var turn := Transform2D((to - from) / steps, Vector2.ZERO)
	for i in steps + 1:
		_points.append_array([at + d * (outer + SOFT), at + d * outer, at + d * inner, at + d * (inner - SOFT)])
		_colors.append_array([clear, color, color, clear])
		if i < steps:
			var a := first + i * 4
			_indices.append_array([a, a + 1, a + 4, a + 4, a + 1, a + 5, a + 1, a + 2, a + 5, a + 5, a + 2, a + 6,
					a + 2, a + 3, a + 6, a + 6, a + 3, a + 7])
		d = turn * d


## Una linea spezzata di larghezza `width`, coi bordi sfumati.
func strip(line: PackedVector2Array, color: Color, width: float) -> void:
	var first := _points.size()
	var last := line.size() - 1
	var clear := Color(color, 0.0)
	for i in last + 1:
		var along := (line[mini(i + 1, last)] - line[maxi(i - 1, 0)]).normalized()
		if i == 0 and line[0].is_equal_approx(line[last]):      # un giro intero: i due capi si uniscono
			along = (line[1] - line[last - 1]).normalized()
		elif i == last and line[0].is_equal_approx(line[last]):
			along = (line[1] - line[last - 1]).normalized()
		var side := along.orthogonal()
		_add(line[i] + side * (width / 2.0 + SOFT), clear)
		_add(line[i] + side * width / 2.0, color)
		_add(line[i] - side * width / 2.0, color)
		_add(line[i] - side * (width / 2.0 + SOFT), clear)
	for i in last:
		for k in 3:
			var a := first + i * 4 + k
			_indices.append_array([a, a + 1, a + 4, a + 4, a + 1, a + 5])


## Un poligono convesso.
func polygon(corners: PackedVector2Array, color: Color) -> void:
	var first := _points.size()
	for p in corners:
		_add(p, color)
	for i in range(1, corners.size() - 1):
		_indices.append_array([first, first + i, first + i + 1])


func rect(r: Rect2, color: Color) -> void:
	polygon([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)], color)


## Solo il bordo di un rettangolo, a cavallo dei suoi lati.
func frame(r: Rect2, color: Color, width: float) -> void:
	var out := r.grow(width / 2.0)
	rect(Rect2(out.position, Vector2(out.size.x, width)), color)
	rect(Rect2(out.position.x, out.end.y - width, out.size.x, width), color)
	rect(Rect2(out.position.x, out.position.y + width, width, out.size.y - width * 2.0), color)
	rect(Rect2(out.end.x - width, out.position.y + width, width, out.size.y - width * 2.0), color)


## Le disegna tutte su `on`, nell'ordine in cui sono arrivate, e riparte da capo.
func flush(on: CanvasItem) -> void:
	if not _indices.is_empty():
		RenderingServer.canvas_item_add_triangle_array(on.get_canvas_item(), _indices, _points, _colors)
	_points.clear()
	_colors.clear()
	_indices.clear()


func _add(at: Vector2, color: Color) -> void:
	_points.append(at)
	_colors.append(color)
