class_name CreditsScreen
extends UiScreen
## Crediti e licenze. Le frasi sui dati delle carte e la licenza del motore sono richieste da chi li fornisce: non si tolgono.
## Tabella completa: docs/CREDITI.md.

const PARTS := [
	["ENGINE", "Made with Godot Engine.\nCopyright (c) 2014-present Godot Engine contributors.\nCopyright (c) 2007-2014 Juan Linietsky, Ariel Manzur.\nReleased under the MIT license, printed at the end of this page."],
	["ARTWORK", "Aircraft, ships, instruments and effects were made for this game.\nPilot portraits and paintings were created with a generative AI model (FLUX.2 klein) and retouched."],
	["MUSIC", "\"Surf Shimmy\", \"District Four\", \"Aces High\", \"Funk Game Loop\", \"Hotrock\", \"Mistake the Getaway\", \"World Vice\", \"Spy Groove\", \"Laser Groove\", \"Robo-Western\", \"Hot Pursuit\", \"Fantasia Fantasia\", \"Obliteration\", \"Disco con Tutti\", \"Clash Defiant\", \"Curse of the Scarab\", \"Gustav Sting\", \"The Curtain Rises\", \"Greta Sting\"\nKevin MacLeod (incompetech.com)\n\n\"Marathon Man\", \"Bustin Loose\", \"Ectoplasm\", \"Hard Bounce\", \"Hi Fi Brutality\", \"Groovy Baby\"\nJason Shaw (audionautix.com)\n\nLicensed under Creative Commons: By Attribution 4.0\nhttp://creativecommons.org/licenses/by/4.0/\nThe tracks were shortened and looped for this game.\n\n\"Brute Force\"\nvitalezzz (opengameart.org), CC0\n\n\"Alien Shore\" was created with a generative AI model (ACE-Step)."],
	["SOUND", "Effects built from CC0 recordings collected by Craig Smith at the University of Southern California (archive.org), plus synthesis."],
	["TERRAIN TEXTURES", "Poly Haven (polyhaven.com), CC0."],
	["TYPEFACES", "Saira Stencil One, Barlow Condensed and Courier Prime, under the SIL Open Font License 1.1 (openfontlicense.org)."],
	["A NOTE ON HISTORY", "It starts over the Pacific and leaves history behind. Pilots, squadrons, enemies and events are all invented."],
]
const SCROLL_SPEED := 1100.0

var _head: HBoxContainer
var _paper: PanelContainer
var _scroll: ScrollContainer
var _texts: Dictionary[Label, String] = {}


func build() -> void:
	var back := Backdrop.create(&"hangar")
	back.shade_top = 0.8
	back.shade_bottom = 0.85
	add_child(back)
	_head = header("CREDITS")
	add_child(_head)
	_paper = panel(&"PaperPanel")
	add_child(_paper)
	_scroll = scroller()
	_paper.add_child(_scroll)
	var c := column(8)
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(c)
	for part: Array in PARTS:
		_write_part(c, part[0], part[1])
	_write_part(c, "GODOT ENGINE LICENSE", Engine.get_license_text())
	enter([_paper])


func _write_part(c: VBoxContainer, title: String, words: String) -> void:
	c.add_child(label(title, &"InkSmallLabel"))
	var l := label("", &"TypedLabel")
	l.add_theme_font_size_override(&"font_size", 28)
	c.add_child(l)
	_texts[l] = words
	var gap := Control.new()
	gap.custom_minimum_size.y = 26
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.add_child(gap)


func arrange() -> void:
	place(_head, Rect2(area.position + Vector2(36, 32), Vector2(area.size.x - 72, 124)))
	var w := minf(1080.0 * big, area.size.x - 50.0)
	var top := area.position.y + 180.0
	for l in _texts:
		write(l, _texts[l], w / big - 150.0)
	place_big(_paper, Rect2(size.x / 2.0 - w / 2.0, top, w, area.end.y - top - 30.0))


func hints() -> Array:
	return [["SCROLL", [Glyph.STICK_LEFT], ["UP", "DOWN"]], ["BACK", [JOY_BUTTON_B], ["ESC"]]]


func first_focus() -> Control:
	return _head.get_child(0) as Control


## Con frecce e controller non c'è niente da scegliere: si scorre il foglio.
func _process(delta: float) -> void:
	var by := Input.get_axis(&"ui_up", &"ui_down")
	if absf(by) > 0.2:
		_scroll.scroll_vertical += roundi(by * SCROLL_SPEED * delta)
