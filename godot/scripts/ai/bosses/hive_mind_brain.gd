class_name HiveMindBrain
extends BossBrain
## La nave madre, ultimo scontro. Sei nodi la nutrono e il guscio protegge l'occhio; quando ne restano due, o quando si infuria,
## il guscio si apre: l'occhio è scoperto, ma guarda con un raggio.


func _init() -> void:
	health = 1.7
	pace = 1.2
	haste = 1.15
	crowd = 2
	hover_y = 144.0
	hint = "CUT THE NODES TO OPEN THE SHELL!"
	special_name = "NOVA PULSE"


func setup(b: Boss) -> void:
	b.core_y = 18.0
	b.core_r = 25.0
	b.half_w = 112.0
	b.half_h = 78.0
	b.guarded = true
	for o: Vector2 in [Vector2(-104, -10), Vector2(104, -10), Vector2(-74, 44), Vector2(74, 44), Vector2(-40, -62), Vector2(40, -62)]:
		b.add_part(o.x, o.y, 16.0, 34 + b.level * 4, "NODE")


func move(_s: Sim, b: Boss, dt: float) -> void:
	b.x = K.W / 2.0 + 24.0 * sin(b.t * 0.27)
	b.y = b.hover_y + 12.0 * sin(b.t * 0.44)
	var bare := b.enraged or b.parts_alive() <= 2
	b.open = move_toward(b.open, 1.0 if bare else 0.0, dt * 0.7)
	b.guarded = b.open < 0.5


func attack(s: Sim, b: Boss, dt: float) -> void:
	var sp := shot_speed(b)
	var eye := Vector2(b.x, b.y + b.core_y)
	b.aim = K.lerp_ang(b.aim, aim(s, eye.x, eye.y), 1.0 - exp(-dt * 4.0))
	# i nodi sparano a coppie, a turno
	var turn := int(b.t / 1.2) % 3
	for i in b.parts.size():
		var p := b.parts[i]
		if p.alive and i / 2 == turn and ready(p.cooldowns, &"fire", 1.6, dt):
			fan(s, p.x, p.y, aim(s, p.x, p.y), 3, 0.16, sp * 0.85)
	if ready(b.cooldowns, &"pulse", 3.6 if b.enraged else 4.6, dt):
		b.launched += 1
		ring(s, b.x, b.y - 30.0, 20, b.launched * 0.16, sp * 0.56, 3, b.aim + (0.45 if b.launched % 2 == 0 else -0.45))
	if ready(b.cooldowns, &"brood", 7.0 if b.enraged else 9.0, dt) and Species.brood(s, &"wisp") < 4:
		for side: float in [-1.0, 1.0]:
			Species.hatch(s, &"wisp", 1, b.x + side * 58.0, b.y + 60.0, 78.0, b.t + side)
	if b.guarded:
		return
	if ready(b.cooldowns, &"gaze", 5.4, dt):
		chase_beam(s, b, Vector2(0.0, b.core_y), 12.0, 1.9)
	if b.beams.is_empty() and ready(b.cooldowns, &"spiral", 0.42, dt):
		for i in 2:
			bullet(s, eye.x, eye.y, b.t * 1.3 + i * PI, sp * 0.6)


## Tre onde dalla nave madre: il varco gira, e va seguito.
func special(s: Sim, b: Boss) -> float:
	rings(s, b, Vector2(b.x, b.y + b.core_y), 3 + b.stage_n, 130.0, 0.72, 0.2, 0.23)
	return 2.4 + b.stage_n * 0.7
