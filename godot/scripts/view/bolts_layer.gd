class_name BoltsLayer
extends Node2D
## Fulmini: la bobina TESLA che salta da un nemico all'altro e le saette del cielo della mossa `storm`. Un tracciato spezzato che si rifà
## ogni pochi centesimi di secondo, con un alone blu sotto (si legge anche di giorno), il bagliore che si somma e il filo bianco al centro.

const JITTER_EVERY := 0.045
const UNDER := Color(0.05, 0.16, 0.55, 0.55)
const GLOW := Color(0.25, 0.62, 1.0, 0.75)
const HOT := Color(0.93, 0.98, 1.0)


class Bolt:
	var path: PackedVector2Array
	var age := 0.0
	var life := 0.2
	var width := 1.0
	var sky := false
	var lines: Array[PackedVector2Array] = []
	var next := 0.0


var _bolts: Array[Bolt] = []
var _over: Node2D
var _spot: GradientTexture2D
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_over = Node2D.new()
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_over.material = add
	_over.draw.connect(_draw_glow)
	add_child(_over)
	_spot = Fx.spot()


## `path`: l'origine e poi i punti toccati. `sky`: viene dal cielo, più grossa e ramificata.
func strike(path: PackedVector2Array, sky := false) -> void:
	var b := Bolt.new()
	b.path = path
	b.sky = sky
	b.life = 0.30 if sky else 0.20
	b.width = 1.7 if sky else 1.0
	_jitter(b)
	_bolts.append(b)
	if _bolts.size() > 14:
		_bolts.pop_front()


func clear() -> void:
	_bolts.clear()
	queue_redraw()
	_over.queue_redraw()


func update(delta: float) -> void:
	if _bolts.is_empty():
		return
	for i in range(_bolts.size() - 1, -1, -1):
		var b := _bolts[i]
		b.age += delta
		b.next -= delta
		if b.age >= b.life:
			_bolts.remove_at(i)
		elif b.next <= 0.0:
			_jitter(b)
	queue_redraw()
	_over.queue_redraw()


func _jitter(b: Bolt) -> void:
	b.next = JITTER_EVERY
	b.lines.clear()
	var main := PackedVector2Array()
	for i in b.path.size() - 1:
		var piece := _break(b.path[i], b.path[i + 1], 0.16 if b.sky else 0.2)
		if i > 0:
			piece.remove_at(0)
		main.append_array(piece)
	b.lines.append(main)
	if Vfx.quality == Vfx.Quality.LOW:
		return
	# Rami corti che partono dal tronco e si perdono.
	for k in (3 if b.sky else 2):
		var at := main[_rng.randi_range(0, main.size() - 2)]
		var along := (b.path[-1] - b.path[0]).normalized().rotated(_rng.randf_range(0.5, 1.4) * (1.0 if _rng.randf() < 0.5 else -1.0))
		b.lines.append(_break(at, at + along * _rng.randf_range(14.0, 46.0 if b.sky else 30.0), 0.26))


## Spezza un tratto a metà, e le metà a metà, spostando ogni punto di fianco.
func _break(a: Vector2, b: Vector2, rough: float) -> PackedVector2Array:
	var out := PackedVector2Array([a, b])
	var shift := a.distance_to(b) * rough
	while out.size() < 17 and shift > 1.2:
		var next := PackedVector2Array()
		for i in out.size() - 1:
			var side := (out[i + 1] - out[i]).orthogonal().normalized()
			next.append(out[i])
			next.append((out[i] + out[i + 1]) / 2.0 + side * _rng.randf_range(-shift, shift) * 0.5)
		next.append(out[-1])
		out = next
		shift *= 0.55
	return out


func _strength(b: Bolt) -> float:
	var k := 1.0 - b.age / b.life
	return clampf(k * 2.2, 0.0, 1.0) * (0.7 if Settings.reduced_flashes else 1.0)


func _draw() -> void:
	for b in _bolts:
		var s := _strength(b)
		for i in b.lines.size():
			draw_polyline(b.lines[i], Color(UNDER, UNDER.a * s), (7.0 if i == 0 else 3.5) * b.width, true)


func _draw_glow() -> void:
	for b in _bolts:
		var s := _strength(b)
		for i in b.lines.size():
			var w := (1.0 if i == 0 else 0.5) * b.width
			_over.draw_polyline(b.lines[i], Color(GLOW, GLOW.a * s), 4.2 * w, true)
			_over.draw_polyline(b.lines[i], Color(HOT, s), 1.5 * w, true)
		for k in range(1, b.path.size()):
			var r := (16.0 if b.sky else 12.0) * b.width * (0.8 + 0.2 * sin(b.age * 90.0 + k))
			_over.draw_texture_rect(_spot, Rect2(b.path[k] - Vector2(r, r), Vector2(r, r) * 2.0), false, Color(0.55, 0.82, 1.0, s))
