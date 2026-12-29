class_name CreditsScreen
extends UiScreen
## I fogli da leggere: crediti, licenze dei programmi e privacy; `args.page` dice quale (`&"licenses"`, `&"privacy"`, altrimenti i crediti).
## Autori, licenze e avvisi sono richiesti da chi fornisce caratteri e motore: non si tolgono. Gli autori delle musiche si nominano per correttezza. Tabella completa: docs/CREDITI.md.
## La privacy descrive il gioco installato, che parla solo con l'iCloud di chi gioca e col telefono dell'amico, sulla stessa Wi-Fi: se cambia, cambiano anche questo foglio e docs/LIBRERIE.md.

const PARTS := [
	["ENGINE", "Made with Godot Engine.\nCopyright (c) 2014-present Godot Engine contributors.\nCopyright (c) 2007-2014 Juan Linietsky, Ariel Manzur.\nReleased under the MIT license. Its text, and the notices of every library inside the engine, are in Settings, SOFTWARE LICENSES."],
	["ARTWORK", "Aircraft, ships, instruments and effects were made for this game.\nPilot portraits, radio characters and menu paintings were created with a generative AI model (FLUX.2 klein) and retouched. The people in them do not exist."],
	["MUSIC", "\"Ghost Surf Rock\"\nLoyalty Freak Music (loyaltyfreakmusic.com)\n\n\"Heavy Boss Battle 1\", \"Bravery Run\", \"Urban Battle\", \"Heavy Battle 2\", \"Space Boss Battle\", \"Urban Theme\"\nMintoDog (opengameart.org)\n\n\"Let's Hit The Bar Fridge\", \"Bad Sexy Dad Vibes\", \"Disturbing Odor\", \"Afro Sax Freakout\", \"Sad Dad\"\nJohn Bartmann (freemusicarchive.org)\n\n\"Wednesday Night\"\nZane Little Music (opengameart.org)\n\n\"Action Track\"\nLushoGames (opengameart.org)\n\n\"Vintage Menu\"\niamoneabe (opengameart.org)\n\n\"A Flawless Getaway\", \"Brute Force\"\nvitalezzz (opengameart.org)\n\n\"Let the Games Begin\"\nsection31 (opengameart.org)\n\n\"Spaghetti Western\"\nSpring Spring (opengameart.org)\n\n\"Chase!\"\nWolfgang_ (opengameart.org)\n\n\"Rhythm Garden\"\ncongusbongus (opengameart.org)\n\n\"Fight for Better Future\"\nnene (opengameart.org)\n\n\"Determined Pursuit\"\nEmma_MA (opengameart.org)\n\n\"Outrunners\"\nOOG37 (opengameart.org)\n\n\"Dramatic Boss Encounter\"\ncynicmusic (opengameart.org)\n\n\"Funky Victory Loop\"\nArchonic (opengameart.org)\n\nAll of them released by their authors under CC0 1.0\nhttps://creativecommons.org/publicdomain/zero/1.0/\nThe tracks were shortened, looped and, in some cases, sped up for this game.\n\n\"Alien Shore\" was created with a generative AI model (ACE-Step)."],
	["SOUND", "Effects built from CC0 recordings collected by Craig Smith at the University of Southern California (archive.org), plus synthesis."],
	["TERRAIN TEXTURES", "Poly Haven (polyhaven.com), CC0."],
	["TYPEFACES", "Saira Stencil One, Copyright 2019 The Saira Stencil Project Authors.\nBarlow Condensed, Copyright 2017 The Barlow Project Authors.\nCourier Prime, Copyright 2015 The Courier Prime Project Authors.\nReduced to the letters this game needs. Under the SIL Open Font License 1.1, printed in Settings, SOFTWARE LICENSES."],
	["A NOTE ON HISTORY", "It starts over the Pacific and leaves history behind. Pilots, squadrons, enemies and events are all invented. Real aircraft names only say which plane inspired the drawing: no maker or air force is involved in this game."],
]
const PRIVACY := [
	["IN SHORT", "This game collects no data about you."],
	["WHAT IT DOES NOT DO", "No account. No advertising. No analytics or tracking. No purchases. It has no server of its own, and never asks for your location, contacts, photos, camera or microphone."],
	["WHERE YOUR PROGRESS IS", "Your progress, records, settings and controls are saved on this device, so that you can go on playing.\nOn iPhone and iPad, if iCloud is on, a copy of your progress and comfort settings goes to your own iCloud storage, so that you find it on your other devices. The maker of the game cannot see it."],
	["PLAYING WITH A FRIEND", "If you invite a friend, their phone connects straight to yours over your Wi-Fi or hotspot. It sends only the moves of their finger and the buttons they press, without encryption. Nothing goes over the internet, and the game keeps none of it."],
	["AGES 13 AND OVER", "This game is not for children under 13. On iPhone and iPad with iOS 26 or later, each time it opens the game asks Apple whether the age range of your account is 13 or over. Apple shows you its own request, and never gives the game your age or date of birth. If Apple cannot tell, for example because you prefer not to share it or you are offline, the game asks you.\nThe answer is used only to let you in. It is not sent to anyone. The game remembers only that the check was passed, on this device: never your age range, and never a no."],
	["BACKUPS", "If you back up your device, for example with iCloud, the saved game may be part of your own backup. The maker of the game cannot see it."],
	["ERASING", "ERASE PROGRESS, in Settings from the main menu, clears your progress and records here and in iCloud. Your settings stay. Deleting the game deletes what it saved on this device, and leaves the iCloud copy."],
]
## L'indirizzo dell'informativa completa, che Apple vuole anche dentro il gioco. Se è vuoto il pulsante non c'è.
const POLICY := "https://aurora-squadron-game.github.io/privacy.html"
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
	var page: StringName = args.get("page", &"credits")
	_head = header({&"licenses": "LICENSES", &"privacy": "PRIVACY"}.get(page, "CREDITS"))
	add_child(_head)
	_paper = panel(&"PaperPanel")
	add_child(_paper)
	_scroll = scroller()
	_paper.add_child(_scroll)
	var c := column(8)
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(c)
	var policy: String = args.get("policy", POLICY)
	if page == &"privacy" and policy != "":
		c.add_child(UiButton.create("FULL PRIVACY POLICY", func() -> void: OS.shell_open(policy)))
	for part: Array in _licenses() if page == &"licenses" else (PRIVACY if page == &"privacy" else PARTS):
		_write_part(c, part[0], part[1])
	enter([_paper])


