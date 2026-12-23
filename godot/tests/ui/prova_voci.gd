extends SceneTree
## Controlla i personaggi che parlano in volo e nella storia: battute brevi, non in ogni quadro, una alla volta, senza coprire
## strumenti e pulsanti e senza fermare il gioco.
## Non nomina le classi dell'interfaccia: in uno script di prova non si possono compilare prima degli autoload.
## godot --headless --path . --script res://tests/ui/prova_voci.gd

const MAX_LETTERS := 76
const MAX_PER_STAGE := 3
## L'ultimo quadro ha due boss.
const MAX_LAST := 4
const MOMENTS: Array[String] = ["start", "mission", "boss", "rage", "octopus", "cage", "freed"]
const SIZES: Array[Vector2i] = [Vector2i(1080, 1920), Vector2i(1080, 2340), Vector2i(1536, 2048), Vector2i(1920, 1080)]

var _errors := 0
var _main: Node


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, what: String, more: Variant = "") -> void:
	if not ok:
		_errors += 1
	print("%s  %s %s" % ["OK" if ok else "NO", what, "" if ok else str(more)])


func _run() -> void:
	root.size = SIZES[0]
	var profile := root.get_node("Profile")
	profile.load_from("user://voci_profilo.json")
	profile.tutorial_done = true
	_main = (load("res://scenes/boot/main.tscn") as PackedScene).instantiate()
	root.add_child(_main)
	await process_frame
	_texts()
	_portraits()
	_rhythm()
	await _in_flight()
	await _places()
	print("TUTTO BENE" if _errors == 0 else "ERRORI: %d" % _errors)
	quit(mini(_errors, 1))


func _texts() -> void:
	var radio: Control = _main.ui.hud.radio
	var wrong: Array[String] = []
	var greeted := 0
	for n: int in Campaign.ORDER + [Survival.STAGE]:
		var stage := Campaign.stage(n)
		var lines := Speaker.lines(stage)
		if lines.size() > (MAX_LAST if n == Campaign.STAGE_COUNT else MAX_PER_STAGE):
			wrong.append("quadro %d: %d battute" % [n, lines.size()])
		if not stage.bonus and n != Survival.STAGE and lines.any(func(l: Speaker.Line) -> bool: return l.moment == "start"):
			greeted += 1
		for l in lines:
			if l.moment not in MOMENTS and not l.moment.is_valid_int():
				wrong.append("quadro %d: momento «%s»" % [n, l.moment])
			if l.moment == "mission" and stage.mission == null or l.moment in ["boss", "rage"] and not stage.has_boss() \
					or l.moment in ["cage", "freed"] and not Rescue.CAGES.has(n):
				wrong.append("quadro %d: «%s» non arriva mai" % [n, l.moment])
			_words(wrong, "quadro %d" % n, l.who, l.words)
			if l.words.length() > MAX_LETTERS:
				wrong.append("quadro %d: %d lettere" % [n, l.words.length()])
			if UiStyle.wrap(UiStyle.SEMI, l.words, radio.PLATE.x - 84.0, radio.SIZE).split("\n").size() > 2:
				wrong.append("quadro %d: più di due righe, «%s»" % [n, l.words])
		if stage.mission != null and not lines.any(func(l: Speaker.Line) -> bool: return l.moment == "mission"):
			wrong.append("quadro %d: nessuno spiega la missione" % n)
	for c in range(1, Campaign.CHAPTER_COUNT + 1):
		var chapter := Campaign.chapter(c)
		_words(wrong, "capitolo %d" % c, chapter.opening_by, chapter.opening)
		_words(wrong, "capitolo %d, fine" % c, chapter.turn_by, chapter.turn_text)
	_check(wrong.is_empty(), "Le battute sono brevi, scritte bene e legate a un momento che arriva", "\n   ".join(wrong))
	_check(greeted < Campaign.STAGE_COUNT, "Non ogni quadro comincia con qualcuno che parla (%d su %d)" % [greeted, Campaign.STAGE_COUNT])
	var faces: Array[StringName] = []
	for who: StringName in Speaker.CAST:
		var shut := Speaker.face(who)
		if shut == null or shut.get_width() < 200 or shut.get_width() != shut.get_height() or Speaker.face(who, true) == null:
			faces.append(who)
	_check(faces.is_empty(), "Ogni personaggio ha il suo volto", faces)


