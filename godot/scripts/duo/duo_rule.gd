class_name DuoRule
extends RefCounted
## La regola di una partita per due: che cosa succede tra i due aerei. `Duo` la chiama a ogni passo e le chiede quanto valgono colpi e
## mitragliatrici di ognuno. Non tiene mai un riferimento alla partita né a `Duo`: arrivano a ogni chiamata, così tutto si libera da solo.


static func of(kind: StringName) -> DuoRule:
	match kind:
		&"wire": return WireRule.new()
		&"keys": return KeysRule.new()
		&"race": return RaceRule.new()
		&"potato": return PotatoRule.new()
		&"shield": return ShieldRule.new()
		&"colors": return ColorsRule.new()
		&"net": return NetRule.new()
		&"lantern": return LanternRule.new()
		&"twins": return TwinsRule.new()
		&"together": return TogetherRule.new()
	return DuoRule.new()


func step(_s: Sim, _d: Duo, _dt: float) -> void:
	pass


## Qualcuno è caduto nella bolla, o ne è uscito.
func grounded(_s: Sim, _d: Duo, _who: int) -> void:
	pass


## Quanto spara ognuno: 0 tace, 1 è il ritmo di sempre.
func guns(_who: int) -> float:
	return 1.0


## Quanto fa male a questo nemico un colpo di `who`.
func force(_s: Sim, _d: Duo, _who: int, _e: Enemy) -> float:
	return 1.0


## Quanto fa male al boss qualsiasi colpo.
func hull() -> float:
	return 1.0


## Quanto vale una moneta presa da `who`.
func coin(_d: Duo, _who: int) -> int:
	return 1


func enemy_added(_s: Sim, _d: Duo, _e: Enemy) -> void:
	pass


func enemy_down(_s: Sim, _d: Duo, _e: Enemy) -> void:
	pass


## La strada è finita: falso se la partita deve continuare.
func may_end() -> bool:
	return true


## Dove deve stare `who` per fare la sua parte: lo segue il pilota automatico. INF se basta sparare a chi capita.
func wish(_s: Sim, _d: Duo, _who: int) -> Vector2:
	return Vector2.INF


## Vero se a `who` conviene mirare a questo nemico.
func likes(_s: Sim, _d: Duo, _who: int, _e: Enemy) -> bool:
	return true
