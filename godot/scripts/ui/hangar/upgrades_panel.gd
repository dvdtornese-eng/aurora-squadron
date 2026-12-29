class_name UpgradesPanel
extends VBoxContainer
## I potenziamenti di un aereo, dentro l'hangar: si spendono le monete raccolte in volo. Ogni riga dice che cosa dà il livello che si ha e quello dopo,
## con i numeri di quel pilota. Dal secondo livello in poi serve anche lo stesso grado della stella (`Profile.rank_for`).

signal bought

const NAMES: Dictionary[StringName, String] = {
	&"guns": "HEAVY GUNS", &"missiles": "MISSILE RAILS", &"bombs": "BOMB RACK", &"shield": "SHIELD GENERATOR",
}
## Quando si sente l'effetto: le parole prima del numero.
const LEAD: Dictionary[StringName, String] = {&"missiles": "Take off with ", &"bombs": "Take off with ", &"shield": "Lasts "}
const ICONS: Dictionary[StringName, StringName] = {&"guns": &"power", &"missiles": &"missile", &"bombs": &"bomb", &"shield": &"shield"}

var rows: Dictionary[StringName, ShopRow] = {}
var _page: UiScreen
var _who: StringName


## Un potenziamento: icona, nome, livello, cosa cambia e il pulsante con il prezzo.
class ShopRow extends PanelContainer:
	var icon: TextureRect
	var pips := HangarScreen.StatBar.new(Upgrades.MAX)
	var now: Label
	var arrow: TextureRect
	var next: Label
	var buy: UiButton


func _init(page: UiScreen) -> void:
	_page = page
	add_theme_constant_override(&"separation", 4)
	for id in Upgrades.IDS:
		rows[id] = _build_row(id)
		add_child(rows[id])


func _build_row(id: StringName) -> ShopRow:
	var p := ShopRow.new()
	p.theme_type_variation = &"LowPlate"
	var r := _page.row(24)
	p.add_child(r)
	p.icon = _page.picture(UiStyle.icon(ICONS[id]), 96.0)
	r.add_child(p.icon)
	var c := _page.column(4)
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.alignment = BoxContainer.ALIGNMENT_CENTER
	r.add_child(c)
	var title := _page.label(NAMES[id], &"HeadLabel")
	title.add_theme_font_size_override(&"font_size", 40)
	c.add_child(title)
	p.pips.custom_minimum_size = Vector2(300, 20)
	p.pips.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	c.add_child(p.pips)
	var change := _page.row(14)
	c.add_child(change)
	p.now = _page.label("", &"SmallLabel")
	change.add_child(p.now)
	p.arrow = _page.picture(UiStyle.icon(&"ui_arrow_right"), 28.0)
	p.arrow.modulate = UiStyle.YELLOW
	change.add_child(p.arrow)
	p.next = _page.label("", &"SmallLabel")
	p.next.add_theme_color_override(&"font_color", UiStyle.YELLOW)
	p.next.add_theme_font_override(&"font", UiStyle.SEMI)
	change.add_child(p.next)
	p.buy = UiButton.create("", _buy.bind(id), false, &"", 120)
	p.buy.custom_minimum_size.x = 250
	p.buy.size_flags_horizontal = Control.SIZE_SHRINK_END
	p.buy.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	r.add_child(p.buy)
	return p


## Che cosa si ha a questo livello, detto con i numeri del pilota.
func _effect(id: StringName, level: int) -> String:
	var base := Campaign.pilot(_who)
	var p := Upgrades.fitted(base, {id: level})
	match id:
		&"guns": return "+%d%% damage" % roundi((p.damage / base.damage - 1.0) * 100.0) if level > 0 else "Standard damage"
		&"missiles": return "%d missiles" % p.start_missiles
		&"bombs": return "%d bombs" % p.start_bombs
	return "%d seconds" % roundi(K.SHIELD_TIME * p.shield_mult)


func show_plane(who: StringName) -> void:
	_who = who
	for id in rows:
		var p := rows[id]
		var level: int = Profile.levels(who).get(id, 0)
		var cost := Upgrades.price(id, level)
		var need: int = Profile.rank_for(id, who)
		var early: bool = cost > 0 and need > Profile.power_rank(who)
		p.pips.value = level
		p.now.text = LEAD.get(id, "") + _effect(id, level)
		p.arrow.visible = cost > 0
		p.next.visible = cost > 0
		p.next.text = _effect(id, level + 1) if cost > 0 else ""
		p.buy.text = "MAX" if cost == 0 else "NEEDS %s" % PowerPanel.NUMERALS[need - 1] if early else K.fmt_int(cost)
		p.buy.icon = null if cost == 0 else UiStyle.icon(&"ui_star") if early else UiStyle.face(&"coin")
		p.buy.disabled = not Profile.can_buy(id, who)
		p.buy.tooltip_text = "Needs star power %s" % PowerPanel.NUMERALS[need - 1] if early else ""


func _buy(id: StringName) -> void:
	if not Profile.buy_upgrade(id, _who):
		return
	Audio.suona(&"raccolta_potenziamento")
	bought.emit()
	if not Settings.reduced_motion:
		var i := rows[id].icon
		i.pivot_offset = i.size / 2.0
		i.scale = Vector2(1.35, 1.35)
		i.create_tween().tween_property(i, ^"scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Il primo che ci si può permettere.
func first() -> Control:
	for id in rows:
		if not rows[id].buy.disabled:
			return rows[id].buy
	return null
