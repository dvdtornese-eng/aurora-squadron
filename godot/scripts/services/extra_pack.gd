extends CanvasLayer
## Secondo pacco di dati della versione web (autoload «ExtraPack»): i quadri dal 2 in poi.
## Il primo pacco basta per menu, hangar e quadro 1, così sul telefono si gioca presto; il resto lo scarica
## platforms/web/shell.js mentre si vola. Cosa va nel secondo pacco lo decide exclude_filter dell'esportazione «Web»
## (le voci che cominciano con assets/). Sulle altre piattaforme c'è già tutto e questo nodo non fa niente.

signal completed

enum Status { LOADING, READY, OFFLINE }

const FIRST_STAGE := 2      ## dal quadro 2 in poi serve il secondo pacco

var complete := true
var _page: JavaScriptObject
var _label: Label
var _bar: ProgressBar


func _ready() -> void:
	layer = 90
	visible = false
	process_mode = Node.PROCESS_MODE_ALWAYS
	if OS.has_feature("web"):
		_page = JavaScriptBridge.get_interface("auroraExtra")
	complete = _page == null
	set_process(false)


func missing_for(stage: int) -> bool:
	return stage >= FIRST_STAGE and not complete


## Schermo scuro con la barra finché il pacco non è arrivato e montato.
func wait() -> void:
	if complete:
		return
	if not visible:
		_show()
	await completed


func _process(_delta: float) -> void:
	match int(_page.status):
		Status.LOADING:
			_label.text = "LOADING THE NEXT THEATRE"
			_bar.value = float(_page.progress)
		Status.OFFLINE:
			_label.text = "WAITING FOR THE CONNECTION"
		Status.READY:
			_mount()


## Il file si copia e si apre solo adesso, a schermo coperto: in volo farebbe perdere qualche fotogramma.
func _mount() -> void:
	set_process(false)
	if not ProjectSettings.load_resource_pack(String(_page.mount()), false):
		push_error("Il secondo pacco non si apre")
		_label.text = "LOADING FAILED\nPLEASE RELOAD THE PAGE"
		return
	complete = true
	visible = false
	for c in get_children():
		c.queue_free()
	completed.emit()


func _show() -> void:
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
	_label = Label.new()
	_label.theme_type_variation = &"TitleLabel"
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.add_theme_font_size_override(&"font_size", 56)
	c.add_child(_label)
	_bar = ProgressBar.new()
	_bar.max_value = 1.0
	_bar.show_percentage = false
	_bar.custom_minimum_size = Vector2(640, 26)
	_bar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	for part: Array in [[&"background", Color("20303d")], [&"fill", UiStyle.YELLOW]]:
		var box := StyleBoxFlat.new()
		box.bg_color = part[1]
		box.set_corner_radius_all(4)
		_bar.add_theme_stylebox_override(part[0], box)
	c.add_child(_bar)
	set_process(true)
