class_name ConfirmScreen
extends UiScreen
## Domanda prima di un passo che fa perdere qualcosa. Argomenti: title, text, yes, action.

var _panel: PanelContainer
var _text: Label
var _no: UiButton


func _init() -> void:
	overlay = true


func build() -> void:
	var dark := ColorRect.new()
	dark.color = Color(UiStyle.NAVY, 0.6)
	dark.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dark)
	_panel = panel(&"PaperPanel")
	add_child(_panel)
	var c := column(24)
	_panel.add_child(c)
	c.add_child(label(args.title, &"InkLabel", HORIZONTAL_ALIGNMENT_CENTER))
	_text = label("", &"TypedLabel", HORIZONTAL_ALIGNMENT_CENTER)
	c.add_child(_text)
	var r := row(20)
	c.add_child(r)
	_no = UiButton.create("CANCEL", ui.back)
	_no.sound = &"ui_indietro"
	r.add_child(_no)
	var yes := UiButton.create(args.yes, args.action, true)
	yes.add_theme_font_size_override(&"font_size", 46)
	r.add_child(yes)
	enter([_panel])


func arrange() -> void:
	var w := minf(860.0 * big, area.size.x - 90.0)
	write(_text, args.text, w / big - 96.0)
	var h := maxf(420.0 * big, tall(_panel))
	place_big(_panel, Rect2(size.x / 2.0 - w / 2.0, size.y / 2.0 - h / 2.0, w, h))


func hints() -> Array:
	return [[_no, JOY_BUTTON_B, "ESC"]]


func first_focus() -> Control:
	return _no
