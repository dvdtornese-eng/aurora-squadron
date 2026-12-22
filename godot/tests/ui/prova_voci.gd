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
