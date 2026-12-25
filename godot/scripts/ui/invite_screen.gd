class_name InviteScreen
extends UiScreen
## L'invito al secondo giocatore: il codice da scrivere sull'altro telefono e a che punto è il collegamento. Si apre da TWO PLAYERS e dalla pausa.
## Il collegamento lo tiene la pagina (platforms/web/due.js): qui si legge `GameUI.mate_state` e si danno gli ordini.

const LOOK_EVERY := 0.3
## Che cosa si dice per ogni stato: titolo del momento, spiegazione.
const WORDS := {
	"idle": ["FLY WITH A FRIEND", "Your friend's phone becomes the second plane's controller. Both phones must be on the same Wi-Fi."],
	"opening": ["ONE MOMENT", "Asking the tower for a code."],
	"waiting": ["TYPE THIS CODE", "On the other phone open this game: TWO PLAYERS, INVITE, JOIN AS PLAYER 2. Then type the code."],
	"linked": ["P2 IS ON BOARD", "Your friend is connected. Close this and fly."],
	"lost": ["LOOKING FOR P2", "The other phone went quiet. It comes back by itself as soon as it can."],
	"error": ["NO ANSWER", "The site did not answer. Check the connection and try again."],
}

var _panel: PanelContainer
var _title: Label
var _code: Label
var _text: Label
var _main: UiButton
var _join: UiButton
var _state := ""
var _look_t := 0.0


func _init() -> void:
	overlay = true


func build() -> void:
	var dark := ColorRect.new()
	dark.color = Color(UiStyle.NAVY, 0.66)
	dark.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dark)
	_panel = panel()
	add_child(_panel)
	var c := column(24)
	_panel.add_child(c)
	c.add_child(centered_header("PLAYER 2"))
	c.add_child(HSeparator.new())
	_title = label("", &"EyebrowLabel", HORIZONTAL_ALIGNMENT_CENTER)
	c.add_child(_title)
	var well := panel(&"WellPanel")
	c.add_child(well)
	_code = label("", &"TitleLabel", HORIZONTAL_ALIGNMENT_CENTER)
	_code.add_theme_font_override(&"font", UiStyle.spaced(UiStyle.TITLE, 18))
	_code.add_theme_font_size_override(&"font_size", 120)
	_code.add_theme_color_override(&"font_color", UiStyle.YELLOW)
	well.add_child(_code)
	_text = label("", &"", HORIZONTAL_ALIGNMENT_CENTER)
	c.add_child(_text)
	_main = UiButton.create("", _go, true, &"", 150)
	c.add_child(_main)
	_join = UiButton.create("JOIN AS PLAYER 2", ui.join_friend)
	c.add_child(_join)
	_look()
	enter([_panel])


func _go() -> void:
	match _state:
		"idle", "error":
			ui.invite()
			_look()
		"linked", "lost":
			ui.dismiss_friend()
			_look()
		_:
			ui.back()


func _look() -> void:
	var now := ui.mate_state()
	var code := now[0]
	if now[1] == _state and code == _code.text:
		return
	_state = now[1]
	var words: Array = WORDS[_state]
	_title.text = words[0]
	_title.add_theme_color_override(&"font_color", UiStyle.GREEN if _state == "linked" else UiStyle.BRASS)
	_code.text = code
	(_code.get_parent() as Control).visible = code != "" and _state in ["waiting", "lost"]
	_main.text = {"idle": "GET A CODE", "error": "TRY AGAIN", "linked": "DISCONNECT", "lost": "DISCONNECT"}.get(_state, "CLOSE")
	# Chiudere e volare è la cosa da fare quando l'amico c'è: il pulsante giallo resta per invitare.
	_main.theme_type_variation = &"PrimaryButton" if _state in ["idle", "error"] else &"Button"
	# Dal link pubblico si può solo entrare nella partita di un altro.
	_main.visible = not (ui.is_guest() and _state == "idle")
	_join.visible = _state in ["idle", "error"]
	if _built:
		_relayout()


func _process(delta: float) -> void:
	_look_t += delta
	if _look_t > LOOK_EVERY:
		_look_t = 0.0
		_look()


func arrange() -> void:
	var w := minf(860.0 * big, area.size.x - 80.0)
	write(_text, WORDS[_state][1], w / big - 120.0)
	var h := tall(_panel)
	place_big(_panel, Rect2(size.x / 2.0 - w / 2.0, size.y / 2.0 - h / 2.0, w, h))


func first_focus() -> Control:
	return _arrow if _state == "linked" else _main if _main.visible else _join
