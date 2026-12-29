class_name TerrainMap
extends RefCounted
## Che cosa c'è sotto ogni punto del quadro, per far nascere e muovere i mezzi a terra e le navi.
## Questa versione è mare aperto ovunque: la usano le prove. Quella vera è fornita dallo scenario.
## `x` va da 0 a 360, `wy` è la distanza lungo il quadro (scorrimento + 640 - y).

enum Ground { DEEP = 0, SHALLOW = 1, BEACH = 2, OPEN = 3, ROCK = 6, BUILT = 8, FOREST = 9 }


func type_at(_x: float, _wy: float) -> int:
	return Ground.DEEP


func road_on(_wy: float) -> bool:
	return false


## NAN dove non c'è strada.
func road_x(_wy: float) -> float:
	return NAN


func rail_on(_wy: float) -> bool:
	return false


func rail_x(_wy: float) -> float:
	return NAN


## Prossimo punto, da `wy` in su, in cui strada o ferrovia proseguono per `length`; NAN se non c'è entro `within`.
func next_path(_kind: StringName, _wy: float, _length: float, _within: float) -> float:
	return NAN


# ---- domande composte ----

func is_water(x: float, wy: float) -> bool:
	return type_at(clampf(x, 0.0, K.W - 1.0), wy) <= Ground.SHALLOW


## Mare libero anche a distanza `radius` nelle quattro direzioni.
func open_water(x: float, wy: float, radius: float) -> bool:
	return is_water(x, wy) and is_water(x - radius, wy) and is_water(x + radius, wy) \
			and is_water(x, wy - radius) and is_water(x, wy + radius)


func on_road(x: float, wy: float) -> bool:
	return road_on(wy) and absf(x - road_x(wy)) < 8.0


## Un mezzo cingolato può starci: terreno aperto, spiaggia o strada asciutta.
func drivable(x: float, wy: float) -> bool:
	var g := type_at(x, wy)
	return g == Ground.OPEN or g == Ground.BEACH or (g > Ground.SHALLOW and on_road(x, wy))


## C'è posto per un mezzo intero, non solo per il suo centro.
func room_for_vehicle(x: float, wy: float) -> bool:
	for o: Vector2 in [Vector2.ZERO, Vector2(-12, 0), Vector2(12, 0), Vector2(0, -12), Vector2(0, 12), \
			Vector2(-9, -9), Vector2(9, 9), Vector2(-9, 9), Vector2(9, -9)]:
		if not drivable(x + o.x, wy + o.y):
			return false
	return true


## La strada, da `wy` verso il basso per `length`, resta in campo e non attraversa più di `max_water` di acqua.
func road_dry(wy: float, length: float, max_water: float) -> bool:
	var run := 0.0
	var d := 0.0
	while d <= length:
		var x := road_x(wy - d)
		if is_nan(x) or x < 14.0 or x > K.W - 14.0:
			return false
		if type_at(x, wy - d) <= Ground.SHALLOW:
			run += 8.0
			if run > max_water:
				return false
		else:
			run = 0.0
		d += 8.0
	return true
