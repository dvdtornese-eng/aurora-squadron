class_name UiScreen
extends Control
## Una schermata dei menu. Nasce quando si apre e si libera quando si chiude: le immagini grandi non restano in memoria.
## Chi la estende crea i nodi in `build` e li mette a posto in `arrange`, che si ripete quando cambia la misura dello schermo.

var ui: GameUI
## Il suo nome in `GameUI.SCREENS`.
var id: StringName
## Il pulsante da cui si è aperta un'altra schermata: tornando, la scelta riparte da lì.
var left_on: Control
## Dati passati da chi la apre.
var args: Dictionary = {}
## Vero se sotto deve restare visibile il gioco o la schermata precedente.
var overlay := false
## Schermo largo (computer, tablet in orizzontale).
var wide := false
## Zona senza tacche né barre di sistema.
var area := Rect2()
## Ingrandimento dei riquadri: sul monitor si guarda da più lontano che sul telefono.
var big := 1.0
var _built := false
var _linking := false
## La freccia «indietro» di `header`.
var _arrow: UiButton


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = UiStyle.theme()
	resized.connect(_relayout)
	build()
	_built = true
	_relayout()


func _relayout() -> void:
	if not _built or size.x < 1.0:
		return
	wide = size.x > size.y * 1.05
	big = clampf(size.x / 2600.0, 1.0, 1.3) if wide else 1.0
	area = ui.page_area() if ui != null else Rect2(Vector2.ZERO, size)
	arrange()
	if not _linking:
		_linking = true
		get_tree().process_frame.connect(_link_focus, CONNECT_ONE_SHOT)


## Dice a ogni pulsante chi gli sta accanto. Le frecce di Godot da sole, con un pulsante largo sopra una fila, saltano i vicini.
func _link_focus() -> void:
	_linking = false
	var all: Array[Control] = []
	for c: Control in find_children("*", "Control", true, false):
		if c.focus_mode == Control.FOCUS_ALL and c.is_visible_in_tree():
			all.append(c)
	for c in all:
		for side: Side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
			c.set_focus_neighbor(side, c.get_path_to(_beside(c, side, all)))


func _beside(c: Control, side: Side, all: Array[Control]) -> Control:
	var along := 0 if side == SIDE_LEFT or side == SIDE_RIGHT else 1
	var forward := side == SIDE_RIGHT or side == SIDE_BOTTOM
	var a := c.get_global_rect()
	var best := c
	var least := INF
	for o in all:
		var b := o.get_global_rect()
		var gap := b.position[along] - a.end[along] if forward else a.position[along] - b.end[along]
		var off := maxf(maxf(a.position[1 - along] - b.end[1 - along], b.position[1 - along] - a.end[1 - along]), 0.0)
		if o == c or gap < -2.0 or (along == 0 and off > 0.0):
			continue
		var cost := gap + off * 2.0 + 0.1 * absf(a.get_center()[1 - along] - b.get_center()[1 - along])
		# A parità di strada vince il primo dell'elenco, quello più a sinistra.
		if cost < least - 1.0:
			least = cost
			best = o
	return best


func build() -> void:
	pass


func arrange() -> void:
	pass


## Il pulsante da cui parte chi usa tastiera o controller.
func first_focus() -> Control:
	return null


## I tasti da mostrare sopra ai pulsanti (`ButtonSigns`): [su che cosa, segno del controller, tasto, angolo, parole]. Gli ultimi due si possono
## tacere; `null` nasconde il segno per quel dispositivo. Quello che conferma la scelta non va detto: sta già sul pulsante scelto.
func hints() -> Array:
	return [[_arrow, JOY_BUTTON_B, "ESC"]]


## «Indietro» in una schermata che non ne ha un'altra sotto. Vero se ha fatto qualcosa.
func leave() -> bool:
	return false


## Una schermata che si apre da sola, a fine volo: chi sta ancora premendo i tasti dell'aereo non deve scegliere niente senza volerlo.
func sudden() -> bool:
	return false


## Animazione d'ingresso: gli elementi salgono uno dopo l'altro.
func enter(parts: Array[Control]) -> void:
	if Settings.reduced_motion:
		return
	for i in parts.size():
		var c := parts[i]
		c.offset_transform_enabled = true
		c.offset_transform_position = Vector2(0, 46)
		c.modulate.a = 0.0
		var t := c.create_tween().set_parallel()
		t.tween_property(c, ^"offset_transform_position", Vector2.ZERO, 0.42).set_delay(0.05 * i).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		t.tween_property(c, ^"modulate:a", 1.0, 0.28).set_delay(0.05 * i)


