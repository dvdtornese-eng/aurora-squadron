class_name MagnatollBrain
extends BossBrain
## La bestia d'abisso con un atollo sulla schiena: il primo mostro dopo la bomba (quadro 4). Sale dal mare, sta quasi ferma e
## colpisce con quattro mani palmate. La bocca è il punto debole, la lanterna sulla fronte si può spegnere. Quando vede il
## giocatore solleva colonne d'acqua dove si trova: si vede la riga, ci si sposta di lato.

## Dove riposano le mani e dove nascono le braccia, rispetto al centro: due davanti, due dietro.
const REST: Array[Vector2] = [Vector2(-118, 66), Vector2(118, 66), Vector2(-132, -34), Vector2(132, -34)]
const ROOT: Array[Vector2] = [Vector2(-68, 2), Vector2(68, 2), Vector2(-64, -52), Vector2(64, -52)]
## La sfera accesa della lanterna.
const LURE := Vector2(42.0, 75.0)
const HANDS := 4


func _init() -> void:
	place = Boss.Place.SEA
	health = 1.35
	hover_y = 164.0
	hint = "BREAK THE HANDS, HIT THE MOUTH!"
	special_name = "TIDAL WAVE"


func setup(b: Boss) -> void:
	b.core_y = 72.0
	b.core_r = 22.0
	b.half_w = 96.0
	b.half_h = 90.0
	b.goal = Vector2(K.W / 2.0, hover_y)
	for i in HANDS:
		var hand := b.add_part(REST[i].x, REST[i].y, 18.0, 28 + b.level * 5, "HAND")
		hand.free = true
		hand.root = ROOT[i]
	b.add_part(LURE.x, LURE.y, 14.0, 40 + b.level * 5, "LANTERN")
	b.add_part(0.0, -50.0, 16.0, 40 + b.level * 5, "VOLCANO")


func move(s: Sim, b: Boss, dt: float) -> void:
	if b.phase == Boss.Phase.ENTER:
		# non arriva dall'alto: è già lì sotto, e la vista la fa salire dall'acqua
		b.x = K.W / 2.0
		b.y = hover_y
	else:
		b.goal = Vector2(K.W / 2.0 + 44.0 * sin(b.t * 0.3), hover_y + 14.0 * sin(b.t * 0.55))
		if not b.beams.is_empty():      # con le colonne in aria resta fermo, così restano dove si sono viste
			b.goal = Vector2(b.x, b.y)
		glide(b, dt, 1.6, 40.0)
	var striker: Boss.Part = null
	if b.phase == Boss.Phase.FIGHT:
		striker = next_striker(b, 2.4 if b.enraged else 3.5, dt)
	for i in HANDS:
		var p := b.parts[i]
		if not p.alive:
			continue
		var f := b.t * 1.0 + i * 1.7
		reach(s, b, p, REST[i] + Vector2(cos(f) * 12.0, sin(f * 1.3) * 14.0), p == striker, 300.0, dt)
		var out := (p.to if p.strike >= 0.0 else Vector2(b.x, b.y + 300.0)) - (Vector2(b.x, b.y) + p.root)
		p.aim = K.lerp_ang(p.aim, out.angle(), 1.0 - exp(-dt * 6.0))


func attack(s: Sim, b: Boss, dt: float) -> void:
	var sp := shot_speed(b)
	var mouth := Vector2(b.x, b.y + b.core_y)
	b.aim = aim(s, mouth.x, mouth.y)
	if ready(b.cooldowns, &"roar", 2.5 if b.enraged else 3.2, dt):
		fan(s, mouth.x, mouth.y + 14.0, b.aim, 5, 0.18, sp * 0.72)
	var lure := b.parts[HANDS]
	if lure.alive and ready(b.cooldowns, &"lure", 4.4 if b.enraged else 6.0, dt):
		ring(s, lure.x, lure.y, 12, b.t * 0.7, sp * 0.5, 3, aim(s, lure.x, lure.y), 6.0)
	for i in HANDS:
		var hand := b.parts[i]
		if hand.alive and hand.strike < 0.0 and ready(hand.cooldowns, &"spit", 4.4, dt):
			bullet(s, hand.x, hand.y, aim(s, hand.x, hand.y), sp * 0.7)
	if b.has(HANDS + 1) and ready(b.cooldowns, &"geyser", 4.6 if b.enraged else 6.6, dt):
		_geyser(b, s.player.x)
		if b.enraged and absf(s.player.x - K.W / 2.0) > 56.0:      # una seconda dall'altra parte, mai abbastanza vicine da chiudere
			_geyser(b, K.W - s.player.x)


## Una colonna d'acqua dall'alto in basso: prima la riga, poi brucia.
func _geyser(b: Boss, x: float) -> void:
	b.add_beam(Vector2(clampf(x, 26.0, K.W - 26.0) - b.x, 8.0 - b.y), PI / 2.0, 22.0, 1.15, 0.7)


## Un muro d'acqua con un solo varco; dalla seconda fase ne segue un altro, col varco altrove.
func special(s: Sim, b: Boss) -> float:
	var x := gap_near(s, s.player.x, 80.0)
	b.add_wall(b.y + 90.0, 125.0 * b.shot_speed, x, 104.0, 0.0, 1.1)
	for i in b.stage_n:
		x = gap_near(s, x, 95.0)
		b.add_wall(b.y + 90.0, 125.0 * b.shot_speed, x, 104.0, 1.25 * (i + 1), 1.0)
	return 2.6 + b.stage_n * 1.25
