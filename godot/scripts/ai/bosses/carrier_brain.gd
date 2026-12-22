class_name CarrierBrain
extends BossBrain
## Portaerei: contraerea su sei postazioni e caccia che decollano dal ponte.


func _init() -> void:
	place = Boss.Place.SEA
	health = 1.2
	hover_y = 145.0
	hint = "DISABLE THE FLIGHT DECK!"


func setup(b: Boss) -> void:
	b.core_r = 20.0
	b.half_w = 28.0
	b.half_h = 116.0
	for o: Vector2 in [Vector2(-20, -70), Vector2(20, -70), Vector2(-20, 12), Vector2(20, 12), Vector2(-20, 70), Vector2(20, 70)]:
		b.add_part(o.x, o.y, 9.0, 30 + b.level * 3)


func move(_s: Sim, b: Boss, _dt: float) -> void:
	b.x = K.W / 2.0 + 24.0 * sin(b.t * 0.22)
	b.y = b.hover_y + 8.0 * sin(b.t * 0.42)


func attack(s: Sim, b: Boss, dt: float) -> void:
	var sp := shot_speed(b)
	# in crescendo: poche postazioni, poi una in più ogni otto secondi; al primo quadro i caccia arrivano solo nella furia
	var awake := 2 + b.level / 3 + int(b.t / 8.0)
	var pause := (1.6 if b.level > 5 else 2.1) * (0.7 if b.enraged else 1.0)
	var barrels := clampi((b.level + 1) / 2, 1, 3)
	for i in b.parts.size():
		var p := b.parts[i]
		if not p.alive:
			continue
		p.aim = aim(s, p.x, p.y)
		if i < awake and ready(p.cooldowns, &"flak", pause, dt):
			fan(s, p.x, p.y, p.aim, barrels, 0.12, sp * 0.8)
	if (b.level > 1 or b.enraged) and ready(b.cooldowns, &"launch", 4.8 if b.enraged else 6.5, dt):
		var flying := 0
		for e in s.air:
			if e.from_carrier:
				flying += 1
		if flying < 4:
			b.launched += 1
			Spawner.carrier_jet(s, b.x + (-22.0 if b.launched % 2 == 1 else 22.0), b.y - 85.0, 72.0 + b.level * 3.0, b.launched * 1.9)
