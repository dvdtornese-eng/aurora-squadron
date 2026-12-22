class_name CarrionBrain
extends BossBrain
## THE CARRION KING: uno scheletro d'uccello grande come un bombardiere. Lancia penne, chiama urlatori e si butta sul giocatore.

## Secondi di una picchiata: prima sale e avverte, poi scende e torna su.
const DIVE_TIME := 3.0
const WARN_SHARE := 0.3
const BROOD := 7


func _init() -> void:
	health = 1.45
	hover_y = 112.0
	hint = "AIM FOR THE SKULL!"


func setup(b: Boss) -> void:
	b.core_y = 54.0
	b.core_r = 15.0
	b.half_w = 95.0
	b.half_h = 40.0
	for side: int in [-1, 1]:      # le giunture delle ali
		var p := b.add_part(side * 46.0, 45.0, 13.0, 40 + b.level * 9)
		p.side = side


func move(_s: Sim, b: Boss, dt: float) -> void:
	var x := K.W / 2.0 + 66.0 * sin(b.t * 0.45)
	var y := b.hover_y + 12.0 * sin(b.t * 0.9)
	var left: float = b.cooldowns.get(&"diving", 0.0)
	if left > 0.0:
		b.cooldowns[&"diving"] = left - dt
		var k := 1.0 - left / DIVE_TIME
		if k < WARN_SHARE:
			y -= 26.0 * sin(k / WARN_SHARE * PI / 2.0)
		else:
			var q := (k - WARN_SHARE) / (1.0 - WARN_SHARE)
			var down := sin(q * PI)
			y += 300.0 * down - 26.0 * (1.0 - q)
			x = lerpf(x, b.cooldowns.get(&"prey", x), sqrt(maxf(0.0, down)))
	b.x += (x - b.x) * (1.0 - exp(-dt * 5.0))
	b.y = y


func attack(s: Sim, b: Boss, dt: float) -> void:
	var sp := shot_speed(b)
	var diving := float(b.cooldowns.get(&"diving", 0.0)) > 0.0
	if not diving and ready(b.cooldowns, &"dive", 8.5 if b.enraged else 11.0, dt):
		b.cooldowns[&"diving"] = DIVE_TIME
		b.cooldowns[&"prey"] = clampf(s.player.x, 70.0, K.W - 70.0)
		s.say("IT DIVES!", DIVE_TIME * WARN_SHARE + 0.3)
		return
	if diving:
		return
	# ogni ala ancora intera scaglia un ventaglio di penne, una dopo l'altra
	for p in b.parts:
		if p.alive and ready(p.cooldowns, &"feathers", 3.4 if p.side < 0 else 3.9, dt):
			for i in 5:
				bullet(s, p.x + p.side * i * 9.0, p.y - i * 7.0, PI / 2.0 - p.side * (0.32 - i * 0.13), sp * (0.8 + i * 0.05), 4.0)
	if ready(b.cooldowns, &"stare", 2.7, dt):
		fan(s, b.x, b.y + 70.0, aim(s, b.x, b.y + 70.0), 5 if b.enraged else 3, 0.12, sp)
	if ready(b.cooldowns, &"call", 7.5, dt) and s.air.size() < BROOD:
		for side: float in [-1.0, 1.0]:
			s.survival.spawn(s, &"shrieker", K.W / 2.0 + side * 130.0, -30.0)
		if b.parts_alive() == 0:
			s.survival.spawn(s, &"wraith", b.x, b.y + 60.0, true)


func hull_hit(b: Boss, x: float, y: float) -> bool:
	var dx := absf(x - b.x)
	var dy := y - b.y
	return (dx < 14.0 and absf(dy) < 78.0) or (dx < 92.0 and dy < 46.0 - absf(dx - 46.0) * 0.8 and dy > -34.0 + dx * 0.2)
