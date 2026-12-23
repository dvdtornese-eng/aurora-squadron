class_name OctopusBrain
extends BossBrain
## Octopus, chi muoveva i fili di tutto: un polpo in una macchina volante a otto bracci. Arriva dopo Hive Mind (quadro 11).
## Quattro bracci colpiscono e si possono tagliare; la celata dell'elmo lo ripara a metà, e si apre quando guarda: è il momento.

const REST: Array[Vector2] = [Vector2(-124, 56), Vector2(124, 56), Vector2(-74, 122), Vector2(74, 122)]
const ROOT: Array[Vector2] = [Vector2(-52, 19), Vector2(52, 19), Vector2(-28, 44), Vector2(28, 44)]
## Secondi con la celata chiusa e aperta.
const CLOSED := 5.2
const OPEN := 3.2


func _init() -> void:
	health = 0.75
	pace = 1.1
	crowd = 1
	hover_y = 148.0
	hint = "CUT THE ARMS, STRIKE WHEN THE VISOR OPENS!"
	special_name = "INK STORM"


func setup(b: Boss) -> void:
	b.core_y = 10.0
	b.core_r = 26.0
	b.half_w = 66.0
	b.half_h = 62.0
	b.guarded = true
	for i in REST.size():
		var arm := b.add_part(REST[i].x, REST[i].y, 17.0, 30 + b.level * 3)
		arm.free = true
		arm.root = ROOT[i]
	for side: float in [-1.0, 1.0]:
		b.add_part(side * 14.0, 62.0, 11.0, 24 + b.level * 3, "INK JET")


func move(s: Sim, b: Boss, dt: float) -> void:
	if b.phase == Boss.Phase.ENTER:
		b.x = K.W / 2.0
		b.y = b.hover_y
		b.goal = Vector2(b.x, b.y)
	else:
		b.goal = Vector2(K.W / 2.0 + 74.0 * sin(b.t * 0.52), hover_y + 22.0 * sin(b.t * 1.04))
		if not b.beams.is_empty():
			b.goal = Vector2(b.x, b.y)
		glide(b, dt, 2.2, 74.0)
	var arms := 0
	for i in REST.size():
		arms += int(b.has(i))
	var bare := arms == 0 or fmod(b.t, CLOSED + OPEN) > (CLOSED * 0.7 if b.enraged else CLOSED)
	b.open = move_toward(b.open, 1.0 if bare else 0.0, dt * 2.4)
	b.guarded = b.open < 0.5
	var striker: Boss.Part = null
	if b.phase == Boss.Phase.FIGHT:
		striker = next_striker(b, 2.2 if b.enraged else 3.2, dt)
	for i in REST.size():
		var p := b.parts[i]
		if not p.alive:
			continue
		var f := b.t * 1.6 + i * 1.9
		reach(s, b, p, REST[i] + Vector2(cos(f) * 17.0, sin(f * 1.2) * 15.0), p == striker, 320.0, dt)
		var out := (p.to if p.strike >= 0.0 else Vector2(p.x * 2.0 - b.x, p.y + 90.0)) - (Vector2(b.x, b.y) + p.root)
		p.aim = K.lerp_ang(p.aim, out.angle(), 1.0 - exp(-dt * 6.0))


func attack(s: Sim, b: Boss, dt: float) -> void:
	var sp := shot_speed(b)
	var eyes := Vector2(b.x, b.y + b.core_y)
	b.aim = aim(s, eyes.x, eyes.y)
	# inchiostro dalle due bocche, una per volta
	if ready(b.cooldowns, &"ink", 1.5 if b.enraged else 2.1, dt):
		b.launched += 1
		var x := b.x + (14.0 if b.launched % 2 == 0 else -14.0)
		if b.has(REST.size() + (1 if b.launched % 2 == 0 else 0)):
			fan(s, x, b.y + 62.0, aim(s, x, b.y + 62.0), 3, 0.15, sp * 0.82)
	# gli ingranaggi lanciano un cerchio con un varco
	if ready(b.cooldowns, &"gears", 4.2 if b.enraged else 5.4, dt):
		ring(s, b.x, b.y - 36.0, 14, b.t, sp * 0.55, 3, aim(s, b.x, b.y - 36.0))
	# tira i fili: ai suoi ordini accorrono
	if ready(b.cooldowns, &"puppets", 7.5 if b.enraged else 10.0, dt) and Species.brood(s, &"wisp") < 3:
		for side: float in [-1.0, 1.0]:
			Species.hatch(s, &"wisp", 1, b.x + side * 70.0, b.y + 20.0, 80.0, b.t + side)
	if b.guarded:
		return
	if ready(b.cooldowns, &"gaze", 4.6, dt):
		chase_beam(s, b, Vector2(0.0, b.core_y), 11.0, 1.6)
	if b.beams.is_empty() and ready(b.cooldowns, &"spiral", 0.3, dt):
		for i in 2:
			bullet(s, eyes.x, eyes.y, b.t * 2.0 + i * PI, sp * 0.58)


## Macchie d'inchiostro a scacchiera: prima le une, poi le altre.
func special(s: Sim, b: Boss) -> float:
	var passes := 2 + mini(b.stage_n, 1)
	var from := Vector2(b.x, b.y + 62.0)
	for k in passes:
		for row in 4:
			for col in 4:
				if (row + col + k) % 2 == 0:
					var at := Vector2(45.0 + col * 90.0, s.field_h - 320.0 + row * 92.0)
					b.add_zone(on_field(s, at), from, 34.0, k * 1.3 + row * 0.06, 1.3)
	return 1.6 + passes * 1.3
