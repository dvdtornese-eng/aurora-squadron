class_name Fx
extends RefCounted
## Pezzi comuni a chi disegna armi e mosse: il punto di luce tondo e il rettangolo su cui gira uno shader.

static var _spot: GradientTexture2D


## Bagliore tondo, bianco al centro e nullo al bordo: si tinge con il colore del disegno.
static func spot() -> GradientTexture2D:
	if _spot == null:
		var g := Gradient.new()
		g.offsets = PackedFloat32Array([0.0, 0.35, 1.0])
		g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.42), Color(1, 1, 1, 0)])
		_spot = GradientTexture2D.new()
		_spot.gradient = g
		_spot.fill = GradientTexture2D.FILL_RADIAL
		_spot.fill_from = Vector2(0.5, 0.5)
		_spot.fill_to = Vector2(1.0, 0.5)
		_spot.width = 64
		_spot.height = 64
	return _spot


## Un rettangolo con quello shader, nascosto finché non serve.
static func quad(shader: Shader, parent: Node) -> ColorRect:
	var mat := ShaderMaterial.new()
	mat.shader = shader
	var r := ColorRect.new()
	r.material = mat
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.visible = false
	parent.add_child(r)
	return r


static func set_param(r: ColorRect, name: StringName, value: Variant) -> void:
	(r.material as ShaderMaterial).set_shader_parameter(name, value)
