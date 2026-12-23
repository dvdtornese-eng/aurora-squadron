class_name HammerheadBrain
extends BossBrain
## Elicottero robot a due rotori: insegue il giocatore di lato, si inclina, e ogni tanto attraversa il campo con una cortina di fuoco.


func _init() -> void:
	health = 1.45
	pace = 1.25
	crowd = 1
	hover_y = 144.0
	hint = "TAKE OUT THE ROTORS!"
	special_name = "ROCKET RAIN"


func setup(b: Boss) -> void:
	b.core_y = 52.0
	b.core_r = 17.0
	b.half_w = 92.0
	b.half_h = 40.0
	for o: Vector2 in [Vector2(-66, -14), Vector2(66, -14)]:
		b.add_part(o.x, o.y, 17.0, 46 + b.level * 6, "ROTOR")
	for o: Vector2 in [Vector2(-28, 40), Vector2(28, 40)]:
		b.add_part(o.x, o.y, 12.0, 30 + b.level * 5, "GUN POD")


func move(s: Sim, b: Boss, dt: float) -> void:
	if b.phase != Boss.Phase.FIGHT:
		b.y = b.hover_y
		return
	var sweep: float = b.cooldowns.get(&"sweeping", -1.0)
	if sweep >= 0.0:
		b.cooldowns[&"sweeping"] = sweep + dt
		var side := 1.0 if b.launched % 2 == 0 else -1.0
		b.goal = Vector2(K.W / 2.0 + side * (96.0 if sweep < 1.3 else -110.0), b.hover_y - 6.0)
		glide(b, dt, 2.4, 190.0 if sweep < 1.3 else 118.0)
		if sweep > 3.3:
			b.cooldowns[&"sweeping"] = -1.0
		return
	# un rotore in meno: arranca
	var limp := 1.0 if b.parts[0].alive and b.parts[1].alive else 0.6
	b.goal = Vector2(clampf(s.player.x + 46.0 * sin(b.t * 0.9), 96.0, K.W - 96.0), b.hover_y + 16.0 * sin(b.t * 0.8))
	glide(b, dt, 1.5, 120.0 * limp)
	if ready(b.cooldowns, &"sweep", 8.0 if b.enraged else 10.5, dt):
		b.launched += 1
		b.cooldowns[&"sweeping"] = 0.0


func attack(s: Sim, b: Boss, dt: float) -> void:
	var sp := shot_speed(b)
	var eye := Vector2(b.x, b.y + b.core_y)
	b.aim = aim(s, eye.x, eye.y)
	var sweep: float = b.cooldowns.get(&"sweeping", -1.0)
	for i in [2, 3]:
		var p := b.parts[i]
		if not p.alive:
			continue
		p.aim = K.lerp_ang(p.aim, PI / 2.0 if sweep >= 0.0 else aim(s, p.x, p.y), 1.0 - exp(-dt * 4.0))
		if sweep > 1.3:
			if ready(p.cooldowns, &"curtain", 0.24, dt):
				bullet(s, p.x, p.y + 16.0, PI / 2.0, sp * 1.25)
		elif sweep < 0.0 and _burst(p, dt, 1.6 if b.enraged else 2.2):
			bullet(s, p.x + cos(p.aim) * 16.0, p.y + sin(p.aim) * 16.0, p.aim, sp * 1.15)
	if sweep < 0.0 and ready(b.cooldowns, &"fan", 2.1 if b.enraged else 2.8, dt):
		fan(s, eye.x, eye.y + 10.0, b.aim, 5, 0.17, sp * 0.8)
	for i in 2:      # razzi lenti dai castelli dei rotori
		var p := b.parts[i]
		if p.alive and ready(p.cooldowns, &"rocket", 5.2 + i, dt):
			bullet(s, p.x, p.y + 18.0, aim(s, p.x, p.y), sp * 0.6, 7.0)


## Raffiche di tre colpi, poi una pausa.
static func _burst(p: Boss.Part, dt: float, pause: float) -> bool:
	var left: float = p.cooldowns.get(&"gun", pause * 0.5) - dt
	p.cooldowns[&"gun"] = left
	if left > 0.0:
		return false
	var n: float = p.cooldowns.get(&"shots", 0.0) + 1.0
	p.cooldowns[&"shots"] = fmod(n, 3.0)
	p.cooldowns[&"gun"] = 0.13 if n < 3.0 else pause
	return true


## Razzi a tappeto in diagonale, dai due castelli dei rotori.
func special(s: Sim, b: Boss) -> float:
	var side := 1.0 if s.player.x > K.W / 2.0 else -1.0
	var passes := 1 + mini(b.stage_n, 1)
	for k in passes:
		for i in 7:
			var x := K.W / 2.0 + side * (150.0 - i * 50.0)
			var y := s.field_h - 270.0 + i * 38.0 if k == 0 else s.field_h - 42.0 - i * 38.0
			var from := Vector2(b.x + (66.0 if i % 2 == 0 else -66.0), b.y)
			b.add_zone(on_field(s, Vector2(x, y)), from, 30.0, i * 0.16 + k * 1.3, 1.2)
	if b.stage_n > 1:
		b.add_zone(on_field(s, Vector2(s.player.x, s.player.y)), Vector2(b.x, b.y + 50.0), 34.0, 2.6, 1.1)
	return 1.4 + passes * 1.3


func can_special(b: Boss) -> bool:
	return b.beams.is_empty() and b.cooldowns.get(&"sweeping", -1.0) < 0.0


func hull_hit(b: Boss, x: float, y: float) -> bool:
	var dx := absf(x - b.x)
	var dy := y - b.y
	return dx < 22.0 and dy > -84.0 and dy < 66.0 or dx < b.half_w and dy > -34.0 and dy < 10.0
