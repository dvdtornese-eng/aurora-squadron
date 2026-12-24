class_name WaitScreen
extends UiScreen
## Attesa delle immagini: prima che arrivino, sulla versione web (vedi ExtraPack), e poi che si leggano: quanto manca, la missione
## se si sta per volare, e un consiglio alla volta. Usa solo immagini del primo pacco. Argomento: stage, 0 se non si parte.

const WORDS: Dictionary[StringName, String] = {
	ExtraPack.HANGAR: "OPENING THE HANGAR", ExtraPack.FLIGHT: "PREPARING THE SQUADRON", ExtraPack.PLANES: "PREPARING THE SQUADRON",
	ExtraPack.CHARTS: "UNROLLING THE MAPS", ExtraPack.ZOMBIES: "WAKING THE DEAD",
	ExtraPack.CHAPTERS[0]: "FLYING TO THE NEXT STAGE", ExtraPack.CHAPTERS[1]: "FLYING TO THE NEXT STAGE",
	ExtraPack.CHAPTERS[2]: "FLYING TO THE NEXT STAGE", ExtraPack.CHAPTERS[3]: "FLYING TO THE NEXT STAGE",
}
## Icona, titolo, testo. Ogni frase segue le regole in `scripts/combat`: se cambiano, vanno cambiate anche qui.
const TIPS: Array = [
	[&"power", "STACK THE CRATES", "Every power crate adds guns for a while. At power x4 homing rockets join in."],
	[&"ui_trophy", "WEAPONS ARE PRIZES", "Win certain missions and a new weapon joins the parachute crates. It keeps coming in every mission after that."],
	[&"ui_star", "KEEP THE COMBO ALIVE", "Hit after hit the multiplier climbs to x4. Two quiet seconds, or one hit taken, and it is gone."],
	[&"bomb", "BOMBS SAVE LIVES", "A bomb wipes every enemy shot off the screen. Drop it before you are cornered, not after."],
	[&"shield", "SHIELDS TAKE ONE HIT", "A shield stops a single hit, then it breaks. Use it to reach what the others leave behind."],
	[&"med", "LOOK FOR PARACHUTES", "When the sky gets crowded the fleet drops supplies. They fall straight down and never run away."],
	[&"coin", "COINS MAKE YOU STRONGER", "Spend them in the hangar on guns, missiles, bombs and shields. What you buy stays with the squadron."],
	[&"missile", "MISSILES FIND THEIR WAY", "Launch them early: they pick their own targets and leave your guns free for the rest."],
	[&"power", "TAP TO AIM, HOLD TO RACE", "On a controller or keyboard a tap nudges the plane and a long push races across. Hold L1 or Shift to fly slowly."],
	[&"ui_retry", "THE SIREN IS A CHECKPOINT", "When the boss alarm sounds your progress is saved. Shot down after that? Fight the boss again right away."],
	[&"ui_trophy", "THE CAMPAIGN WAITS FOR YOU", "Every stage you reach is saved. Leave when you like and carry on from there."],
]
const TIP_TIME := 7.0
const SAMPLE := 0.5

## Se c'è, i pacchi sono arrivati e si stanno leggendo le immagini del quadro: dice a che punto è, da 0 a 1.
var reading: Callable:
	set(value):
		reading = value
		_update()

var _head: HBoxContainer
var _plane: FlightView
var _card: PanelContainer
var _brief: Label
var _tip: PanelContainer
var _tip_row: HBoxContainer
var _tip_icon: TextureRect
var _tip_title: Label
var _tip_text: Label
var _meter: VBoxContainer
var _title: Label
var _amount: Label
var _left: Label
var _bar: Control
var _index := 0
var _tip_t := 0.0
var _got := Vector2.ZERO
var _sample_t := 0.0
var _speed := 0.0


func build() -> void:
	var back := Backdrop.create(&"menu_sky", 3)
	back.shade_top = 0.55
	back.shade_bottom = 0.9
	add_child(back)
	_plane = FlightView.create(Campaign.pilot(Profile.pilot).sprite)
	add_child(_plane)
	_head = header("")
	_head.visible = ui.can_go_back()
	add_child(_head)
	if int(args.get("stage", 0)) > 0:
		_build_card(Campaign.stage(args.stage) if ui.sortie == 0 else Sorties.card(ui.sortie))
	_build_tip()
	_build_meter()
	# Il primo consiglio per chi non ha mai volato è come si vola.
	_index = randi_range(0, TIPS.size() - 1) if Profile.tutorial_done else -1
	_say()
	ExtraPack.wait_over.connect(_update.unbind(1))
	enter(_parts())


