class_name PauseScreen
extends UiScreen
## Pausa: il gioco resta visibile sotto, scurito.

var _panel: PanelContainer
var _resume: UiButton
## I premi presi finora, nella modalità a ondate.
var _perks: Label


func _init() -> void:
	overlay = true


func build() -> void:
	var dark := ColorRect.new()
	dark.color = Color(UiStyle.NAVY, 0.66)
	dark.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dark)
	_panel = panel()
	add_child(_panel)
	var c := column(18)
	_panel.add_child(c)
	var sim := Game.sim
	var training := ui.hud.tutorial.can_skip()
	c.add_child(label("TRAINING" if training else "%s · %s" % [sim.stage.heading(), sim.mode.title], &"EyebrowLabel", HORIZONTAL_ALIGNMENT_CENTER))
	c.add_child(label("PAUSED", &"TitleLabel", HORIZONTAL_ALIGNMENT_CENTER))
	c.add_child(label(sim.stage.title.get_slice(" · ", 0) if sim.sortie == null else sim.sortie.goal.name, &"SmallLabel", HORIZONTAL_ALIGNMENT_CENTER))
	if sim.sortie != null and not training:      # che cosa manca alle stelle
		var marks := sim.sortie.marks(sim)
		for i in range(1, Sortie.STARS):
			var words := sim.sortie.goal.orders_text() if i == 1 else sim.sortie.goal.hits_text()
			c.add_child(star_line(words, UiStyle.YELLOW if marks[i] else StarRow.OFF, &"SmallLabel", 720.0))
	if sim.survival != null and not sim.survival.perks.is_empty():
		_perks = label("", &"SmallLabel", HORIZONTAL_ALIGNMENT_CENTER)
		c.add_child(_perks)
	c.add_child(HSeparator.new())
	_resume = UiButton.create("RESUME", func() -> void: ui.resume_requested.emit(), true, &"ui_play", 150)
	c.add_child(_resume)
	if training:
		c.add_child(UiButton.create("SKIP TRAINING", _skip, false, &"ui_arrow_right"))
	elif sim.survival != null:
		c.add_child(UiButton.create("START OVER", ui.open.bind(&"confirm", {
			"title": "START OVER?", "text": "This run ends here. Your wave and score still count.",
			"yes": "START OVER", "action": func() -> void: ui.retry_requested.emit()}), false, &"ui_retry"))
	elif sim.sortie != null:      # si rifà senza chiedere conferma: un quadro è breve e le monete restano
		c.add_child(UiButton.create("RESTART MISSION" if sim.duo == null else "RESTART DUET", func() -> void: ui.retry_requested.emit(), false, &"ui_retry"))
	else:
		c.add_child(UiButton.create("RESTART STAGE", ui.open.bind(&"confirm", {
			"title": "RESTART STAGE?", "text": "You go back to the start of this stage with the weapons you had then.",
			"yes": "RESTART", "action": func() -> void: ui.retry_requested.emit()}), false, &"ui_retry"))
	c.add_child(UiButton.create("SETTINGS", ui.open.bind(&"settings"), false, &"ui_settings"))
	if sim.sortie != null:      # con le frecce si vola subito il quadro prima o quello dopo, senza passare dalla mappa
		var r := row(18)
		r.add_child(fly_beside(sim.sortie.id, -1))
		r.add_child(UiButton.create("MAP" if sim.duo == null else "MATCHES", func() -> void: ui.map_requested.emit(sim.sortie.id), false, &"ui_home"))
		r.add_child(fly_beside(sim.sortie.id, 1))
		c.add_child(r)
	else:
		c.add_child(UiButton.create("MAIN MENU", ui.open.bind(&"confirm", {
			"title": "LEAVE THE FLIGHT?", "text": "This run ends here. Your wave and score still count." if sim.survival != null else "Your progress is safe up to the %s you reached." % ("last boss" if Profile.checkpoint.has("boss") else "start of the last stage"),
			"yes": "LEAVE", "action": func() -> void: ui.menu_requested.emit()}), false, &"ui_home"))
	var quick := QuickBar.new(true)
	if ui.can_invite() and not training:      # nella stessa riga: sul telefono di lato la pausa è già alta quanto lo schermo
		var mate := UiButton.create("P2 ON BOARD" if ui.mate_ready() else "INVITE P2", ui.open.bind(&"invite"))
		mate.add_theme_font_size_override(&"font_size", 34)
		quick.add_child(mate)
	c.add_child(quick)
	enter([_panel])


func _skip() -> void:
	ui.tutorial_skipped.emit()
	ui.resume_requested.emit()


func arrange() -> void:
	var w := minf(760.0 * big, area.size.x - 80.0)
	if _perks != null:
		var taken := Game.sim.survival.perks
		write(_perks, " · ".join(taken.keys().map(func(id: StringName) -> String:
			return Survival.PERKS[id].title + (" x%d" % taken[id] if taken[id] > 1 else ""))), w / big - 100.0)
	var h := tall(_panel)
	place_big(_panel, Rect2(size.x / 2.0 - w / 2.0, size.y / 2.0 - h / 2.0, w, h))


func hints() -> Array:
	return [[_resume, JOY_BUTTON_B, "ESC"]]


func first_focus() -> Control:
	return _resume
