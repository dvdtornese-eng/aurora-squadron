class_name QueenBrain
extends BossBrain
## Vespa regina: vola a otto, chiama le sue operaie e ogni tanto si tuffa verso il giocatore, dopo essersi raccolta in alto.
## Le ali sono le sue parti: più ne perde, più è lenta.

const DIVE_WARN := 0.9


func _init() -> void:
	health = 1.35
	hover_y = 144.0
	hint = "TEAR OFF THE WINGS!"
	special_name = "ROYAL DIVE"


func setup(b: Boss) -> void:
	b.core_y = 44.0
	b.core_r = 18.0
	b.half_w = 34.0
	b.half_h = 72.0
	for o: Vector2 in [Vector2(-40, -14), Vector2(40, -14), Vector2(-34, 22), Vector2(34, 22)]:
		b.add_part(o.x, o.y, 15.0, 30 + b.level * 6, "WING")
	b.add_part(0.0, -45.0, 15.0, 36 + b.level * 5, "EGG SAC")


func move(s: Sim, b: Boss, dt: float) -> void:
	if b.phase != Boss.Phase.FIGHT:
		b.y = b.hover_y
		return
	var alive := 0
	for i in 4:      # solo le ali la fanno volare
		alive += int(b.has(i))
	var dive: float = b.cooldowns.get(&"diving", -1.0)
	if dive >= 0.0:
		b.cooldowns[&"diving"] = dive + dt
		if dive < DIVE_WARN:
			b.goal = Vector2(b.x, b.hover_y - 34.0)      # si raccoglie
			b.cooldowns[&"dive_x"] = clampf(s.player.x, 60.0, K.W - 60.0)
			glide(b, dt, 3.0, 90.0)
		elif dive < DIVE_WARN + 0.85:
			b.goal = Vector2(b.cooldowns[&"dive_x"], 400.0)
			glide(b, dt, 5.0, 420.0)
		else:
			b.cooldowns[&"diving"] = -1.0
		return
	var pace := 0.55 + 0.12 * alive
	b.goal = Vector2(K.W / 2.0 + 84.0 * sin(b.t * pace), b.hover_y + 26.0 * sin(b.t * pace * 2.0))
	glide(b, dt, 2.2, 170.0)
	if alive > 0 and ready(b.cooldowns, &"dive", 7.5 if b.enraged else 10.0, dt):
		b.cooldowns[&"diving"] = 0.0


func attack(s: Sim, b: Boss, dt: float) -> void:
	var sp := shot_speed(b)
	var head := Vector2(b.x, b.y + b.core_y)
	b.aim = aim(s, head.x, head.y)
	if b.cooldowns.get(&"diving", -1.0) >= 0.0:
		return
	if ready(b.cooldowns, &"sting", 1.7 if b.enraged else 2.2, dt):
		fan(s, head.x, head.y + 14.0, b.aim, 5, 0.15, sp * 0.95)
	if ready(b.cooldowns, &"pollen", 4.2 if b.enraged else 5.6, dt):
		ring(s, b.x, b.y, 16, b.t, sp * 0.55, 3, b.aim + 0.4, 6.0)
	if b.has(4) and ready(b.cooldowns, &"brood", 5.5 if b.enraged else 7.5, dt) and Species.brood(s, &"stinger") < 3:
		b.launched += 1
		for side: float in [-1.0, 1.0]:
			Species.hatch(s, &"stinger", 2, b.x + side * 34.0, b.y - 50.0, 92.0, b.launched * 1.9 + side)


## La regina si raccoglie e piomba; dove arriva si allarga un'onda di veleno.
func special(s: Sim, b: Boss) -> float:
	b.cooldowns[&"diving"] = 0.0
	var at := Vector2(clampf(s.player.x, 60.0, K.W - 60.0), 390.0)
	for i in 1 + b.stage_n:
		var side := 1.0 if i % 2 == 0 else -1.0
		b.add_ring(at, 34.0, 135.0 * b.shot_speed, PI / 2.0 + side * 0.75, 0.4, DIVE_WARN + 0.5 + i * 0.6, 0.85)
	return 2.6 + b.stage_n * 0.6


func can_special(b: Boss) -> bool:
	return b.beams.is_empty() and b.cooldowns.get(&"diving", -1.0) < 0.0


func hull_hit(b: Boss, x: float, y: float) -> bool:
	return absf(x - b.x) < 20.0 and y > b.y - 110.0 and y < b.y + b.half_h
