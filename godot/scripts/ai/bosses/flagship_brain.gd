class_name FlagshipBrain
extends BossBrain
## L'ammiraglia, l'unica portaerei della campagna: contraerea, caccia dal ponte e, al centro, la bomba che cambierà il mondo.
## Quando è infuriata la bomba comincia a scaricarsi in cerchi, sempre con un varco.


func _init() -> void:
	place = Boss.Place.SEA
	health = 1.2
	hover_y = 150.0
	hint = "THE BOMB IS ON DECK. HIT IT!"
	special_name = "AIR STRIKE"


func setup(b: Boss) -> void:
	b.core_y = -6.0
	b.core_r = 21.0
	b.half_w = 42.0
	b.half_h = 134.0
	for o: Vector2 in [Vector2(-34, -78), Vector2(34, -78), Vector2(-34, 6), Vector2(34, 6), Vector2(-34, 84), Vector2(34, 84)]:
		b.add_part(o.x, o.y, 11.0, 30 + b.level * 3, "FLAK GUN")
	b.add_part(0.0, -112.0, 13.0, 36 + b.level * 3, "CATAPULT")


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
	if b.has(6) and ready(b.cooldowns, &"launch", 4.8 if b.enraged else 6.5, dt) and Species.brood(s, &"raptor") < Species.MAX_BROOD:
		b.launched += 1
		Spawner.carrier_jet(s, b.x + (-22.0 if b.launched % 2 == 1 else 22.0), b.y - 85.0, 72.0 + b.level * 3.0, b.launched * 1.9)
	if b.enraged and ready(b.cooldowns, &"bomb", 4.4, dt):
		b.launched += 1
		ring(s, b.x, b.y + b.core_y, 14, b.launched * 0.2, sp * 0.62, 3, b.aim + (0.5 if b.launched % 2 == 0 else -0.5))


func can_special(b: Boss) -> bool:
	return b.beams.is_empty() and b.has(6)


## I bombardieri del ponte passano sul campo: tre colonne di scoppi che corrono verso il basso.
func special(s: Sim, b: Boss) -> float:
	var mid := clampf(s.player.x, 70.0, K.W - 70.0)
	var lanes: Array[float] = [mid, mid - 120.0, mid + 120.0]
	for c in lanes.size():
		if lanes[c] < 20.0 or lanes[c] > K.W - 20.0:
			continue
		for i in 5:
			var at := Vector2(lanes[c], s.field_h - 330.0 + i * 74.0)
			b.add_zone(at, Vector2(at.x, -40.0), 27.0, c * 0.35 + i * 0.17, 1.15)
	if b.stage_n > 0:      # il secondo passaggio batte dove prima si stava al sicuro
		for c: float in [-60.0, 60.0]:
			if mid + c > 20.0 and mid + c < K.W - 20.0:
				for i in 5:
					var at := Vector2(mid + c, s.field_h - 330.0 + i * 74.0)
					b.add_zone(at, Vector2(at.x, -40.0), 27.0, 1.7 + i * 0.17, 1.15)
		return 3.6
	return 2.6


func hull_hit(b: Boss, x: float, y: float) -> bool:
	return absf(x - b.x) < b.half_w and absf(y - b.y) < b.half_h
