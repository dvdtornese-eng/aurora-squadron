class_name KrakenBrain
extends BossBrain
## Il Kraken (volo 220): sale dal mare con la testa, frusta con quattro braccia dove si trova il giocatore, sputa inchiostro dal becco
## e ogni tanto fa uscire altri tentacoli dall'acqua tutt'intorno (`TentacleAI`). Il punto debole è il becco.

## Dove riposano le punte e da dove partono le braccia, rispetto al centro.
const REST: Array[Vector2] = [Vector2(-124, 52), Vector2(124, 52), Vector2(-74, 124), Vector2(74, 124)]
const ROOT: Array[Vector2] = [Vector2(-50, 8), Vector2(50, 8), Vector2(-22, 44), Vector2(22, 44)]


func _init() -> void:
	place = Boss.Place.SEA
	health = 1.35
	hover_y = 150.0
	hint = "CUT THE ARMS, HIT THE BEAK!"
	special_name = "MAELSTROM"


func setup(b: Boss) -> void:
	b.core_y = 46.0
	b.core_r = 20.0
	b.half_w = 56.0
	b.half_h = 92.0
	b.goal = Vector2(K.W / 2.0, hover_y)
	for i in REST.size():
		var p := b.add_part(REST[i].x, REST[i].y, 17.0, 30 + b.level * 5)
		p.free = true
		p.root = ROOT[i]


func move(s: Sim, b: Boss, dt: float) -> void:
	if b.phase == Boss.Phase.ENTER:
		# è già lì sotto: la vista lo fa salire dall'acqua
		b.x = K.W / 2.0
		b.y = hover_y
	else:
		b.goal = Vector2(K.W / 2.0 + 40.0 * sin(b.t * 0.34), hover_y + 14.0 * sin(b.t * 0.62))
		glide(b, dt, 1.6, 40.0)
	var striker: Boss.Part = null
	if b.phase == Boss.Phase.FIGHT:
		striker = next_striker(b, 2.5 if b.enraged else 3.5, dt)
	for i in b.parts.size():
		var p := b.parts[i]
		if not p.alive:
			continue
		var f := b.t * 1.1 + i * 1.7
		reach(s, b, p, REST[i] + Vector2(cos(f) * 15.0, sin(f * 1.3) * 13.0), p == striker, 320.0, dt)


func attack(s: Sim, b: Boss, dt: float) -> void:
	var sp := shot_speed(b)
	var mouth := Vector2(b.x, b.y + b.core_y)
	b.aim = aim(s, mouth.x, mouth.y)
	if ready(b.cooldowns, &"ink", 2.3 if b.enraged else 3.0, dt):
		fan(s, mouth.x, mouth.y + 14.0, b.aim, 5, 0.2, sp * 0.72)
	if ready(b.cooldowns, &"cloud", 5.8 if b.enraged else 7.8, dt):
		ring(s, mouth.x, mouth.y, 13, b.t, sp * 0.5, 3, b.aim, 6.0)
	for p in b.parts:
		if p.alive and p.strike < 0.0 and ready(p.cooldowns, &"spit", 4.2, dt):
			bullet(s, p.x, p.y, aim(s, p.x, p.y), sp * 0.7)
	if ready(b.cooldowns, &"surface", 4.6 if b.enraged else 6.8, dt):
		b.launched += 1
		Spawner.tentacle(s, Mulberry.new(b.launched * 7919 + int(b.t * 60.0)))


## Il gorgo si stringe: si esce dal varco.
func special(s: Sim, b: Boss) -> float:
	for i in 1 + b.stage_n:
		closing_ring(s, b, i * 1.15, 100.0)
	return 2.6 + b.stage_n * 1.15
