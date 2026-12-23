class_name OverseerBrain
extends BossBrain
## Fabbrica volante, boss finale delle macchine. Quattro ventole la tengono su, un portello sforna droni, l'occhio al centro
## gira due bracci di fuoco. Infuriata i bracci sono tre e due raggi chiudono i lati.


func _init() -> void:
	health = 1.5
	hover_y = 148.0
	hint = "STOP THE FANS, THEN THE EYE!"
	special_name = "LASER GRID"


func setup(b: Boss) -> void:
	b.core_y = 14.0
	b.core_r = 22.0
	b.half_w = 72.0
	b.half_h = 88.0
	for o: Vector2 in [Vector2(-88, -50), Vector2(88, -50), Vector2(-88, 50), Vector2(88, 50)]:
		b.add_part(o.x, o.y, 19.0, 44 + b.level * 5, "FAN")
	b.add_part(0.0, 70.0, 15.0, 40 + b.level * 5, "DRONE HATCH")


func move(_s: Sim, b: Boss, _dt: float) -> void:
	b.x = K.W / 2.0 + 34.0 * sin(b.t * 0.31)
	b.y = b.hover_y + 10.0 * sin(b.t * 0.55)


func attack(s: Sim, b: Boss, dt: float) -> void:
	var sp := shot_speed(b)
	var eye := Vector2(b.x, b.y + b.core_y)
	b.aim = aim(s, eye.x, eye.y)
	var beat := fmod(b.t, 9.0)
	if beat < 3.2:
		if ready(b.cooldowns, &"spin", 0.28 if b.enraged else 0.38, dt):
			var arms := 3 if b.enraged else 2
			for i in arms:
				bullet(s, eye.x, eye.y, b.t * 0.9 * (1.0 if int(b.t / 9.0) % 2 == 0 else -1.0) + i * TAU / arms, sp * 0.68)
	elif ready(b.cooldowns, &"fan", 2.0 if b.enraged else 2.6, dt):
		fan(s, eye.x, eye.y + 16.0, b.aim, 5, 0.16, sp * 0.9)
	for i in 4:
		var p := b.parts[i]
		if p.alive and ready(p.cooldowns, &"fire", 3.5 + i * 0.17, dt):
			fan(s, p.x, p.y + 14.0, aim(s, p.x, p.y), 2, 0.14, sp * 0.8)
	if b.has(4) and ready(b.cooldowns, &"drones", 5.5 if b.enraged else 7.0, dt) and Species.brood(s, &"drone") < 4:
		b.launched += 1
		for side: float in [-1.0, 1.0]:
			Species.hatch(s, &"drone", 2, b.x + side * 26.0, b.y + 78.0, 70.0, b.launched * 1.9 + side)
	if b.enraged and ready(b.cooldowns, &"walls", 8.0, dt):
		for side: float in [-1.0, 1.0]:
			b.add_beam(Vector2(side * 88.0, 60.0), PI / 2.0, 10.0, 1.1, 2.2, side * -0.05)


## Una griglia di raggi: due passate, la seconda batte le colonne lasciate libere dalla prima.
func special(_s: Sim, b: Boss) -> float:
	var passes := 2 + mini(b.stage_n, 1)
	for k in passes:
		var shift := 0.0 if k % 2 == 0 else 36.0
		for i in 5:
			var x := 18.0 + shift + i * 72.0
			if x < K.W - 8.0:
				b.add_beam(Vector2(x - b.x, 8.0 - b.y), PI / 2.0, 14.0, 1.1 + k * 1.15, 0.55)
	return 1.5 + passes * 1.15


func hull_hit(b: Boss, x: float, y: float) -> bool:
	return absf(x - b.x) < b.half_w and absf(y - b.y) < b.half_h
