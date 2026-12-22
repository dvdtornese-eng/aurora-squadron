class_name BodyChain
extends Node2D
## Il corpo di un serpente: anelli che ripassano dove è passata la testa. Sta nello stesso strato della testa, sotto di lei.

## Distanza di ogni anello dalla testa e quanto si assottiglia.
const LINKS: Array[Vector2] = [Vector2(19.0, 1.0), Vector2(32.0, 0.88), Vector2(43.0, 0.74)]
const TAIL := Vector2(57.0, 0.85)
const STEP := 2.0

var _sprites: Array[Sprite2D] = []
var _back: PackedFloat32Array = []
## Dove è passata la testa, dal punto più recente: x e posizione lungo il terreno.
var _trail: PackedVector2Array = []


func setup(id: StringName, head: Node2D) -> BodyChain:
	var layer := head.get_parent()
	layer.add_child(self)
	layer.move_child(self, head.get_index())
	_add(StringName(id + "_tail"), TAIL)
	for i in range(LINKS.size() - 1, -1, -1):
		_add(StringName(id + "_body"), LINKS[i])
	return self


func _add(id: StringName, link: Vector2) -> void:
	var s := ActorView.make_sprite(SpriteLibrary.get_entry(id), self)
	s.material = ActorView.surface_material()
	s.scale *= link.y
	_sprites.append(s)
	_back.append(link.x)


## `rise` è quanto è emerso: ogni anello risale un poco dopo quello davanti.
func follow(e: Enemy, rise: float) -> void:
	var here := Vector2(e.x, e.wy)
	if _trail.is_empty():
		# appena arrivato: il corpo è già disteso dietro di lui
		var behind := -Vector2.from_angle(e.dir)
		for i in int((TAIL.x + 20.0) / STEP):
			_trail.append(here + Vector2(behind.x, -behind.y) * i * STEP)
	elif here.distance_to(_trail[0]) >= STEP:
		_trail.insert(0, here)
		_trail.resize(int((TAIL.x + 20.0) / STEP))
	for i in _sprites.size():
		var s := _sprites[i]
		var at := _at(_back[i], here)
		var ahead := _at(_back[i] - 4.0, here)
		s.position = Vector2(at.x, e.y + e.wy - at.y)
		s.rotation = Vector2(ahead.x - at.x, at.y - ahead.y).angle() + PI / 2.0
		s.modulate.a = clampf(rise * 1.6 - _back[i] / TAIL.x * 0.6, 0.12, 1.0)


func _at(far: float, here: Vector2) -> Vector2:
	var k := clampf(far - here.distance_to(_trail[0]), 0.0, INF) / STEP
	var i := mini(int(k), _trail.size() - 2)
	return _trail[i].lerp(_trail[i + 1], minf(k - i, 1.0))


func points() -> Array[Vector2]:
	var out: Array[Vector2] = []
	for s in _sprites:
		out.append(s.position)
	return out
