class_name Mulberry
extends RefCounted
## Generatore casuale mulberry32, identico bit per bit a quello del gioco JavaScript:
## con lo stesso seme i copioni dei quadri fanno comparire gli stessi nemici negli stessi punti.

const M := 0xFFFFFFFF
var state: int


func _init(seed_value: int = 0) -> void:
	state = seed_value & M


## Prodotto a 32 bit (come Math.imul), risultato senza segno.
static func imul(a: int, b: int) -> int:
	a &= M
	b &= M
	return (((a >> 16) * b & 0xFFFF) << 16) + (a & 0xFFFF) * b & M


func randf() -> float:
	state = (state + 0x6D2B79F5) & M
	var a := state
	var t := imul(a ^ (a >> 15), 1 | a)
	t = ((t + imul(t ^ (t >> 7), 61 | t)) & M) ^ t
	return float(t ^ (t >> 14)) / 4294967296.0
