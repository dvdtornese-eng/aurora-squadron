class_name SettingsScreen
extends UiScreen
## Impostazioni. Ogni modifica vale subito e si salva da sola.

var _head: HBoxContainer
var _panel: PanelContainer
var _scroll: ScrollContainer
var _first: OptionRow


func build() -> void:
	var back := Backdrop.create(&"hangar")
	back.shade_top = 0.8
	back.shade_bottom = 0.85
	add_child(back)
	_head = header("SETTINGS")
	add_child(_head)
	_panel = panel()
	add_child(_panel)
	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.follow_focus = true
	_panel.add_child(_scroll)
	var pad := MarginContainer.new()
	pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pad.add_theme_constant_override(&"margin_right", 26)
	pad.add_theme_constant_override(&"margin_left", 16)
	_scroll.add_child(pad)
	var c := column(4)
	pad.add_child(c)
	_section(c, "SOUND")
	for bus: Array in [["Music", &"Musica"], ["Effects", &"Effetti"], ["Interface", &"Interfaccia"]]:
		var r := OptionRow.create(OptionRow.Kind.SLIDER, bus[0], Audio.leggi_volume(bus[1]), func(v: float) -> void: Audio.volume(bus[1], v))
		c.add_child(r)
		if _first == null:
			_first = r
	_section(c, "PICTURE")
	c.add_child(OptionRow.create(OptionRow.Kind.CHOICE, "Quality", Settings.quality, func(v: float) -> void: Settings.quality = roundi(v),
			["AUTO", "LOW", "MEDIUM", "HIGH", "ULTRA"]))
	# Safari su iPhone non ha lo schermo intero per le pagine.
	if not OS.has_feature("mobile") and not OS.has_feature("web_ios"):
		c.add_child(_switch("Full screen", &"fullscreen"))
	c.add_child(_switch("Show frame rate", &"show_fps"))
	_section(c, "CONTROLS")
	c.add_child(UiButton.create("SHOW AND CHANGE CONTROLS", ui.open.bind(&"controls")))
	var sens := OptionRow.create(OptionRow.Kind.SLIDER, "Touch sensitivity", Settings.touch_sensitivity, func(v: float) -> void: Settings.touch_sensitivity = v)
	sens.low = 0.6
	sens.high = 2.0
	c.add_child(sens)
	c.add_child(_switch("Left-handed buttons", &"left_handed"))
	c.add_child(_switch("Vibration", &"haptics"))
	_section(c, "COMFORT")
	c.add_child(OptionRow.create(OptionRow.Kind.SLIDER, "Screen shake", Settings.screen_shake, func(v: float) -> void: Settings.screen_shake = v))
	c.add_child(_switch("Reduce flashes", &"reduced_flashes"))
	c.add_child(_switch("Reduce motion", &"reduced_motion"))
	_section(c, "ABOUT")
	c.add_child(UiButton.create("CREDITS AND LICENSES", ui.open.bind(&"credits")))
	if Game.state == Game.State.MENU:
		c.add_child(UiButton.create("ERASE PROGRESS", ui.open.bind(&"confirm", {
			"title": "ERASE ALL PROGRESS?", "text": "Stages, records and the flight log on this device go back to zero. This cannot be undone.",
			"yes": "ERASE", "action": _erase})))
	var end := Control.new()
	end.custom_minimum_size.y = 20
	c.add_child(end)


func _erase() -> void:
	Profile.erase()
	ui.show_menu()


func _section(c: VBoxContainer, words: String) -> void:
	var l := label(words, &"EyebrowLabel")
	l.custom_minimum_size.y = 70
	l.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	c.add_child(l)


func _switch(words: String, key: StringName) -> OptionRow:
	return OptionRow.create(OptionRow.Kind.SWITCH, words, 1.0 if Settings.get(key) else 0.0, func(v: float) -> void: Settings.set(key, v > 0.5))


func arrange() -> void:
	place(_head, Rect2(area.position + Vector2(36, 32), Vector2(area.size.x - 72, 124)))
	var w := minf(1080.0 * big, area.size.x - 50.0)
	var top := area.position.y + 170.0
	place_big(_panel, Rect2(size.x / 2.0 - w / 2.0, top, w, area.end.y - top - 30.0))


func first_focus() -> Control:
	return _first
