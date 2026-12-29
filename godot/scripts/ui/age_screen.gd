class_name AgeScreen
extends UiScreen
## Il gioco è vietato ai minori di 13 anni: su iPhone e iPad questa schermata viene prima del menu (docs/ETA.md).
## La risposta di Apple arriva da platforms/ios/eta.swift nella memoria del gioco; se Apple non lo dice, lo chiede questa schermata.
## Si ricorda solo che il controllo è passato (`Settings.age_confirmed`), su questo dispositivo. Un «no» non si salva: si ricomincia alla prossima apertura.

const OLD_ENOUGH := "ok"
const UNDER := "under"
const ASK := "ask"
const WAIT := "wait"
## Al blocco niente istruzioni per cambiare la fascia d'età: sarebbe spingere a farlo.
const TEXTS := {
	WAIT: "Checking your age range with Apple.",
	ASK: "This game is for players aged 13 and over.\nHow old are you?",
	UNDER: "You must be 13 or older to play.",
}

var _panel: PanelContainer
var _text: Label
var _buttons: VBoxContainer
var _yes: UiButton
var _said := ""


static func answer() -> String:
	var word := OS.get_environment("AURORA_AGE")
	return word if word in [OLD_ENOUGH, UNDER, WAIT] else ASK


func build() -> void:
	var back := Backdrop.create(&"menu_sky", 3)
	back.shade_top = 0.55
	back.shade_bottom = 0.9
	add_child(back)
	_panel = panel(&"PaperPanel")
	add_child(_panel)
	var c := column(24)
	_panel.add_child(c)
	c.add_child(label("AGES 13 AND OVER", &"InkLabel", HORIZONTAL_ALIGNMENT_CENTER))
	_text = label("", &"TypedLabel", HORIZONTAL_ALIGNMENT_CENTER)
	c.add_child(_text)
	_buttons = column(20)
	c.add_child(_buttons)
	_yes = UiButton.create("I AM 13 OR OLDER", ui.let_in)
	_buttons.add_child(_yes)
	_buttons.add_child(UiButton.create("I AM UNDER 13", func() -> void: _say(UNDER)))
	_say(str(args.get("word", answer())))


func _process(_delta: float) -> void:
	# Chi ha detto di avere meno di 13 anni resta fuori anche se Apple non sa rispondere.
	if not args.has("word") and answer() != _said and not (_said == UNDER and answer() == ASK):
		_say(answer())


func _say(word: String) -> void:
	_said = word
	if word == OLD_ENOUGH:
		ui.let_in()
		return
	_buttons.visible = word == ASK
	_relayout()
	if word == ASK:
		_yes.grab_focus()


func arrange() -> void:
	var w := minf(900.0 * big, area.size.x - 90.0)
	write(_text, TEXTS.get(_said, ""), w / big - 96.0)
	var h := maxf(260.0 * big, tall(_panel))
	place_big(_panel, Rect2(size.x / 2.0 - w / 2.0, size.y / 2.0 - h / 2.0, w, h))


func hints() -> Array:
	return []


func first_focus() -> Control:
	return _yes if _said == ASK else null
