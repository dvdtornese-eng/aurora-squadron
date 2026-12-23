class_name Director
extends RefCounted
## Regista dell'equilibrio: confronta la minaccia sullo schermo con la forza del giocatore
## e regola i bonus. Non cambia mai le comparse, che restano uguali a ogni partita.

const THREAT := {
	Enemy.Kind.PROP: 0.6, Enemy.Kind.JET: 0.8, Enemy.Kind.DART: 1.0, Enemy.Kind.FIGHTER: 1.6, Enemy.Kind.BOMBER: 4.0,
	Enemy.Kind.HELI: 2.5, Enemy.Kind.TANK: 1.2, Enemy.Kind.TURRET: 1.5, Enemy.Kind.SHIP: 1.4, Enemy.Kind.TRUCK: 0.4,
	Enemy.Kind.TORPEDO: 0.6, Enemy.Kind.ROCK: 0.5, Enemy.Kind.ZOMBIE: 0.7,
	Enemy.Kind.TENTACLE: 1.6,
}

var threat := 3.0
var power := 2.0
## Colpi presi di recente.
var stress := 0.0
## Quanto dura in media un nemico visibile, in secondi.
var enemy_life := 3.2
## Quanto il giocatore domina (-1..1) e quanto è in difficoltà (-1..2 circa).
var dominance := 0.0
var need := 0.0
## Moltiplicatore della probabilità di bottino.
var drop := 1.0


func step(s: Sim, dt: float) -> void:
	var gun := s.gun_level()
	var now := s.enemy_shots.size() * 0.12
	for e in s.air:
		if not e.dead and e.y > 0.0 and e.y < s.field_h:
			now += THREAT[e.kind] * (1.6 if e.heavy else 1.0)
			if e.born < 0.0:
				e.born = s.time
	for e in s.ground:
		if not e.dead and e.y > 0.0 and e.y < s.field_h:
			if e.kind == Enemy.Kind.RAIL:
				now += 1.5 if e.id == &"flak_car" else 0.7
			else:
				now += THREAT[e.kind] * (2.0 if e.heavy else 1.0)
			if e.born < 0.0:
				e.born = s.time
	if s.boss != null and s.boss.phase == Boss.Phase.FIGHT:
		now += 5.0 + s.level * 0.4
	var force := gun * s.pilot.damage * s.pilot.fire_rate * (1.25 if gun >= 4 else 1.0) \
			+ (2.0 if s.shield > 0.0 else 0.0) + s.bombs * 0.35 + s.missile_stock * 0.12
	var a := 1.0 - exp(-dt / 1.5)
	threat += (now - threat) * a
	power += (force - power) * a
	stress *= exp(-dt / 14.0)
	var target_life := lerpf(3.2, 2.2, s.intensity)
	var busy := lerpf(3.0, 10.0, s.intensity) * (1.0 + 0.07 * (s.level - 1))
	var dom := clampf(0.6 * clampf((busy - threat) / busy, -1.0, 1.0) + 0.4 * clampf((target_life - enemy_life) / target_life, -1.0, 1.0), -1.0, 1.0)
	need = clampf(threat / (power * 1.6 + 2.0) - 1.0, -1.0, 1.5) + stress * 0.6 \
			+ (0.5 if s.lives <= 1 else 0.0) + (0.3 if gun <= 1 and s.intensity > 0.3 else 0.0)
	dominance += (clampf(dom - maxf(0.0, need), -1.0, 1.0) - dominance) * (1.0 - exp(-dt / 3.0))
	drop = clampf(1.0 - dominance * 0.7 + maxf(0.0, need) * 0.5, 0.35, 2.2)


func enemy_killed(s: Sim, e: Enemy) -> void:
	if e.born >= 0.0:
		enemy_life += (s.time - e.born - enemy_life) * 0.15
