extends SceneTree
## Il motore dell'aereo come lo rende l'altoparlante di un telefono, che dei bassi non fa sentire niente: se lì resta forte o
## aspro, sembra una motosega (Davide, 23/12/2026, su iPhone). Misura i file veri, versione piena e versione web.
## godot --headless --path . --script res://tests/audio/prova_motore.gd

const MOTORI: Array[String] = ["motore_giocatore_ciclo", "motore_bimotore_ciclo"]
const TELEFONO := 450.0      # hertz: sotto, un telefono non rende quasi niente
const ASPRO := 2000.0        # hertz: sopra, è tutto raschio
const MASSIMO_TELEFONO := -37.0      # decibel, quanto gli altri rumori continui
const MASSIMO_ASPRO := -50.0

var _difetti := 0


func _initialize() -> void:
	for dove: String in ["effetti", "effetti_web"]:
		for nome: String in MOTORI:
			var x := _leggi("res://assets/audio/%s/%s.ogg" % [dove, nome])
			var telefono := _sopra(x, TELEFONO)
			var aspro := _sopra(x, ASPRO)
			var ok := not x.is_empty() and telefono <= MASSIMO_TELEFONO and aspro <= MASSIMO_ASPRO
			_difetti += 0 if ok else 1
			print("%s  %s/%s: sul telefono %.1f dB (al massimo %.0f), raschio %.1f dB (al massimo %.0f)" % [
					"BENE   " if ok else "DIFETTO", dove, nome, telefono, MASSIMO_TELEFONO, aspro, MASSIMO_ASPRO])
	print("%s: %d difetti" % ["ERRORI" if _difetti else "TUTTO BENE", _difetti])
	quit(1 if _difetti else 0)


## I campioni del file, in mono, così come li decodifica il motore.
func _leggi(path: String) -> PackedFloat32Array:
	var stream: AudioStream = load(path)
	var playback := stream.instantiate_playback()
	playback.start()
	var frames := playback.mix_audio(1.0, int(stream.get_length() * AudioServer.get_mix_rate()))
	var out := PackedFloat32Array()
	out.resize(frames.size())
	for i in frames.size():
		out[i] = (frames[i].x + frames[i].y) * 0.5
	return out


## Volume medio (dB) di quello che resta sopra `hz`: due filtri passa alto del secondo ordine in fila.
func _sopra(x: PackedFloat32Array, hz: float) -> float:
	var w := TAU * hz / AudioServer.get_mix_rate()
	var alfa := sin(w) / sqrt(2.0)
	var c := cos(w)
	var a0 := 1.0 + alfa
	var b0 := (1.0 + c) / 2.0 / a0
	var b1 := -(1.0 + c) / a0
	var a1 := -2.0 * c / a0
	var a2 := (1.0 - alfa) / a0
	var y := x.duplicate()
	for giro in 2:
		var x1 := 0.0
		var x2 := 0.0
		var y1 := 0.0
		var y2 := 0.0
		for i in y.size():
			var in_ := y[i]
			var uscita := b0 * in_ + b1 * x1 + b0 * x2 - a1 * y1 - a2 * y2
			x2 = x1
			x1 = in_
			y2 = y1
			y1 = uscita
			y[i] = uscita
	var somma := 0.0
	for v in y:
		somma += v * v
	return linear_to_db(sqrt(somma / maxi(1, y.size())))
