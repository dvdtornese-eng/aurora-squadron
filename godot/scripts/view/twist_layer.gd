class_name TwistLayer
extends Node2D
## Quello che si vede delle svolte di un quadro (`Twist`): il buio con la luce intorno all'aereo, i fulmini e l'aria che corre a tutta velocità.
## Sta sopra agli aerei e sotto a colpi, monete e bonus: quelli si vedono sempre.

const NIGHT := Color(0.008, 0.016, 0.035)
const DARKNESS := 0.93
## Con una lanterna in due si vede appena anche chi resta fuori dalla luce.
const DUSK := 0.87
## La luce è più lunga davanti all'aereo che ai lati.
const LAMP := Vector2(1.0, 1.3)
const LAMP_AHEAD := 46.0
const BLUE := Color(0.62, 0.78, 1.0)
const STREAKS := 26

var sim: Sim
## Quanto mondo si vede oltre al campo: lo dice chi disegna il gioco.
var view := func() -> Rect2: return Rect2(0.0, 0.0, K.W, K.H)
var _bright := Node2D.new()
var _dark := 0.0
var _rush := 0.0
var _t := 0.0
var _lamp: GradientTexture2D
var _beam: GradientTexture2D


func _ready() -> void:
	z_index = 1
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_bright.material = add
	_bright.draw.connect(_draw_bright)
	add_child(_bright)
	_lamp = GradientTexture2D.new()
	_lamp.width = 192
	_lamp.height = 192
	_lamp.fill = GradientTexture2D.FILL_RADIAL
	_lamp.fill_from = Vector2(0.5, 0.5)
	_lamp.fill_to = Vector2(1.0, 0.5)
	_lamp.gradient = Gradient.new()
	_lamp.gradient.offsets = PackedFloat32Array([0.0, 0.42, 0.72, 1.0])
	_lamp.gradient.colors = PackedColorArray([Color(NIGHT, 0.0), Color(NIGHT, 0.12), Color(NIGHT, 0.62), Color(NIGHT, 1.0)])
	_beam = GradientTexture2D.new()
	_beam.width = 64
	_beam.height = 1
	_beam.gradient = Gradient.new()
	_beam.gradient.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
	_beam.gradient.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 1), Color(1, 1, 1, 0)])


func _process(delta: float) -> void:
	if sim == null:
		_dark = 0.0
		_rush = 0.0
		visible = false
		return
	_t += delta
	_dark = move_toward(_dark, 1.0 if sim.twist.kind == Twist.DARK or _lantern() != null else 0.0, delta * 1.4)
	_rush = move_toward(_rush, 1.0 if sim.twist.kind == Twist.RUSH and not Settings.reduced_motion else 0.0, delta * 1.5)
	visible = _dark > 0.0 or _rush > 0.0 or not sim.twist.bolts.is_empty()
	if visible:
		queue_redraw()
		_bright.queue_redraw()


func _draw() -> void:
	if _dark <= 0.0:
		return
	var all: Rect2 = view.call()
	var shade := Color(1.0, 1.0, 1.0, (DUSK if _lantern() != null else DARKNESS) * smoothstep(0.0, 1.0, _dark))
	var half := LAMP * Twist.SIGHT * lerpf(3.0, 1.35, smoothstep(0.0, 1.0, _dark))
	var at := Vector2(sim.player.x, sim.player.y - LAMP_AHEAD)
	var lantern := _lantern()
	if lantern != null:      # una luce sola per due aerei: tonda, e segue chi la porta
		at = lantern.center(sim, sim.duo)
		half = Vector2.ONE * lantern.radius() * lerpf(3.0, 1.3, smoothstep(0.0, 1.0, _dark))
	var lit := Rect2(at - half, half * 2.0)
	draw_texture_rect(_lamp, lit, false, shade)
	# Il resto dello schermo, intorno al riquadro della luce.
	var flat := Color(NIGHT, shade.a)
	for r: Rect2 in [Rect2(all.position, Vector2(all.size.x, lit.position.y - all.position.y)), Rect2(all.position.x, lit.end.y, all.size.x, all.end.y - lit.end.y),
			Rect2(all.position.x, lit.position.y, lit.position.x - all.position.x, lit.size.y), Rect2(lit.end.x, lit.position.y, all.end.x - lit.end.x, lit.size.y)]:
		if r.size.x > 0.0 and r.size.y > 0.0:
			draw_rect(r, flat)


