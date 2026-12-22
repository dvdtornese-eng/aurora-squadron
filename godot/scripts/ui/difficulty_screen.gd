class_name DifficultyScreen
extends UiScreen
## Scelta della difficoltà: tre pulsanti, con ciò che cambia e quanto valgono i punti. Vale dal prossimo decollo.

var _panel: PanelContainer
var _now: UiButton
var _notes: Dictionary[Label, String] = {}


func _init() -> void:
	overlay = true


func build() -> void:
	var dark := ColorRect.new()
	dark.color = Color(UiStyle.NAVY, 0.66)
	dark.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dark)
	_panel = panel()
	add_child(_panel)
	var c := column(28)
	_panel.add_child(c)
	c.add_child(label("DIFFICULTY", &"TitleLabel", HORIZONTAL_ALIGNMENT_CENTER))
	c.add_child(label("From your next take-off", &"SmallLabel", HORIZONTAL_ALIGNMENT_CENTER))
	c.add_child(HSeparator.new())
	for id in Difficulty.IDS:
		var m := Difficulty.of(id)
		var b := UiButton.create("", _choose.bind(id), id == Profile.difficulty, &"", 170)
		var choice := column(8)
		c.add_child(choice)
		choice.add_child(b)
		b.two_lines(m.title, "SCORE x%s" % str(m.score).trim_suffix(".0"))
		if id == Profile.difficulty:
			_now = b
		var note := label("", &"SmallLabel", HORIZONTAL_ALIGNMENT_CENTER)
		choice.add_child(note)
		_notes[note] = m.note
	enter([_panel])


func _choose(id: StringName) -> void:
	Profile.select_difficulty(id)
	ui.back()


func arrange() -> void:
	var w := minf(820.0 * big, area.size.x - 80.0)
	for note in _notes:
		write(note, _notes[note], w / big - 120.0)
	var h := tall(_panel)
	place_big(_panel, Rect2(size.x / 2.0 - w / 2.0, size.y / 2.0 - h / 2.0, w, h))


func first_focus() -> Control:
	return _now
