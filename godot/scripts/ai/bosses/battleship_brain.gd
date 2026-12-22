class_name BattleshipBrain
extends BossBrain
## Corazzata: sei torri che tirano a ventaglio e bordate dello scafo.


func _init() -> void:
	hover_y = 150.0
	hint = "DISABLE THE MAIN BATTERIES!"


func setup(b: Boss) -> void:
	b.core_r = 18.0
	b.half_w = 32.0
	b.half_h = 90.0
	for o: Vector2 in [Vector2(-20, -46), Vector2(20, -46), Vector2(-20, 6), Vector2(20, 6), Vector2(-20, 54), Vector2(20, 54)]:
		b.add_part(o.x, o.y, 11.0, 34 + b.level * 10)


func move(_s: Sim, b: Boss, _dt: float) -> void:
	b.x = K.W / 2.0 + 34.0 * sin(b.t * 0.22)
	b.y = b.hover_y + 7.0 * sin(b.t * 0.4)


func attack(s: Sim, b: Boss, dt: float) -> void:
	var sp := shot_speed(b)
	for p in b.parts:
		if not p.alive:
			continue
		p.aim = aim(s, p.x, p.y)
		if ready(p.cooldowns, &"fire", 1.35 if b.enraged else 2.0, dt):
			fan(s, p.x + cos(p.aim) * 12.0, p.y + sin(p.aim) * 12.0, p.aim, 3, 0.1, sp * 0.85)
	if ready(b.cooldowns, &"salvo", 2.4 if b.enraged else 3.6, dt):
		fan(s, b.x, b.y + 80.0, aim(s, b.x, b.y + 80.0), 7, 0.11, sp * 0.72)
