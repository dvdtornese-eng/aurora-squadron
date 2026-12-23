class_name SortieTuning
extends RefCounted
## Scritto da `tools/tara_voli.py`: non si corregge a mano. Per ogni volo: tratto di mappa da cui parte, quantità di ogni obiettivo,
## punti per la seconda e la terza stella, gradini di difficoltà in più o in meno rispetto al suo posto.

const FLIGHTS: Dictionary[int, Array] = {
}


class Tuned extends RefCounted:
	var start := 0.0
	var amounts: Array = []
	var stars: Array = [8000, 12000]
	var rank := 0


static func of(id: int) -> Tuned:
	var t := Tuned.new()
	t.start = float((id - 1) % 10) * 2048.0
	if FLIGHTS.has(id):
		var r := FLIGHTS[id]
		t.start = r[0]
		t.amounts = r[1]
		t.stars = r[2]
		t.rank = r[3]
	return t
