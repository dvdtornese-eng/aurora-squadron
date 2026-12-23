extends Node2D
## Un evento a sorpresa: nasce ancorato a un punto del terreno (`ground`: x del campo e wy), scorre con lui e dopo `duration`
## secondi se ne va. Le classi figlie scrivono `start` (scegliere il posto; falso se non c'è) e `step`.

const Kit := preload("living_events_kit.gd")

var env: LivingEvents
var t := 0.0
var duration := 8.0
## Il punto di terreno dell'evento.
var ground := Vector2.ZERO
## Chi si muove per conto suo (una nave, una balena, un temporale) scorre più piano del terreno: questa è la parte di scorrimento
## che recupera. Quello che sta piantato per terra lo lascia a zero.
var drag := 0.0


func start() -> bool:
	return false


func step(_delta: float) -> void:
	pass


## Falso quando è finito, o quando è ormai tutto sotto il bordo basso.
func tick(delta: float) -> bool:
	t += delta
	ground.y += env.sim.speed * delta * drag
	follow()
	step(delta)
	return t < duration and env.screen_y(ground.y) < env.sim.field_h + 260.0


func follow() -> void:
	position = Vector2(ground.x, env.screen_y(ground.y))


## Pianta l'evento in un punto del campo.
func plant(at: Vector2) -> void:
	ground = Vector2(at.x, env.world_y(at.y))
	follow()


## Cerca un punto del campo che vada bene (`good` lo giudica), a caso dentro `area` e lontano dai mezzi nemici: l'evento non li
## deve coprire. `Vector2.INF` se non ce n'è.
func spot(area: Rect2, good: Callable, clear := 45.0, tries := 40) -> Vector2:
	for i in tries:
		var at := Vector2(env.rng.randf_range(area.position.x, area.end.x), env.rng.randf_range(area.position.y, area.end.y))
		if not good.call(at):
			continue
		var busy := false
		if i < tries * 3 / 4:      # alla fine meglio coprire un mezzo per poco che non fare niente
			for e in env.sim.ground:
				if absf(e.x - at.x) < clear and absf(e.y - at.y) < clear:
					busy = true
					break
		if not busy:
			return at
	return Vector2.INF


## Quanto il terreno sarà sceso fra `seconds` secondi: chi deve comparire più tardi si mette più in alto di altrettanto.
func ahead(seconds: float) -> float:
	return env.sim.speed * seconds * (1.0 - drag)


## Vero una volta sola, quando il tempo dell'evento passa per `when`.
func passed(when: float, delta: float) -> bool:
	return t >= when and t - delta < when


## Vero ogni `every` secondi fra `from` e `to`: per le colonne di fumo e le scie.
func beat(every: float, delta: float, from := 0.0, to := INF) -> bool:
	return t >= from and t < to and floorf(t / every) != floorf((t - delta) / every)
