extends Node2D
## Laboratorio degli effetti: scena isolata per provare ogni effetto, la battaglia automatica e il carico massimo.
## Tocca il campo per far partire l'effetto scelto. Tasti: 1-4 qualità, B battaglia, S carico, C pulisci.

## Stesse misure del gioco: mondo in unità logiche, ingrandito dalla camera fino a riempire lo schermo.
const VIEW := Vector2(360, 640)
const SCROLL: float = 75.0
const AMBIENTS: Array[StringName] = [&"", &"rain", &"storm", &"ash", &"embers", &"spray", &"dust"]

var selected: StringName = &"explosion_fighter"
var battle: bool = true
var stress: bool = false

var _targets: Array[Dictionary] = []
var _shots: Array[Dictionary] = []
var _clock: float = 0.0
var _next_target: float = 0.0
var _next_shot: float = 0.0
var _next_event: float = 2.0
var _stress_due: float = 0.0
var _scroll: float = 0.0
var _ambient_index: int = 0
var _styles: Dictionary[StringName, int] = {}
var _sprite_material := ShaderMaterial.new()
var _rng := RandomNumberGenerator.new()

@onready var _sea: ColorRect = $Backdrop/Sea
@onready var _ground: Node2D = $World/Ground
@onready var _air: Node2D = $World/Air
@onready var _player: Node2D = $World/Air/Player
@onready var _info: Label = $Hud/Info
@onready var _grid: HFlowContainer = $Hud/Panel/Scroll/Grid


func _ready() -> void:
	_rng.seed = 7
	_sprite_material.shader = preload("res://shaders/vfx/sprite_fx.gdshader")
	_player.add_child(_plane(Color(0.36, 0.45, 0.58), 0.5))
	var camera: Camera2D = $World/Camera
	camera.zoom = Vector2.ONE * get_viewport_rect().size.y / VIEW.y
	Vfx.bind(_ground, _air, camera)
	Vfx.set_world_motion(Vector2(0, SCROLL), Vector2(0, SCROLL * 0.8))
	for s: StringName in [&"player", &"enemy", &"enemy_fast", &"boss"]:
		_styles[s] = Vfx.tracers.style(s)
	for side: float in [-1.0, 1.0]:
		Vfx.attach(&"vapor", _player, Vector2(side * 18, 2))
	for id: StringName in Vfx.effect_ids():
		_button(String(id), func() -> void: _select(id))
	_button("BATTLE", func() -> void: battle = not battle)
	_button("STRESS", func() -> void: stress = not stress)
	_button("AMBIENT", _cycle_ambient)
	_button("QUALITY", func() -> void: Vfx.set_quality((Vfx.quality + 1) % 4 as Vfx.Quality))


func _exit_tree() -> void:
	Vfx.unbind()


func _button(text: String, action: Callable) -> void:
	var b := Button.new()
	b.text = text.trim_prefix("explosion_").to_upper().replace("_", " ")
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(0, 72)
	b.add_theme_font_size_override(&"font_size", 26)
	b.pressed.connect(action)
	_grid.add_child(b)


func _select(id: StringName) -> void:
	selected = id
	Vfx.play(id, Vector2(VIEW.x * 0.5, VIEW.y * 0.36))


func _cycle_ambient() -> void:
	_ambient_index = (_ambient_index + 1) % AMBIENTS.size()
	Vfx.ambient(AMBIENTS[_ambient_index])


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		Vfx.play(selected, get_global_mouse_position())
	elif event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_1, KEY_2, KEY_3, KEY_4: Vfx.set_quality(event.keycode - KEY_1 as Vfx.Quality)
			KEY_B: battle = not battle
			KEY_S: stress = not stress
			KEY_C: Vfx.clear()


func _process(delta: float) -> void:
	var dt: float = delta * Vfx.time_scale      # il "gioco" rispetta l'hit-stop
	_clock += dt
	_scroll += SCROLL * dt
	(_sea.material as ShaderMaterial).set_shader_parameter(&"scroll", _scroll / VIEW.y)
	_player.position = Vector2(VIEW.x * (0.5 + 0.27 * sin(_clock * 0.9)), VIEW.y * 0.74 + 12.0 * sin(_clock * 1.7))
	if battle:
		_battle(dt)
	if stress:
		_stress(dt)
	_move(dt)
	var s: Dictionary = Vfx.stats()
	_info.text = "%d FPS   particles %d   quality %s   %s" % [Engine.get_frames_per_second(), s.get("particles", 0), Vfx.Quality.keys()[Vfx.quality], selected]


func _battle(dt: float) -> void:
	_next_target -= dt
	if _next_target <= 0.0:
		_next_target = 0.75
		_spawn_target()
	_next_shot -= dt
	if _next_shot <= 0.0:
		_next_shot = 0.075
		for side: float in [-1.0, 1.0]:
			_shots.append({p = _player.position + Vector2(side * 7.5, -18), v = Vector2(side * 7, -675), friend = true})
			Vfx.play(&"muzzle_flash", _player.position + Vector2(side * 7.5, -17), 1.0, 0.0, Vector2.ZERO)
	_next_event -= dt
	if _next_event <= 0.0:
		_next_event = _rng.randf_range(0.5, 1.1)
		var at := Vector2(_rng.randf_range(30, 330), _rng.randf_range(45, 380))
		Vfx.play([&"flak_burst", &"flak_burst", &"splash_large", &"explosion_ground", &"impact_water"][_rng.randi() % 5], at)


