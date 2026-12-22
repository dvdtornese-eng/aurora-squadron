class_name BomberBrain
extends BossBrain
## Grande bombardiere a quattro motori: tappeti di bombe, ventagli dal muso, mitragliere sui motori.


func _init() -> void:
	health = 1.05
	hover_y = 130.0
	hint = "HIT THE ENGINES!"


func setup(b: Boss) -> void:
	b.core_y = -30.0
	b.core_r = 18.0
	b.half_w = 135.0
	b.half_h = 40.0
	for o: Vector2 in [Vector2(-52, 8), Vector2(52, 8), Vector2(-96, -2), Vector2(96, -2)]:
		b.add_part(o.x, o.y, 13.0, 30 + b.level * 9)


func move(_s: Sim, b: Boss, _dt: float) -> void:
	b.x = K.W / 2.0 + 40.0 * sin(b.t * 0.3)
	b.y = b.hover_y + 12.0 * sin(b.t * 0.6)


func attack(s: Sim, b: Boss, dt: float) -> void:
	var sp := shot_speed(b)
	if ready(b.cooldowns, &"carpet", 2.2 if b.enraged else 3.2, dt):
		for i in 9:
			var k := (i - 4) / 4.0
			s.add_enemy_shot(b.x + k * 120.0, b.y + 10.0 + absf(k) * 12.0, 0.0, sp * 0.55, 5.0, true)
	if ready(b.cooldowns, &"fan", 2.2, dt):
		fan(s, b.x, b.y - 30.0, aim(s, b.x, b.y - 30.0), 5, 0.14, sp)
	for p in b.parts:
		if p.alive and ready(p.cooldowns, &"fire", 2.6, dt):
			bullet(s, p.x, p.y + 14.0, aim(s, p.x, p.y), sp * 0.9)


## Le ali sono una fascia obliqua, non un'ellisse.
func hull_hit(b: Boss, x: float, y: float) -> bool:
	return absf(y - b.y - (absf(x - b.x) * 0.36 - 20.0)) < 30.0 and absf(x - b.x) < 138.0
