class_name WrecksLayer
extends Node2D
## Relitti dei mezzi distrutti: restano sul terreno e scorrono con lui; le navi affondano.

const MAX := 24


class Wreck extends RefCounted:
	var node: Sprite2D
	var wy: float
	var sinking := false
	var t := 0.0


var _wrecks: Array[Wreck] = []


func add(e: Enemy) -> void:
	var id: StringName = GroundView.WRECK.get(e.id, &"")
	if id == &"":
		return
	var w := Wreck.new()
	w.node = ActorView.make_sprite(SpriteLibrary.get_entry(id), self, false)
	w.node.position = Vector2(e.x, e.y)
	w.node.rotation = e.dir + PI / 2.0
	w.wy = e.wy
	w.sinking = e.is_ship()
	_wrecks.append(w)
	if _wrecks.size() > MAX:
		_wrecks[0].node.queue_free()
		_wrecks.remove_at(0)


func update(scroll: float, field_h: float, delta: float) -> void:
	for i in range(_wrecks.size() - 1, -1, -1):
		var w := _wrecks[i]
		w.t += delta
		w.node.position.y = K.H - (w.wy - scroll)
		if w.sinking:
			var k := clampf(w.t / 4.0, 0.0, 1.0)
			w.node.modulate = Color(1.0 - k * 0.5, 1.0 - k * 0.3, 1.0 - k * 0.15, 1.0 - k)
		if w.node.position.y > field_h + 80.0 or w.t > 4.0 and w.sinking:
			w.node.queue_free()
			_wrecks.remove_at(i)


func clear() -> void:
	for w in _wrecks:
		w.node.queue_free()
	_wrecks.clear()
