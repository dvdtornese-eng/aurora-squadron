class_name SettingsScreen
extends UiScreen
## Impostazioni. Ogni modifica vale subito e si salva da sola.

var _head: HBoxContainer
var _panel: PanelContainer
var _scroll: ScrollContainer
var _first: OptionRow
var _cloud: Label
## Gli interruttori, per nome dell'impostazione: tasti come F le cambiano anche a schermata aperta.
var _switches: Dictionary[StringName, OptionRow] = {}


func build() -> void:
	var back := Backdrop.create(&"hangar")
	back.shade_top = 0.8
	back.shade_bottom = 0.85
	add_child(back)
	_head = header("SETTINGS")
	add_child(_head)
	_panel = panel()
	add_child(_panel)
	_scroll = scroller()
	_panel.add_child(_scroll)
	var pad := MarginContainer.new()
	pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pad.add_theme_constant_override(&"margin_right", 26)
	pad.add_theme_constant_override(&"margin_left", 16)
	_scroll.add_child(pad)
	var c := column(4)
	pad.add_child(c)
	_section(c, "SOUND")
	_first = OptionRow.create(OptionRow.Kind.SWITCH, "Sound", 0.0 if Audio.e_muto() else 1.0, func(v: float) -> void: Audio.muto(v < 0.5))
	c.add_child(_first)
	_first.focus_entered.connect(func() -> void: _scroll.scroll_vertical = 0)      # si rivede anche il titolo della parte
	for bus: Array in [["Music", &"Musica"], ["Effects", &"Effetti"], ["Interface", &"Interfaccia"]]:
		c.add_child(OptionRow.create(OptionRow.Kind.SLIDER, bus[0], Audio.leggi_volume(bus[1]), _on_volume.bind(bus[1])))
	_section(c, "PICTURE")
	c.add_child(OptionRow.create(OptionRow.Kind.CHOICE, "Quality", Settings.quality, func(v: float) -> void: Settings.quality = roundi(v),
			["AUTO", "LOW", "MEDIUM", "HIGH", "ULTRA"]))
	# Safari su iPhone non ha lo schermo intero per le pagine.
	if not OS.has_feature("mobile") and not OS.has_feature("web_ios"):
		c.add_child(_switch("Full screen", &"fullscreen"))
	c.add_child(_switch("Show frame rate", &"show_fps"))
	_section(c, "CONTROLS")
	c.add_child(_button("SHOW AND CHANGE CONTROLS", ui.open.bind(&"controls")))
	var sens := OptionRow.create(OptionRow.Kind.SLIDER, "Plane sensitivity", Settings.sensitivity, func(v: float) -> void: Settings.sensitivity = v)
	sens.low = Settings.SENSITIVITY_MIN
	sens.high = Settings.SENSITIVITY_MAX
	sens.percent = true
	c.add_child(sens)
	c.add_child(label("Finger, mouse, touchpad, stick and keys", &"SmallLabel"))
	c.add_child(_switch("Aim assist", &"aim_assist"))
	c.add_child(label("Stick and keys: near misses still hit", &"SmallLabel"))
	c.add_child(_switch("Left-handed buttons", &"left_handed"))
	if Haptics.available():
		c.add_child(_switch("Vibration", &"haptics"))
	if not Input.get_connected_joypads().is_empty():
		var told := label("Hold the controller and press this", &"SmallLabel", HORIZONTAL_ALIGNMENT_CENTER)
		c.add_child(told)      # sopra il pulsante: sotto, con le frecce, resterebbe fuori dalla lista
		c.add_child(_button("TEST CONTROLLER VIBRATION", func() -> void: told.text = ui.haptics.try_pad()))
	_section(c, "COMFORT")
	c.add_child(OptionRow.create(OptionRow.Kind.SLIDER, "Screen shake", Settings.screen_shake, func(v: float) -> void: Settings.screen_shake = v))
	c.add_child(_switch("Reduce flashes", &"reduced_flashes"))
	c.add_child(_switch("Reduce motion", &"reduced_motion"))
	_section(c, "ABOUT")
	c.add_child(_button("CREDITS", ui.open.bind(&"credits")))
	c.add_child(_button("SOFTWARE LICENSES", ui.open.bind(&"credits", {"page": &"licenses"})))
	# Nel browser il gioco sta dentro tornil.it, con l'accesso e l'informativa del sito: questo foglio vale per il gioco installato.
	if not OS.has_feature("web"):
		c.add_child(_button("PRIVACY", ui.open.bind(&"credits", {"page": &"privacy"})))
	if WebPage.version() != "":
		c.add_child(label("Version " + WebPage.version(), &"EyebrowLabel", HORIZONTAL_ALIGNMENT_CENTER))
	if ui.cloud.linked():
		_cloud = label("", &"SmallLabel", HORIZONTAL_ALIGNMENT_CENTER)
		c.add_child(_cloud)
		ui.cloud.updated.connect(_say_cloud)
		_say_cloud()
	if Game.state == Game.State.MENU:
		c.add_child(_button("ERASE PROGRESS", ui.open.bind(&"confirm", {
			"title": "ERASE ALL PROGRESS?", "text": "Stages, coins, upgrades and records go back to zero on %s. This cannot be undone." % (
					ui.cloud.reach() if not Profile.cloud.is_empty() else "this device"),
			"yes": "ERASE", "action": _erase})))
	var end := Control.new()
	end.custom_minimum_size.y = 20
	c.add_child(end)
	Settings.changed.connect(_on_setting)


func _say_cloud() -> void:
	_cloud.text = ui.cloud.words()


func _process(_delta: float) -> void:
	_first.show_value(0.0 if Audio.e_muto() else 1.0)


func _on_setting(key: StringName) -> void:
	if _switches.has(key):
		_switches[key].show_value(1.0 if Settings.get(key) else 0.0)


## Chi alza un volume vuole sentire: il muto si toglie da solo.
func _on_volume(v: float, bus: StringName) -> void:
	Audio.volume(bus, v)
	if v > 0.0:
		Audio.muto(false)


func _erase() -> void:
	Profile.erase()
	ui.show_menu()


func _section(c: VBoxContainer, words: String) -> void:
	var l := label(words, &"EyebrowLabel")
	l.custom_minimum_size.y = 70
	l.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	c.add_child(l)


func _switch(words: String, key: StringName) -> OptionRow:
	var r := OptionRow.create(OptionRow.Kind.SWITCH, words, 1.0 if Settings.get(key) else 0.0, func(v: float) -> void: Settings.set(key, v > 0.5))
	_switches[key] = r
	return r


## Un pulsante dentro la lista: chi ci trascina sopra il dito la fa scorrere.
func _button(words: String, action: Callable) -> UiButton:
	var b := UiButton.create(words, action)
	b.mouse_filter = Control.MOUSE_FILTER_PASS
	return b


func arrange() -> void:
	place(_head, Rect2(area.position + Vector2(36, 32), Vector2(area.size.x - 72, 124)))
	var w := minf(1080.0 * big, area.size.x - 50.0)
	var top := area.position.y + 170.0
	place_big(_panel, Rect2(size.x / 2.0 - w / 2.0, top, w, area.end.y - top - 30.0))


func first_focus() -> Control:
	return _first