func label(words: String, kind: StringName, align := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := Label.new()
	l.text = words
	l.theme_type_variation = kind
	l.horizontal_alignment = align
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


## Una stella e che cosa chiede: accesa, spenta, o d'inchiostro quando si dice soltanto come si prende.
func star_line(words: String, star: Color, kind: StringName, width: float) -> HBoxContainer:
	var h := row(14)
	var icon := TextureRect.new()
	icon.texture = UiStyle.icon(&"ui_star")
	icon.modulate = star
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.custom_minimum_size = Vector2(38, 38)
	icon.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	h.add_child(icon)
	var l := label("", kind)
	h.add_child(l)
	write(l, words, width - 52.0)
	return h


## Scrive in un'etichetta un testo lungo, andando a capo entro `width`.
func write(l: Label, words: String, width: float) -> void:
	l.text = UiStyle.wrap(l.get_theme_font(&"font"), words, width, l.get_theme_font_size(&"font_size"))


func column(gap := 16) -> VBoxContainer:
	var c := VBoxContainer.new()
	c.add_theme_constant_override(&"separation", gap)
	return c


func row(gap := 16) -> HBoxContainer:
	var c := HBoxContainer.new()
	c.add_theme_constant_override(&"separation", gap)
	return c


## Lista che scorre in verticale, anche con il dito.
func scroller() -> ScrollContainer:
	var s := ScrollContainer.new()
	s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	s.scroll_deadzone = int(OptionRow.SLOP)
	s.follow_focus = true
	return s


func panel(kind: StringName = &"") -> PanelContainer:
	var p := PanelContainer.new()
	p.theme_type_variation = kind
	return p


func place(c: Control, r: Rect2) -> void:
	c.position = r.position
	c.size = r.size


## Come `place`, ma il contenuto cresce di `big`. Le altezze si misurano con `tall`.
func place_big(c: Control, r: Rect2) -> void:
	c.scale = Vector2(big, big)
	c.position = r.position
	c.size = r.size / big


## Altezza che serve a un riquadro, già ingrandita.
func tall(c: Control) -> float:
	return c.get_combined_minimum_size().y * big


## Un pulsante che porta nell'hangar mostra la moneta quando c'è un potenziamento che ci si può permettere per l'aereo scelto, la stella quando
## l'esperienza basta per un grado del suo potere.
func call_to_shop(b: UiButton) -> void:
	b.icon = {&"upgrades": UiStyle.face(&"coin"), &"star": UiStyle.icon(&"ui_star")}.get(shop_tab())


## La pagina dell'hangar dove c'è qualcosa da comprare.
func shop_tab() -> StringName:
	return &"upgrades" if Profile.can_upgrade() else &"star" if Profile.can_buy_power() else &"pilot"


func picture(tex: Texture2D, side: float) -> TextureRect:
	var t := TextureRect.new()
	t.texture = tex
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.custom_minimum_size = Vector2(side, side)
	t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t


## L'esperienza presa in un volo e quanta ne manca all'aereo per il prossimo grado.
func xp_words(got: int, who: StringName) -> String:
	var cost := Powers.price(Profile.power_rank(who))
	return "+%s" % K.fmt_int(got) + (" (%s / %s)" % [K.fmt_int(Profile.xp_free(who)), K.fmt_int(cost)] if cost > 0 else "")


## Una freccia che fa volare subito il quadro prima (-1) o quello dopo (1). Spenta se non c'è o è ancora chiuso.
func fly_beside(from: int, by: int, side := 124.0) -> UiButton:
	var to := Sorties.beside(from, by)
	var b := UiButton.symbol(&"ui_arrow_left" if by < 0 else &"ui_arrow_right", func() -> void: ui.sortie_requested.emit(to), side)
	b.sound = &"ui_avvia"
	b.tooltip_text = "Mission before" if by < 0 else "Next mission"
	b.disabled = Sorties.number(to) != Sorties.number(from) + by or not Profile.sortie_open(to)
	return b


func back_arrow() -> UiButton:
	_arrow = UiButton.symbol(&"ui_arrow_left", ui.back)
	_arrow.sound = &"ui_indietro"
	_arrow.tooltip_text = "Back"
	return _arrow


## Le linguette di una pagina, uguali dappertutto: quella aperta è gialla. Il carattere del pulsante giallo è più largo e vuole un corpo più piccolo.
func mark_tab(b: UiButton, on: bool, font_size: int) -> void:
	b.theme_type_variation = &"PrimaryButton" if on else &"Button"
	b.add_theme_font_size_override(&"font_size", roundi(font_size * 0.82) if on else font_size)


## L1 e R1 ai due capi di una fila.
func shoulder_hints(first: Control, last: Control) -> Array:
	return [[first, JOY_BUTTON_LEFT_SHOULDER, "PG UP"], [last, JOY_BUTTON_RIGHT_SHOULDER, "PG DN", ButtonSigns.RIGHT]]


## Il titolo di un riquadro aperto sopra a un'altra schermata, con la sua freccia «indietro».
func centered_header(title: String) -> HBoxContainer:
	var h := row(12)
	h.add_child(back_arrow())
	var l := label(title, &"TitleLabel", HORIZONTAL_ALIGNMENT_CENTER)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(l)
	var gap := Control.new()      # quanto la freccia: il titolo resta in mezzo
	gap.custom_minimum_size.x = _arrow.custom_minimum_size.x
	h.add_child(gap)
	return h


## Freccia «indietro» e titolo in alto, uguali in ogni pagina.
func header(title: String) -> HBoxContainer:
	var h := row(28)
	h.add_child(back_arrow())
	var l := label(title, &"TitleLabel")
	l.add_theme_font_size_override(&"font_size", 68)
	l.add_theme_color_override(&"font_shadow_color", Color(UiStyle.NAVY, 0.7))
	l.add_theme_constant_override(&"shadow_offset_y", 4)
	l.add_theme_constant_override(&"shadow_outline_size", 10)
	h.add_child(l)
	return h
