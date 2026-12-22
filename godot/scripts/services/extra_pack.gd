extends CanvasLayer
## Pacchi di dati della versione web (autoload «ExtraPack»). Il sito manda circa mezzo MB al secondo: per iniziare
## si scarica solo quello che serve al menu, il resto arriva mentre si guarda il menu e si vola. Li scarica
## platforms/web/shell.js; cosa contengono lo decidono exclude_filter dell'esportazione «Web» (le voci assets/…)
## e platforms/web/pacchi.json. Sulle altre piattaforme c'è già tutto e questo nodo non fa niente.

## Un pacco è aperto: le sue risorse si possono caricare.
signal mounted(pack: StringName)
## Sono aperti tutti.
signal completed

enum Status { LOADING, READY, OFFLINE, LOST }

const HANGAR := &"hangar"
## Tutto il quadro 1: serve per qualunque volo.
const FLIGHT := &"flight"
## Carta della campagna ed esiti.
const CHARTS := &"charts"
## I quadri dal 2 in poi e quelli dal 7: questi usano anche i nemici, i terreni e le musiche del pacco prima.
const FRONT := &"front"
const FAR_FRONT := &"far_front"
## Nell'ordine in cui si scaricano. Che cosa si dice a chi aspetta.
const PACKS: Dictionary[StringName, String] = {
	HANGAR: "OPENING THE HANGAR", FLIGHT: "PREPARING THE SQUADRON", CHARTS: "UNROLLING THE CHARTS",
	FRONT: "LOADING THE NEXT THEATRE", FAR_FRONT: "LOADING THE NEXT THEATRE",
}
const POLL := 0.25

var complete := true
var _missing: Array[StringName] = []
var _awaited: StringName
var _page: JavaScriptObject
var _label: Label
var _bar: ProgressBar
var _amount: Label
var _next_poll := 0.0


func _ready() -> void:
	layer = 90
	visible = false
	process_mode = Node.PROCESS_MODE_ALWAYS
	if OS.has_feature("web"):
		_page = JavaScriptBridge.get_interface("auroraPacks")
	if _page != null:
		_missing.assign(PACKS.keys())
	complete = _missing.is_empty()
	set_process(not complete)


func has(pack: StringName) -> bool:
	return not _missing.has(pack)


func packs_for(stage: int) -> Array[StringName]:
	if stage < 2:
		return [FLIGHT]
	return [FLIGHT, FRONT] if stage < 7 else [FLIGHT, FRONT, FAR_FRONT]


func missing_for(stage: int) -> bool:
	return not packs_for(stage).all(has)


func wait_for(stage: int) -> void:
	for pack in packs_for(stage):
		await wait(pack)


## Schermo scuro con la barra finché il pacco non è arrivato e aperto.
func wait(pack: StringName) -> void:
	if has(pack):
		return
	if _awaited != pack:
		_awaited = pack
		_next_poll = 0.0
		_page.want(String(pack))
		_show()
	while not has(pack):
		await mounted


func _process(delta: float) -> void:
	_next_poll -= delta
	if _next_poll > 0.0:
		return
	_next_poll = POLL
	for pack: StringName in _missing.duplicate():
		# Aprire un pacco ferma tutto per qualche fotogramma: mai in volo, a meno che non lo si stia aspettando.
		if int(_page.status(String(pack))) == Status.READY and (pack == _awaited or Game.state != Game.State.PLAY):
			_mount(pack)
	if _awaited != &"":
		_update_wait()


func _mount(pack: StringName) -> void:
	if not ProjectSettings.load_resource_pack(String(_page.mount(String(pack))), false):
		push_error("Il pacco %s non si apre" % pack)
		return
	_missing.erase(pack)
	complete = _missing.is_empty()
	if pack == _awaited:
		_awaited = &""
		visible = false
		for c in get_children():
			c.queue_free()
	mounted.emit(pack)
	if complete:
		set_process(false)
		completed.emit()


func _update_wait() -> void:
	match int(_page.status(String(_awaited))):
		Status.OFFLINE:
			_label.text = "WAITING FOR THE CONNECTION"
		Status.LOST:
			_label.text = "A NEW VERSION IS OUT\nPLEASE RELOAD THE PAGE"
		_:
			_label.text = PACKS[_awaited]
	_bar.value = float(_page.progress(String(_awaited)))
	_amount.text = String(_page.amount(String(_awaited)))


func _show() -> void:
	for c in get_children():
		c.queue_free()
	visible = true
	var night := ColorRect.new()
	night.color = UiStyle.NAVY
	night.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(night)
	var middle := CenterContainer.new()
	middle.theme = UiStyle.theme()
	middle.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(middle)
	var c := VBoxContainer.new()
	c.add_theme_constant_override(&"separation", 34)
	middle.add_child(c)
	_label = _line(&"TitleLabel", 56)
	c.add_child(_label)
	_bar = ProgressBar.new()
	_bar.max_value = 1.0
	_bar.step = 0.001
	_bar.show_percentage = false
	_bar.custom_minimum_size = Vector2(640, 26)
	_bar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	for part: Array in [[&"background", Color("20303d")], [&"fill", UiStyle.YELLOW]]:
		var box := StyleBoxFlat.new()
		box.bg_color = part[1]
		box.set_corner_radius_all(4)
		_bar.add_theme_stylebox_override(part[0], box)
	c.add_child(_bar)
	_amount = _line(&"EyebrowLabel", 40)
	c.add_child(_amount)
	_update_wait()


func _line(style: StringName, size: int) -> Label:
	var l := Label.new()
	l.theme_type_variation = style
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override(&"font_size", size)
	return l
