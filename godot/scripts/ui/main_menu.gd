class_name MainMenu
extends UiScreen
## Copertina e menu principale: la portaerei all'alba, l'aereo del pilota scelto e il pulsante per decollare.

var _back: Backdrop
var _plane: FlightView
var _logo: Logo
var _menu: VBoxContainer
var _play: UiButton
var _shop: UiButton
var _touch: Label
var _version: Label
var _quick: QuickBar
var _leave: UiButton
var _t := 0.0


## Il titolo del gioco, disegnato a mano per avere le righe strette.
class Logo extends Control:
	const HEIGHT := 372.0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var c := size.x / 2.0
		var big := UiStyle.spaced(UiStyle.TITLE, 4)
		var small := UiStyle.spaced(UiStyle.TITLE, 16)
		var fs := UiStyle.fit(big, "AURORA", minf(size.x, 900.0), 260)
		var k := fs / 236.0
		UiStyle.band(self, Rect2(c - 480.0, 40.0, 960.0, HEIGHT - 40.0), Color(UiStyle.NAVY, 0.5))
		for line: Array in [[big, "AURORA", fs, 226.0 * k, UiStyle.CREAM], [small, "SQUADRON", roundi(118.0 * k), 344.0 * k, UiStyle.YELLOW]]:
			var w: float = line[0].get_string_size(line[1], HORIZONTAL_ALIGNMENT_LEFT, -1, line[2]).x
			var at := Vector2(c - w / 2.0, line[3])
			# Lettere in lamiera: ombra portata, spessore scuro, faccia chiara.
			draw_string_outline(line[0], at + Vector2(6, 14), line[1], HORIZONTAL_ALIGNMENT_LEFT, -1, line[2], 16, Color(UiStyle.NAVY, 0.35))
			for i in 4:
				draw_string(line[0], at + Vector2(1.2 * i + 1.2, 2.0 * i + 2.0), line[1], HORIZONTAL_ALIGNMENT_LEFT, -1, line[2], (line[4] as Color).darkened(0.62))
			draw_string(line[0], at, line[1], HORIZONTAL_ALIGNMENT_LEFT, -1, line[2], line[4])
		var f := UiStyle.spaced(UiStyle.BOLD, 8)
		UiStyle.text(self, f, Vector2(c + 4.0, 38.0), "AFTER THE FLASH", 40, UiStyle.CREAM, HORIZONTAL_ALIGNMENT_CENTER, 12)
		for side: float in [-1.0, 1.0]:
			draw_line(Vector2(c + side * 222.0, 25.0), Vector2(c + side * 420.0, 25.0), Color(UiStyle.BRASS, 0.9), 4.0)


func build() -> void:
	_back = Backdrop.create(&"menu_sky", 3)
	add_child(_back)
	_plane = FlightView.create(Campaign.pilot(Profile.pilot).sprite)
	add_child(_plane)
	_logo = Logo.new()
	add_child(_logo)
	_build_menu()
	_touch = label("TAP TO START" if ui.device == PlayerInput.Device.TOUCH else "PRESS ANY KEY", &"EyebrowLabel", HORIZONTAL_ALIGNMENT_CENTER)
	_touch.add_theme_font_size_override(&"font_size", 46)
	_touch.add_theme_color_override(&"font_color", UiStyle.CREAM)
	add_child(_touch)
	_touch.visible = not ui.greeted
	# Sulla copertina si legge quale versione è aperta: se il telefono ne ha una vecchia, si vede subito.
	_version = label(WebPage.version(), &"EyebrowLabel", HORIZONTAL_ALIGNMENT_CENTER)
	_version.add_theme_font_size_override(&"font_size", 28)
	_version.modulate.a = 0.6
	add_child(_version)
	_version.visible = not ui.greeted
	_menu.visible = ui.greeted
	_quick = QuickBar.new()
	_quick.visible = ui.greeted
	add_child(_quick)
	if ui.on_site():
		_leave = UiButton.create("TORNIL", ui.leave_site, false, &"ui_arrow_left")
		_leave.visible = ui.greeted
		add_child(_leave)