func _spawn_target() -> void:
	var big: bool = _rng.randf() < 0.2
	var n := Node2D.new()
	n.add_child(_plane(Color(0.35, 0.40, 0.27) if not big else Color(0.40, 0.42, 0.40), 1.05 if big else 0.525))
	n.rotation = PI
	n.position = Vector2(_rng.randf_range(40, 320), -45)
	_air.add_child(n)
	_targets.append({node = n, v = Vector2(_rng.randf_range(-20, 20), 65.0 if big else 115.0), hp = 26 if big else 7, max = 26 if big else 7, big = big, smoke = null, cd = 0.8})


func _move(dt: float) -> void:
	for i: int in range(_targets.size() - 1, -1, -1):
		var t: Dictionary = _targets[i]
		var n: Node2D = t.node
		n.position += t.v * dt
		t.cd -= dt
		if t.cd <= 0.0 and n.position.y < 400:
			t.cd = 1.5
			var aim: Vector2 = (_player.position - n.position).normalized()
			for a: float in ([-0.3, 0.0, 0.3] if t.big else [0.0]):
				_shots.append({p = n.position + aim * 15, v = aim.rotated(a) * 165.0, friend = false, big = t.big})
			Vfx.play(&"muzzle_flash", n.position + aim * 15, 1.4, Vector2.UP.angle_to(aim), t.v)
		if n.position.y > VIEW.y + 60:
			n.queue_free()
			_targets.remove_at(i)
	for i: int in range(_shots.size() - 1, -1, -1):
		var s: Dictionary = _shots[i]
		s.p += s.v * dt
		var dead: bool = s.p.y < -15 or s.p.y > VIEW.y + 15 or s.p.x < -15 or s.p.x > VIEW.x + 15
		if s.friend:
			for t: Dictionary in _targets:
				if (t.node as Node2D).position.distance_squared_to(s.p) < (750.0 if t.big else 225.0):
					_hit(t, s.p)
					dead = true
					break
		if dead:
			_shots.remove_at(i)
	Vfx.tracers.begin()
	for s: Dictionary in _shots:
		Vfx.tracers.add(s.p, s.v, _styles[&"player" if s.friend else (&"boss" if s.big else &"enemy")])
	Vfx.tracers.commit(_clock)


func _hit(t: Dictionary, at: Vector2) -> void:
	var n: Node2D = t.node
	t.hp -= 1
	Vfx.play(&"impact_metal", at, 1.0, PI, t.v)
	Vfx.hit_flash(n.get_child(0))
	var damage: float = 1.0 - float(t.hp) / t.max
	(n.get_child(0) as CanvasItem).set_instance_shader_parameter(&"damage", damage)
	if t.smoke == null and damage > 0.4:
		t.smoke = Vfx.attach(&"smoke_heavy", n, Vector2(3, 0))
	if t.hp <= 0 and _targets.has(t):
		Vfx.play(&"explosion_bomber" if t.big else &"explosion_fighter", n.position, 1.0, 0.0, t.v)
		_targets.erase(t)
		n.queue_free()


## Carico massimo: più esplosioni al secondo di quante ne possa produrre il livello più affollato.
func _stress(dt: float) -> void:
	_stress_due += dt * 14.0
	while _stress_due >= 1.0:
		_stress_due -= 1.0
		var ids: Array[StringName] = [&"explosion_fighter", &"explosion_small", &"explosion_ground", &"flak_burst", &"explosion_bomber"]
		Vfx.play(ids[_rng.randi() % ids.size()], Vector2(_rng.randf_range(20, 340), _rng.randf_range(30, 500)))


## Sagoma di prova: gli sprite veri arrivano da un altro modulo.
func _plane(color: Color, size: float) -> Sprite2D:
	var img := Image.create_empty(96, 96, false, Image.FORMAT_RGBA8)
	for y: int in 96:
		for x: int in 96:
			var p := Vector2(x - 47.5, y - 47.5)
			var body: bool = absf(p.x) < 6.0 * sqrt(maxf(0.0, 1.0 - pow((p.y + 2) / 40.0, 2)))
			var wing: bool = absf(p.x) < 43 and absf(p.y + 6 + absf(p.x) * 0.06) < 9.0 - absf(p.x) * 0.11
			var tail: bool = absf(p.x) < 15 and absf(p.y - 31) < 4.5 - absf(p.x) * 0.14
			if body or wing or tail:
				var shade: float = 0.75 + 0.35 * clampf(-(p.x + p.y) / 60.0 + 0.4, 0, 1) - (0.18 if body and p.x > 1 else 0.0)
				img.set_pixel(x, y, Color(color * shade, 1.0))
	var s := Sprite2D.new()
	s.texture = ImageTexture.create_from_image(img)
	s.material = _sprite_material
	s.scale = Vector2.ONE * size
	return s
