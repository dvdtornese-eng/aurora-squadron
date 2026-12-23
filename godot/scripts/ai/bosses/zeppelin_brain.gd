class_name ZeppelinBrain
extends BossBrain
## Dirigibile corazzato, primo boss: lento e solenne. Quattro motori ai lati, la gondola sotto il muso è il punto debole.
## Lascia cadere file di bombe con un varco; infuriato libera i suoi caccia.


func _init() -> void:
	health = 1.15
	hover_y = 128.0
	hint = "SHOOT THE ENGINES, THEN THE GONDOLA!"
	special_name = "BOMB RUN"


func setup(b: Boss) -> void:
	b.core_y = 70.0
	b.core_r = 18.0
	b.half_w = 42.0
	b.half_h = 112.0
	for o: Vector2 in [Vector2(-52, -30), Vector2(52, -30), Vector2(-52, 40), Vector2(52, 40)]:
		b.add_part(o.x, o.y, 13.0, 30 + b.level * 3, "ENGINE")
	b.add_part(0.0, -40.0, 14.0, 34 + b.level * 3, "BOMB BAY")


func move(_s: Sim, b: Boss, _dt: float) -> void:
	# ogni motore perso lo rallenta
	b.x = K.W / 2.0 + 58.0 * sin(b.t * 0.3)
	b.y = b.hover_y + 9.0 * sin(b.t * 0.5)


func attack(s: Sim, b: Boss, dt: float) -> void:
	var sp := shot_speed(b)
	var gondola := Vector2(b.x, b.y + b.core_y)
	b.aim = aim(s, gondola.x, gondola.y)
	if ready(b.cooldowns, &"gun", 2.2 if b.enraged else 2.8, dt):
		fan(s, gondola.x, gondola.y + 12.0, b.aim, 3, 0.16, sp * 0.85)
	if b.has(4) and ready(b.cooldowns, &"bombs", 4.2 if b.enraged else 5.6, dt):
		b.launched += 1
		var hole := (b.launched * 2) % 5
		for i in 5:
			if i != hole:
				s.add_enemy_shot(b.x + (i - 2) * 34.0, b.y + 40.0, (i - 2) * 9.0, sp * 0.5, 6.0, true)
	for i in b.parts.size():
		var p := b.parts[i]
		if p.alive and b.t > 8.0 + i * 5.0 and ready(p.cooldowns, &"fire", 4.6, dt):
			bullet(s, p.x, p.y, aim(s, p.x, p.y), sp * 0.8)
	if b.enraged and ready(b.cooldowns, &"launch", 6.0, dt) and Species.brood(s, &"raptor") < 2:
		b.launched += 1
		Spawner.carrier_jet(s, b.x + (-30.0 if b.launched % 2 == 1 else 30.0), b.y - 60.0, 76.0, b.launched * 1.9)


## Tre file di bombe che scendono il campo: la corsia libera si sposta di fila in fila.
func can_special(b: Boss) -> bool:
	return b.beams.is_empty() and b.has(4)


func special(s: Sim, b: Boss) -> float:
	var from := Vector2(b.x, b.y + 40.0)
	var lane := near_lane(s, b.launched)
	b.launched += 1
	var rows := 3 + b.stage_n
	for i in rows:
		bomb_row(s, b, s.field_h - 300.0 + i * (270.0 / (rows - 1)), from, lane, i * 0.5)
		lane = clampi(lane + (1 if (lane == 0 or b.launched % 2 == 0 and lane < 4) else -1), 0, 4)
	return 1.4 + rows * 0.5
