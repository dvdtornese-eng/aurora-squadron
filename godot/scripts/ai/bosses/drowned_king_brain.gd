class_name DrownedKingBrain
extends BossBrain
## Una corazzata affondata e un granchio cresciuti in un corpo solo. Due chele che scattano, due torri arrugginite che ancora
## sparano, e nel ventre un forno di luce verde.

const REST: Array[Vector2] = [Vector2(-74, 58), Vector2(74, 58)]
const ROOT: Array[Vector2] = [Vector2(-44, 22), Vector2(44, 22)]


func _init() -> void:
	place = Boss.Place.SEA
	health = 1.25
	hover_y = 150.0
	hint = "BREAK THE CLAWS!"
	special_name = "ANCHOR SLAM"


func setup(b: Boss) -> void:
	b.core_y = 14.0
	b.core_r = 19.0
	b.half_w = 34.0
	b.half_h = 104.0
	for i in REST.size():
		var claw := b.add_part(REST[i].x, REST[i].y, 20.0, 50 + b.level * 7, "CLAW")
		claw.free = true
		claw.root = ROOT[i]
	b.add_part(0.0, -62.0, 14.0, 34 + b.level * 4, "TOWER")
	b.add_part(0.0, -34.0, 14.0, 34 + b.level * 4, "TOWER")


func move(s: Sim, b: Boss, dt: float) -> void:
	b.x = K.W / 2.0 + 46.0 * sin(b.t * 0.36)
	b.y = b.hover_y + 14.0 * sin(b.t * 0.5)
	var striker: Boss.Part = null
	if b.phase == Boss.Phase.FIGHT:
		striker = next_striker(b, 2.3 if b.enraged else 3.4, dt)
	for i in REST.size():
		var p := b.parts[i]
		if not p.alive:
			continue
		var f := b.t * 1.3 + i * PI
		reach(s, b, p, REST[i] + Vector2(cos(f) * 9.0, sin(f) * 11.0), p == striker, 270.0, dt)
		var out := (p.to if p.strike >= 0.0 else Vector2(b.x, b.y + 260.0)) - (Vector2(b.x, b.y) + p.root)
		p.aim = K.lerp_ang(p.aim, out.angle(), 1.0 - exp(-dt * 6.0))


func attack(s: Sim, b: Boss, dt: float) -> void:
	var sp := shot_speed(b)
	for i in [2, 3]:
		var p := b.parts[i]
		if not p.alive:
			continue
		p.aim = K.lerp_ang(p.aim, aim(s, p.x, p.y), 1.0 - exp(-dt * 3.0))
		if ready(p.cooldowns, &"fire", 1.7 if b.enraged else 2.3, dt):
			fan(s, p.x + cos(p.aim) * 18.0, p.y + sin(p.aim) * 18.0, p.aim, 3, 0.1, sp * 0.95)
	if ready(b.cooldowns, &"tide", 4.6 if b.enraged else 6.2, dt):
		# un'onda larga quanto il campo, con un varco che cambia posto
		b.launched += 1
		var hole := 1 + (b.launched * 2) % 5
		for i in 8:
			if i != hole and i != hole + 1:
				s.add_enemy_shot(b.x + (i - 3.5) * 17.0, b.y + 70.0 - absf(i - 3.5) * 5.0, (i - 3.5) * 13.0, sp * 0.62, 5.0, true)
	if b.enraged and ready(b.cooldowns, &"acid", 0.34, dt):
		var a := b.t * 1.7
		for i in 2:
			bullet(s, b.x, b.y + b.core_y, a + i * PI, sp * 0.6)


## Batte le chele in acqua: onde ad anello, una dopo l'altra, col varco che si sposta.
func special(s: Sim, b: Boss) -> float:
	rings(s, b, Vector2(b.x, b.y + 40.0), 2 + b.stage_n, 120.0, 0.95, -0.2, 0.24)
	return 2.4 + b.stage_n * 0.9
