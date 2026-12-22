class_name BomberBrain
extends BossBrain
## Grande bombardiere a quattro motori: tappeti di bombe, ventagli dal muso, mitragliere sui motori.


func _init() -> void:
	health = 1.6
	hover_y = 130.0
	hint = "HIT THE ENGINES!"


func setup(b: Boss) -> void:
	# il muso vetrato è il punto debole, dopo i motori
	b.core_y = 78.0
	b.core_r = 16.0
	b.half_w = 135.0
	b.half_h = 40.0
	# i cofani dei motori, davanti al bordo d'attacco
	for o: Vector2 in [Vector2(-52, 14), Vector2(52, 14), Vector2(-96, 24), Vector2(96, 24)]:
		b.add_part(o.x, o.y, 13.0, 30 + b.level * 9)


func move(_s: Sim, b: Boss, _dt: float) -> void:
	b.x = K.W / 2.0 + 40.0 * sin(b.t * 0.3)
	b.y = b.hover_y + 12.0 * sin(b.t * 0.6)


func attack(s: Sim, b: Boss, dt: float) -> void:
	var sp := shot_speed(b)
	if ready(b.cooldowns, &"carpet", 2.8 if b.enraged else 3.6, dt):
		# una fila larga quanto il campo, con un varco che ogni volta si sposta: 1, 3, 5, 2, 4
		var varco := (b.launched * 2) % 5 + 1
		b.launched += 1
		for i in 7:
			if i == varco:
				continue
			var k := (i - 3) / 3.0
			s.add_enemy_shot(b.x + k * 120.0, b.y + 10.0 + absf(k) * 12.0, 0.0, sp * 0.55, 5.0, true)
	if ready(b.cooldowns, &"fan", 2.9, dt):
		fan(s, b.x, b.y + 100.0, aim(s, b.x, b.y + 100.0), 5 if b.level < 7 else 7, 0.14, sp)
	for p in b.parts:
		if p.alive and ready(p.cooldowns, &"fire", 4.2, dt):
			bullet(s, p.x, p.y + 14.0, aim(s, p.x, p.y), sp * 0.9)


## Le ali sono una fascia che si stringe verso le punte; la fusoliera è una striscia lunga e stretta.
func hull_hit(b: Boss, x: float, y: float) -> bool:
	var dx := absf(x - b.x)
	var dy := y - b.y
	var k := dx / 138.0
	return (dx < 11.0 and absf(dy) < 100.0) or (k < 1.0 and dy < 21.0 * (1.0 - k) and dy > lerpf(-29.0, -17.0, k))
