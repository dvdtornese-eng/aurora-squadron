class_name ActorView
extends Node2D
## Base di ogni attore disegnato: sprite con lampo di colpo e danni, ombra a terra, fumo quando è malconcio.

const FX := preload("res://shaders/vfx/sprite_fx.gdshader")
const SHADOW := preload("res://shaders/view/shadow.gdshader")
const SURFACE_RIM := 0.3

static var _fx_material: ShaderMaterial
static var _surface_material: ShaderMaterial
static var _shadow_material: ShaderMaterial

var sprite: Sprite2D
var shadow: Sprite2D
## Rotori, ali, zampe e luci, per chi ne ha.
var rig: Rig
## Effetti dei danni: prima solo fumo, poi fuoco.
var damage_fx: Array[StringName] = [&"smoke_light", &"smoke_heavy"]
var _smoke: VfxEmitter
var _fire: VfxEmitter


static func fx_material() -> ShaderMaterial:
	if _fx_material == null:
		_fx_material = ShaderMaterial.new()
		_fx_material.shader = FX
	return _fx_material


## Lo stesso materiale per chi sta a terra o in mare. La luna gli segna appena i bordi: i mezzi non devono sembrare accesi.
static func surface_material() -> ShaderMaterial:
	if _surface_material == null:
		_surface_material = ShaderMaterial.new()
		_surface_material.shader = FX
	var rim := moon()
	rim.a *= SURFACE_RIM
	if _surface_material.get_shader_parameter(&"rim") != rim:
		_surface_material.set_shader_parameter(&"rim", rim)
	return _surface_material


## Bordo di luna che la partita dà agli sprite quando è buio.
static func moon() -> Color:
	var rim: Variant = fx_material().get_shader_parameter(&"rim")
	return rim if rim is Color else Color(0.0, 0.0, 0.0, 0.0)


## Quanto è notte, da 0 a 1.
static func night() -> float:
	return smoothstep(0.45, 0.7, moon().a)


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
	line_up(shadow, layer, entry.texture)


## Mette `node` nello strato accanto all'ultimo che usa la stessa immagine. La scheda grafica disegna in un colpo solo le immagini
## uguali che sono in fila: mescolate, un disegno per ognuna, e in uno sciame sono centinaia.
static func line_up(node: Node2D, layer: Node2D, image: Texture2D) -> void:
	node.set_meta(&"image", image)
	if node.get_parent() == null:
		layer.add_child(node)
	for i in range(layer.get_child_count() - 1, -1, -1):
		var other := layer.get_child(i)
		if other != node and other.has_meta(&"image") and other.get_meta(&"image") == image:
			layer.move_child(node, i + 1 if node.get_index() > i else i)
			return


## `health` da 0 a 1: sporca lo sprite e accende fumo, poi fuoco.
func show_damage(health: float, reach: float) -> void:
	sprite.set_instance_shader_parameter(&"damage", clampf((0.75 - health) * 1.2, 0.0, 0.85))
	if health < 0.68 and _smoke == null:
		_smoke = Vfx.attach(damage_fx[0], self, Vector2(reach * 0.2, 0.0), clampf(reach / 16.0, 0.7, 2.2))
	if health < 0.3 and _fire == null:
		_fire = Vfx.attach(damage_fx[1], self, Vector2(-reach * 0.25, 0.0), clampf(reach / 16.0, 0.7, 2.2))


func flash() -> void:
	Vfx.hit_flash(sprite)
	if rig != null:
		rig.flash()


func remove() -> void:
	for e: VfxEmitter in [_smoke, _fire]:
		if e != null:
			e.stop()
	if shadow != null:
		shadow.queue_free()
	queue_free()
