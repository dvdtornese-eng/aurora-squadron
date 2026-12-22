class_name BossView
extends Node2D
## Base della vista di un boss: che cosa serve a tutti. Il disegno lo fa RigBossView.

const SINK_TIME := 5.6

var boss: Boss
var _look: StringName
var _hull: Sprite2D
var _entry: SpriteLibrary.Entry
var _shadow_layer: Node2D
var _fires: Array[VfxEmitter] = []
var _wake: ShipWake
var _lean := 0.0


## La vista giusta per questo boss.
static func make(_b: Boss) -> BossView:
	return RigBossView.new()


## Immagini che servono a un boss, per averle pronte prima che arrivi.
static func sprites(type: StringName, look: StringName) -> Array[StringName]:
	return RigBossView.images(type, look)


func setup(_b: Boss, _shadow: Node2D) -> BossView:
	return self


func update(_delta: float) -> void:
	pass


func enrage() -> void:
	pass


## Su cosa scoppia il boss.
func body() -> Node2D:
	return self


func break_part(_p: Boss.Part) -> void:
	pass


func _burn(on: Node2D, at: Vector2, size: float) -> void:
	for id: StringName in [&"fire", &"smoke_heavy"]:
		var e := Vfx.attach(id, on, at, size)
		if e != null:
			_fires.append(e)


## Il boss è distrutto: va in pezzi o affonda (RigBossView).
func sink(_wrecks: WrecksLayer, _falling: FallingLayer) -> void:
	remove()


func remove() -> void:
	for e in _fires:
		e.stop()
	queue_free()
