class_name LivingBattleUnit
extends RefCounted
## Una sagoma delle battaglie sullo sfondo (nave, carro, aereo, creatura) con i suoi pezzi, l'ombra e la scia. La posizione è un punto
## del mondo (x, wy): la scena lo muove, `place` lo mette sullo schermo. I nodi vengono dal magazzino di LivingBattle e ci tornano.

## Scia disegnata da ShipWake per uno scafo di queste misure (lo stesso del cacciatorpediniere): le altre navi la stirano.
const WAKE_HULL := Vector2(14.0, 87.0)


class Piece extends RefCounted:
	var spr: Sprite2D
	var art: StringName
	var info: Dictionary
	var off: Vector2
	var angle := 0.0
	var flip := 1.0
	var size := 1.0
	var move: StringName
	var rate := 1.0
	var phase := 0.0
	var amount := 12.0


var art: StringName
var info: Dictionary
var spr: Sprite2D
var shadow: Sprite2D
var wake: Node2D
var pieces: Array[Piece] = []
var size := 1.0
var air := false
## Punto del mondo e velocità (y del mondo: positiva verso l'alto dello schermo).
var pos := Vector2.ZERO
var vel := Vector2.ZERO
## Rotazione sullo schermo, 0 = muso in alto.
var angle := 0.0
## Dove guardano le torrette (sullo schermo); NAN: avanti.
var aim := NAN
## Scafo della scia in unità a grandezza piena: larghezza e lunghezza.
var hull := WAKE_HULL
var hp := 3
var t := 0.0
var cd := 0.0
## Da 0 a 1 mentre muore (nave che affonda, aereo che cade).
var doom := 0.0
var burning := false
var dead := false
## Libero per la scena.
var tag := 0.0


## Mette tutto sullo schermo. `height` è la quota di chi vola: sposta l'ombra.
func place(bg: LivingBattle, height := 0.0) -> void:
	var at := bg.at(pos)
	var k: float = info.scale * size
	spr.position = at
	spr.rotation = angle
	spr.scale = Vector2.ONE * k
	for p in pieces:
		var f := TAU * (p.rate * t + p.phase)
		var turn := p.angle
		var grow := 1.0
		match p.move:
			&"passo", &"ondeggia", &"batte", &"scorre", &"frusta":
				turn += deg_to_rad(p.amount) * sin(f)
			&"gira":
				turn = f
			&"pulsa":
				grow = 1.0 + p.amount * sin(f)
			&"mira":
				if not is_nan(aim):
					turn = aim - angle
		if p.flip < 0.0 and p.move != &"gira":
			turn = -turn
		p.spr.position = at + p.off.rotated(angle) * size
		p.spr.rotation = angle + turn
		p.spr.scale = Vector2(p.flip, 1.0) * p.info.scale * size * p.size * grow
	if shadow != null:
		shadow.position = at + Vector2(0.62, 0.78) * (height if height > 0.0 else 2.5 * size)
		shadow.rotation = angle
		shadow.scale = spr.scale * 0.95
		shadow.frame = spr.frame
	if wake != null:
		wake.position = at
		wake.rotation = angle
		wake.scale = Vector2(hull.x / WAKE_HULL.x, hull.y / WAKE_HULL.y) * size


## Il muso sullo schermo verso una direzione del mondo.
func face(dir: Vector2) -> void:
	angle = atan2(-dir.y, dir.x) + PI / 2.0


## Un punto del corpo (x a destra, y in giù, a grandezza piena) nel mondo.
func point(off: Vector2) -> Vector2:
	var o := off.rotated(angle) * size
	return pos + Vector2(o.x, -o.y)


## Fotogramma di rollio di chi vola: -1 tutto a sinistra, +1 tutto a destra.
func bank(value: float) -> void:
	var n: int = info.frames
	if n > 1:
		spr.frame = clampi(int(info.level) + roundi(value * int(info.level)), 0, n - 1)


## Per chi si nasconde un momento senza lasciare la sua sagoma.
func shadow_visible(on: bool) -> void:
	if shadow != null:
		shadow.visible = on


## Sagoma e pezzi con la stessa tinta: per annerire, affondare, immergersi.
func tint(c: Color) -> void:
	# a gradini: due sagome con la stessa tinta si disegnano insieme, ogni tinta in più è una chiamata di disegno
	c = Color(snappedf(c.r, 0.125), snappedf(c.g, 0.125), snappedf(c.b, 0.125), snappedf(c.a, 0.125))
	spr.modulate = c
	for p in pieces:
		p.spr.modulate = c
	if shadow != null:
		shadow.modulate.a = c.a
	if wake != null:
		wake.modulate.a = c.a
