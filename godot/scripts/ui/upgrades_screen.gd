class_name UpgradesScreen
extends UiScreen
## Officina dell'hangar: si spendono le monete raccolte in volo. Ogni riga dice che cosa dà il livello che si ha e quello dopo,
## con i numeri del pilota negli argomenti («pilot»), quello che si guarda nell'hangar. Gli acquisti valgono per tutta la squadriglia e restano.

const NAMES: Dictionary[StringName, String] = {
	&"guns": "HEAVY GUNS", &"missiles": "MISSILE RAILS", &"bombs": "BOMB RACK", &"shield": "SHIELD GENERATOR",
}
## Quando si sente l'effetto: le parole prima del numero.
const LEAD: Dictionary[StringName, String] = {&"missiles": "Take off with ", &"bombs": "Take off with ", &"shield": "Lasts "}
const ICONS: Dictionary[StringName, StringName] = {&"guns": &"power", &"missiles": &"missile", &"bombs": &"bomb", &"shield": &"shield"}

var _head: HBoxContainer
var _wallet: Label
var _list: VBoxContainer
var _rows: Dictionary[StringName, ShopRow] = {}
var _note: Label


## Un potenziamento: icona, nome, livello, cosa cambia e il pulsante con il prezzo.
class ShopRow extends PanelContainer:
	var icon := TextureRect.new()
	var pips := HangarScreen.StatBar.new(Upgrades.MAX)
	var now: Label
	var arrow := TextureRect.new()
	var next: Label
	var buy: UiButton


func build() -> void:
	var back := Backdrop.create(&"hangar")
	back.shade_top = 0.8
	back.shade_bottom = 0.85
	add_child(back)
	_head = header("UPGRADES")
	add_child(_head)
	_build_wallet()
	_list = column(18)
	add_child(_list)
	for id in Upgrades.IDS:
		_rows[id] = _build_row(id)
		_list.add_child(_rows[id])
	_note = label("Bought once, fitted to every aircraft of the squadron.", &"SmallLabel", HORIZONTAL_ALIGNMENT_CENTER)
	_list.add_child(_note)
	_show()
	var parts: Array[Control] = []
	parts.assign(_list.get_children())
	enter(parts)


func _build_wallet() -> void:
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_head.add_child(gap)
	var well := panel(&"WellPanel")
	well.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_head.add_child(well)
	var r := row(14)
	well.add_child(r)
	r.add_child(_picture(UiStyle.face(&"coin"), 52.0))
	_wallet = label("", &"ValueLabel")
	_wallet.add_theme_color_override(&"font_color", UiStyle.YELLOW)
	r.add_child(_wallet)


func _build_row(id: StringName) -> ShopRow:
	var p := ShopRow.new()
	p.theme_type_variation = &"LowPlate"
	var r := row(28)
	p.add_child(r)
	p.icon = _picture(UiStyle.icon(ICONS[id]), 124.0)
	r.add_child(p.icon)
	var c := column(10)
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.alignment = BoxContainer.ALIGNMENT_CENTER
	r.add_child(c)
	var title := label(NAMES[id], &"HeadLabel")
	title.add_theme_font_size_override(&"font_size", 46)
	c.add_child(title)
	p.pips.custom_minimum_size = Vector2(300, 24)
	p.pips.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	c.add_child(p.pips)
	var change := row(14)
	c.add_child(change)
	p.now = label("", &"SmallLabel")
	change.add_child(p.now)
	p.arrow = _picture(UiStyle.icon(&"ui_arrow_right"), 28.0)
	p.arrow.modulate = UiStyle.YELLOW
	change.add_child(p.arrow)
	p.next = label("", &"SmallLabel")
	p.next.add_theme_color_override(&"font_color", UiStyle.YELLOW)
	p.next.add_theme_font_override(&"font", UiStyle.SEMI)
	change.add_child(p.next)
	p.buy = UiButton.create("", _buy.bind(id), false, &"", 140)
	p.buy.custom_minimum_size.x = 250
	p.buy.size_flags_horizontal = Control.SIZE_SHRINK_END
	p.buy.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	r.add_child(p.buy)
	return p


func _picture(tex: Texture2D, side: float) -> TextureRect:
	var t := TextureRect.new()
	t.texture = tex
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.custom_minimum_size = Vector2(side, side)
	t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t


## Che cosa si ha a questo livello, detto con i numeri del pilota.
func _effect(id: StringName, level: int) -> String:
	var base := Campaign.pilot(args.get("pilot", Profile.pilot))
	var p := Upgrades.fitted(base, {id: level})
	match id:
		&"guns": return "+%d%% damage" % roundi((p.damage / base.damage - 1.0) * 100.0) if level > 0 else "Standard damage"
		&"missiles": return "%d missiles" % p.start_missiles
		&"bombs": return "%d bombs" % p.start_bombs
	return "%d seconds" % roundi(K.SHIELD_TIME * p.shield_mult)


func _show() -> void:
	_wallet.text = K.fmt_int(Profile.wallet())
	for id in _rows:
		var p := _rows[id]
		var level: int = Profile.upgrades.get(id, 0)
		var cost := Upgrades.price(id, level)
		p.pips.value = level
		p.now.text = LEAD.get(id, "") + _effect(id, level)
		p.arrow.visible = cost > 0
		p.next.visible = cost > 0
		p.next.text = _effect(id, level + 1) if cost > 0 else ""
		p.buy.text = K.fmt_int(cost) if cost > 0 else "MAX"
		p.buy.icon = UiStyle.face(&"coin") if cost > 0 else null
		p.buy.disabled = not Profile.can_buy(id)


func _buy(id: StringName) -> void:
	if not Profile.buy_upgrade(id):
		return
	Audio.suona(&"raccolta_potenziamento")
	_show()
	if not Settings.reduced_motion:
		var i := _rows[id].icon
		i.pivot_offset = i.size / 2.0
		i.scale = Vector2(1.35, 1.35)
		i.create_tween().tween_property(i, ^"scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func arrange() -> void:
	place(_head, Rect2(area.position + Vector2(36, 32), Vector2(area.size.x - 72, 124)))
	var w := minf(1080.0 * big, area.size.x - 50.0)
	var h := tall(_list)
	var top := area.position.y + 180.0
	# Al centro dello spazio sotto il titolo, un po' più in alto.
	place_big(_list, Rect2(size.x / 2.0 - w / 2.0, top + maxf(0.0, (area.end.y - top - h) * 0.4), w, h))


func hints() -> Array:
	return [["BUY", [JOY_BUTTON_A], ["ENTER"]], ["BACK", [JOY_BUTTON_B], ["ESC"]]]


## Il primo che ci si può permettere; se non c'è, la freccia per tornare.
func first_focus() -> Control:
	for id in _rows:
		if not _rows[id].buy.disabled:
			return _rows[id].buy
	return _head.get_child(0) as Control
