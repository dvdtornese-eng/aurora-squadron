class_name ArachneBrain
extends BossBrain
## Ragno meccanico: avanza a passi, si pianta, prende la mira con gli occhi e taglia il campo con un raggio.
## Le quattro giunture sono le sue parti: senza, i passi diventano corti e lenti.


func _init() -> void:
	place = Boss.Place.LAND
	health = 1.5
	hover_y = 148.0
	hint = "WATCH THE RED LINE!"


func setup(b: Boss) -> void:
	b.core_y = 40.0
	b.core_r = 18.0
	b.half_w = 36.0
	b.half_h = 62.0
	for o: Vector2 in [Vector2(-44, -26), Vector2(44, -26), Vector2(-40, 30), Vector2(40, 30)]:
		b.add_part(o.x, o.y, 13.0, 36 + b.level * 5)


func move(s: Sim, b: Boss, dt: float) -> void:
	if b.phase != Boss.Phase.FIGHT:
		b.y = b.hover_y
		b.goal = Vector2(b.x, b.hover_y)
		return
	if b.beams.is_empty() and ready(b.cooldowns, &"walk", 2.4 if b.enraged else 3.0, dt):
		var far := 34.0 + 14.0 * b.parts_alive()
		b.goal = Vector2(clampf(b.x + clampf(s.player.x - b.x, -far, far), 80.0, K.W - 80.0), b.hover_y + 22.0 * sin(b.t * 1.7))
	b.goal.y += 9.0 * cos(b.t * 2.6) * dt      # respira sulle zampe anche mentre prende la mira
	glide(b, dt, 3.4, 130.0)


func attack(s: Sim, b: Boss, dt: float) -> void:
	var sp := shot_speed(b)
	var eyes := Vector2(b.x, b.y + b.core_y)
	b.aim = K.lerp_ang(b.aim, aim(s, b.x, b.y - 34.0), 1.0 - exp(-dt * 3.0))
	if ready(b.cooldowns, &"laser", 5.2 if b.enraged else 7.0, dt):
		b.launched += 1
		var side := 1.0 if b.launched % 2 == 0 else -1.0
		# parte di fianco al giocatore e lo rincorre piano: basta spostarsi nel verso del raggio, o passare dall'altra parte prima
		b.add_beam(Vector2(0.0, b.core_y + 8.0), aim(s, eyes.x, eyes.y) - side * 0.34, 9.0, 1.0, 1.7, side * 0.3)
	if ready(b.cooldowns, &"tail", 1.9 if b.enraged else 2.5, dt):
		var from := Vector2(b.x, b.y - 34.0) + Vector2.from_angle(b.aim) * 24.0
		fan(s, from.x, from.y, b.aim, 3, 0.22, sp * 0.9)
	for i in b.parts.size():
		var p := b.parts[i]
		if p.alive and ready(p.cooldowns, &"spark", 3.4 + i * 0.2, dt):
			fan(s, p.x, p.y, PI / 2.0 + (0.35 if p.ox < 0.0 else -0.35), 2, 0.5, sp * 0.7)