func _lantern() -> LanternRule:
	return sim.duo.rule as LanternRule if sim.duo != null else null


func _draw_bright() -> void:
	if sim == null:
		return
	var all: Rect2 = view.call()
	for i in STREAKS if _rush > 0.0 else 0:
		_streak(all, i)
	for b in sim.twist.bolts:
		if b.falling():
			_bolt(all, b)
		else:
			_warning(all, b)


## Un filo d'aria che passa: più fitti e lunghi ai bordi, dove non coprono il gioco.
func _streak(all: Rect2, i: int) -> void:
	var k := fmod(i * 0.618, 1.0)
	var side := 1.0 if i % 2 == 0 else -1.0
	var x := K.W / 2.0 + side * lerpf(70.0, K.W / 2.0 + 14.0, sqrt(k))
	var long := lerpf(60.0, 190.0, fmod(i * 0.377, 1.0))
	var y := all.position.y - long + fmod(_t * lerpf(900.0, 1500.0, k) + i * 311.0, all.size.y + long * 2.0)
	var c := Color(0.8, 0.9, 1.0, 0.20 * _rush * lerpf(0.35, 1.0, k))
	_bright.draw_polyline_colors(PackedVector2Array([Vector2(x, y), Vector2(x, y + long * 0.7), Vector2(x, y + long)]), PackedColorArray([Color(c, 0.0), c, Color(c, 0.0)]), 1.6)


## La colonna di luce che dice dove cadrà: prima larga e tenue, poi stretta e forte.
func _warning(all: Rect2, b: Twist.Bolt) -> void:
	var k := clampf(b.t / Twist.WARNING, 0.0, 1.0)
	var wide := lerpf(Twist.HALF * 2.4, Twist.HALF * 1.15, k)
	var flicker := 0.85 + 0.15 * sin(b.t * 46.0) if not Settings.reduced_flashes else 1.0
	_column(all, b.x, wide, Color(BLUE, lerpf(0.12, 0.5, k * k) * flicker))
	for side: float in [-1.0, 1.0]:      # i due bordi: fin dove arriva
		var x := b.x + side * Twist.HALF
		_bright.draw_line(Vector2(x, all.position.y), Vector2(x, all.end.y), Color(BLUE, 0.12 + 0.3 * k), 1.0)


func _column(all: Rect2, x: float, half: float, color: Color) -> void:
	_bright.draw_texture_rect(_beam, Rect2(x - half, all.position.y, half * 2.0, all.size.y), false, color)


func _bolt(all: Rect2, b: Twist.Bolt) -> void:
	var k := clampf((b.t - Twist.WARNING) / Twist.STRIKE, 0.0, 1.0)
	var force := 1.0 - k * k
	_column(all, b.x, Twist.HALF * 3.2, Color(BLUE, 0.42 * force * (0.5 if Settings.reduced_flashes else 1.0)))
	var rng := Mulberry.new(b.shape + int(k * 3.0) * 7)      # cambia forma tre volte mentre cade
	var trunk := _crooked(rng, Vector2(b.x + (rng.randf() - 0.5) * 20.0, all.position.y - 10.0), Vector2(b.x + (rng.randf() - 0.5) * 12.0, all.end.y), 22, 13.0)
	_glow(trunk, 1.0, force)
	for i in 5:      # i rami
		var from := trunk[3 + i * 3]
		var way := Vector2((-1.0 if rng.randf() < 0.5 else 1.0) * lerpf(26.0, 64.0, rng.randf()), lerpf(40.0, 100.0, rng.randf()))
		_glow(_crooked(rng, from, from + way, 7, 7.0), 0.45, force * 0.8)


func _crooked(rng: Mulberry, from: Vector2, to: Vector2, steps: int, swing: float) -> PackedVector2Array:
	var out := PackedVector2Array([from])
	var across := (to - from).normalized().orthogonal()
	for i in range(1, steps):
		out.append(from.lerp(to, i / float(steps)) + across * (rng.randf() - 0.5) * 2.0 * swing)
	out.append(to)
	return out


func _glow(line: PackedVector2Array, size: float, force: float) -> void:
	_bright.draw_polyline(line, Color(0.25, 0.42, 1.0, 0.16 * force), 17.0 * size)
	_bright.draw_polyline(line, Color(0.42, 0.62, 1.0, 0.32 * force), 8.0 * size)
	_bright.draw_polyline(line, Color(0.93, 0.97, 1.0, force), 2.6 * size, true)
