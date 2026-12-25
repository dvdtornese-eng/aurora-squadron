class_name UiStyle
extends RefCounted
## Colori, caratteri e tema dell'interfaccia: acciaio verniciato, carta e ottone di una portaerei del 1942.
## Le immagini di assets/ui/kit nascono da strumenti/arte/ui_metallo.py; i margini scritti qui valgono per quelle.

const CREAM := Color("f4e7c6")
const DIM := Color("b3c0c8")
const INK := Color("26313c")
const INK_SOFT := Color("6b6350")
const BRASS := Color("d2ab5c")
const YELLOW := Color("f8bd3d")
const ORANGE := Color("ff8a3c")
const RED := Color("e2513f")
const GREASE := Color("b8322a")
const SKY := Color("86d3ea")
const GREEN := Color("93d18a")
const NAVY := Color("0b1622")

const TITLE: FontFile = preload("res://assets/fonts/SairaStencilOne-Regular.ttf")
const MEDIUM: FontFile = preload("res://assets/fonts/BarlowCondensed-Medium.ttf")
const SEMI: FontFile = preload("res://assets/fonts/BarlowCondensed-SemiBold.ttf")
const BOLD: FontFile = preload("res://assets/fonts/BarlowCondensed-Bold.ttf")
## Lo stesso di BOLD con le cifre tutte della stessa larghezza, per i numeri che cambiano (tools/cifre_uguali.py).
const DIGITS: FontFile = preload("res://assets/fonts/BarlowCondensed-Bold-Digits.ttf")
const TYPED: FontFile = preload("res://assets/fonts/CourierPrime-Regular.ttf")
const KIT := "res://assets/ui/kit/%s.webp"
const ICONS := "res://assets/ui/icons/%s.webp"
const VEIL: Texture2D = preload("res://assets/ui/kit/veil.webp")

static var _theme: Theme
static var _spaced: Dictionary[String, FontVariation] = {}
## Tenute in memoria: caricarle mentre si disegna le mostrerebbe bianche per un fotogramma.
static var _icons: Dictionary[StringName, Texture2D] = {}


## Lo stesso carattere con le lettere più larghe (etichette in maiuscolo).
static func spaced(font: FontFile, glyph := 3) -> FontVariation:
	var key := "%s/%d" % [font.resource_path, glyph]
	if not _spaced.has(key):
		var v := FontVariation.new()
		v.base_font = font
		v.spacing_glyph = glyph
		_spaced[key] = v
	return _spaced[key]


## Un pulsante col solo simbolo che chiama: il simbolo si accende di giallo.
static func lit(b: Button, on: bool) -> void:
	for state: StringName in [&"icon_normal_color", &"icon_hover_color", &"icon_focus_color"]:
		if on:
			b.add_theme_color_override(state, YELLOW)
		else:
			b.remove_theme_color_override(state)


static func icon(id: StringName) -> Texture2D:
	if not _icons.has(id):
		_icons[id] = load(ICONS % id)
	return _icons[id]


## Come `icon`, ma delle figure che girano (la moneta) dà solo la prima posa.
static func face(id: StringName) -> Texture2D:
	var strip := icon(id)
	if strip.get_width() <= strip.get_height():
		return strip
	var face_id := StringName("%s/face" % id)
	if not _icons.has(face_id):
		var one := AtlasTexture.new()
		one.atlas = strip
		one.region = Rect2(Vector2.ZERO, Vector2.ONE * strip.get_height())
		_icons[face_id] = one
	return _icons[face_id]


## Riquadro con gli angoli che non si deformano. `out` è quanto l'ombra esce dal rettangolo.
static func box(file: String, margin: float, out: float, pad := Vector2(28, 18), tint := Color.WHITE) -> StyleBoxTexture:
	var b := StyleBoxTexture.new()
	b.texture = load(KIT % file)
	b.set_texture_margin_all(margin)
	b.set_expand_margin_all(out)
	b.content_margin_left = pad.x
	b.content_margin_right = pad.x
	b.content_margin_top = pad.y
	b.content_margin_bottom = pad.y
	b.modulate_color = tint
	return b


