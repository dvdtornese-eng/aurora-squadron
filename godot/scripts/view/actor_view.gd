class_name ActorView
extends Node2D
## Base di ogni attore disegnato: sprite con lampo di colpo e danni, ombra a terra, fumo quando è malconcio.

const FX := preload("res://shaders/vfx/sprite_fx.gdshader")
const SHADOW := preload("res://shaders/view/shadow.gdshader")

static var _fx_material: ShaderMaterial
static var _shadow_material: ShaderMaterial

var sprite: Sprite2D
var shadow: Sprite2D
## Effetti dei danni: prima solo fumo, poi fuoco.
var damage_fx: Array[StringName] = [&"smoke_light", &"smoke_heavy"]
var _smoke: VfxEmitter
var _fire: VfxEmitter


static func fx_material() -> ShaderMaterial:
	if _fx_material == null:
		_fx_material = ShaderMaterial.new()
		_fx_material.shader = FX
	return _fx_material


static func shadow_material() -> ShaderMaterial:
	if _shadow_material == null:
		_shadow_material = ShaderMaterial.new()
		_shadow_material.shader = SHADOW
	return _shadow_material


static func make_sprite(entry: SpriteLibrary.Entry, parent: Node, with_fx := true) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = entry.texture
	s.hframes = entry.frames
	s.frame = entry.level
	s.scale = Vector2.ONE * entry.scale
	if with_fx:
		s.material = fx_material()
	parent.add_child(s)
	return s


func add_shadow(entry: SpriteLibrary.Entry, layer: Node2D) -> void:
	shadow = make_sprite(entry, layer, false)
	shadow.material = shadow_material()


## `health` da 0 a 1: sporca lo sprite e accende fumo, poi fuoco.
func show_damage(health: float, reach: float) -> void:
	sprite.set_instance_shader_parameter(&"damage", clampf((0.75 - health) * 1.2, 0.0, 0.85))
	if health < 0.68 and _smoke == null:
		_smoke = Vfx.attach(damage_fx[0], self, Vector2(reach * 0.2, 0.0), clampf(reach / 16.0, 0.7, 2.2))
	if health < 0.3 and _fire == null:
		_fire = Vfx.attach(damage_fx[1], self, Vector2(-reach * 0.25, 0.0), clampf(reach / 16.0, 0.7, 2.2))


func flash() -> void:
	Vfx.hit_flash(sprite)


func remove() -> void:
	for e: VfxEmitter in [_smoke, _fire]:
		if e != null:
			e.stop()
	if shadow != null:
		shadow.queue_free()
	queue_free()
