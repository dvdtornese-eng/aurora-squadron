class_name UiButton
extends Button
## Pulsante dei menu: lamiera verniciata, un leggero movimento e il suo suono. Seconda riga facoltativa.

## Vuoto: il suono lo fa già quello che succede dopo.
var sound: StringName = &"ui_conferma"
var _sub: Label
var _main: Label
var _tween: Tween
## Il primo fuoco dato all'apertura di una schermata non deve suonare.
static var quiet_focus := false


static func create(words: String, action: Callable, primary := false, icon_id: StringName = &"", height := 124.0) -> UiButton:
	var b := UiButton.new()
	b.text = words
	b.custom_minimum_size.y = height
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if primary:
		b.theme_type_variation = &"PrimaryButton"
	if icon_id != &"":
		b.icon = UiStyle.icon(icon_id)
	b.pressed.connect(action)
	return b


## Solo un simbolo, quadrato.
static func symbol(icon_id: StringName, action: Callable, side := 124.0) -> UiButton:
	var b := create("", action, false, icon_id, side)
	b.custom_minimum_size.x = side
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	return b


## Titolo grande e una riga piccola sotto («CONTINUE» / «Stage 3 · Midway»).
func two_lines(title: String, sub: String) -> void:
	text = ""
	if _main == null:
		var col := VBoxContainer.new()
		col.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		col.alignment = BoxContainer.ALIGNMENT_CENTER
		col.add_theme_constant_override(&"separation", -6)
		col.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(col)
		_main = Label.new()
		_sub = Label.new()
		for l: Label in [_main, _sub]:
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			col.add_child(l)
		_main.add_theme_font_override(&"font", UiStyle.spaced(UiStyle.TITLE, 3))
		_main.add_theme_font_size_override(&"font_size", 64)
		_sub.add_theme_font_override(&"font", UiStyle.spaced(UiStyle.BOLD, 3))
		_sub.add_theme_font_size_override(&"font_size", 31)
	_main.text = title
	_sub.text = sub
	_ink()


## Le due righe nel corpo dei pulsanti bassi («NORMAL» / «DIFFICULTY»).
func small_lines() -> void:
	_main.add_theme_font_size_override(&"font_size", 42)
	_sub.add_theme_font_size_override(&"font_size", 24)


## Le due righe hanno il colore del testo del pulsante, che si sa solo quando è in scena: chiamare `two_lines` prima
## di aggiungerlo non deve lasciarle scure su scuro, come un pulsante spento.
func _ink() -> void:
	if _main != null and is_inside_tree():
		for l: Label in [_main, _sub]:
			l.add_theme_color_override(&"font_color", get_theme_color(&"font_color"))


func _notification(what: int) -> void:
	if what == NOTIFICATION_THEME_CHANGED or what == NOTIFICATION_ENTER_TREE:
		_ink()


func _ready() -> void:
	offset_transform_enabled = true
	offset_transform_pivot_ratio = Vector2(0.5, 0.5)
	pressed.connect(func() -> void:
		if sound != &"":
			Audio.suona(sound))
	focus_entered.connect(func() -> void:
		if not quiet_focus:
			Audio.suona(&"ui_sposta")
		_grow(1.025))
	focus_exited.connect(func() -> void: _grow(1.0))
	mouse_entered.connect(func() -> void: _grow(1.025))
	mouse_exited.connect(func() -> void: _grow(1.0))
	button_down.connect(func() -> void: _grow(0.97))
	button_up.connect(func() -> void: _grow(1.0))


func _grow(to: float) -> void:
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(self, ^"offset_transform_scale", Vector2(to, to), 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
