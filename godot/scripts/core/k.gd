class_name K
extends RefCounted
## Costanti condivise del campo di gioco. Unità: pixel logici (campo largo 360), secondi, radianti.

const W := 360.0
## Altezza di riferimento del gioco originale: gittate, copioni e posizioni dei boss si misurano su questa.
const H := 640.0
## Il campo visibile può allungarsi verso il basso sui telefoni alti (Sim.field_h), mai oltre questo valore.
const MAX_FIELD_H := 800.0
## Quanto si può vedere oltre i lati del campo quando la vista segue l'aereo (GameView). Colpi e nemici nascono e spariscono più in là.
const SIDE_VIEW := 30.0
const SHOT_OUT := SIDE_VIEW + 10.0
const FOE_IN := SIDE_VIEW + 24.0
const FOE_OUT := SIDE_VIEW + 46.0
const BOOST_TIME := 20.0
const SHIELD_TIME := 14.0
const COMBO_TIME := 1.8
const MAX_GUN := 6
## Scostamento x e angolo di ogni proiettile, per livello del cannone (1..6).
const PATTERNS: Array = [
	[[0.0, 0.0]],
	[[-6.0, 0.0], [6.0, 0.0]],
	[[0.0, 0.0], [-8.0, -0.11], [8.0, 0.11]],
	[[-5.0, 0.0], [5.0, 0.0], [-10.0, -0.14], [10.0, 0.14]],
	[[0.0, 0.0], [-7.0, -0.08], [7.0, 0.08], [-12.0, -0.22], [12.0, 0.22]],
	[[-4.0, 0.0], [4.0, 0.0], [-9.0, -0.1], [9.0, 0.1], [-13.0, -0.24], [13.0, 0.24]],
]
const ITEM_COLORS := {
	&"pow": Color("ffb53d"), &"shield": Color("6ed2ff"), &"med": Color("7be08a"),
	&"bomb": Color("ff6b5a"), &"msl": Color("6ea8ff"),
}


static func ang_diff(a: float, b: float) -> float:
	var d := b - a
	while d > PI:
		d -= TAU
	while d < -PI:
		d += TAU
	return d


static func lerp_ang(a: float, b: float, t: float) -> float:
	return a + ang_diff(a, b) * t


## Intero con separatore delle migliaia all'inglese: 12345 → "12,345".
static func fmt_int(n: float) -> String:
	var s := str(absi(roundi(n)))
	var out := ""
	while s.length() > 3:
		out = "," + s.right(3) + out
		s = s.left(-3)
	return ("-" if n < -0.5 else "") + s + out


static func fmt_km(m: float) -> String:
	return "%.2f km" % (m / 1000.0)