## Il motore, le librerie che contiene con i loro autori, e il testo di ogni licenza nominata (compresa quella dei nostri caratteri).
static func _licenses() -> Array:
	var used: Dictionary[String, bool] = {"OFL-1.1": true, "Apache-2.0": true}
	# Su iPhone e iPad accanto al motore c'è MoltenVK, che l'elenco del motore non nomina.
	var inside := PackedStringArray(["MoltenVK (iPhone and iPad)\n(c) 2015-2026, The Brenwill Workshop Ltd.\nLicense: Apache-2.0"])
	for library: Dictionary in Engine.get_copyright_info():
		var lines := PackedStringArray([library.name])
		for part: Dictionary in library.parts:
			for who: String in part.copyright:
				if not "(c) " + who in lines:
					lines.append("(c) " + who)
			if not "License: " + part.license in lines:
				lines.append("License: " + part.license)
			for one: String in part.license.replace(" and ", " or ").split(" or "):
				used[one] = true
		inside.append("\n".join(lines))
	var out := [["GODOT ENGINE", Engine.get_license_text()], ["LIBRARIES INSIDE THE ENGINE", "\n\n".join(inside)]]
	var texts := Engine.get_license_info()
	for one in used:
		if texts.has(one):
			out.append([one.to_upper(), texts[one]])
	return out


func _write_part(c: VBoxContainer, title: String, words: String) -> void:
	c.add_child(label(title, &"InkSmallLabel"))
	var l := label("", &"TypedLabel")
	l.add_theme_font_size_override(&"font_size", 28)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART      # le licenze hanno indirizzi più lunghi del foglio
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
		# Le licenze sono 88 mila lettere: contate parola per parola fermerebbero il telefono, qui basta l'a capo di Godot.
		if args.get("page") == &"licenses":
			l.text = _texts[l]
		else:
			write(l, _texts[l], w / big - 150.0)
	place_big(_paper, Rect2(size.x / 2.0 - w / 2.0, top, w, area.end.y - top - 30.0))


func hints() -> Array:
	return super() + [[_head, Glyph.STICK_LEFT, "UP DOWN", Vector2(0.8, 0.5), "SCROLL"]]


func first_focus() -> Control:
	return _head.get_child(0) as Control


## Con frecce e controller non c'è niente da scegliere: si scorre il foglio.
func _process(delta: float) -> void:
	var by := Input.get_axis(&"ui_up", &"ui_down")
	if absf(by) > 0.2:
		_scroll.scroll_vertical += roundi(by * SCROLL_SPEED * delta)
