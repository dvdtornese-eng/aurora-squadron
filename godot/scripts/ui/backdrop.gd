class_name Backdrop
extends Control
## Sfondo dipinto che riempie lo schermo e si muove appena, con nuvole che passano e il mare che luccica.
## Sceglie da solo il taglio verticale o largo.

const SEA: Shader = preload("res://shaders/ui/sea.gdshader")
## Dove luccica il mare in ogni quadro: centro x, mezza larghezza, orizzonte, fondo. Le navi restano fuori.
const WATER: Dictionary[String, Vector4] = {
	"menu_sky_v": Vector4(0.29, 0.17, 0.305, 1.0), "menu_sky_h": Vector4(0.304, 0.055, 0.355, 0.80),
	"defeat_v": Vector4(0.64, 1.0, 0.484, 1.0), "defeat_h": Vector4(0.71, 1.2, 0.542, 1.0),
	"victory_v": Vector4(0.41, 0.09, 0.415, 0.57), "victory_h": Vector4(0.517, 0.05, 0.438, 0.61),
}

var art: StringName
## Nuvole in primo piano: quante e quanto veloci.
var clouds := 0
## Velo scuro sopra e sotto, per leggere le scritte.
var shade_top := 0.35
var shade_bottom := 0.7
## Punto del quadro (0..1) che resta fermo quando si ritaglia.
var focus := Vector2(0.5, 0.5)
var zoom := 1.05
## Per far cadere un punto del quadro (0..1) in un posto preciso dello schermo: il quadro cresce quanto serve a coprirlo tutto.
var pin := Vector2.ZERO
var pin_to := Vector2.ZERO

var _tex: Texture2D
var _picture := TextureRect.new()
var _wide := false
var _t := 0.0
var _cloud_tex: Array[Texture2D] = []


static func create(id: StringName, cloud_count := 0) -> Backdrop:
	var b := Backdrop.new()
	b.art = id
	b.clouds = cloud_count
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.set_anchors_preset(Control.PRESET_FULL_RECT)
	return b


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_picture.show_behind_parent = true
	_picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_picture)
	clip_contents = true
	resized.connect(_pick)
	_pick()
	for i in mini(clouds, 3):
		_cloud_tex.append(load("res://assets/ui/art/cloud_%s.webp" % "abc"[i]))


func _pick() -> void:
	var w := size.x > size.y
	if _tex == null or w != _wide:
		_wide = w
		var side := "h" if w else "v"
		var file := "%s_%s" % [art, side]
		if not ResourceLoader.exists("res://assets/ui/art/%s.webp" % file):
			file = "menu_sky_" + side      # sul web gli altri quadri arrivano dopo il menu (ExtraPack)
		_tex = load("res://assets/ui/art/%s.webp" % file)
		_picture.texture = _tex
		_picture.material = null
		if WATER.has(file):
			var m := ShaderMaterial.new()
			m.shader = SEA
			m.set_shader_parameter(&"band", WATER[file])
			m.set_shader_parameter(&"motion", 0.0 if Settings.reduced_motion else 1.0)
			_picture.material = m
	_place()


func _process(delta: float) -> void:
	if not Settings.reduced_motion:
		_t += delta
		_place()


func _place() -> void:
	var r := _rect()
	_picture.position = r.position
	_picture.size = r.size
	queue_redraw()


## Dove cade sullo schermo un punto del quadro (0..1).
func at(p: Vector2) -> Vector2:
	var r := _rect()
	return r.position + p * r.size


func _rect() -> Rect2:
	var ts := _tex.get_size()
	var k := maxf(size.x / ts.x, size.y / ts.y) * (zoom + 0.012 * sin(_t * 0.13))
	var s := ts * k
	if pin != Vector2.ZERO:
		s *= maxf(1.0, maxf(pin_to.x / (pin.x * s.x), (size.x - pin_to.x) / ((1.0 - pin.x) * s.x)))
		return Rect2((pin_to - pin * s).clamp(size - s, Vector2.ZERO), s)
	var free := size - s
	var sway := Vector2(sin(_t * 0.11), cos(_t * 0.09)) * 0.12
	return Rect2(free * (focus + sway).clamp(Vector2.ZERO, Vector2.ONE), s)


func _draw() -> void:
	for i in clouds:
		var tex := _cloud_tex[i % _cloud_tex.size()]
		var k := (0.62 + 0.25 * (i % 3)) * (1.35 if _wide else 1.0)
		var s := tex.get_size() * k
		var span := size.x + s.x * 1.4
		var x := fposmod(_t * (16.0 + 13.0 * i) + span * (0.15 + 0.41 * i), span) - s.x * 1.2
		var y := size.y * (0.08 + 0.075 * ((i * 2) % 3)) - s.y * 0.3
		draw_texture_rect(tex, Rect2(Vector2(x, y), s), false, Color(1, 1, 1, 0.62 - 0.1 * i))
	if shade_top > 0.0:
		UiStyle.shade(self, Rect2(0, 0, size.x, size.y * 0.26), Color(UiStyle.NAVY, shade_top), Color(UiStyle.NAVY, 0.0))
	if shade_bottom > 0.0:
		UiStyle.shade(self, Rect2(0, size.y * 0.42, size.x, size.y * 0.58), Color(UiStyle.NAVY, 0.0), Color(UiStyle.NAVY, shade_bottom))
