class_name QuickBar
extends HBoxContainer
## Audio e schermo intero in un tocco, nel menu e in pausa.

var _sound: UiButton
var _muted := false


func _init(fill := false) -> void:
	add_theme_constant_override(&"separation", 18)
	_sound = UiButton.symbol(&"ui_sound_on", func() -> void: Audio.muto(not Audio.e_muto()))
	_sound.tooltip_text = "Sound"
	add_child(_sound)
	# Safari su iPhone non ha lo schermo intero per le pagine.
	if not OS.has_feature("mobile") and not OS.has_feature("web_ios"):
		var full := UiButton.symbol(&"ui_fullscreen", func() -> void: Settings.fullscreen = not Settings.fullscreen)
		full.tooltip_text = "Full screen"
		add_child(full)
	if fill:
		for b: UiButton in get_children():
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_show()


func _process(_delta: float) -> void:
	if Audio.e_muto() != _muted:
		_show()


func _show() -> void:
	_muted = Audio.e_muto()
	_sound.icon = UiStyle.icon(&"ui_sound_off" if _muted else &"ui_sound_on")
