class_name GroundUnder
extends Node2D
## Lo strato sotto i mezzi: ombre (nodi figli), tracce e polvere (disegnate qui, tutte insieme).
## Ce n'è uno solo per livello, creato dal primo mezzo: niente particelle né nodi per traccia.
## Tracce e polvere stanno ferme sul terreno (x, wy) e scorrono con lui.

const NAME := "GroundUnder"
const MAX_TRACKS := 260
const MAX_PUFFS := 70
const TRACK_LIFE := 6.0
const PUFF_LIFE := 1.3
const TRACK_COLOR := Color(0.09, 0.065, 0.04)


class Mark extends RefCounted:
	var at: Vector2    ## x e riga del terreno (wy)
	var born := 0.0
	var angle := 0.0
	var size: Vector2
	var color: Color
	var drift: Vector2


static var _tread: ImageTexture
static var _soft: GradientTexture2D

## Scorrimento del terreno: lo dà la partita; senza partita (banco di prova) quello scritto dai mezzi.
var scroll := 0.0
var _tracks: Array[Mark] = []
var _puffs: Array[Mark] = []
var _clock := 0.0
var _stage := -1
var _dirty := false


static func of(parent: Node) -> GroundUnder:
	var n := parent.get_node_or_null(NAME) as GroundUnder
	if n == null:
		n = GroundUnder.new()
		n.name = NAME
		parent.add_child(n)
		parent.move_child(n, 0)
	return n


## Un pezzo di traccia lungo il verso di marcia `angle`.
func track(at: Vector2, angle: float, size: Vector2) -> void:
	var m := _mark(_tracks, MAX_TRACKS, at)
	m.angle = angle + PI / 2.0
	m.size = size


func puff(at: Vector2, size: float, color: Color) -> void:
	var m := _mark(_puffs, MAX_PUFFS, at + Vector2(randf_range(-2.0, 2.0), randf_range(-2.0, 2.0)))
	m.size = Vector2.ONE * size * randf_range(0.8, 1.25)
	m.color = color
	m.drift = Vector2(randf_range(-3.0, 3.0), randf_range(-3.0, 3.0))


func _mark(list: Array[Mark], most: int, at: Vector2) -> Mark:
	var m: Mark = list.pop_front() if list.size() >= most else Mark.new()
	m.at = Vector2(at.x, K.H - at.y + scroll)
	m.born = _clock
	list.append(m)
	return m


func _process(delta: float) -> void:
	_clock += delta * Vfx.time_scale
	var sim: Sim = Game.sim
	if sim != null:
		# quadro nuovo: il terreno è un altro
		if sim.stage.number != _stage:
			_stage = sim.stage.number
			_tracks.clear()
			_puffs.clear()
		scroll = sim.scroll
	while not _tracks.is_empty() and _clock - _tracks[0].born > TRACK_LIFE:
		_tracks.pop_front()
	while not _puffs.is_empty() and _clock - _puffs[0].born > PUFF_LIFE:
		_puffs.pop_front()
	var busy := not _tracks.is_empty() or not _puffs.is_empty()
	if busy or _dirty:
		queue_redraw()
	_dirty = busy


func _draw() -> void:
	if _tracks.is_empty() and _puffs.is_empty():
		return
	_textures()
	for m in _tracks:
		var age := (_clock - m.born) / TRACK_LIFE
		draw_set_transform(Vector2(m.at.x, K.H - (m.at.y - scroll)), m.angle)
		draw_texture_rect(_tread, Rect2(-m.size / 2.0, m.size), false, Color(TRACK_COLOR, 0.34 * (1.0 - age * age)))
	draw_set_transform(Vector2.ZERO)
	for m in _puffs:
		var age := (_clock - m.born) / PUFF_LIFE
		var size := m.size * (0.55 + 1.25 * sqrt(age))
		var at := Vector2(m.at.x, K.H - (m.at.y - scroll)) + m.drift * age
		var alpha := m.color.a * minf(1.0, age * 7.0) * (1.0 - age) * (1.0 - age * 0.3)
		draw_texture_rect(_soft, Rect2(at - size / 2.0, size), false, Color(m.color, alpha))


static func _textures() -> void:
	if _tread != null:
		return
	# traccia: fondo appena segnato e due maglie più scure, bordi morbidi ai lati
	var img := Image.create_empty(12, 16, false, Image.FORMAT_RGBA8)
	for y in 16:
		var link := 1.0 if y % 8 < 4 else 0.45
		for x in 12:
			var side := clampf(minf(x + 0.5, 11.5 - x) / 2.5, 0.0, 1.0)
			img.set_pixel(x, y, Color(1, 1, 1, link * side))
	_tread = ImageTexture.create_from_image(img)
	_soft = GradientTexture2D.new()
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.7), Color(1, 1, 1, 0)])
	_soft.gradient = g
	_soft.fill = GradientTexture2D.FILL_RADIAL
	_soft.fill_from = Vector2(0.5, 0.5)
	_soft.fill_to = Vector2(1.0, 0.5)
	_soft.width = 48
	_soft.height = 48
