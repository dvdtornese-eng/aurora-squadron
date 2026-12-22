class_name PauseScreen
extends UiScreen
## Pausa: il gioco resta visibile sotto, scurito.

var _panel: PanelContainer
var _resume: UiButton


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
	c.add_child(label("TRAINING" if training else "STAGE %d OF %d · %s" % [sim.level, Campaign.STAGE_COUNT, sim.mode.title], &"EyebrowLabel", HORIZONTAL_ALIGNMENT_CENTER))
	c.add_child(label("PAUSED", &"TitleLabel", HORIZONTAL_ALIGNMENT_CENTER))
	c.add_child(label(sim.stage.title.get_slice(" · ", 0), &"SmallLabel", HORIZONTAL_ALIGNMENT_CENTER))
	c.add_child(HSeparator.new())
	_resume = UiButton.create("RESUME", func() -> void: ui.resume_requested.emit(), true, &"ui_play", 150)
	c.add_child(_resume)
	if training:
		c.add_child(UiButton.create("SKIP TRAINING", _skip, false, &"ui_arrow_right"))
	else:
		c.add_child(UiButton.create("RESTART STAGE", ui.open.bind(&"confirm", {
			"title": "RESTART STAGE?", "text": "You go back to the start of this stage with the weapons you had then.",
			"yes": "RESTART", "action": func() -> void: ui.retry_requested.emit()}), false, &"ui_retry"))
	c.add_child(UiButton.create("SETTINGS", ui.open.bind(&"settings"), false, &"ui_settings"))
	c.add_child(UiButton.create("MAIN MENU", ui.open.bind(&"confirm", {
		"title": "LEAVE THE FLIGHT?", "text": "Your progress is safe up to the %s you reached." % ("last boss" if Profile.checkpoint.has("boss") else "start of the last stage"),
		"yes": "LEAVE", "action": func() -> void: ui.menu_requested.emit()}), false, &"ui_home"))
	c.add_child(QuickBar.new(true))
	enter([_panel])


func _skip() -> void:
	ui.tutorial_skipped.emit()
	ui.resume_requested.emit()


func arrange() -> void:
	var w := minf(760.0 * big, area.size.x - 80.0)
	var h := tall(_panel)
	place_big(_panel, Rect2(size.x / 2.0 - w / 2.0, size.y / 2.0 - h / 2.0, w, h))


func hints() -> Array:
	return [["SELECT", [JOY_BUTTON_A], ["ENTER"]], ["RESUME", [JOY_BUTTON_B], ["ESC"]]]


func first_focus() -> Control:
	return _resume
