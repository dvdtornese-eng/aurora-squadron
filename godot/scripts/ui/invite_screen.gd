class_name InviteScreen
extends UiScreen
## L'invito al secondo giocatore: il codice da scrivere sull'altro telefono e a che punto è il collegamento. Si apre da TWO PLAYERS e dalla pausa.
## Il collegamento lo tiene la pagina (platforms/web/due.js) o, nel gioco installato, scripts/native/lan_duo.gd: qui si legge `GameUI.mate_state` e si danno gli
## ordini. Nel gioco installato al posto del codice da scrivere c'è un QR da inquadrare.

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
## Quello che cambia nel gioco installato, dove i due telefoni si parlano da soli.
const NEARBY := {
	"idle": ["FLY WITH A FRIEND", "Your friend's phone becomes the second plane's controller. No app and no internet needed, only the same Wi-Fi or a phone hotspot."],
	"waiting": ["SCAN THIS CODE", "Point the other phone's camera at the square and open the page. Or type this address in its browser."],
	"error": ["NO WI-FI", "Put both phones on the same Wi-Fi, or turn on the hotspot of one of them. Then try again."],
}
## Punti di schermo per ogni casella del QR.
const DOT := 15

var _panel: PanelContainer
var _body: BoxContainer
var _square: TextureRect
var _title: Label
var _code: Label
var _text: Label
var _main: UiButton
var _join: UiButton
var _state := ""
var _link := ""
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
	_body = BoxContainer.new()
	_body.add_theme_constant_override(&"separation", 24)
	c.add_child(_body)
	_square = TextureRect.new()
	_square.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_square.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_square.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_square.custom_minimum_size = Vector2.ONE * DOT * (QrCode.SIZE + 2 * QrCode.QUIET)
	_body.add_child(_square)
	var side := column(24)
	side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	side.alignment = BoxContainer.ALIGNMENT_CENTER
	_body.add_child(side)
	_title = label("", &"EyebrowLabel", HORIZONTAL_ALIGNMENT_CENTER)
	side.add_child(_title)
	var well := panel(&"WellPanel")
	side.add_child(well)
	_code = label("", &"TitleLabel", HORIZONTAL_ALIGNMENT_CENTER)
	var near := ui.invites_nearby()
	_code.add_theme_font_override(&"font", UiStyle.spaced(UiStyle.TITLE, 2 if near else 18))
	_code.add_theme_font_size_override(&"font_size", 46 if near else 120)
	_code.add_theme_color_override(&"font_color", UiStyle.YELLOW)
	well.add_child(_code)
	_text = label("", &"", HORIZONTAL_ALIGNMENT_CENTER)
	side.add_child(_text)
	_main = UiButton.create("", _go, true, &"", 150)
	side.add_child(_main)
	_join = UiButton.create("JOIN AS PLAYER 2", ui.join_friend)
	side.add_child(_join)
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
	var near := ui.invites_nearby()
	var link := ui.mate_link()
	var code := link.trim_prefix("HTTP://") if near else now[0]
	if now[1] == _state and code == _code.text:
		return
	_state = now[1]
	if link != _link:
		_link = link
		_square.texture = ImageTexture.create_from_image(QrCode.image(link)) if link != "" else null
	_title.text = _words()[0]
	_title.add_theme_color_override(&"font_color", UiStyle.GREEN if _state == "linked" else UiStyle.BRASS)
	_code.text = code
	_square.visible = _link != "" and _state in ["waiting", "lost"]
	(_code.get_parent() as Control).visible = code != "" and not _code_is_long() and _state in ["waiting", "lost"]
	_main.text = {"idle": "GET A CODE", "error": "TRY AGAIN", "linked": "DISCONNECT", "lost": "DISCONNECT"}.get(_state, "CLOSE")
	# Chiudere e volare è la cosa da fare quando l'amico c'è: il pulsante giallo resta per invitare.
	_main.theme_type_variation = &"PrimaryButton" if _state in ["idle", "error"] else &"Button"
	# Dal link pubblico si può solo entrare nella partita di un altro.
	_main.visible = not (ui.is_guest() and _state == "idle")
	_join.visible = _state in ["idle", "error"] and not near
	if _built:
		_relayout()


## Un indirizzo IPv6 non si scrive a mano: c'è solo il quadrato.
func _code_is_long() -> bool:
	return _link.contains("[")


func _words() -> Array:
	if _state == "waiting" and _code_is_long():
		return [NEARBY.waiting[0], "Point the other phone's camera at the square and open the page."]
	return NEARBY[_state] if ui.invites_nearby() and NEARBY.has(_state) else WORDS[_state]


func _process(delta: float) -> void:
	_look_t += delta
	if _look_t > LOOK_EVERY:
		_look_t = 0.0
		_look()


func arrange() -> void:
	# Sul telefono di lato il QR sta accanto alle parole: sotto non ci sarebbe posto.
	var beside := _square.visible and area.size.x > area.size.y
	_body.vertical = not beside
	var w := minf((1360.0 if beside else 860.0) * big, area.size.x - 80.0)
	write(_text, _words()[1], w / big - 120.0 - (_square.custom_minimum_size.x + 24.0 if beside else 0.0))
	var h := tall(_panel)
	place_big(_panel, Rect2(size.x / 2.0 - w / 2.0, size.y / 2.0 - h / 2.0, w, h))


func first_focus() -> Control:
	return _arrow if _state == "linked" else _main if _main.visible else _join