func _words(wrong: Array[String], where: String, who: StringName, words: String) -> void:
	if not Speaker.CAST.has(who):
		wrong.append("%s: chi è «%s»?" % [where, who])
	for i in words.length():
		if words[i] != "\n" and not UiStyle.SEMI.has_char(words.unicode_at(i)):
			wrong.append("%s: manca la lettera «%s»" % [where, words[i]])


## Il ritratto a bocca aperta deve essere lo stesso di quello a bocca chiusa fuori dalle zone che si muovono (`moves`):
## se il modello che dipinge ha cambiato anche occhi o capelli, parlando tutto il volto salta.
func _portraits() -> void:
	var wrong: Array[String] = []
	for who: StringName in Speaker.CAST:
		var zones: Array = Speaker.CAST[who].moves
		var a := Speaker.face(who).get_image()
		var b := Speaker.face(who, true).get_image()
		for image: Image in [a, b]:
			if image.is_compressed():
				image.decompress()
		if a.get_size() != b.get_size():
			wrong.append("%s: le due immagini hanno misure diverse" % who)
			continue
		var outside := 0
		var inside := 0
		var area := 0
		var side := a.get_width()
		for y in side:
			for x in side:
				var at := Vector2(x, y) / side
				var moving := zones.any(func(r: Rect2) -> bool: return r.has_point(at))
				var p := a.get_pixel(x, y)
				var q := b.get_pixel(x, y)
				var changed := maxf(absf(p.r - q.r), maxf(absf(p.g - q.g), absf(p.b - q.b))) > 0.19
				area += int(moving)
				inside += int(moving and changed)
				outside += int(not moving and changed)
		var total := side * side
		if outside > total * 0.004:
			wrong.append("%s: cambia anche fuori dalla bocca (%.1f%% del ritratto)" % [who, 100.0 * outside / total])
		if area > total * 0.2:
			wrong.append("%s: le zone che si muovono sono troppo grandi" % who)
		if not zones.is_empty() and inside < total * 0.005:
			wrong.append("%s: la bocca non si apre" % who)
	_check(wrong.is_empty(), "Parlando si muove solo la bocca, non tutto il volto", "\n   ".join(wrong))


## La bocca va al passo di chi parla: non a raffica, si ferma quando le parole finiscono e anche se nessuno dice basta.
func _rhythm() -> void:
	var face: Control = load("res://scripts/ui/talking_face.gd").new()
	face.size = Vector2(172, 172)
	root.add_child(face)
	face.show_face(&"nova")
	var step := 1.0 / 60.0
	var opened := 0
	var shortest := 99.0
	var held := 0.0
	var was := false
	face.talking = true
	for i in 360:
		face._process(step)
		var open: bool = face.mouth_open() > 0.5
		held += step
		if open != was:
			if opened > 0:
				shortest = minf(shortest, held)
			opened += int(open)
			held = 0.0
			was = open
	_check(opened >= 9 and opened <= 24, "Parlando la bocca si apre da una volta e mezza a quattro volte al secondo", "%d in 6 secondi" % opened)
	_check(shortest >= 0.08, "Nessuno scatto: ogni apertura e chiusura si vede", "%.3f secondi" % shortest)
	face.talking = false
	for i in 12:
		face._process(step)
	_check(face.mouth_open() == 0.0, "Finite le parole la bocca si chiude", face.mouth_open())
	face.talking = true
	var moved := 0
	for i in 60 * 20:
		face._process(step)
		moved += int(i > 60 * 14 and face.mouth_open() > 0.0)
	_check(moved == 0, "Se nessuno dice basta, dopo un po' la bocca si ferma lo stesso", "%d fotogrammi aperti" % moved)
	face.free()


