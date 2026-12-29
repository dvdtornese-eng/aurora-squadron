class_name TentacleView
extends ActorView
## Un tentacolo del Kraken in volo: l'ombra e le bolle che lo annunciano, il cerchio dove frusterà, il braccio e la sua ombra,
## la schiuma dove esce dall'acqua. Legge la spina dalla partita: disegno e danno coincidono.

## Ombra sul mare, più lontana quanto più il braccio è alto.
const FAR := Vector2(12.0, 20.0)
const CUT_TIME := 0.55
const RED := Color(1.0, 0.24, 0.14)

var _e: Enemy
var _skin: Texture2D
var _sucker: Texture2D
var _widths := PackedFloat32Array()
var _t := 0.0
var _flash := 0.0
var _splash := 0.0
var _stance := -1
## Secondi da quando è stato tagliato: si ritira da solo. Negativo se è vivo.
var _cut := -1.0
var _spine := PackedVector2Array()


func setup(e: Enemy) -> TentacleView:
	_e = e
	_skin = SpriteLibrary.get_entry(&"tentacle_skin").texture
	_sucker = SpriteLibrary.get_entry(&"sucker").texture
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	_widths.resize(TentacleAI.POINTS)
	for i in TentacleAI.POINTS:
		_widths[i] = TentacleAI.width(i)
	_spine = e.spine
	return self


## La posizione è quella del campo: le coordinate della spina sono già quelle giuste.
func update(delta: float) -> void:
	position = Vector2.ZERO
	_t += delta
	_flash = maxf(0.0, _flash - delta)
	_spine = _e.spine
	if _e.stance != _stance:
		_stance = _e.stance
		if _stance == TentacleAI.State.RISE:
			Vfx.play(&"splash_large", _e.root, 1.0)
		elif _stance == TentacleAI.State.HOLD:
			Vfx.shake(0.12)
			Vfx.play(&"splash_large", _e.to, 0.55)
	_splash -= delta
	if _splash <= 0.0 and _e.stance != TentacleAI.State.WARN:
		_splash = 0.42
		Vfx.play(&"splash_large", _e.root + Vector2(randf_range(-10.0, 10.0), randf_range(-3.0, 6.0)), 0.32)
	queue_redraw()


func _process(delta: float) -> void:
	if _cut < 0.0:
		return
	_cut += delta
	_t += delta
	queue_redraw()
	if _cut >= CUT_TIME:
		queue_free()


## Tagliato: si affloscia verso la base e torna sotto.
func cut() -> void:
	_cut = 0.0
	_spine = _e.spine.duplicate()
	Vfx.play(&"splash_large", _e.root, 1.2)


func flash() -> void:
	_flash = 0.07


func show_damage(_health: float, _reach: float) -> void:
	pass


func remove() -> void:
	if _cut < 0.0:
		queue_free()


func _draw() -> void:
	if _spine.is_empty():
		return
	var root := _e.root
	var state := _e.stance
	if _cut < 0.0 and state == TentacleAI.State.WARN:
		_draw_warning(root, clampf(_e.stance_t / TentacleAI.TIMES[0], 0.0, 1.0))
		return
	_draw_foam(root)
	var spine := _spine
	var tint := Color.WHITE.lerp(Color(2.2, 1.7, 1.6), _flash / 0.07)
	if _cut >= 0.0:
		var k := _cut / CUT_TIME
		spine = spine.duplicate()
		for i in spine.size():
			spine[i] = spine[i].lerp(root + (spine[i] - root) * 0.35 + Vector2(0.0, 16.0), k * k)
		tint = tint.lerp(Color(0.3, 0.6, 0.7, 0.0), k)
	var side := _e.phase
	TentacleSkin.draw(self, spine, _widths, _skin, _sucker, side, 0.16, tint, FAR)
	TentacleSkin.draw(self, spine, _widths, _skin, _sucker, side, 0.16, tint)
	if _cut < 0.0 and state >= TentacleAI.State.RISE and state <= TentacleAI.State.STRIKE:
		_draw_mark(_e.to, state)


## Sott'acqua: l'ombra che si allarga, i cerchi e le bolle.
func _draw_warning(at: Vector2, k: float) -> void:
	for i in 3:
		draw_set_transform(at, 0.0, Vector2(1.0, 0.72))
		draw_circle(Vector2.ZERO, lerpf(8.0, 30.0 - i * 7.0, k), Color(0.02, 0.1, 0.18, 0.22 + 0.12 * k))
		var ring := fposmod(_t * 1.3 + i / 3.0, 1.0)
		draw_arc(Vector2.ZERO, 10.0 + ring * 28.0, 0.0, TAU, 32, Color(0.86, 0.97, 1.0, 0.75 * (1.0 - ring)), 1.8, true)
	draw_set_transform(Vector2.ZERO)
	for i in 9:
		var p := fposmod(_t * (1.6 + 0.13 * i) + i * 0.37, 1.0)
		var off := Vector2.from_angle(i * 2.4) * (5.0 + i * 2.1) * (0.4 + 0.6 * k)
		draw_circle(at + off * Vector2(1.0, 0.7), 1.0 + p * 2.6, Color(0.92, 0.99, 1.0, 0.85 * (1.0 - p)))


func _draw_foam(at: Vector2) -> void:
	draw_set_transform(at + Vector2(0.0, 3.0), 0.0, Vector2(1.0, 0.6))
	for i in 3:
		var k := fposmod(_t * 0.9 + i / 3.0, 1.0)
		draw_arc(Vector2.ZERO, 13.0 + k * 20.0, 0.0, TAU, 36, Color(0.88, 0.98, 1.0, 0.6 * (1.0 - k)), 2.0 + 3.0 * k, true)
	draw_set_transform(Vector2.ZERO)


## Il cerchio rosso dice dove cadrà, come per gli arti dei boss.
func _draw_mark(at: Vector2, state: int) -> void:
	var k := 1.0 if state > TentacleAI.State.RISE else clampf(_e.stance_t / TentacleAI.TIMES[state], 0.0, 1.0)
	var r := lerpf(34.0, 17.0, k)
	var c := Color(RED, 0.35 + 0.5 * k)
	draw_arc(at, r, 0.0, TAU, 28, c, 1.8, true)
	for i in 4:
		var d := Vector2.from_angle(i * PI / 2.0 + _t * 2.0)
		draw_line(at + d * r * 0.72, at + d * r * 1.25, c, 1.8, true)
