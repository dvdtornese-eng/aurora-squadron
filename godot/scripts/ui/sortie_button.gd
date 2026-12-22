class_name SortieButton
extends UiButton
## Una delle cinque sortite di un posto: il numero e le sue stelle, o il lucchetto.

var id := 0


static func of(number: int, action: Callable) -> SortieButton:
	var b := SortieButton.new()
	b.id = number
	b.custom_minimum_size = Vector2(124.0, 140.0)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.sound = &""
	b.pressed.connect(action)
	return b


func show_state(chosen: bool) -> void:
	theme_type_variation = &"PrimaryButton" if chosen else &""
	queue_redraw()


func _draw() -> void:
	var c := size / 2.0
	var ink := get_theme_color(&"font_color")
	if not Profile.sortie_open(id):
		draw_texture_rect(UiStyle.icon(&"ui_lock"), Rect2(c - Vector2(26.0, 30.0), Vector2(52.0, 52.0)), false, Color(ink, 0.6))
		return
	UiStyle.text(self, UiStyle.TITLE, Vector2(c.x, c.y + 14.0), str(id), 62, ink, HORIZONTAL_ALIGNMENT_CENTER, 0)
	StarRow.paint(self, Vector2(c.x, c.y + 40.0), Profile.sortie_stars.get(id, 0), 30.0)
