class_name HudRadio
extends Control
## I personaggi che parlano in volo: un volto e una o due righe in un angolo, solo in certi momenti. Le battute stanno nella
## scheda di ogni quadro (`StageData.calls`); non fermano il gioco e una nuova non copre mai quella che si sta leggendo.

const LETTERS_PER_SECOND := 52.0
## Quanto resta dopo l'ultima lettera: un minimo e un po' per ogni lettera.
const READ_TIME := 1.1
const READ_PER_LETTER := 0.022
## Una battuta che aspetta più di così non serve più.
const STALE := 6.0
const FACE := 172.0
const PLATE := Vector2(600, 148)
const SIZE := 36

var sim: Sim
## Le schede dei nemici nuovi, nello stesso angolo: chi parla aspetta che quella aperta si chiuda.
var cards: HudCards
var left := 30.0
var top := 300.0
## Larghezza libera di fianco al campo: se basta, volto e parole stanno lì, uno sopra l'altro.
var margin := 0.0
var face: TalkingFace
## Quello che aspetta di essere detto: { who, words, t }.
var _queue: Array[Dictionary] = []
var _lines: Array[Speaker.Line] = []
var _stage: StageData
var _who: StringName
var _words := ""
var _shown_words := ""
var _t := 0.0
var _in := 0.0


func _ready() -> void:
	face = TalkingFace.new()
	add_child(face)
	face.hide()


func bind(s: Sim) -> void:
	sim = s
	_stage = null
	_who = &""
	_queue.clear()
	_in = 0.0
	face.hide()
	s.mission_started.connect(func(_m: Mission) -> void: _moment("mission"))
	s.boss_arrived.connect(func(b: Boss) -> void: _moment("octopus" if b.type == &"octopus" else "boss"))
	s.boss_enraged.connect(func(_b: Boss) -> void: _moment("rage"))
	s.prisoners_seen.connect(func(_c: Captive) -> void: _moment("cage"))
	s.prisoners_freed.connect(func(_c: Captive) -> void: _moment("freed"))
	s.twist_changed.connect(func(kind: StringName) -> void: if s.phase == Sim.Phase.RUN: _moment(kind if kind != &"" else &"clear"))
	s.ace_arrived.connect(func(_e: Enemy) -> void: _moment("ace"))
	s.ace_left.connect(func(_e: Enemy, down: bool) -> void: _moment("aced" if down else "away"))


## Qualcuno sta parlando: le altre schede aspettano.
func busy() -> bool:
	return _who != &"" or not _queue.is_empty()


func say(who: StringName, words: String) -> void:
	_queue.append({"who": who, "words": words, "t": 0.0})


## Ogni battuta si dice una volta sola, anche se il momento torna: due gabbie, il boss dopo un «Continue».
func _moment(which: String) -> void:
	for l in _lines.filter(func(x: Speaker.Line) -> bool: return x.moment == which):
		_lines.erase(l)
		say(l.who, l.words)


func _process(delta: float) -> void:
	if sim == null or not is_visible_in_tree():
		return
	# L'interfaccia continua a girare anche in pausa: chi parla invece aspetta la ripresa, a bocca chiusa.
	if Game.state == Game.State.PAUSE:
		face.talking = false
		return
	if _stage != sim.stage:
		_enter(sim.stage)
	_follow_road()
	for q in _queue:
		q.t += delta
	_queue = _queue.filter(func(q: Dictionary) -> bool: return q.t < STALE)
	# In silenzio finché il quadro non si vede e quando il giocatore non vola più.
	var quiet := sim.fade > 0.5 or sim.phase == Sim.Phase.TUTORIAL
	if _who == &"" and not _queue.is_empty() and not quiet and not cards.showing():
		_start(_queue.pop_front())
	if _who == &"":
		return
	_t += delta
	var typing := _words.length() / LETTERS_PER_SECOND
	var over := _t > typing + READ_TIME + _words.length() * READ_PER_LETTER or not sim.playing or quiet
	face.talking = _t < typing and not over
	if over and _in >= 1.0:
		Audio.suona(&"ui_radio_chiudi")
	_in = move_toward(_in, 0.0 if over else 1.0, delta * 5.0)
	if over and _in <= 0.0:
		_who = &""
		face.hide()
	_place()
	queue_redraw()


func _enter(stage: StageData) -> void:
	_stage = stage
	_lines = Speaker.lines(stage)
	_queue.clear()
	# Chi riparte dal boss conosce già il quadro.
	if not sim.from_boss:
		_moment("start")


## Le battute legate a un punto della strada: si dicono una volta, passandoci.
func _follow_road() -> void:
	if sim.phase != Sim.Phase.RUN or _lines.is_empty():
		return
	var p := sim.progress() * 100.0
	for i in range(_lines.size() - 1, -1, -1):
		var l := _lines[i]
		if l.moment.is_valid_int() and p >= l.moment.to_int():
			_lines.remove_at(i)
			say(l.who, l.words)


func _start(q: Dictionary) -> void:
	_who = q.who
	_words = q.words
	_t = 0.0
	_shown_words = UiStyle.wrap(UiStyle.SEMI, _words, _plate().size.x - (56.0 if _beside() else 84.0), SIZE)
	face.show_face(_who)
	face.show()
	Audio.suona(Speaker.sound(_who))


func _beside() -> bool:
	return margin >= 330.0


func _plate() -> Rect2:
	if _beside():
		return Rect2(left, top + FACE + 14.0, margin - 12.0, 232.0)
	return Rect2(left + FACE - 34.0, top + 12.0, PLATE.x, PLATE.y)


## Quanto occupa chi sta parlando: vuoto se la radio tace.
func box() -> Rect2:
	return _plate().merge(Rect2(left, top, FACE, FACE)) if visible and _in > 0.3 else Rect2()


func _slide() -> float:
	return 0.0 if Settings.reduced_motion else -90.0 * pow(1.0 - _in, 2.0)


func _place() -> void:
	face.size = Vector2(FACE, FACE)
	face.position = Vector2(left + _slide(), top)
	face.modulate.a = _in


func _draw() -> void:
	if _who == &"":
		return
	var tint := Speaker.tint(_who)
	var r := _plate()
	r.position.x += _slide() * 0.4
	var d := r.size.y * TalkingFace.SLANT
	var shape := PackedVector2Array([r.position + Vector2(d, 0), Vector2(r.end.x, r.position.y), r.end - Vector2(d, 0), Vector2(r.position.x, r.end.y)])
	draw_colored_polygon(shape, Color(UiStyle.NAVY, 0.74 * _in))
	draw_line(shape[1], shape[2], Color(tint, _in), 6.0, true)
	var x := r.position.x + (26.0 if _beside() else 56.0)
	draw_string(UiStyle.spaced(UiStyle.BOLD, 4), Vector2(x, r.position.y + 38.0), Speaker.display_name(_who), HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Color(tint, _in))
	var count := 9999 if Settings.reduced_motion else int(_t * LETTERS_PER_SECOND)
	var y := r.position.y + 80.0
	for line in _shown_words.split("\n"):
		if count <= 0:
			break
		draw_string(UiStyle.SEMI, Vector2(x, y), line.left(count), HORIZONTAL_ALIGNMENT_LEFT, -1, SIZE, Color(UiStyle.CREAM, _in))
		count -= line.length()
		y += 42.0
