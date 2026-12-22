class_name FlagshipBrain
extends CarrierBrain
## L'ammiraglia, l'unica portaerei della campagna: contraerea, caccia dal ponte e, al centro, la bomba che cambierà il mondo.
## Quando è infuriata la bomba comincia a scaricarsi in cerchi, sempre con un varco.


func _init() -> void:
	super()
	health = 1.3
	hover_y = 150.0
	hint = "THE BOMB IS ON DECK. HIT IT!"


func setup(b: Boss) -> void:
	b.core_y = -6.0
	b.core_r = 21.0
	b.half_w = 42.0
	b.half_h = 134.0
	for o: Vector2 in [Vector2(-34, -78), Vector2(34, -78), Vector2(-34, 6), Vector2(34, 6), Vector2(-34, 84), Vector2(34, 84)]:
		b.add_part(o.x, o.y, 11.0, 30 + b.level * 3)


func attack(s: Sim, b: Boss, dt: float) -> void:
	super(s, b, dt)
	b.aim = aim(s, b.x, b.y)
	b.open = move_toward(b.open, 1.0 if b.enraged else 0.0, dt * 0.8)
	if b.enraged and ready(b.cooldowns, &"bomb", 4.4, dt):
		b.launched += 1
		ring(s, b.x, b.y + b.core_y, 16, b.launched * 0.2, shot_speed(b) * 0.62, 3, b.aim + (0.5 if b.launched % 2 == 0 else -0.5))


func hull_hit(b: Boss, x: float, y: float) -> bool:
	return absf(x - b.x) < b.half_w and absf(y - b.y) < b.half_h
