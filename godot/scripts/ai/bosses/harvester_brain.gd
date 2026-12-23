class_name HarvesterBrain
extends BossBrain
## Disco che risucchia la terra. Quattro emettitori girano con l'anello e sparano a girandola; l'iride al centro si apre solo
## quando accende il raggio traente, ed è lì che è vulnerabile.

const SPIN := TAU * 0.06
const REACH := 86.0


func _init() -> void:
	health = 1.5
	pace = 1.7
	haste = 1.15
	crowd = 3
	hover_y = 148.0
	hint = "HIT THE EYE WHEN IT OPENS!"
	special_name = "CROP CIRCLE"


func setup(b: Boss) -> void:
	b.core_r = 23.0
	b.half_w = 64.0
	b.half_h = 64.0
	b.guarded = true
	for i in 4:
		var p := b.add_part(0.0, 0.0, 15.0, 42 + b.level * 5, "EMITTER")
		p.free = true


func move(_s: Sim, b: Boss, dt: float) -> void:
	var pulling := not b.beams.is_empty()
	if not pulling:
		b.goal = Vector2(K.W / 2.0 + 62.0 * sin(b.t * 0.42), 0.0)
	b.goal.y = b.hover_y + 7.0 * sin(b.t * 1.1)
	if b.phase != Boss.Phase.FIGHT:
		b.y = b.hover_y
	else:
		glide(b, dt, 1.6, 90.0)
	var spin := b.t * SPIN * (1.35 if b.enraged else 1.0)
	for i in b.parts.size():
		var p := b.parts[i]
		var a := spin + i * PI / 2.0
		p.x = b.x + cos(a) * REACH
		p.y = b.y + sin(a) * REACH
		p.aim = a
	# senza emettitori lo scudo cede
	var bare := b.parts_alive() == 0
	b.open = move_toward(b.open, 1.0 if pulling or bare else 0.0, dt * 1.6)
	b.guarded = b.open < 0.5


func attack(s: Sim, b: Boss, dt: float) -> void:
	var sp := shot_speed(b)
	b.aim = aim(s, b.x, b.y)
	for p in b.parts:
		if p.alive and ready(p.cooldowns, &"wheel", 0.65 if b.enraged else 0.85, dt):
			bullet(s, p.x, p.y, p.aim, sp * 0.62)
	if b.beams.is_empty():
		if ready(b.cooldowns, &"fan", 2.0 if b.enraged else 2.5, dt):
			fan(s, b.x, b.y + 30.0, b.aim, 5, 0.17, sp * 0.9)
		if ready(b.cooldowns, &"beam", 7.0 if b.enraged else 8.5, dt):
			var m := b.add_beam(Vector2(0.0, 10.0), PI / 2.0, 42.0, 1.2, 2.6)
			m.pull = true
	elif ready(b.cooldowns, &"rain", 0.62, dt):      # mentre tira, i detriti cadono ai lati del raggio
		b.launched += 1
		var side := 1.0 if b.launched % 2 == 0 else -1.0
		bullet(s, b.x + side * (52.0 + (b.launched * 29) % 60), b.y + 40.0, PI / 2.0, sp * 0.8)


## Cerchi nel grano: un giro di bruciature intorno a chi vola, con un'apertura, e poi il centro. Si esce di lato.
func special(s: Sim, b: Boss) -> float:
	var passes := 1 + mini(b.stage_n, 1)
	for k in passes:
		var mid := on_field(s, Vector2(s.player.x, s.player.y))
		var out := (Vector2(K.W / 2.0, s.field_h * 0.62) - mid).angle() if mid.distance_to(Vector2(K.W / 2.0, s.field_h * 0.62)) > 40.0 else PI / 2.0
		for i in 8:
			var a := out + i * TAU / 8.0
			if i != 0:      # l'apertura è verso il centro del campo
				b.add_zone(mid + Vector2.from_angle(a) * 84.0, Vector2(b.x, b.y), 26.0, k * 1.9 + i * 0.06, 1.2)
		b.add_zone(mid, Vector2(b.x, b.y), 34.0, k * 1.9 + 0.6, 1.2)
	return 2.6 + (passes - 1) * 1.9
