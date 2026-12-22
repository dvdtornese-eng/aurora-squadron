class_name ModeButton
extends UiButton
## Dice la difficoltà scelta e, toccato, la fa cambiare.


func _init(ui: GameUI) -> void:
	custom_minimum_size.y = 124.0
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pressed.connect(ui.open.bind(&"difficulty"))


func _ready() -> void:
	super()
	Profile.changed.connect(_say)
	_say()
	_main.add_theme_font_size_override(&"font_size", 42)
	_sub.add_theme_font_size_override(&"font_size", 24)


func _say() -> void:
	two_lines(Difficulty.of(Profile.difficulty).title, "DIFFICULTY")
