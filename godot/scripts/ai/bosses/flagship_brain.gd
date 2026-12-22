class_name FlagshipBrain
extends BossBrain
## L'ammiraglia, l'unica portaerei della campagna: contraerea, caccia dal ponte e, al centro, la bomba che cambierà il mondo.
## Quando è infuriata la bomba comincia a scaricarsi in cerchi, sempre con un varco.


func _init() -> void:
	place = Boss.Place.SEA
	health = 1.2
	hover_y = 150.0
	hint = "THE BOMB IS ON DECK. HIT IT!"


func setup(b: Boss) -> void:
	b.core_y = -6.0
	b.core_r = 21.0
	b.half_w = 42.0
	b.half_h = 134.0
	for o: Vector2 in [Vector2(-34, -78), Vector2(34, -78), Vector2(-34, 6), Vector2(34, 6), Vector2(-34, 84), Vector2(34, 84)]:
		b.add_part(o.x, o.y, 11.0, 30 + b.level * 3)


func move(_s: Sim, b: Boss, _dt: float) -> void:
	b.x = K.W / 2.0 + 24.0 * sin(b.t * 0.22)
	b.y = b.hover_y + 8.0 * sin(b.t * 0.42)


func attack(s: Sim, b: Boss, dt: float) -> void:
	var sp := shot_speed(b)
	b.aim = aim(s, b.x, b.y)
	b.open = move_toward(b.open, 1.0 if b.enraged else 0.0, dt * 0.8)
	# in crescendo: due postazioni, poi una in più ogni dieci secondi; le canne doppie arrivano con la rabbia
	var awake := 2 + int(b.t / 10.0)
	var pause := 1.9 if b.enraged else 2.1
	var barrels := 2 if b.enraged else 1
	for i in b.parts.size():
		var p := b.parts[i]
		if not p.alive:
			continue
		p.aim = aim(s, p.x, p.y)
		if i < awake and ready(p.cooldowns, &"flak", pause, dt):
			fan(s, p.x, p.y, p.aim, barrels, 0.12, sp * 0.8)
	if ready(b.cooldowns, &"launch", 4.8 if b.enraged else 6.5, dt) and Species.brood(s, &"raptor") < Species.MAX_BROOD:
		b.launched += 1
		Spawner.carrier_jet(s, b.x + (-22.0 if b.launched % 2 == 1 else 22.0), b.y - 85.0, 72.0 + b.level * 3.0, b.launched * 1.9)
	if b.enraged and ready(b.cooldowns, &"bomb", 4.4, dt):
		b.launched += 1
		ring(s, b.x, b.y + b.core_y, 14, b.launched * 0.2, sp * 0.62, 3, b.aim + (0.5 if b.launched % 2 == 0 else -0.5))


func hull_hit(b: Boss, x: float, y: float) -> bool:
	return absf(x - b.x) < b.half_w and absf(y - b.y) < b.half_h
