class_name KrakenBrain
extends BossBrain
## Piovra mutante: quattro tentacoli che si caricano e frustano dove si trova il giocatore, e una bocca che sputa inchiostro.

## Dove riposano le punte e dove si attaccano, rispetto al centro.
const REST: Array[Vector2] = [Vector2(-112, 44), Vector2(112, 44), Vector2(-66, 112), Vector2(66, 112)]
const ROOT: Array[Vector2] = [Vector2(-40, 10), Vector2(40, 10), Vector2(-26, 40), Vector2(26, 40)]


func _init() -> void:
	place = Boss.Place.SEA
	health = 1.35
	hover_y = 136.0
	hint = "DODGE THE ARMS, CUT THEM OFF!"


func setup(b: Boss) -> void:
	b.core_y = 24.0
	b.core_r = 19.0
	b.half_w = 54.0
	b.half_h = 68.0
	for i in REST.size():
		var p := b.add_part(REST[i].x, REST[i].y, 16.0, 34 + b.level * 6)
		p.free = true
		p.root = ROOT[i]


func move(s: Sim, b: Boss, dt: float) -> void:
	b.x = K.W / 2.0 + 34.0 * sin(b.t * 0.33)
	b.y = b.hover_y + 12.0 * sin(b.t * 0.7)
	var striker: Boss.Part = null
	if b.phase == Boss.Phase.FIGHT:
		striker = next_striker(b, 2.5 if b.enraged else 3.6, dt)
	for i in b.parts.size():
		var p := b.parts[i]
		if not p.alive:
			continue
		var f := b.t * 1.1 + i * 1.7
		reach(s, b, p, REST[i] + Vector2(cos(f) * 15.0, sin(f * 1.3) * 13.0), p == striker, 330.0, dt)


func attack(s: Sim, b: Boss, dt: float) -> void:
	var sp := shot_speed(b)
	var mouth := Vector2(b.x, b.y + b.core_y)
	b.aim = aim(s, mouth.x, mouth.y)
	if ready(b.cooldowns, &"ink", 2.1 if b.enraged else 2.8, dt):
		fan(s, mouth.x, mouth.y + 14.0, b.aim, 5, 0.2, sp * 0.72)
	if ready(b.cooldowns, &"cloud", 5.5 if b.enraged else 7.5, dt):
		ring(s, mouth.x, mouth.y, 14, b.t, sp * 0.52, 3, b.aim, 6.0)
	for p in b.parts:
		if p.alive and p.strike < 0.0 and ready(p.cooldowns, &"spit", 3.8, dt):
			bullet(s, p.x, p.y, aim(s, p.x, p.y), sp * 0.7)
