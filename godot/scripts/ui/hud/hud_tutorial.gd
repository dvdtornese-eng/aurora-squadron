class_name HudTutorial
extends Control
## Addestramento: un'istruzione alla volta, con le parole giuste per dito, mouse, tastiera o controller.

signal skipped

const WIDTH := 920.0
const TITLES := {
	&"move": "FLY", &"shoot": "OPEN FIRE", &"power": "POWER UP", &"missiles": "MISSILES", &"bomb": "BOMB", &"ready": "READY FOR ACTION",
}
const WORDS := {
	&"move": ["Move the mouse to fly your plane.", "Drag anywhere on the screen to fly.", "Fly with the arrow keys.", "Fly with the left stick."],
	&"shoot": ["Your guns fire on their own.\nLine up and shoot down four planes."],
	&"power": ["Pick up the crate.\nEvery one adds guns for a while."],
	&"missiles": ["Left click to launch homing missiles.", "Tap the missile button\nto launch a homing salvo.", "Press %s to launch homing missiles.", "Press %s to launch homing missiles."],
	&"bomb": ["Surrounded? Right click to drop the bomb.", "Surrounded? Tap the bomb button\nto clear the sky.", "Surrounded? Press %s to drop the bomb.", "Surrounded? Press %s to drop the bomb."],
	&"ready": ["The enemy is on the way. Good hunting."],
}

var sim: Sim
var device := PlayerInput.Device.MOUSE
var centre := 540.0
var y := 300.0
var skip: HudButton
var _step: StringName
var _t := 0.0
var _in := 0.0
var _plate: StyleBoxTexture


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_plate = UiStyle.box("plate_low", 46, 14)
	skip = HudButton.new()
	skip.plate = true
	skip.caption = "SKIP"
	skip.size = Vector2(176, 88)
	add_child(skip)
	skip.pressed.connect(func() -> void:
		Audio.suona(&"ui_conferma")
		skipped.emit())


func can_skip() -> bool:
	return step() not in [&"", &"ready"]


func step() -> StringName:
	return sim.tutorial.current() if sim != null and sim.tutorial != null else &""


func _process(delta: float) -> void:
	var now := step()
	if now != &"" and now != _step:
		_step = now
		_t = 0.0
		Audio.suona(&"ui_radio_apri")
	_t += delta
	_in = move_toward(_in, 1.0 if now != &"" else 0.0, delta * 4.0)
	visible = _in > 0.0
	if visible:
		skip.size.x = 176.0 + (Glyph.width(skip.hint, 46.0) + 16.0 if skip.hint != null else 0.0)
		skip.position = Vector2(centre + WIDTH / 2.0 - skip.size.x, y + 238.0)
		skip.visible = can_skip()
		queue_redraw()


func _draw() -> void:
	if _step == &"":
		return
	var k := 1.0 - pow(1.0 - _in, 3.0)
	var r := Rect2(centre - WIDTH / 2.0, y - 40.0 * (1.0 - k), WIDTH, 214.0)
	_plate.modulate_color.a = 0.95 * k
	draw_style_box(_plate, r)
	var swing := clampf(_t * 4.0, 0.0, 1.0)
	var a := k * swing
	UiStyle.text(self, UiStyle.spaced(UiStyle.TITLE, 3), Vector2(centre, r.position.y + 72.0), TITLES[_step], 58, Color(UiStyle.YELLOW, a), HORIZONTAL_ALIGNMENT_CENTER, 0)
	var options: Array = WORDS[_step]
	var words: String = options[device] if options.size() > 1 else options[0]
	if words.contains("%s"):
		words = words % (Bindings.key_name(_step) if device == PlayerInput.Device.KEYBOARD else Glyph.word(Bindings.button(_step)))
	var lines := words.split("\n")
	for i in lines.size():
		UiStyle.text(self, UiStyle.SEMI, Vector2(centre, r.position.y + (134.0 if lines.size() == 1 else 120.0) + i * 44.0), lines[i], 40, Color(UiStyle.CREAM, a), HORIZONTAL_ALIGNMENT_CENTER, 0)
	var done := Tutorial.STEPS.find(_step)
	for i in Tutorial.STEPS.size():
		draw_circle(Vector2(centre + (i - 2.5) * 30.0, r.end.y + 24.0), 7.0, UiStyle.YELLOW if i <= done else Color(UiStyle.NAVY, 0.6), true, -1.0, true)
