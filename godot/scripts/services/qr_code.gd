class_name QrCode
extends RefCounted
## Il quadrato da inquadrare con la fotocamera (QR, ISO/IEC 18004), per un indirizzo della Wi-Fi. Di solito basta la versione 2 con correzione M:
## fino a 38 caratteri fra cifre, maiuscole e « $%*+-./:», e si legge anche con un ottavo del disegno rovinato. Per gli indirizzi IPv6, lunghi e
## con le parentesi quadre, c'è la versione 4 con correzione L: fino a 78 caratteri qualunque.

const SIZE := 25
## Il bordo chiaro, senza il quale le fotocamere non lo vedono.
const QUIET := 4
const LONGEST := 38
const LETTERS := "0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ $%*+-./:"
## Lato, byte di testo, byte di correzione, formato con la maschera 0 già corretto.
const SHORT := [SIZE, 28, 16, 0b101010000010010]
const LONG := [33, 80, 20, 0b111011111000100]
const LONGEST_WIDE := 78


## Un punto dell'immagine per ogni casella, nero su bianco; null se il testo non ci sta.
static func image(text: String) -> Image:
	var kind := SHORT if text.length() <= LONGEST else LONG
	for c in text:
		if not LETTERS.contains(c):
			if not text.begins_with("HTTP://[") or c.unicode_at(0) > 126:
				return null
			kind = LONG
	if text.length() > LONGEST_WIDE or kind == LONG and not text.begins_with("HTTP://["):
		return null
	var size: int = kind[0]
	var grid := {}      # Vector2i(colonna, riga) → scuro
	_frame(grid, size, kind[3])
	var fixed := grid.duplicate()
	_fill(grid, size, _bytes(text, kind))
	for at: Vector2i in grid:      # la maschera: a scacchi, sui soli dati
		if not fixed.has(at) and (at.x + at.y) % 2 == 0:
			grid[at] = not grid[at]
	var side := size + 2 * QUIET
	var img := Image.create_empty(side, side, false, Image.FORMAT_L8)
	img.fill(Color.WHITE)
	for at: Vector2i in grid:
		if grid[at]:
			img.set_pixel(at.x + QUIET, at.y + QUIET, Color.BLACK)
	return img


## Le parti uguali in ogni quadrato: i tre occhi, l'allineamento, i trattini e il formato (correzione e maschera a scacchi).
static func _frame(grid: Dictionary, size: int, form: int) -> void:
	for eye: Vector2i in [Vector2i(3, 3), Vector2i(size - 4, 3), Vector2i(3, size - 4)]:
		for y in range(-4, 5):
			for x in range(-4, 5):
				var at := eye + Vector2i(x, y)
				if Rect2i(0, 0, size, size).has_point(at):
					grid[at] = maxi(absi(x), absi(y)) in [0, 1, 3]
	for y in range(-2, 3):
		for x in range(-2, 3):
			grid[Vector2i(size - 7 + x, size - 7 + y)] = maxi(absi(x), absi(y)) != 1
	for i in range(8, size - 8):
		grid[Vector2i(i, 6)] = i % 2 == 0
		grid[Vector2i(6, i)] = i % 2 == 0
	grid[Vector2i(8, size - 8)] = true
	for i in 15:
		var dark := (form >> i) & 1 == 1
		# Dal bit meno pesante: accanto al primo occhio scende e gira a sinistra, poi si ripete divisa fra gli altri due.
		grid[Vector2i(8, i if i < 6 else i + 1) if i < 8 else Vector2i(7 if i == 8 else 14 - i, 8)] = dark
		grid[Vector2i(size - 1 - i, 8) if i < 8 else Vector2i(8, size - 15 + i)] = dark


## I bit salgono e scendono a coppie di colonne, da destra, saltando ciò che c'è già.
static func _fill(grid: Dictionary, size: int, bytes: PackedByteArray) -> void:
	var bit := 0
	var up := true
	var right := size - 1
	while right > 0:
		if right == 6:      # la colonna dei trattini non conta
			right -= 1
		for step in size:
			var y := size - 1 - step if up else step
			for x: int in [right, right - 1]:
				var at := Vector2i(x, y)
				if not grid.has(at):
					grid[at] = bit < bytes.size() * 8 and (bytes[bit >> 3] >> (7 - bit % 8)) & 1 == 1
					bit += 1
		up = not up
		right -= 2


## Testo e correzione.
static func _bytes(text: String, kind: Array) -> PackedByteArray:
	var room: int = kind[1]
	var bits := "0010" + String.num_int64(text.length(), 2).lpad(9, "0") if kind == SHORT else "0100" + String.num_int64(text.length(), 2).lpad(8, "0")
	if kind == LONG:
		for b in text.to_ascii_buffer():
			bits += String.num_int64(b, 2).lpad(8, "0")
	for i in range(0, text.length() if kind == SHORT else 0, 2):
		var first := LETTERS.find(text[i])
		if i + 1 < text.length():
			bits += String.num_int64(first * 45 + LETTERS.find(text[i + 1]), 2).lpad(11, "0")
		else:
			bits += String.num_int64(first, 2).lpad(6, "0")
	bits += "0".repeat(mini(4, room * 8 - bits.length()))
	bits = bits.rpad(ceili(bits.length() / 8.0) * 8, "0")
	var out := PackedByteArray()
	for i in range(0, bits.length(), 8):
		out.append(bits.substr(i, 8).bin_to_int())
	var filler := 236
	while out.size() < room:
		out.append(filler)
		filler = 253 - filler      # 236, 17, 236…
	out.append_array(_spare(out, kind[2]))
	return out


## Reed-Solomon: il resto della divisione per il polinomio con radici 2^0 … 2^(quanti - 1).
static func _spare(data: PackedByteArray, many: int) -> PackedByteArray:
	var by := PackedByteArray([1])
	var root := 1
	for i in many:
		var next := by.duplicate()
		next.append(0)
		for k in by.size():
			next[k + 1] ^= _times(by[k], root)
		by = next
		root = _times(root, 2)
	var rest := data.duplicate()
	rest.resize(data.size() + many)
	for i in data.size():
		var lead := rest[i]
		for k in by.size():
			rest[i + k] ^= _times(by[k], lead)
	return rest.slice(data.size())


## Prodotto nel campo a 256 elementi dei QR.
static func _times(a: int, b: int) -> int:
	var out := 0
	while b > 0:
		if b & 1:
			out ^= a
		a = (a << 1) ^ (0x11d if a & 0x80 else 0)
		b >>= 1
	return out