static func theme() -> Theme:
	if _theme != null:
		return _theme
	var t := Theme.new()
	t.default_font = SEMI
	t.default_font_size = 38
	t.set_color(&"font_color", &"Label", CREAM)
	t.set_constant(&"line_spacing", &"Label", 2)
	_label(t, &"TitleLabel", TITLE, 76, CREAM)
	_label(t, &"HeadLabel", TITLE, 54, CREAM)
	_label(t, &"EyebrowLabel", spaced(BOLD, 5), 30, BRASS)
	_label(t, &"SmallLabel", MEDIUM, 32, DIM)
	_label(t, &"ValueLabel", spaced(DIGITS, 0), 48, CREAM)
	_label(t, &"TypedLabel", TYPED, 34, INK)
	_label(t, &"InkLabel", TITLE, 60, INK)
	_label(t, &"InkSmallLabel", spaced(BOLD, 4), 28, INK_SOFT)
	_button(t, &"Button", "btn_steel", CREAM)
	t.set_type_variation(&"PrimaryButton", &"Button")
	_button(t, &"PrimaryButton", "btn_yellow", INK)
	t.set_font(&"font", &"PrimaryButton", spaced(TITLE, 3))
	t.set_font_size(&"font_size", &"PrimaryButton", 58)
	t.set_constant(&"icon_max_width", &"PrimaryButton", 60)
	t.set_stylebox(&"panel", &"PanelContainer", box("plate", 62, 18, Vector2(48, 44)))
	_panel(t, &"LowPlate", box("plate_low", 46, 14, Vector2(40, 22)))
	_panel(t, &"PaperPanel", box("paper", 60, 16, Vector2(48, 40)))
	_panel(t, &"WellPanel", box("well", 24, 6, Vector2(24, 16)))
	for bar: StringName in [&"scroll", &"grabber", &"grabber_highlight", &"grabber_pressed"]:
		var line := StyleBoxFlat.new()
		line.bg_color = Color(NAVY, 0.5) if bar == &"scroll" else BRASS
		line.set_corner_radius_all(5)
		line.content_margin_left = 5
		line.content_margin_right = 5
		t.set_stylebox(bar, &"VScrollBar", line)
	_theme = t
	return t


static func _label(t: Theme, id: StringName, font: Font, size: int, color: Color) -> void:
	t.set_type_variation(id, &"Label")
	t.set_font(&"font", id, font)
	t.set_font_size(&"font_size", id, size)
	t.set_color(&"font_color", id, color)


static func _panel(t: Theme, id: StringName, style: StyleBox) -> void:
	t.set_type_variation(id, &"PanelContainer")
	t.set_stylebox(&"panel", id, style)


static func _button(t: Theme, id: StringName, file: String, ink: Color) -> void:
	t.set_stylebox(&"normal", id, box(file, 44, 12))
	t.set_stylebox(&"hover", id, box(file + "_hot", 44, 12))
	t.set_stylebox(&"pressed", id, box(file + "_down", 44, 12))
	t.set_stylebox(&"hover_pressed", id, box(file + "_down", 44, 12))
	t.set_stylebox(&"disabled", id, box(file, 44, 12, Vector2(28, 18), Color(0.62, 0.66, 0.7, 0.75)))
	t.set_stylebox(&"focus", id, box("focus", 40, 13))
	for c: StringName in [&"font_color", &"font_hover_color", &"font_pressed_color", &"font_hover_pressed_color", &"font_focus_color",
			&"icon_normal_color", &"icon_hover_color", &"icon_pressed_color", &"icon_hover_pressed_color", &"icon_focus_color"]:
		t.set_color(c, id, ink)
	t.set_color(&"font_disabled_color", id, Color(ink, 0.45))
	t.set_color(&"icon_disabled_color", id, Color(ink, 0.45))
	t.set_font(&"font", id, spaced(BOLD, 3))
	t.set_font_size(&"font_size", id, 42)
	t.set_constant(&"icon_max_width", id, 46)
	t.set_constant(&"h_separation", id, 16)


# ================= scritte disegnate a mano (HUD) =================

## Scritta con ombra e bordo scuro, leggibile su mare, sabbia ed esplosioni. `at` è la linea di base.
static func text(ci: CanvasItem, font: Font, at: Vector2, words: String, size: int, color := CREAM,
		align := HORIZONTAL_ALIGNMENT_LEFT, outline := 10) -> void:
	var w := font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	if align == HORIZONTAL_ALIGNMENT_CENTER:
		at.x -= w / 2.0
	elif align == HORIZONTAL_ALIGNMENT_RIGHT:
		at.x -= w
	if outline > 0:
		ci.draw_string_outline(font, at + Vector2(0, 3), words, HORIZONTAL_ALIGNMENT_LEFT, -1, size, outline, Color(NAVY, 0.62 * color.a))
	ci.draw_string(font, at, words, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)


## Corpo più grande con cui la scritta sta in `width`.
static func fit(font: Font, words: String, width: float, size: int) -> int:
	var w := font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	return size if w <= width else floori(size * width / w)


## Il testo con gli a capo per stare in `width`. Lo si fa prima di impaginare: così l'altezza dei riquadri è già quella giusta.
static func wrap(font: Font, words: String, width: float, size: int) -> String:
	var out := PackedStringArray()
	for part in words.split("\n"):
		var line := ""
		for w in part.split(" "):
			var next := w if line == "" else line + " " + w
			if line != "" and font.get_string_size(next, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > width:
				out.append(line)
				line = w
			else:
				line = next
		out.append(line)
	return "\n".join(out)


## Rettangolo che sfuma dall'alto in basso.
static func shade(ci: CanvasItem, r: Rect2, top: Color, bottom: Color) -> void:
	ci.draw_polygon(PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]),
			PackedColorArray([top, top, bottom, bottom]))


## Macchia scura e sfumata dietro ai titoli, senza bordi netti.
static func band(ci: CanvasItem, r: Rect2, color: Color) -> void:
	ci.draw_texture_rect(VEIL, r.grow_individual(0.0, r.size.y * 0.2, 0.0, r.size.y * 0.2), false, color)
