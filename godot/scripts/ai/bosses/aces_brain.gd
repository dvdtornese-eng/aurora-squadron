class_name AcesBrain
extends BossBrain
## Coppia di assi: due grandi caccia che si incrociano; quando ne resta uno accelera.


func _init() -> void:
	hover_y = 150.0
	hint = "TWO TARGETS!"


func setup(b: Boss) -> void:
	b.sum_parts = true
	b.core_r = 0.0
	b.half_w = 1.0
	b.half_h = 1.0
	for side: int in [-1, 1]:
		var p := b.add_part(0.0, 0.0, 30.0, 140.0 + b.level * 8)
		p.side = side
		p.free = true


func move(_s: Sim, b: Boss, dt: float) -> void:
	var t := b.t * 0.6 * (1.5 if b.parts_alive() == 1 else 1.0)
	for p in b.parts:
		p.x = K.W / 2.0 + p.side * 100.0 * sin(t)
		p.y = b.hover_y + 36.0 * sin(t * 2.0 + (PI if p.side > 0 else 0.0))
		var from := p.x if is_nan(p.prev_x) else p.prev_x
		p.tilt = lerpf(p.tilt, clampf((p.x - from) / maxf(dt, 0.0001) / 220.0, -1.0, 1.0) * 0.3, 0.1)
		p.prev_x = p.x
	b.x = K.W / 2.0
	b.y = b.hover_y


func attack(s: Sim, b: Boss, dt: float) -> void:
	var sp := shot_speed(b)
	var alone := b.parts_alive() == 1
	# al quadro 2 un ventaglio stretto e basta; la raffica arriva quando resta un asso solo
	for p in b.parts:
		if not p.alive:
			continue
		if ready(p.cooldowns, &"fan", 1.5 if alone else 2.4, dt):
			fan(s, p.x, p.y + 20.0, aim(s, p.x, p.y), 5 if b.level > 2 else 3, 0.13, sp)
		if (alone or b.level > 2) and ready(p.cooldowns, &"burst", 1.7 if alone else 2.7, dt):
			fan(s, p.x, p.y + 18.0, aim(s, p.x, p.y), 7, 0.09, sp * 0.9)


func hull_hit(_b: Boss, _x: float, _y: float) -> bool:
	return false