func _build_menu() -> void:
	_menu = column(18)
	add_child(_menu)
	var next := Profile.next_sortie()
	_play = UiButton.create("", ui.open.bind(&"sorties"), true, &"", 176)
	_play.two_lines("MISSION %d" % Sorties.number(next), Campaign.stage(Sorties.place_of(next)).place() + (" · %d STARS" % Profile.sortie_total() if Profile.sortie_total() > 0 else ""))
	_play.sound = &"ui_avvia"
	_menu.add_child(_play)
	var modes := row(18)
	_menu.add_child(modes)
	var long := UiButton.create("", _long_flight, false, &"", 164)
	modes.add_child(long)
	long.two_lines("LONG FLIGHT", "CONTINUE · STAGE %d%s" % [_held_stage(), " BOSS" if Profile.checkpoint.has("boss") else ""] if _held_stage() > 0 else "EVERY STAGE IN ONE GO")
	var waves := UiButton.create("", ui.open.bind(&"survival"), false, &"", 164)
	modes.add_child(waves)
	waves.two_lines("ROTTEN SKIES", "ZOMBIE WAVES" + (" · BEST %d" % Profile.survival.wave if Profile.survival.wave > 0 else ""))
	for b: UiButton in [long, waves]:      # in due sulla riga: il titolo più lungo deve starci
		b._main.add_theme_font_size_override(&"font_size", 50)
		b._sub.add_theme_font_size_override(&"font_size", 28)
	var two := row(18)
	_shop = UiButton.create("HANGAR", ui.open.bind(&"hangar"))
	two.add_child(_shop)
	two.add_child(UiButton.create("STAGES", ui.open.bind(&"campaign")))
	two.add_child(ModeButton.new(ui))
	_menu.add_child(two)
	var last := row(18)
	last.add_child(UiButton.create("TRAINING", func() -> void: ui.training_requested.emit(), false, &"", 124))
	last.add_child(UiButton.create("RECORDS", ui.open.bind(&"records"), false, &"", 124))
	last.add_child(UiButton.symbol(&"ui_settings", ui.open.bind(&"settings"), 124))
	if OS.has_feature("pc"):
		last.add_child(UiButton.create("QUIT", ui.ask_quit, false, &"", 124))
	_menu.add_child(last)


## Il quadro da cui riprende il volo lungo, o 0. Un salvataggio rovinato può non dirlo: allora si riparte dal primo.
func _held_stage() -> int:
	var stage := int(Profile.checkpoint.get("stage", 0))
	return stage if stage >= 1 and stage <= Campaign.STAGE_COUNT else 0


func _long_flight() -> void:
	if _held_stage() > 0:
		ui.continue_requested.emit()
	else:
		ui.open(&"hangar", {"stage": 1})


func arrange() -> void:
	call_to_shop(_shop)
	place(_version, Rect2(area.position.x, area.end.y - 44.0, area.size.x, 36.0))
	_arrange_corners()
	var menu_h := tall(_menu)
	var logo_h := Logo.HEIGHT
	if wide:
		var w := minf(1080.0, area.size.x * 0.40)
		var x := area.end.x - w - area.size.x * 0.055
		var y := area.position.y + (area.size.y - logo_h - menu_h - 90.0) / 2.0
		place(_logo, Rect2(x, y, w, logo_h))
		place_big(_menu, Rect2(x, y + logo_h + 90.0, w, menu_h))
		place(_touch, Rect2(x, y + logo_h + 200.0, w, 60))
		place(_plane, Rect2(area.position.x + area.size.x * 0.03, area.position.y + area.size.y * 0.06, area.size.x * 0.5, area.size.y * 0.5))
	else:
		var w := minf(960.0, area.size.x - 96.0)
		var x := size.x / 2.0 - w / 2.0
		var y := area.end.y - menu_h - 56.0
		place_big(_menu, Rect2(x, y, w, menu_h))
		place(_logo, Rect2(x, y - logo_h - 54.0, w, logo_h))
		place(_touch, Rect2(x, y + 150.0, w, 60))
		var top := area.position.y + 30.0
		place(_plane, Rect2(0, top, size.x, _logo.position.y - top + 30.0))


func hints() -> Array:
	return [["SELECT", [JOY_BUTTON_A], ["ENTER"]], ["QUIT", [JOY_BUTTON_B] if OS.has_feature("pc") else [], ["ESC"] if OS.has_feature("pc") else []]]


## Audio e schermo intero a destra, ritorno al sito a sinistra.
func _arrange_corners() -> void:
	var s := _quick.get_combined_minimum_size() * big
	place_big(_quick, Rect2(area.end.x - s.x - 36.0, area.position.y + 32.0, s.x, s.y))
	if _leave != null:
		place_big(_leave, Rect2(area.position.x + 36.0, area.position.y + 32.0, 290.0 * big, tall(_leave)))


func first_focus() -> Control:
	return _play if _menu.visible else null


func _process(delta: float) -> void:
	_t += delta
	if _touch.visible:
		_touch.modulate.a = 1.0 if Settings.reduced_motion else 0.74 + 0.26 * sin(_t * 3.2)


## Il primo tocco sblocca anche l'audio nel browser.
func _input(event: InputEvent) -> void:
	if ui.greeted or not event.is_pressed() or event.is_echo():
		return
	if event is InputEventKey or event is InputEventMouseButton or event is InputEventScreenTouch or event is InputEventJoypadButton:
		get_viewport().set_input_as_handled()
		ui.greeted = true
		Audio.suona(&"ui_conferma")
		_touch.hide()
		_version.hide()
		_menu.show()
		_quick.show()
		if _leave != null:
			_leave.show()
		var parts: Array[Control] = []
		parts.assign(_menu.get_children())
		enter(parts)
		ui._focus.call_deferred(self)