## I riquadri, dall'alto in basso.
func _parts() -> Array[Control]:
	var all: Array[Control] = [_tip, _meter]
	if _card != null:
		all.push_front(_card)
	return all


func _build_card(s: StageData) -> void:
	_card = panel(&"PaperPanel")
	add_child(_card)
	var c := column(4)
	_card.add_child(c)
	var top := row(10)
	c.add_child(top)
	var waves := s.number == Survival.STAGE
	var number := label(s.heading(), &"InkSmallLabel")
	number.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(number)
	top.add_child(label(s.title.get_slice(" · ", 1) if s.sortie == 0 else s.place(), &"InkSmallLabel"))
	var title := label(s.place() if s.sortie == 0 else Sorties.goal(s.sortie).name, &"InkLabel")
	title.add_theme_font_size_override(&"font_size", UiStyle.fit(UiStyle.TITLE, title.text, 760.0, 64))
	c.add_child(title)
	_brief = label("", &"TypedLabel")
	c.add_child(_brief)
	var target := label("BEST WAVE  %d" % Profile.survival.wave if waves else Sorties.goal(s.sortie).type_name() if s.sortie > 0 else "TARGET  %s" % (s.boss_name if s.has_boss() else "COINS"), &"InkSmallLabel")
	target.add_theme_color_override(&"font_color", UiStyle.GREASE)
	c.add_child(target)


func _build_tip() -> void:
	_tip = panel()
	_tip.custom_minimum_size.y = 236      # tre righe: il riquadro non cambia misura da un consiglio all'altro
	add_child(_tip)
	_tip_row = row(28)
	_tip.add_child(_tip_row)
	_tip_icon = TextureRect.new()
	_tip_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_tip_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_tip_icon.custom_minimum_size = Vector2(112, 112)
	_tip_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_tip_row.add_child(_tip_icon)
	var c := column(2)
	c.alignment = BoxContainer.ALIGNMENT_CENTER
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tip_row.add_child(c)
	_tip_title = label("", &"EyebrowLabel")
	c.add_child(_tip_title)
	_tip_text = label("", &"")
	c.add_child(_tip_text)


func _build_meter() -> void:
	_meter = column(14)
	add_child(_meter)
	_title = label("", &"TitleLabel", HORIZONTAL_ALIGNMENT_CENTER)
	_meter.add_child(_title)
	_bar = Control.new()
	_bar.custom_minimum_size.y = 34
	_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bar.draw.connect(_draw_bar)
	_meter.add_child(_bar)
	var under := row(10)
	_meter.add_child(under)
	_amount = label("", &"EyebrowLabel")
	_amount.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	under.add_child(_amount)
	_left = label("", &"EyebrowLabel")
	under.add_child(_left)
	_update()


func arrange() -> void:
	big = minf(big, 1.15)
	var w := 880.0 * big if wide else minf(940.0, area.size.x - 90.0)
	if _card != null:
		write(_brief, Campaign.stage(args.stage).brief if not DuoBook.has(ui.sortie) else " ".join(DuoBook.row(ui.sortie).how), w / big - 100.0)
	write(_tip_text, _tip_text.text.replace("\n", " "), w / big - 240.0)
	var parts := _parts()
	var h := 28.0 * big * (parts.size() - 1)
	for p in parts:
		h += tall(p)
	var x := area.end.x - w - area.size.x * 0.06 if wide else size.x / 2.0 - w / 2.0
	var y := area.position.y + (area.size.y - h) / 2.0 if wide else area.end.y - h - 80.0
	var top := y
	for p in parts:
		place_big(p, Rect2(x, y, w, tall(p)))
		y += tall(p) + 28.0 * big
	place(_head, Rect2(area.position + Vector2(36, 32), Vector2(124, 124)))
	if wide:
		place(_plane, Rect2(area.position.x + area.size.x * 0.03, area.position.y + area.size.y * 0.16, area.size.x * 0.46, area.size.y * 0.5))
	else:
		place(_plane, Rect2(40, area.position.y + 130.0, size.x - 80.0, maxf(200.0, top - area.position.y - 170.0)))


## Chi torna indietro rinuncia ad aspettare; i pacchi continuano ad arrivare.
func _exit_tree() -> void:
	ExtraPack.cancel()