func _in_flight() -> void:
	var game := root.get_node("Game")
	var radio: Control = _main.ui.hud.radio
	game.start(1)
	var s: Sim = game.sim
	var seen: Array[String] = []
	var from := s.scroll
	var card_too := false
	var calls: RefCounted = root.get_node("Audio").catalogo.eventi[&"radio_nova"]
	calls.ultimo_us = 0
	s.new_threat.emit(&"raptor")
	while s.time < 9.0:
		s.inv = 9.0
		if radio._who != &"" and (seen.is_empty() or seen[-1] != radio._words):
			seen.append(radio._words)
			radio.say(&"doc", "Second.")
		card_too = card_too or radio.face.visible and _main.ui.hud.cards._card != &""
		await process_frame
	radio.say(&"nova", "A long line that somebody is still saying when the game gets paused.")
	for i in 20:
		s.inv = 9.0
		await process_frame
	game.pause()
	var frozen: float = radio._t
	for i in 30:
		await process_frame
	_check(radio._t == frozen and radio.face.mouth_open() == 0.0, "In pausa chi parla aspetta, a bocca chiusa", [frozen, radio._t])
	game.resume()
	while radio.busy():
		s.inv = 9.0
		await process_frame
	_check(seen.size() >= 2 and seen[0].begins_with("Good morning") and seen[1] == "Second.", "La prima battuta si legge, la seconda aspetta la fine della prima", seen)
	_check(calls.ultimo_us > 0, "Nova si annuncia col suo suono")
	_check(s.scroll > from + 200.0, "Mentre parlano si vola")
	_check(not card_too, "Volto e scheda del nemico nuovo non stanno insieme")
	var until := s.time + 8.0
	while s.time < until:
		s.inv = 9.0
		await process_frame
	_check(not radio.busy() and not radio.face.visible, "Poi il riquadro se ne va")
	s.new_threat.emit(&"raptor")
	await process_frame
	await process_frame
	radio.say(&"nova", "Third.")
	var both := false
	var heard := false
	until = s.time + 6.0
	while s.time < until:
		s.inv = 9.0
		both = both or radio.face.visible and _main.ui.hud.cards.showing()
		heard = heard or radio._words == "Third."
		await process_frame
	_check(heard and not both, "Se c'è già una scheda aperta, chi parla aspetta che si chiuda", [heard, both])
	game.to_menu()
	await process_frame


func _places() -> void:
	var game := root.get_node("Game")
	for size in SIZES:
		root.size = size
		await process_frame
		game.start(2)
		var hud: Control = _main.ui.hud
		var s: Sim = game.sim
		for i in 150:
			await process_frame
		_check(not hud.radio.busy(), "%s: al quadro 2 si parte in silenzio" % size)
		hud.radio.say(&"nova", "Take out its engines first, then the gondola underneath, quickly!")
		for i in 40:
			s.inv = 9.0
			await process_frame
		var area := Rect2(hud.radio.face.position, hud.radio.face.size).merge(hud.radio._plate())
		var over: Array[String] = []
		for b: Control in [hud.pause_button, hud.bomb_button, hud.missile_button]:
			if b.get_global_rect().intersects(area):
				over.append(b.name)
		if area.position.y < hud.gauges.top + hud.gauges.BOSS_END:
			over.append("strumenti")
		if area.position.x < 0.0 or area.end.x > hud.size.x:
			over.append("bordo")
		if area.end.y > hud.size.y * 0.4:
			over.append("troppo in basso")
		_check(over.is_empty(), "%s: volto e parole non coprono niente" % size, [over, area])
		game.to_menu()
		await process_frame
