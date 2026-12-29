class_name WrecksLayer
extends Node2D
## Relitti dei mezzi distrutti: restano sul terreno e scorrono con lui; le navi si spezzano e affondano.

const MAX := 24
const SHIP_SINK_TIME := 3.4


class Wreck extends RefCounted:
	var node: Node2D
	var wy: float


var _wrecks: Array[Wreck] = []
var _ships: Array[SinkingShip] = []
var _scroll := 0.0


func add(e: Enemy) -> void:
	var id: StringName = GroundView.wreck_of(e)
	if id == &"":
		return
	var entry := SpriteLibrary.get_entry(id)
	var at := Vector2(e.x, e.y)
	if e.is_ship() and ShipWake.HULL.has(e.id):
		sink(e.id, entry, at, e.dir, e.wy)
		return
	lay(entry, at, e.dir + PI / 2.0)


## Una carcassa che resta sul terreno dove è caduta.
func lay(entry: SpriteLibrary.Entry, at: Vector2, angle: float) -> void:
	var w := Wreck.new()
	w.node = ActorView.make_sprite(entry, self, false)
	w.node.position = at
	w.node.rotation = angle
	w.wy = _scroll + K.H - at.y
	_wrecks.append(w)
	if _wrecks.size() > MAX:
		_wrecks[0].node.queue_free()
		_wrecks.remove_at(0)


## Fa affondare una nave: `entry` è l'immagine già danneggiata.
func sink(id: StringName, entry: SpriteLibrary.Entry, at: Vector2, dir: float, wy: float) -> void:
	var ship := SinkingShip.new().setup(entry, ShipWake.HULL[id], SHIP_SINK_TIME)
	ship.position = at
	ship.rotation = dir + PI / 2.0
	ship.wy = wy
	ship.add_wake(ShipWake.new().setup(id, 34.0))
	add_sinking(ship)


## Una nave che affonda, già posta dove si trova sullo schermo.
func add_sinking(ship: SinkingShip) -> void:
	if is_nan(ship.wy):
		ship.wy = _scroll + K.H - ship.position.y
	add_child(ship)
	ship.ignite()
	ship.advance(0.0)
	_ships.append(ship)


func update(scroll: float, field_h: float, delta: float) -> void:
	_scroll = scroll
	for i in range(_wrecks.size() - 1, -1, -1):
		var w := _wrecks[i]
		w.node.position.y = K.H - (w.wy - scroll)
		if w.node.position.y > field_h + 80.0:
			w.node.queue_free()
			_wrecks.remove_at(i)
	for i in range(_ships.size() - 1, -1, -1):
		var s := _ships[i]
		s.position.y = K.H - (s.wy - scroll)
		if not s.advance(delta) or s.position.y > field_h + 220.0:
			s.put_out_all()
			s.queue_free()
			_ships.remove_at(i)


func clear() -> void:
	for w in _wrecks:
		w.node.queue_free()
	_wrecks.clear()
	for s in _ships:
		s.put_out_all()
		s.queue_free()
	_ships.clear()