func hints() -> Array:
	return [["BACK", [JOY_BUTTON_B], ["ESC"]]] if ui.can_go_back() else []


func _process(delta: float) -> void:
	_tip_t += delta
	if _tip_t > TIP_TIME:
		_index = wrapi(_index + 1, 0, TIPS.size())
		if Settings.reduced_motion:
			_say()
		else:
			var t := _tip_row.create_tween()
			t.tween_property(_tip_row, ^"modulate:a", 0.0, 0.18)
			t.tween_callback(_say)
			t.tween_property(_tip_row, ^"modulate:a", 1.0, 0.24)
		_tip_t = 0.0
	_sample_t += delta
	if _sample_t >= SAMPLE or reading.is_valid():
		_update()


func _say() -> void:
	var tip: Array = TIPS[_index] if _index >= 0 else _flying()
	_tip_icon.texture = UiStyle.face(tip[0])
	_tip_title.text = tip[1]
	write(_tip_text, tip[2], _tip.size.x - 240.0 if _tip.size.x > 300.0 else 600.0)


## Come si vola con quello che il giocatore ha in mano.
func _flying() -> Array:
	match ui.device:
		PlayerInput.Device.TOUCH:
			return [&"ui_play", "FLY WITH ONE FINGER", "Drag anywhere on the screen: the plane moves with your finger, never under it. Your guns fire on their own."]
		PlayerInput.Device.MOUSE:
			return [&"ui_play", "FLY WITH THE MOUSE", "The plane moves with your mouse or touchpad and the guns fire on their own. Left click launches missiles, right click drops the bomb."]
	var pad := ui.device == PlayerInput.Device.GAMEPAD
	var names: Array = [&"missiles", &"bomb"].map(func(a: StringName) -> String: return Glyph.word(Bindings.button(a)) if pad else Bindings.key_name(a))
	return [&"ui_play", "FLY WITH THE LEFT STICK" if pad else "FLY WITH THE ARROW KEYS", "Your guns fire on their own. %s launches missiles, %s drops the bomb." % names]


## Byte arrivati, velocità e tempo che manca.
func _update() -> void:
	if reading.is_valid():
		_got = Vector2(reading.call(), 1.0)
		_name("STARTING ENGINES")
		_amount.text = "%d%%" % roundi(_got.x * 100.0)
		_left.text = ""
		_bar.queue_redraw()
		return
	var now := ExtraPack.received()
	if now.y == 0.0:
		now = Vector2(_got.y, _got.y)      # sono arrivati tutti: la barra resta piena mentre nasce il mondo di gioco
	if _got.y == now.y and _sample_t > 0.0:
		var speed := maxf(0.0, now.x - _got.x) / _sample_t
		_speed = speed if _speed == 0.0 else lerpf(_speed, speed, 0.15)
	_sample_t = 0.0
	_got = now
	_amount.text = "%.1f OF %.1f MB" % [now.x / 1e6, now.y / 1e6]
	_left.text = ""
	var done := now.x >= now.y
	match ExtraPack.wait_status():
		ExtraPack.Status.OFFLINE:
			_name("WAITING FOR THE CONNECTION")
		ExtraPack.Status.LOST:
			_name("NEW VERSION: RELOAD THE PAGE")
		_:
			_name("READY" if done else WORDS.get(ExtraPack.first_awaited(), "ROLLING OUT YOUR PLANE"))
			if not done and _speed > 1000.0:
				var seconds := ceili((now.y - now.x) / _speed)
				_left.text = "%d S LEFT" % seconds if seconds < 100 else "%d MIN LEFT" % ceili(seconds / 60.0)
	_bar.queue_redraw()


func _name(words: String) -> void:
	if _title.text != words:
		_title.text = words
		_title.add_theme_font_size_override(&"font_size", UiStyle.fit(UiStyle.TITLE, words, 860.0, 62))


## Una fila di tacche che si accendono, come i valori degli aerei nell'hangar.
func _draw_bar() -> void:
	const COUNT := 28
	const GAP := 6.0
	var w := (_bar.size.x + GAP) / COUNT
	var lit := (_got.x / _got.y if _got.y > 0.0 else 1.0) * COUNT
	for i in COUNT:
		var r := Rect2(i * w, 0, w - GAP, _bar.size.y)
		_bar.draw_rect(r, Color("20303d"))
		_bar.draw_rect(r, Color(UiStyle.YELLOW, clampf(lit - i, 0.0, 1.0)))
