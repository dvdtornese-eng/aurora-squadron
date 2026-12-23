class_name LandCruiserBrain
extends BossBrain
## Carro armato grande come una nave. Quattro torrette ai lati e un cannone centrale che prende la mira con una linea rossa
## prima di sparare: chi esce dalla linea è salvo.

const AIMING := 1.1


func _init() -> void:
	place = Boss.Place.LAND
	health = 1.2
	hover_y = 140.0
	hint = "GET OUT OF THE RED LINE!"
	special_name = "MORTAR BARRAGE"


func setup(b: Boss) -> void:
	b.core_y = 10.0
	b.core_r = 21.0
	b.half_w = 62.0
	b.half_h = 92.0
	for o: Vector2 in [Vector2(-44, -58), Vector2(44, -58), Vector2(-44, 40), Vector2(44, 40)]:
		b.add_part(o.x, o.y, 13.0, 32 + b.level * 3, "TURRET")
	b.add_part(0.0, -40.0, 15.0, 36 + b.level * 3, "MORTAR")


func move(_s: Sim, b: Boss, _dt: float) -> void:
	b.x = K.W / 2.0 + 40.0 * sin(b.t * 0.24)
	b.y = b.hover_y + 16.0 * sin(b.t * 0.37)


func attack(s: Sim, b: Boss, dt: float) -> void:
	var sp := shot_speed(b)
	var gun := Vector2(b.x, b.y + b.core_y)
	var locked := not b.beams.is_empty()
	if not locked:
		b.aim = K.lerp_ang(b.aim, aim(s, gun.x, gun.y), 1.0 - exp(-dt * 2.4))
		if b.cooldowns.has(&"shell"):
			_shell(s, b, gun, sp)
		elif ready(b.cooldowns, &"main", 3.4 if b.enraged else 4.8, dt):
			b.add_beam(Vector2(0.0, b.core_y), b.aim, 3.0, AIMING, 0.0)      # solo la mira: il raggio non brucia
			b.cooldowns[&"shell"] = 1.0
	for i in b.parts.size():
		var p := b.parts[i]
		if not p.alive:
			continue
		p.aim = K.lerp_ang(p.aim, aim(s, p.x, p.y), 1.0 - exp(-dt * 4.0))
		if ready(p.cooldowns, &"fire", (2.0 if b.enraged else 2.7) + i * 0.13, dt):
			bullet(s, p.x + cos(p.aim) * 14.0, p.y + sin(p.aim) * 14.0, p.aim, sp * 0.85)


## La granata e le schegge che la seguono.
func _shell(s: Sim, b: Boss, gun: Vector2, sp: float) -> void:
	b.cooldowns.erase(&"shell")
	var mouth := gun + Vector2.from_angle(b.aim) * 46.0
	bullet(s, mouth.x, mouth.y, b.aim, sp * 1.7, 9.0)
	for side: float in ([-0.34, 0.34] if not b.enraged else [-0.5, -0.26, 0.26, 0.5]):
		bullet(s, mouth.x, mouth.y, b.aim + side, sp * 0.95)


func can_special(b: Boss) -> bool:
	return b.beams.is_empty() and b.has(4)


## Una salva di mortaio: il primo colpo dove si è adesso, gli altri tutto intorno, uno dopo l'altro.
func special(s: Sim, b: Boss) -> float:
	var from := Vector2(b.x, b.y + b.core_y)
	var me := Vector2(s.player.x, s.player.y)
	var n := 5 + b.stage_n * 2
	b.add_zone(on_field(s, me), from, 32.0, 0.0, 1.2)
	for i in n:
		var a := i * TAU / n + b.launched
		b.add_zone(on_field(s, me + Vector2.from_angle(a) * (78.0 + 22.0 * (i % 2))), from, 28.0, 0.25 + i * 0.2, 1.15)
	b.launched += 1
	return 1.6 + n * 0.2


func hull_hit(b: Boss, x: float, y: float) -> bool:
	return absf(x - b.x) < b.half_w and absf(y - b.y) < b.half_h
