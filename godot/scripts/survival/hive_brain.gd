class_name HiveBrain
extends BossBrain
## MOTHER ROT: un idrovolante diventato alveare. Dalle quattro sacche nascono zombie; rotte quelle resta il cuore.

## Zombie in volo insieme, al massimo, mentre la madre combatte.
const BROOD := 9


func _init() -> void:
	health = 1.35
	hover_y = 118.0
	hint = "BURST THE SACS!"


func setup(b: Boss) -> void:
	b.core_y = 15.0
	b.core_r = 17.0
	b.half_w = 106.0
	b.half_h = 40.0
	for o: Vector2 in [Vector2(-38, 16), Vector2(38, 16), Vector2(-67, 7), Vector2(67, 7)]:
		b.add_part(o.x, o.y, 13.0, 26 + b.level * 7)


func move(_s: Sim, b: Boss, _dt: float) -> void:
	b.x = K.W / 2.0 + 52.0 * sin(b.t * 0.32)
	b.y = b.hover_y + 10.0 * sin(b.t * 0.7)


func attack(s: Sim, b: Boss, dt: float) -> void:
	var sp := shot_speed(b)
	# un rigurgito largo e lento dalla bocca
	if ready(b.cooldowns, &"belch", 3.6, dt):
		fan(s, b.x, b.y + 88.0, aim(s, b.x, b.y + 88.0), 5 if b.level < 6 else 7, 0.2, sp * 0.62)
	# il cuore, quando è ferita, pulsa: un anello con un varco che gira
	if b.enraged and ready(b.cooldowns, &"pulse", 4.4, dt):
		b.launched += 1
		for i in 14:
			if (i + b.launched * 3) % 14 < 3:
				continue
			bullet(s, b.x, b.y + b.core_y, i / 14.0 * TAU, sp * 0.55)
	for i in b.parts.size():
		var p := b.parts[i]
		if p.alive and ready(p.cooldowns, &"birth", 5.6 + i * 0.7, dt) and s.air.size() < BROOD:
			s.survival.spawn(s, &"shrieker" if b.enraged and i > 1 else &"husk", p.x, p.y + 14.0, true)
	# senza più sacche partorisce dalla bocca
	if b.parts_alive() == 0 and ready(b.cooldowns, &"birth", 3.4, dt) and s.air.size() < BROOD:
		s.survival.spawn(s, &"husk", b.x, b.y + 90.0, true)


func hull_hit(b: Boss, x: float, y: float) -> bool:
	var dx := absf(x - b.x)
	var dy := y - b.y
	return (dx < 24.0 and dy > -80.0 and dy < 86.0) or (dx < 104.0 and dy > -20.0 and dy < 36.0 - dx * 0.16)
